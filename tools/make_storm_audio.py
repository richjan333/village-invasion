# Synthesizes the storm sounds of „Vraní paseka“ (the haunted clearing of the part-2 forest, 2026-11-30) as 16-bit mono WAV (22.05 kHz):
#   thunder      a close strike: a sharp crack, then a long rolling rumble
#   thunder_far  a distant roll, no crack
#   creak        a slow wooden creak (a door or a dead branch in the wind)
# python3 tools/make_storm_audio.py   (the other sounds come from tools/make_audio.py; this one does not touch them)
import math, random, os, struct, wave

SR = 22050
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio"))


def save(name, samples, gain=0.9):      # the same as make_audio.save (importing make_audio would regenerate every sound)
    peak = max(1e-6, max(abs(s) for s in samples))
    k = min(1.0, gain / peak) if peak > gain else 1.0
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * k)) * 32767)) for s in samples))


def n(sec): return int(SR * sec)
def noise(): return random.uniform(-1, 1)


def lowpass(xs, a):
    y = 0.0; out = []
    for x in xs:
        y += a * (x - y); out.append(y)
    return out

random.seed(1984)


def rumble(sec, crack):
    L = n(sec)
    raw = [noise() for _ in range(L)]
    deep = lowpass(lowpass(raw, 0.012), 0.02)          # the low roll
    mid = lowpass(raw, 0.09)
    out = []
    # a few "rolls": the rumble swells again as the sound comes back from the hills
    rolls = [(0.0, 1.0), (0.35 * sec, 0.7), (0.55 * sec, 0.5)]
    for i in range(L):
        t = i / SR
        env = 0.0
        for t0, a in rolls:
            if t >= t0:
                dt = t - t0
                env += a * (1.0 - math.exp(-dt * 6.0)) * math.exp(-dt * (2.2 / sec * 3.0))
        s = deep[i] * 9.0 * env + mid[i] * 1.2 * env * math.exp(-t * 3.0)
        if crack and t < 0.25:      # the crack: bright noise, very fast decay
            s += raw[i] * 0.9 * math.exp(-t * 28.0) + mid[i] * 2.0 * math.exp(-t * 12.0)
        out.append(s)
    fade = n(0.4)
    for i in range(fade):
        out[L - fade + i] *= 1.0 - i / fade
    return out


def creak():
    L = n(1.4)
    out = []
    ph = 0.0
    for i in range(L):
        t = i / SR
        f = 70.0 + 45.0 * math.sin(t * 2.3) + 25.0 * math.sin(t * 7.1)      # a slowly bending pitch
        ph += f / SR
        # stick-slip: a train of short clicks at the pitch, roughened by noise
        pulse = math.exp(-((ph % 1.0) * 9.0))
        env = math.sin(math.pi * min(1.0, t / 1.4)) ** 0.7
        out.append((pulse * 0.9 + noise() * 0.08 * pulse) * env)
    return lowpass(out, 0.35)


save("thunder", rumble(4.2, True), 0.95)
save("thunder_far", rumble(3.4, False), 0.6)
save("creak", creak(), 0.7)
print("storm sounds written")
