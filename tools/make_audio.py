# Synthesizes all sound effects and the music loop as 16-bit mono WAV (22.05 kHz).
import math, random, struct, wave, os

SR = 22050
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio"))
os.makedirs(OUT, exist_ok=True)
random.seed(7)

def save(name, samples, gain=0.9):
    peak = max(1e-6, max(abs(s) for s in samples))
    k = min(1.0, gain / peak) if peak > gain else 1.0
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * k)) * 32767)) for s in samples))

def n(sec): return int(SR * sec)
def noise(): return random.uniform(-1, 1)
def saw(ph): return 2.0 * (ph % 1.0) - 1.0
def sq(ph, d=0.5): return 1.0 if (ph % 1.0) < d else -1.0
def tri(ph): return 4.0 * abs((ph % 1.0) - 0.5) - 1.0
def sine(ph): return math.sin(ph * math.tau)

def lowpass(xs, a):
    y = 0.0; out = []
    for x in xs:
        y += a * (x - y); out.append(y)
    return out

def shot():
    L = n(0.55); out = []
    for i in range(L):
        t = i / SR
        env = math.exp(-t * 9)
        thump = sine(70 * t * math.exp(-t * 4)) * math.exp(-t * 7) * 1.2
        out.append((noise() * env * 0.9) + thump)
    save("shot", lowpass(out, 0.45))

def npc_shot():
    L = n(0.35); out = []
    for i in range(L):
        t = i / SR
        out.append(noise() * math.exp(-t * 14) * 0.7 + sine(120 * t) * math.exp(-t * 12) * 0.5)
    save("npc_shot", lowpass(out, 0.5), 0.6)

def click(t0, L, f):
    return [(sq(f * i / SR) * math.exp(-i / SR * 90)) * 0.5 for i in range(L)]

def reload():
    out = [0.0] * n(0.7)
    for t0, f in ((0.05, 900), (0.3, 1400), (0.5, 600)):
        c = click(t0, n(0.05), f)
        for i, v in enumerate(c): out[n(t0) + i] += v
    save("reload", out, 0.7)

def reload_out():
    # magazine release: a sharp button click, then the mag slides out and a soft rattle
    out = [0.0] * n(0.35)
    for i in range(n(0.03)):
        t = i / SR
        out[n(0.02) + i] += sq(1700 * t) * math.exp(-t * 160) * 0.5 + noise() * math.exp(-t * 200) * 0.3
    for i in range(n(0.18)):
        t = i / SR
        out[n(0.07) + i] += noise() * math.exp(-t * 18) * 0.28 * (0.5 + 0.5 * sine(60 * t))
    save("reload_out", lowpass(out, 0.5), 0.7)

def reload_in():
    # the fresh magazine slaps home: a dull knock and a metallic clack
    out = [0.0] * n(0.3)
    for i in range(n(0.12)):
        t = i / SR
        out[i] += sine(150 * t * math.exp(-t * 6)) * math.exp(-t * 40) * 0.9
    for i in range(n(0.06)):
        t = i / SR
        out[n(0.015) + i] += (sq(2100 * t) * 0.35 + noise() * 0.5) * math.exp(-t * 90)
    save("reload_in", lowpass(out, 0.6), 0.8)

def reload_bolt():
    # charging handle: a ratchet drag back, then the bolt snaps forward
    out = [0.0] * n(0.38)
    for k in range(6):
        t0 = 0.02 + k * 0.02
        for i in range(n(0.012)):
            t = i / SR
            out[n(t0) + i] += sq(2600 * t) * math.exp(-t * 400) * 0.35
    for i in range(n(0.1)):
        t = i / SR
        out[n(0.21) + i] += (noise() * 0.6 + sine(900 * t) * 0.3) * math.exp(-t * 70)
    for i in range(n(0.1)):
        t = i / SR
        out[n(0.21) + i] += sine(110 * t) * math.exp(-t * 35) * 0.7
    save("reload_bolt", lowpass(out, 0.55), 0.8)

