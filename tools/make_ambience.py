"""Ambient soundscape for the village: loopable beds (amb_*.wav, seamless) and one-shot accents.

Pure standard-library synthesis in the style of make_audio.py / make_part2_audio.py: mono, 16-bit, 22.05 kHz
(church bells at 11.025 kHz, they are band limited anyway). Fully reproducible: every sound has its own fixed seed.
Run from anywhere:  python3 tools/make_ambience.py [name-prefix ...]
Every file is peak-normalised to 0.9; the loudness of each sound in the game is set in scripts/ambience.gd.

Beds loop seamlessly: random material is rendered a little longer than the loop and the overshoot is cross-faded
(equal power) into the start; strictly periodic material (hums) is added afterwards with whole cycles per loop, and
events (traffic passes, chirps, engine pulses) wrap around the loop end.
"""
import math
import random
import struct
import sys
import wave
from pathlib import Path

SR = 22050
TAU = math.tau
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "audio"
BEDS = ("amb_wind", "amb_field", "amb_town", "amb_industry", "amb_forest", "amb_crickets", "amb_tractor", "amb_room")
XFADE = 1.5      # seconds of cross-faded overlap at every bed seam


# ------------------------------------------------------------------ basic building blocks

def rng(seed):
    return random.Random(seed)


def white(r, n):
    return [r.uniform(-1.0, 1.0) for _ in range(n)]


def lp(x, fc, sr=SR):
    a = 1.0 - math.exp(-TAU * fc / sr)
    y = 0.0
    out = []
    for v in x:
        y += a * (v - y)
        out.append(y)
    return out


def lp_loop(x, fc, sr=SR):
    """Low-pass for a signal that loops: filter two copies and keep the second, so the seam has no start-up transient."""
    return lp(x + x, fc, sr)[len(x):]


def hp(x, fc, sr=SR):
    low = lp(x, fc, sr)
    return [v - l for v, l in zip(x, low)]


def svf(x, fc, q=1.0, mode="bp", sr=SR):
    """Chamberlin state-variable filter. fc may be a number or a per-sample list (keep it below ~3.5 kHz)."""
    damp = 1.0 / q
    low = band = 0.0
    out = []
    moving = isinstance(fc, list)
    f = 2.0 * math.sin(math.pi * (fc if not moving else 1000.0) / sr)
    for i, v in enumerate(x):
        if moving:
            f = 2.0 * math.sin(math.pi * fc[i] / sr)
        low += f * band
        high = v - low - damp * band
        band += f * high
        out.append(band if mode == "bp" else low if mode == "lp" else high)
    return out


def peak_of(x):
    return max(max(abs(v) for v in x), 1e-9)


def scaled(x, g):
    return [v * g for v in x]


def normalised(x, peak=1.0):
    g = peak / peak_of(x)
    return [v * g for v in x]


def mixed(*parts):
    """mixed((x, gain), (y, gain), ...) -> list as long as the longest part"""
    n = max(len(p[0]) for p in parts)
    out = [0.0] * n
    for x, g in parts:
        for i, v in enumerate(x):
            out[i] += v * g
    return out


def add_at(dst, src, start, gain=1.0):
    need = start + len(src)
    if need > len(dst):
        dst.extend([0.0] * (need - len(dst)))
    for i, v in enumerate(src):
        dst[start + i] += v * gain


def add_wrap(dst, src, start, gain=1.0):
    n = len(dst)
    for i, v in enumerate(src):
        dst[(start + i) % n] += v * gain


def loopify(x, n):
    """x is n + overlap samples long; returns n samples whose end flows into their start."""
    xf = len(x) - n
    out = x[:n]
    for i in range(xf):
        w = (i + 0.5) / xf
        out[i] = x[i] * math.sin(w * math.pi / 2) + x[n + i] * math.cos(w * math.pi / 2)
    return out