def hit():
    out = []
    for i in range(n(0.18)):
        t = i / SR
        out.append((sine(1800 * t) * 0.5 + noise() * 0.5) * math.exp(-t * 30))
    save("hit", out, 0.6)

def explode():
    out = []; L = n(0.8)
    for i in range(L):
        t = i / SR
        out.append(noise() * math.exp(-t * 4.5) + sine(55 * t) * math.exp(-t * 5) * 1.2)
    save("explode", lowpass(out, 0.18))

def zap():
    out = []; ph = 0.0
    for i in range(n(0.28)):
        t = i / SR
        f = 1200 * math.exp(-t * 6) + 180
        ph += f / SR
        out.append(sq(ph, 0.4) * math.exp(-t * 7) * 0.7)
    save("zap", out, 0.55)

def hurt():
    out = []; ph = 0.0
    for i in range(n(0.35)):
        t = i / SR
        ph += (110 - 40 * t) / SR
        out.append((saw(ph) * 0.6 + noise() * 0.3) * math.exp(-t * 9))
    save("hurt", lowpass(out, 0.35), 0.8)

def jump():
    out = []; ph = 0.0
    for i in range(n(0.16)):
        t = i / SR
        ph += (260 + 900 * t) / SR
        out.append(sq(ph, 0.3) * (1 - t / 0.16) * 0.4)
    save("jump", out, 0.4)

def pickup():
    out = []; ph = 0.0
    notes = [523, 659, 784, 1047]
    for k, f in enumerate(notes):
        for i in range(n(0.09)):
            ph += f / SR
            out.append(tri(ph) * math.exp(-i / SR * 8) * 0.6)
    save("pickup", out, 0.6)

def siren():
    # civil-defence siren: a slow rising and falling wail with a tremolo from the spinning horn
    L = n(3.0); out = []; ph = 0.0
    for i in range(L):
        t = i / SR
        f = 380 + 220 * (0.5 - 0.5 * math.cos(math.tau * t / 3.0))   # one full wail per loop
        ph += f / SR
        trem = 0.82 + 0.18 * sine(t * 9.0)
        out.append((saw(ph) * 0.45 + tri(ph * 2) * 0.25 + sine(ph) * 0.35) * trem)
    save("siren", lowpass(out, 0.4), 0.5)

def phone():
    # 1984 telephone bell: a metallic two-tone clapper trill (about 22 hits a second) for 1.5 s, then a pause; loops as one ring cycle
    out = []
    for i in range(n(1.5)):
        t = i / SR
        hit = (t * 22.0) % 1.0                                   # position inside one hammer strike
        env = math.exp(-hit * 5.5) * min(1.0, t * 60) * min(1.0, (1.5 - t) * 40)
        a = sine(1180 * t) + 0.7 * sine(1530 * t) + 0.35 * sine(2310 * t)
        out.append(a * env * 0.45)
    out += [0.0] * n(2.1)
    save("phone", lowpass(out, 0.7), 0.6)

def win():
    out = []; ph = 0.0
    for f, d in ((392, 0.14), (523, 0.14), (659, 0.14), (784, 0.5)):
        for i in range(n(d)):
            ph += f / SR
            out.append((sq(ph, 0.5) * 0.4 + tri(ph) * 0.4) * math.exp(-i / SR * 3))
    save("win", out, 0.6)

def lose():
    out = []; ph = 0.0
    for f, d in ((330, 0.2), (294, 0.2), (262, 0.2), (196, 0.7)):
        for i in range(n(d)):
            ph += f / SR
            out.append(saw(ph) * 0.4 * math.exp(-i / SR * 2.5))
    save("lose", lowpass(out, 0.4), 0.6)