def smooth_random(r, n, rate_hz, sr=SR):
    """Slowly varying random curve in 0..1 (linear interpolation between random points)."""
    step = max(1, int(sr / rate_hz))
    pts = [r.random() for _ in range(n // step + 3)]
    out = []
    for i in range(n):
        k, f = divmod(i, step)
        f /= step
        f = f * f * (3 - 2 * f)
        out.append(pts[k] * (1 - f) + pts[k + 1] * f)
    return out


def contour(points, n, sr=SR):
    """Piecewise-linear curve through (seconds, value) points, n samples."""
    out = []
    k = 0
    for i in range(n):
        t = i / sr
        while k < len(points) - 2 and t > points[k + 1][0]:
            k += 1
        t0, v0 = points[k]
        t1, v1 = points[k + 1]
        f = 0.0 if t1 <= t0 else min(max((t - t0) / (t1 - t0), 0.0), 1.0)
        out.append(v0 + (v1 - v0) * f)
    return out


def oscillator(freqs, weights=(1.0,), sr=SR, phase0=0.0):
    """Additive oscillator following a per-sample frequency list; weights[k] is harmonic k+1."""
    ph = phase0
    out = []
    for f in freqs:
        ph += f / sr
        s = 0.0
        for k, w in enumerate(weights):
            if f * (k + 1) < sr * 0.45:
                s += w * math.sin(TAU * ph * (k + 1))
        out.append(s)
    return out


def envelope(n, attack, release, sr=SR, shape=1.0):
    a = max(1, int(attack * sr))
    d = max(1, int(release * sr))
    out = []
    for i in range(n):
        e = min(i / a, 1.0) * min((n - i) / d, 1.0)
        out.append((e * e * (3 - 2 * e)) ** shape if e < 1 else 1.0)
    return out


def times(x, env):
    return [a * b for a, b in zip(x, env)]


def echo(x, taps, tail=0.0):
    n = len(x) + int(tail * SR)
    out = x + [0.0] * (n - len(x))
    for delay, gain in taps:
        d = int(delay * SR)
        for i, v in enumerate(x):
            if i + d < n:
                out[i + d] += v * gain
    return out


def reverb(x, mix=0.25, size=1.0, feedback=0.8, damp=2800.0, tail=1.2):
    """Small Schroeder room: four damped combs and two all-passes."""
    n = len(x) + int(tail * SR)
    src = x + [0.0] * (n - len(x))
    da = 1.0 - math.exp(-TAU * damp / SR)
    wet = [0.0] * n
    for ms in (29.7, 37.1, 41.1, 43.7):
        d = int(ms * 0.001 * SR * size)
        buf = [0.0] * d
        lpv = 0.0
        j = 0
        for i in range(n):
            y = buf[j]
            lpv += da * (y - lpv)
            buf[j] = src[i] + lpv * feedback
            j = (j + 1) % d
            wet[i] += y * 0.25
    for ms, g in ((5.0, 0.5), (1.7, 0.5)):
        d = max(1, int(ms * 0.001 * SR))
        buf = [0.0] * d
        j = 0
        for i in range(n):
            z = buf[j]
            v = wet[i] + z * g
            buf[j] = v
            wet[i] = z - v * g
            j = (j + 1) % d
    return [s * (1 - mix * 0.5) + w * mix * 2.2 for s, w in zip(src, wet)]


def trim_tail(samples, floor=0.002):
    """Cut the inaudible reverb tail (below `floor` of the peak) and fade the last 30 ms."""
    pk = peak_of(samples)
    end = len(samples)
    while end > 1 and abs(samples[end - 1]) < pk * floor:
        end -= 1
    return samples[:end]


def save(name, samples, sr=SR, peak=0.9):
    if name not in BEDS:
        samples = trim_tail(samples)
        k = min(len(samples), int(0.03 * sr))
        samples = samples[:-k] + [v * (1 - i / k) for i, v in enumerate(samples[-k:])]
    g = peak * 32767 / peak_of(samples)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as stream:
        stream.setparams((1, 2, sr, 0, "NONE", "not compressed"))
        stream.writeframes(b"".join(struct.pack("<h", max(-32767, min(32767, int(v * g)))) for v in samples))
    print(f"  {name}.wav  {len(samples) / sr:5.1f} s")


def dc_free(x, fc=None):
    """Remove the mean only; a filter would put its start-up transient into the loop seam."""
    m = sum(x) / len(x)
    return [v - m for v in x]


# ------------------------------------------------------------------ beds

def gust_curve(count, period, parts):
    """Gust envelope in 0..1 built from sines [(cycles per period, phase, weight)]; periodic in `period` samples."""
    tot = sum(w for _, _, w in parts)
    out = []
    for i in range(count):
        u = i / period
        v = sum(w * math.sin(TAU * (c * u + p)) for c, p, w in parts) / tot
        out.append(0.5 + 0.5 * v)
    return out


def bed_wind(secs=10.0, field=False):
    r = rng(101 if not field else 102)
    n = int(SR * secs)
    m = n + int(XFADE * SR)
    g = gust_curve(m, n, [(1, 0.1, 1.0), (2, 0.55, 0.7), (3, 0.3, 0.35)] if not field
                   else [(1, 0.6, 1.0), (2, 0.15, 0.4), (3, 0.2, 0.25)])
    noise = white(r, m)
    if field:
        fc = [450.0 + 1500.0 * v for v in g]
        body = svf(noise, fc, q=0.8, mode="bp")
        air = hp(white(r, m), 2600.0)
        air = lp(air, 6500.0)
        low = lp(white(r, m), 130.0)
        x = [(b * (0.25 + 0.9 * v ** 1.4)) + a * 0.06 * (0.3 + v) + l * 0.9 * (0.4 + 0.6 * v)
             for b, a, l, v in zip(body, air, low, g)]
    else:
        fc = [200.0 + 800.0 * v for v in g]
        body = svf(noise, fc, q=0.7, mode="bp")
        low = lp(white(r, m), 160.0)
        x = [(b * (0.2 + 0.9 * v ** 1.5)) + l * 1.1 * (0.3 + 0.7 * v) for b, l, v in zip(body, low, g)]
    return dc_free(loopify(x, n))


def bed_town(secs=10.0):
    r = rng(103)
    n = int(SR * secs)
    m = n + int(XFADE * SR)
    rumble = lp(white(r, m), 220.0)
    rumble = svf(rumble, 140.0, q=0.6, mode="lp")
    mid = svf(white(r, m), 520.0, q=0.9, mode="bp")
    swell = smooth_random(r, m, 0.22)
    x = [a * 1.4 + b * 0.09 * (0.5 + s) for a, b, s in zip(rumble, mid, swell)]
    x = loopify(x, n)
    # traffic passing far away: a swish whose band sweeps up and back down, wrapped around the loop
    for k in range(4):
        d = int(r.uniform(2.2, 3.6) * SR)
        base = r.uniform(180.0, 330.0)
        pk = r.uniform(1.8, 2.8)
        sweep = [base * (1.0 + 1.7 * math.exp(-((i / d - 0.5) * 3.0) ** 2)) for i in range(d)]
        swish = svf(white(r, d), sweep, q=1.6, mode="bp")
        env = [math.sin(math.pi * i / d) ** 2.4 for i in range(d)]
        add_wrap(x, times(swish, env), r.randrange(n), 0.9 / pk)
    # mains hum of the estate (whole cycles in the loop)
    hum = [0.035 * math.sin(TAU * 50 * i / SR) + 0.02 * math.sin(TAU * 100 * i / SR + 0.8) for i in range(n)]
    x = mixed((x, 1.0), (hum, 1.0))
    # a little slap-back for the "echoing between the blocks" feel; keep the loop length
    wet = reverb(x, mix=0.3, size=1.8, feedback=0.78, damp=1800.0, tail=1.0)
    out = wet[:n]
    for i in range(len(wet) - n):        # wrap the reverb tail
        out[i % n] += wet[n + i]
    return dc_free(out, 30.0)


def bed_industry(secs=8.0):
    r = rng(104)
    n = int(SR * secs)
    m = n + int(XFADE * SR)
    air = svf(white(r, m), 650.0, q=1.1, mode="bp")
    low = lp(white(r, m), 200.0)
    x = loopify([a * 0.12 + b * 0.9 for a, b in zip(air, low)], n)
    hum = []
    for i in range(n):
        t = i / SR
        chug = 0.65 + 0.35 * math.sin(TAU * 7 * t / 1.0)            # 7 Hz, whole cycles in 8 s
        hum.append(chug * (0.07 * math.sin(TAU * 50 * t) + 0.055 * math.sin(TAU * 100 * t + 0.6)
                           + 0.03 * math.sin(TAU * 150 * t + 1.1) + 0.016 * math.sin(TAU * 200 * t))
                   + 0.012 * math.sin(TAU * 12 * t) * math.sin(TAU * 400 * t))
    x = mixed((x, 1.0), (hum, 1.0))
    for k in range(int(secs * 2)):      # slow compressor thumps, 2 per second
        thump = [math.exp(-i / (0.06 * SR)) * math.sin(TAU * 46 * i / SR) for i in range(int(0.3 * SR))]
        add_wrap(x, thump, int((k + 0.04 * r.random()) / (secs * 2) * n), 0.12)
    return dc_free(x, 20.0)


def bed_forest(secs=10.0):
    r = rng(105)
    n = int(SR * secs)
    m = n + int(XFADE * SR)
    g = gust_curve(m, n, [(1, 0.35, 1.0), (2, 0.1, 0.5), (3, 0.7, 0.3)])
    leaf_fc = [1300.0 + 1500.0 * v for v in g]
    leaves = svf(white(r, m), leaf_fc, q=1.1, mode="bp")
    shimmer = smooth_random(r, m, 3.0)
    trunk = svf(white(r, m), 260.0, q=0.8, mode="bp")
    x = [a * (0.12 + 0.9 * v ** 1.6) * (0.65 + 0.7 * s) + b * 0.3 * (0.3 + v)
         for a, b, v, s in zip(leaves, trunk, g, shimmer)]
    x = loopify(x, n)
    for _ in range(int(secs * 5)):      # single dry leaves ticking
        t0 = r.randrange(n)
        tick = hp([r.uniform(-1, 1) * math.exp(-i / (0.0016 * SR)) for i in range(int(0.012 * SR))], 1500.0)
        add_wrap(x, tick, t0, r.uniform(0.01, 0.05))
    return dc_free(x)


def insect_events(r, n, kind, f0):
    """Pulses of one insect; wrapped into a buffer of n samples."""
    buf = [0.0] * n
    if kind == "cricket":
        t = r.uniform(0, 0.6)
        pulse_len = int(0.011 * SR)
        pulse = [math.sin(TAU * f0 * i / SR) * math.sin(math.pi * i / pulse_len) ** 2 for i in range(pulse_len)]
        while t < n / SR:
            for p in range(3):          # one "chirp" = three quick pulses
                add_wrap(buf, pulse, int((t + p * 0.028) * SR), 1.0)
            t += r.uniform(0.34, 0.5)
    else:                               # grasshopper: long stridulation, 55 Hz pulsing, irregular on/off
        t = r.uniform(0, 1.0)
        while t < n / SR:
            on = r.uniform(0.9, 2.6)
            ln = int(on * SR)
            seg = []
            for i in range(ln):
                tt = i / SR
                pulse = max(0.0, math.sin(TAU * 55 * tt)) ** 1.5
                body = 0.6 + 0.4 * math.sin(TAU * 9 * tt)
                seg.append(math.sin(TAU * (f0 + 90 * math.sin(TAU * 1.3 * tt)) * tt) * pulse * body
                           * math.sin(math.pi * i / ln) ** 0.6)
            add_wrap(buf, seg, int(t * SR), 0.8)
            t += on + r.uniform(1.0, 3.0)
    return buf


def bed_crickets(secs=8.0):
    r = rng(106)
    n = int(SR * secs)
    x = [0.0] * n
    for kind, f0, g in (("cricket", 4300.0, 0.7), ("cricket", 4700.0, 0.55), ("cricket", 3900.0, 0.5),
                        ("hopper", 5200.0, 0.5), ("hopper", 4100.0, 0.4)):
        ev = insect_events(r, n, kind, f0 + r.uniform(-60, 60))
        for i in range(n):
            x[i] += ev[i] * g
    # blur: tiny reflections and a bit of airy noise so single insects stay in the crowd
    x = echo(x, [(0.011, 0.25), (0.023, 0.14)])[:n]
    air = hp(white(r, n), 3500.0)
    air = lp(air, 7000.0)
    x = [a + b * 0.03 for a, b in zip(x, air)]
    return dc_free(x, 800.0)


def bed_tractor(secs=8.0):
    r = rng(107)
    n = int(SR * secs)
    pulses_per_sec = 11.0
    x = [0.0] * n
    count = int(pulses_per_sec * secs)
    for k in range(count):
        d = int(0.085 * SR)
        thud = [math.exp(-i / (0.016 * SR)) * math.sin(TAU * (68 + 12 * math.exp(-i / (0.01 * SR))) * i / SR)
                for i in range(d)]
        puff = lp([r.uniform(-1, 1) * math.exp(-i / (0.012 * SR)) for i in range(d)], 900.0)
        pos = int((k + r.uniform(-0.08, 0.08)) / count * n)
        gain = r.uniform(0.8, 1.0) * (1.0 if k % 2 == 0 else 0.82)
        add_wrap(x, [a + b * 0.8 for a, b in zip(thud, puff)], pos, gain)
    x = lp_loop(x, 520.0)
    flutter = gust_curve(n, n, [(1, 0.2, 1.0), (3, 0.7, 0.4)])
    x = [v * (0.7 + 0.3 * f) for v, f in zip(x, flutter)]
    whine = [0.01 * math.sin(TAU * 150 * i / SR) for i in range(n)]       # fan / belt
    return dc_free([a + b for a, b in zip(x, whine)], 25.0)


def bed_room(secs=6.0):
    r = rng(108)
    n = int(SR * secs)
    m = n + int(XFADE * SR)
    muffled = lp(lp(white(r, m), 260.0), 200.0)
    swell = smooth_random(r, m, 0.3)
    x = loopify([v * (0.6 + 0.6 * s) for v, s in zip(muffled, swell)], n)
    hum = [0.015 * math.sin(TAU * 50 * i / SR) + 0.008 * math.sin(TAU * 100 * i / SR) for i in range(n)]
    return dc_free([a + b for a, b in zip(x, hum)], 20.0)


# ------------------------------------------------------------------ voices and tonal accents

def note(f_points, dur, weights=(1.0,), attack=0.01, release=0.04, vibrato=(0.0, 0.0), sr=SR, phase0=0.0, breath=0.0, r=None):
    n = int(dur * sr)
    fr = contour(f_points, n, sr)
    if vibrato[0] > 0:
        fr = [f * (1.0 + vibrato[1] * math.sin(TAU * vibrato[0] * i / sr)) for i, f in enumerate(fr)]
    x = oscillator(fr, weights, sr, phase0)
    if breath and r is not None:
        x = [v + r.uniform(-1, 1) * breath for v in x]
    return times(x, envelope(n, attack, release, sr))


def sparrow(seed):
    r = rng(seed)
    out = []
    t = 0.0
    for _ in range(r.randint(3, 7)):
        f = r.uniform(3300, 4300)
        dur = r.uniform(0.05, 0.1)
        c = note([(0, f * 0.85), (dur * 0.35, f * 1.15), (dur, f * 0.9)], dur, (1.0, 0.35, 0.1), 0.006, 0.03,
                 vibrato=(r.uniform(50, 90), 0.05), breath=0.04, r=r)
        add_at(out, c, int(t * SR))
        t += dur + r.uniform(0.06, 0.28)
    return reverb(out, mix=0.14, size=1.1, tail=0.8)


def blackbird(seed):
    r = rng(seed)
    out = []
    t = 0.0
    f = r.uniform(1700, 2300)
    for k in range(r.randint(5, 9)):
        dur = r.uniform(0.09, 0.4)
        f2 = min(3200.0, max(1200.0, f * r.uniform(0.65, 1.5)))
        fm = (f + f2) / 2 * r.uniform(0.95, 1.2)
        c = note([(0, f), (dur * 0.5, fm), (dur, f2)], dur, (1.0, 0.28, 0.08), 0.015, min(0.07, dur * 0.5),
                 vibrato=(r.uniform(7, 14), 0.012 if dur > 0.2 else 0.0), breath=0.025, r=r)
        add_at(out, c, int(t * SR))
        t += dur + r.uniform(0.03, 0.12)
        f = f2
    return reverb(out, mix=0.2, size=1.4, tail=1.0)


def thrush(seed):
    """Song thrush: a short phrase repeated two or three times."""
    r = rng(seed)
    phrase = []
    for _ in range(r.randint(3, 4)):
        f = r.uniform(2200, 4200)
        dur = r.uniform(0.05, 0.14)
        phrase.append(note([(0, f), (dur, f * r.uniform(0.7, 1.4))], dur, (1.0, 0.3, 0.1), 0.01, 0.03, breath=0.02, r=r))
    out = []
    t = 0.0
    for _ in range(r.randint(2, 3)):
        for p in phrase:
            add_at(out, p, int(t * SR))
            t += len(p) / SR + 0.025
        t += r.uniform(0.12, 0.3)
    return reverb(out, mix=0.2, size=1.4, tail=1.0)


def finch(seed):
    r = rng(seed)
    out = []
    t = 0.0
    f = r.uniform(5200, 5800)
    for k in range(9):
        dur = 0.045
        c = note([(0, f), (dur, f * 0.9)], dur, (1.0, 0.15), 0.006, 0.02)
        add_at(out, c, int(t * SR))
        t += 0.075 - 0.003 * k
        f *= 0.95
    for pts, dur in (([(0, 3200), (0.05, 4600)], 0.07), ([(0, 4800), (0.15, 2600)], 0.17)):
        add_at(out, note(pts, dur, (1.0, 0.2), 0.008, 0.05), int(t * SR))
        t += dur + 0.03
    return reverb(out, mix=0.18, size=1.5, tail=0.9)


def tit(seed):
    r = rng(seed)
    out = []
    t = 0.0
    hi, lo = r.uniform(5400, 6000), r.uniform(4300, 4800)
    for k in range(r.randint(4, 7)):
        f = hi if k % 2 == 0 else lo
        dur = 0.09
        add_at(out, note([(0, f * 0.96), (dur, f * 1.04)], dur, (1.0, 0.1), 0.01, 0.035), int(t * SR))
        t += 0.17
    return reverb(out, mix=0.16, size=1.3, tail=0.8)


def wren(seed):
    r = rng(seed)
    n = int(1.0 * SR)
    fr = contour([(0, 3600), (0.3, 4600), (0.6, 4000), (1.0, 4900)], n)
    x = oscillator(fr, (1.0, 0.3))
    x = [v * (0.5 + 0.5 * math.sin(TAU * 38 * i / SR)) for i, v in enumerate(x)]
    x = times(x, envelope(n, 0.05, 0.25))
    return reverb(x, mix=0.16, size=1.4, tail=0.8)


def lark(seed):
    r = rng(seed)
    dur = r.uniform(3.0, 4.0)
    n = int(dur * SR)
    pts = [(0.0, 3200.0)]
    t = 0.0
    while t < dur:
        t += r.uniform(0.03, 0.09)
        pts.append((t, r.uniform(2600, 4900)))
    pts.append((dur + 1, 3500.0))
    fr = contour(pts, n)
    x = oscillator(fr, (1.0, 0.35, 0.1))
    flicker = [0.55 + 0.45 * math.sin(TAU * (24 + 6 * math.sin(TAU * 0.7 * i / SR)) * i / SR) for i in range(n)]
    swell = [0.6 + 0.4 * math.sin(TAU * 0.4 * i / SR + 1.0) for i in range(n)]
    x = [v * f * s for v, f, s in zip(x, flicker, swell)]
    x = times(x, envelope(n, 0.6, 0.7))
    return reverb(x, mix=0.3, size=2.2, feedback=0.76, damp=3500.0, tail=1.4)


def cuckoo():
    out = []
    t = 0.0
    for rep in range(3):
        add_at(out, note([(0, 800), (0.04, 780), (0.2, 770)], 0.22, (1.0, 0.12, 0.05), 0.02, 0.05), int(t * SR))
        add_at(out, note([(0, 640), (0.05, 630), (0.36, 600)], 0.4, (1.0, 0.1, 0.04), 0.02, 0.15), int((t + 0.27) * SR))
        t += 1.15
    out = lp(out, 2500.0)
    return reverb(out, mix=0.4, size=2.4, feedback=0.78, damp=2000.0, tail=1.8)


def pigeon(seed):
    r = rng(seed)
    out = []
    t = 0.0
    seq = [(0.14, 480, 0.0), (0.5, 410, 0.1), (0.42, 405, 0.1)] if seed % 2 else [(0.1, 500, 0.0), (0.4, 430, 0.1), (0.35, 420, 0.1), (0.4, 415, 0.1)]
    for dur, f, gap in seq:
        n = int(dur * SR)
        fr = contour([(0, f * 1.12), (dur * 0.25, f), (dur, f * 0.93)], n)
        x = oscillator(fr, (1.0, 0.55, 0.25, 0.1))
        x = [v * (0.82 + 0.18 * math.sin(TAU * 23 * i / SR)) for i, v in enumerate(x)]
        x = lp(times(x, envelope(n, 0.05, 0.12)), 1800.0)
        add_at(out, x, int(t * SR))
        t += dur + gap + r.uniform(0.02, 0.07)
    return reverb(out, mix=0.3, size=2.0, damp=2000.0, tail=1.3)


def pigeon_fly(seed):
    r = rng(seed)
    n = int(1.1 * SR)
    x = [0.0] * n
    t = 0.0
    k = 0
    while t < 0.95:
        flap = hp(lp([r.uniform(-1, 1) * math.exp(-i / (0.025 * SR)) for i in range(int(0.1 * SR))], 1600.0), 250.0)
        add_at(x, flap, int(t * SR), math.sin(math.pi * min(t / 0.95, 1.0)) ** 0.6 * r.uniform(0.7, 1.0))
        t += 0.085 + 0.012 * (1 - t) + r.uniform(-0.008, 0.008)
    return reverb(x[:n], mix=0.25, size=1.6, tail=0.8)


def crow(seed):
    r = rng(seed)
    out = []
    t = 0.0
    for k in range(r.randint(2, 3)):
        dur = r.uniform(0.28, 0.4)
        f = r.uniform(430, 520)
        n = int(dur * SR)
        fr = contour([(0, f * 1.05), (dur * 0.3, f), (dur, f * 0.8)], n)
        x = oscillator(fr, (1.0, 0.8, 0.7, 0.5, 0.4, 0.25, 0.15))
        x = [v * (0.7 + 0.3 * math.sin(TAU * 95 * i / SR)) + r.uniform(-1, 1) * 0.08 for i, v in enumerate(x)]
        x = svf(x, 1100.0, q=1.2, mode="bp")
        add_at(out, times(x, envelope(n, 0.02, 0.1)), int(t * SR))
        t += dur + r.uniform(0.18, 0.3)
    out = lp(out, 2400.0)
    return reverb(out, mix=0.22, size=1.8, tail=1.2)


# ------------------------------------------------------------------ dogs, roosters, hens, bell

def formant_voice(freqs, formants, noise=0.0, r=None):
    n = len(freqs)
    src = []
    ph = 0.0
    for f in freqs:
        ph += f / SR
        src.append(2.0 * (ph % 1.0) - 1.0)           # saw-ish glottal source
    outs = [svf(src, fc, q=q, mode="bp") for fc, q, g in formants]
    x = [sum(o[i] * f[2] for o, f in zip(outs, formants)) for i in range(n)]
    if noise and r is not None:
        nz = svf(white(r, n), 1300.0, q=0.8, mode="bp")
        x = [a + b * noise for a, b in zip(x, nz)]
    return x


def bark(r, f0, dur, strength):
    n = int(dur * SR)
    freqs = contour([(0, f0 * 1.15), (dur * 0.2, f0 * 1.1), (dur, f0 * 0.7)], n)
    x = formant_voice(freqs, [(700.0, 3.0, 1.0), (1500.0, 3.0, 0.6)], noise=0.7, r=r)
    env = [(min(i / (0.006 * SR), 1.0)) * math.exp(-i / (dur * SR * 0.33)) for i in range(n)]
    return [a * b * strength for a, b in zip(x, env)]


def dog(seed):
    r = rng(seed)
    out = []
    t = 0.0
    big = r.choice([0.85, 1.0, 1.3])
    for k in range(r.randint(2, 5)):
        dur = r.uniform(0.14, 0.24)
        b = bark(r, 330.0 * big * r.uniform(0.92, 1.1), dur, r.uniform(0.7, 1.0))
        add_at(out, b, int(t * SR))
        t += dur + r.uniform(0.18, 0.5) * (1.4 if k % 3 == 2 else 1.0)
    out = lp(out, 1900.0)
    out = echo(out, [(0.19, 0.3), (0.41, 0.16)])
    return reverb(out, mix=0.3, size=2.0, feedback=0.74, damp=1900.0, tail=1.3)


def rooster(seed):
    r = rng(seed)
    base = 1.0 if seed % 2 else 0.9
    segs = [   # (duration, [(t_rel, f)...], gain)
        (0.28, [(0, 520), (0.12, 600), (0.28, 680)], 1.0),
        (0.16, [(0, 700), (0.16, 760)], 0.9),
        (0.34, [(0, 900), (0.1, 1000), (0.34, 950)], 1.0),
        (0.2, [(0, 1050), (0.2, 900)], 0.7),
        (1.0, [(0, 850), (0.25, 780), (0.65, 640), (1.0, 450)], 1.0),
    ]
    out = []
    t = 0.0
    for dur, pts, g in segs:
        n = int(dur * SR)
        fr = contour([(a, b * base) for a, b in pts], n)
        fr = [f * (1.0 + 0.02 * math.sin(TAU * 38 * i / SR)) for i, f in enumerate(fr)]
        x = formant_voice(fr, [(1050.0, 3.5, 1.0), (2300.0, 3.0, 0.6)], noise=0.15, r=r)
        x = [v * (0.75 + 0.25 * math.sin(TAU * 72 * i / SR)) for i, v in enumerate(x)]
        add_at(out, times(x, envelope(n, 0.025, 0.07)), int(t * SR), g)
        t += dur + 0.025
    out = lp(out, 2600.0)
    return reverb(out, mix=0.3, size=2.1, feedback=0.74, damp=2200.0, tail=1.4)


def hen(seed):
    r = rng(seed)
    out = []
    t = 0.0
    for k in range(r.randint(3, 6)):
        dur = r.uniform(0.07, 0.12)
        n = int(dur * SR)
        f = r.uniform(300, 380)
        fr = contour([(0, f * 1.2), (dur, f * 0.85)], n)
        x = formant_voice(fr, [(850.0, 3.0, 1.0), (1750.0, 2.5, 0.5)], noise=0.1, r=r)
        add_at(out, times(x, envelope(n, 0.012, 0.03)), int(t * SR), r.uniform(0.7, 1.0))
        t += dur + r.uniform(0.06, 0.12)
    dur = r.uniform(0.4, 0.55)       # the drawn-out "bu-kaaak"
    n = int(dur * SR)
    f = r.uniform(430, 520)
    fr = contour([(0, f * 0.9), (dur * 0.3, f * 1.15), (dur, f * 0.95)], n)
    fr = [v * (1.0 + 0.03 * math.sin(TAU * 17 * i / SR)) for i, v in enumerate(fr)]
    x = formant_voice(fr, [(950.0, 3.0, 1.0), (1900.0, 2.5, 0.6)], noise=0.25, r=r)
    add_at(out, times(x, envelope(n, 0.03, 0.12)), int(t * SR), 1.0)
    out = lp(out, 3000.0)
    return reverb(out, mix=0.12, size=1.4, tail=0.8)


def bell(seed, strokes, gap, prime):
    sr = 11025
    r = rng(seed)
    total = int((strokes * gap + 6.0) * sr)
    out = [0.0] * total
    partials = [(0.5, 1.0, 7.0), (1.0, 0.9, 5.0), (1.19, 0.6, 3.8), (1.5, 0.45, 2.8), (2.0, 0.5, 2.2),
                (2.5, 0.25, 1.6), (3.0, 0.2, 1.3), (4.0, 0.12, 0.9), (5.1, 0.07, 0.6)]
    for s in range(strokes):
        t0 = int(s * gap * sr)
        for ratio, amp, decay in partials:
            f = prime * ratio
            beat = r.uniform(0.3, 0.9)
            ln = int(min(decay * 2.2, 6.0) * sr)
            ph = r.uniform(0, TAU)
            for i in range(ln):
                if t0 + i >= total:
                    break
                tt = i / sr
                v = math.exp(-tt / decay) * (math.sin(TAU * f * tt + ph) + 0.6 * math.sin(TAU * (f + beat) * tt + ph))
                out[t0 + i] += v * amp * (1.0 if s == 0 else 0.9)
        strike = [r.uniform(-1, 1) * math.exp(-i / (0.01 * sr)) for i in range(int(0.04 * sr))]
        add_at(out, lp(strike, 1500.0, sr), t0, 0.4)
    out = [v * (1.0 - math.exp(-(i + 1) / (0.004 * sr))) for i, v in enumerate(out)]
    return out, sr


# ------------------------------------------------------------------ industry, woodland, cow

def steam(seed):
    r = rng(seed)
    dur = r.uniform(1.8, 2.8)
    n = int(dur * SR)
    flutter = smooth_random(r, n, 6.0)
    raw = hp(white(r, n), 2200.0)
    raw = lp(raw, 7500.0)
    x = [v * (0.75 + 0.25 * f) for v, f in zip(raw, flutter)]
    env = []
    for i in range(n):
        t = i / SR
        env.append(min(t / 0.07, 1.0) * (1.0 if t < dur * 0.45 else math.exp(-(t - dur * 0.45) / (dur * 0.2))))
    x = times(x, env)
    thump = [math.exp(-i / (0.03 * SR)) * math.sin(TAU * 80 * i / SR) for i in range(int(0.15 * SR))]
    add_at(x, thump, 0, 0.5)
    return reverb(x, mix=0.25, size=2.4, feedback=0.75, damp=3000.0, tail=1.2)


def clank(seed, kind):
    r = rng(seed)
    hits = {"single": [0.0], "double": [0.0, 0.34], "hammer": [0.0, 0.29, 0.56, 0.85]}[kind]
    out = []
    f0 = r.uniform(520, 900)
    for h, t in enumerate(hits):
        f = f0 * r.uniform(0.9, 1.1)
        dur = 0.9
        n = int(dur * SR)
        x = [0.0] * n
        for ratio, amp, dec in ((1.0, 1.0, 0.22), (2.76, 0.7, 0.14), (5.4, 0.45, 0.08), (8.9, 0.25, 0.05), (1.45, 0.4, 0.3)):
            ph = r.uniform(0, TAU)
            for i in range(n):
                tt = i / SR
                x[i] += amp * math.exp(-tt / dec) * math.sin(TAU * f * ratio * tt + ph) if f * ratio < SR * 0.45 else 0.0
        tick = hp([r.uniform(-1, 1) * math.exp(-i / (0.002 * SR)) for i in range(int(0.02 * SR))], 800.0)
        add_at(x, tick, 0, 0.8)
        add_at(out, x, int(t * SR), 1.0 - 0.1 * h)
    out = lp(out, 4800.0)
    out = echo(out, [(0.13, 0.35), (0.27, 0.2)])
    return reverb(out, mix=0.3, size=2.6, feedback=0.76, damp=3000.0, tail=1.3)


def woodpecker(seed):
    r = rng(seed)
    taps = r.randint(14, 22)
    rate = r.uniform(24, 30)
    out = []
    for k in range(taps):
        n = int(0.05 * SR)
        click = [r.uniform(-1, 1) * math.exp(-i / (0.0018 * SR)) for i in range(n)]
        click = svf(click, 1500.0, q=2.5, mode="bp")
        wood = [math.exp(-i / (0.012 * SR)) * math.sin(TAU * 620 * i / SR) for i in range(n)]
        tap = [a * 1.5 + b * 0.6 for a, b in zip(click, wood)]
        add_at(out, tap, int(k / rate * SR), (0.7 + 0.3 * math.sin(math.pi * k / taps)) * r.uniform(0.85, 1.0))
    out = lp(out, 3800.0)
    return reverb(out, mix=0.28, size=2.4, feedback=0.74, damp=2500.0, tail=1.5)


def read_wav(path):
    with wave.open(str(path), "rb") as w:
        raw = w.readframes(w.getnframes())
        sr = w.getframerate()
    return [v / 32768.0 for v in struct.unpack("<%dh" % (len(raw) // 2), raw)], sr


def moo_far(speed):
    x, sr = read_wav(OUT / "p2_moo.wav")
    n = int(len(x) / speed)
    y = []
    for i in range(n):          # linear resample = pitch/duration change
        p = i * speed
        k = int(p)
        f = p - k
        y.append(x[k] * (1 - f) + x[min(k + 1, len(x) - 1)] * f)
    y = lp(lp(y, 650.0), 900.0)
    return reverb(y, mix=0.35, size=2.6, feedback=0.78, damp=1500.0, tail=1.8)


# ------------------------------------------------------------------ driver

def jobs():
    yield "amb_wind", lambda: bed_wind(10.0)
    yield "amb_field", lambda: bed_wind(9.0, field=True)
    yield "amb_town", lambda: bed_town(10.0)
    yield "amb_industry", lambda: bed_industry(8.0)
    yield "amb_forest", lambda: bed_forest(10.0)
    yield "amb_crickets", lambda: bed_crickets(8.0)
    yield "amb_tractor", lambda: bed_tractor(8.0)
    yield "amb_room", lambda: bed_room(6.0)
    for i in range(3):
        yield f"amb_sparrow_{i + 1}", (lambda i=i: sparrow(200 + i))
        yield f"amb_blackbird_{i + 1}", (lambda i=i: blackbird(210 + i))
        yield f"amb_dog_{i + 1}", (lambda i=i: dog(220 + i))
        yield f"amb_hen_{i + 1}", (lambda i=i: hen(230 + i))
    for i in range(2):
        yield f"amb_rooster_{i + 1}", (lambda i=i: rooster(240 + i))
        yield f"amb_pigeon_{i + 1}", (lambda i=i: pigeon(250 + i))
        yield f"amb_steam_{i + 1}", (lambda i=i: steam(260 + i))
        yield f"amb_lark_{i + 1}", (lambda i=i: lark(270 + i))
        yield f"amb_woodpecker_{i + 1}", (lambda i=i: woodpecker(280 + i))
        yield f"amb_crow_{i + 1}", (lambda i=i: crow(290 + i))
        yield f"amb_moo_far_{i + 1}", (lambda i=i: moo_far(1.0 if i == 0 else 0.88))
    yield "amb_pigeon_fly", lambda: pigeon_fly(300)
    yield "amb_clank_1", lambda: clank(310, "single")
    yield "amb_clank_2", lambda: clank(311, "double")
    yield "amb_clank_3", lambda: clank(312, "hammer")
    yield "amb_fbird_1", lambda: finch(320)
    yield "amb_fbird_2", lambda: tit(321)
    yield "amb_fbird_3", lambda: wren(322)
    yield "amb_fbird_4", lambda: thrush(323)
    yield "amb_cuckoo", cuckoo
    yield "amb_bell_a", lambda: bell(330, 3, 3.2, 330.0)
    yield "amb_bell_b", lambda: bell(331, 4, 2.6, 292.0)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = sys.argv[1:]
    for name, make in jobs():
        if wanted and not any(name.startswith(w) for w in wanted):
            continue
        result = make()
        if isinstance(result, tuple):
            save(name, result[0], result[1])
        else:
            save(name, result)


if __name__ == "__main__":
    main()