def music():
    # 1980s Czechoslovak synth-pop: D minor, sequenced octave bass, gated-reverb snare, detuned pads
    # and a vibrato lead with tape echo. Chords: Dm | Bb | Gm | A, two bars each, looping.
    bpm = 112.0
    beat = 60.0 / bpm
    bars = 8
    total = n(beat * 4 * bars)
    buf = [0.0] * total
    def mtof(m): return 440.0 * 2 ** ((m - 69) / 12.0)
    def add(start, samples, gain):
        s0 = int(start * SR)
        for i, v in enumerate(samples):
            buf[(s0 + i) % total] += v * gain
    roots = [38, 34, 31, 33]
    chords = [[62, 65, 69], [58, 62, 65], [55, 58, 62], [57, 61, 64]]
    melody = [
        [(0, 1, 74), (1, .5, 77), (1.5, .5, 76), (2, 1, 74), (3, 1, 69)],
        [(0, 1.5, 77), (1.5, .5, 76), (2, 1, 74), (3, 1, 72)],
        [(0, 1, 74), (1, .5, 77), (1.5, .5, 74), (2, 1, 70), (3, 1, 74)],
        [(0, 1.5, 77), (1.5, .5, 74), (2, 2, 70)],
        [(0, 1, 70), (1, .5, 74), (1.5, .5, 77), (2, 1, 79), (3, 1, 77)],
        [(0, 1.5, 74), (1.5, .5, 70), (2, 1, 67), (3, 1, 70)],
        [(0, 1, 69), (1, .5, 73), (1.5, .5, 76), (2, 1, 77), (3, 1, 76)],
        [(0, 1.5, 73), (1.5, .5, 69), (2, 2, 73)],
    ]
    for bar in range(bars):
        ci = (bar // 2) % 4
        t0 = bar * beat * 4
        root, chord = roots[ci], chords[ci]
        # Moroder-style sequenced bass: root, root, octave, root ... in 16ths
        pat = [0, 0, 12, 0, 0, 12, 0, 0, 0, 0, 12, 0, 0, 12, 7, 0]
        for k in range(16):
            f = mtof(root + pat[k]); ph = 0.0; L = n(beat * 0.25 * 0.85); seg = []
            for i in range(L):
                ph += f / SR
                seg.append((saw(ph) * 0.7 + sq(ph * 0.5, 0.5) * 0.3) * math.exp(-i / SR * 9))
            add(t0 + k * beat * 0.25, lowpass(seg, 0.2), 0.5)
        # arpeggio on a square, 16ths, climbing over the chord
        arp = [chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[1] + 24, chord[2] + 12, chord[1] + 12, chord[0] + 24, chord[1] + 12]
        for k in range(16):
            f = mtof(arp[k % 8]); ph = 0.0; L = n(beat * 0.25 * 0.8); seg = []
            for i in range(L):
                ph += f / SR
                seg.append(sq(ph, 0.4) * math.exp(-i / SR * 16))
            add(t0 + k * beat * 0.25, lowpass(seg, 0.35), 0.09)
        # detuned saw pad with a slow swell
        for m in chord:
            for det in (-0.12, 0.0, 0.12):
                f = mtof(m + det); ph = 0.0; L = n(beat * 4); seg = []
                for i in range(L):
                    ph += f / SR
                    e = min(1.0, i / (SR * 0.5)) * min(1.0, (L - i) / (SR * 0.5))
                    seg.append(saw(ph) * e)
                add(t0, lowpass(seg, 0.06), 0.035)
        # lead: vibrato saw/square mix, with a quiet tape echo a dotted-eighth later
        for (bt, ln, note) in melody[bar]:
            f = mtof(note); ph = 0.0; L = n(beat * ln * 0.95); seg = []
            for i in range(L):
                t = i / SR
                vib = 1.0 + 0.012 * sine(t * 5.5) * min(1.0, t * 3)
                ph += f * vib / SR
                e = min(1.0, i / (SR * 0.02)) * (0.6 + 0.4 * math.exp(-t * 2.0)) * min(1.0, (L - i) / (SR * 0.06))
                seg.append((saw(ph) * 0.55 + sq(ph, 0.3) * 0.45) * e)
            seg = lowpass(seg, 0.3)
            add(t0 + bt * beat, seg, 0.17)
            add(t0 + bt * beat + beat * 0.75, seg, 0.07)
        # drums: four-on-the-floor-ish kick, gated-reverb snare + clap on 2 and 4, 16th hats, tom fill at the end
        for b in range(4):
            tb = t0 + b * beat
            if b in (0, 2) or (b == 3 and bar % 2 == 1):
                seg = [sine((60 * (1 - math.exp(-(i / SR) * 18)) / 18.0 + 42 * (i / SR))) * math.exp(-i / SR * 11) for i in range(n(0.25))]
                add(tb, seg, 0.85)
            if b in (1, 3):
                seg = []
                for i in range(n(0.34)):
                    t = i / SR
                    gate = 1.0 if t < 0.22 else 0.0       # gated reverb: abrupt cut-off
                    seg.append((noise() * 0.8 + sine(200 * t) * 0.35) * math.exp(-t * 7) * gate)
                add(tb, lowpass(seg, 0.55), 0.42)
                clap = [noise() * math.exp(-i / SR * 28) for i in range(n(0.09))]
                add(tb + 0.012, clap, 0.12)
            for h in range(4):
                seg = [noise() * math.exp(-i / SR * (60 if h != 2 else 18)) for i in range(n(0.05 if h != 2 else 0.12))]
                add(tb + h * beat * 0.25, seg, 0.045 if h % 2 == 0 else 0.08)
        if bar == bars - 1:
            for k, fq in enumerate((190, 160, 140, 110)):
                seg = [sine(fq * (i / SR) * (1.0 - 0.25 * i / SR * 4)) * math.exp(-i / SR * 9) for i in range(n(0.22))]
                add(t0 + beat * 3 + k * beat * 0.25, seg, 0.5)
    save("music", buf, 0.8)

def door():
    # creaking hinge: rising/falling sawtooth with wobble, then a dull thud
    L = n(1.1); out = []; ph = 0.0
    for i in range(L):
        t = i / SR
        f = 180 + 90 * math.sin(t * 5.0) + 160 * t
        ph += f / SR
        env = min(1.0, t * 12) * max(0.0, 1.0 - t / 1.1)
        out.append(saw(ph) * env * 0.28 * (0.6 + 0.4 * noise()))
    out = lowpass(out, 0.18)
    for i in range(n(0.18)):
        t = i / SR
        out[i] += (noise() * 0.4 + sine(75 * t) * 0.9) * math.exp(-t * 28)
    save("door", out, 0.7)

def rummage():
    # clunk and rustle for searching furniture
    out = []
    for i in range(n(0.4)):
        t = i / SR
        out.append(noise() * (math.exp(-t * 14) * 0.5 + (0.25 if 0.18 < t < 0.3 else 0.0) * math.exp(-(t - 0.18) * 20)) + sine(140 * t) * math.exp(-t * 18) * 0.5)
    save("rummage", lowpass(out, 0.4), 0.55)

def bag_break():
    # A compact dull sack impact followed by a short, dry sand spill.
    L = n(0.72); out = []
    for i in range(L):
        t = i / SR
        thud = (noise() * 0.55 + sine(72 * t) * 1.1) * math.exp(-t * 24)
        spill_env = max(0.0, 1.0 - t / 0.72) ** 1.5
        spill = noise() * spill_env * (0.28 if t > 0.035 else 0.0)
        out.append(thud + spill)
    save("bag_break", lowpass(out, 0.32), 0.72)

def barricade_break():
    # Several heavy wooden impacts, then a broad gritty fall and settling debris.
    L = n(1.25); out = [0.0] * L
    for start, strength, freq in ((0.0, 1.0, 58), (0.16, 0.72, 76), (0.34, 0.48, 48)):
        for i in range(n(0.3)):
            t = i / SR
            k = int(start * SR) + i
            if k < L:
                out[k] += (noise() * 0.48 + sine(freq * t) * 1.2) * math.exp(-t * 14) * strength
    for i in range(L):
        t = i / SR
        out[i] += noise() * max(0.0, 1.0 - t / 1.25) ** 1.4 * (0.35 if t > 0.12 else 0.0)
    save("barricade_break", lowpass(out, 0.22), 0.82)

def enemy_death():
    # A wet, low body impact with a brief dusty tail.
    L = n(0.62); out = []
    for i in range(L):
        t = i / SR
        body = (sine(54 * t) * 1.15 + noise() * 0.55) * math.exp(-t * 11)
        dust = noise() * math.exp(-max(0.0, t - 0.06) * 8) * 0.2
        out.append(body + dust)
    save("enemy_death", lowpass(out, 0.2), 0.75)

def crowd_step():
    # A short dull footfall on the cobbles.
    L = n(0.09); out = []
    for i in range(L):
        t = i / SR
        out.append((noise() * 0.5 + sine(95 * t) * 0.9) * math.exp(-t * 55))
    save("crowd_step", lowpass(out, 0.3), 0.5)

def crowd_scream(k):
    # A panicked shout: rising-falling vowel-ish pitch with vibrato and breath.
    L = n(0.55 + 0.1 * k); out = []; ph = 0.0
    base = (430, 520, 360)[k]
    for i in range(L):
        t = i / SR; u = t / (L / SR)
        f = base * (1.0 + 0.5 * math.sin(math.pi * min(1.0, u * 1.2))) * (1.0 + 0.03 * sine(7 * t))
        ph += f / SR
        env = min(1.0, t / 0.05) * max(0.0, 1.0 - u) ** 0.7
        v = saw(ph) * 0.5 + sine(ph * 2) * 0.3 + noise() * 0.15
        out.append(v * env)
    save("crowd_scream%d" % (k + 1), lowpass(out, 0.45), 0.6)

def crowd_screams():
    for k in range(3): crowd_scream(k)

def meow():
    # A cat's "mňau": the pitch climbs on the vowel and falls away, a nasal formant from a fast vibrato and a breathy edge.
    L = n(0.62); out = []; ph = 0.0
    for i in range(L):
        t = i / SR; u = t / (L / SR)
        f = 560 + 380 * math.sin(math.pi * min(1.0, u * 1.15)) - 160 * u
        ph += f / SR * (1.0 + 0.025 * sine(t * 23.0))
        env = min(1.0, t / 0.04) * max(0.0, 1.0 - u) ** 0.8
        v = saw(ph) * 0.35 + sine(ph * 2) * 0.45 + sine(ph * 3) * 0.25 * (1.0 - u) + noise() * 0.06
        out.append(v * env)
    save("meow", lowpass(out, 0.35), 0.55)

def hiss():
    # The cat hisses as it bolts: a short burst of high breath noise.
    L = n(0.4); out = []
    for i in range(L):
        t = i / SR
        out.append(noise() * min(1.0, t / 0.02) * math.exp(-t * 6.0))
    hp = []; prev = 0.0
    for x in out:      # crude high-pass: the sharp edge of the hiss
        hp.append(x - prev * 0.85); prev = x
    save("hiss", hp, 0.4)

import sys
for f in (shot, npc_shot, reload, reload_out, reload_in, reload_bolt, hit, explode, zap, hurt, jump, pickup, siren, phone, win, lose, music, door, rummage, bag_break, barricade_break, enemy_death, crowd_step, crowd_screams, meow, hiss):
    if len(sys.argv) > 1 and f.__name__ not in sys.argv[1:]:
        continue
    f()
    print("ok", f.__name__)
