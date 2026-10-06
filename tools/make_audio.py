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
    L = n(3.0); out = []; ph = 0.0
    for i in range(L):
        t = i / SR
        f = 700 + 280 * sine(t / 1.5)   # period divides the length -> loops seamlessly
        ph += f / SR
        out.append((tri(ph) * 0.6 + sine(ph * 2) * 0.2))
    save("siren", lowpass(out, 0.5), 0.5)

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
    bpm = 104.0
    beat = 60.0 / bpm
    bars = 8
    total = n(beat * 4 * bars)
    buf = [0.0] * total
    prog = [(57, [57, 60, 64]), (53, [53, 57, 60]), (48, [48, 52, 55]), (55, [55, 59, 62])]  # Am F C G
    def mtof(m): return 440.0 * 2 ** ((m - 69) / 12.0)
    def add(start, samples, gain):
        s = int(start * SR)
        for i, v in enumerate(samples):
            if s + i < total: buf[s + i] += v * gain
            else: buf[(s + i) % total] += v * gain
    for bar in range(bars):
        root, chord = prog[(bar // 2) % 4]
        t0 = bar * beat * 4
        # bass: pulsing 8ths with a lowpassed saw
        for k in range(8):
            f = mtof(root - 12); ph = 0.0; L = n(beat * 0.5 * 0.9); seg = []
            for i in range(L):
                ph += f / SR
                seg.append(saw(ph) * (1 - i / L) ** 0.5)
            add(t0 + k * beat * 0.5, lowpass(seg, 0.12), 0.55)
        # arpeggio: 16ths, square pluck
        arp = [chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[1] + 24]
        for k in range(16):
            f = mtof(arp[k % 4]); ph = 0.0; L = n(beat * 0.25 * 0.9); seg = []
            for i in range(L):
                ph += f / SR
                seg.append(sq(ph, 0.35) * math.exp(-i / SR * 14))
            add(t0 + k * beat * 0.25, lowpass(seg, 0.4), 0.16)
        # pad: soft triangles over the whole bar
        for m in chord:
            f = mtof(m + 12); ph = 0.0; L = n(beat * 4); seg = []
            for i in range(L):
                ph += f / SR
                e = min(1.0, i / (SR * 0.4)) * min(1.0, (L - i) / (SR * 0.4))
                seg.append(tri(ph) * e)
            add(t0, seg, 0.07)
        # drums
        for b in range(4):
            tb = t0 + b * beat
            if b in (0, 2):  # kick
                seg = [sine(58 * (i / SR) * math.exp(-i / SR * 12) + 0.0) * math.exp(-i / SR * 10) * 1.6 for i in range(n(0.25))]
                seg = [sine((60 * (1 - math.exp(-(i / SR) * 18)) / 18.0 + 40 * (i / SR))) * math.exp(-i / SR * 12) for i in range(n(0.25))]
                add(tb, seg, 0.8)
            if b in (1, 3):  # snare
                seg = [(noise() * 0.8 + sine(190 * i / SR) * 0.3) * math.exp(-i / SR * 16) for i in range(n(0.2))]
                add(tb, seg, 0.4)
            for h in (0, 1):  # hats on the 8ths
                seg = [noise() * math.exp(-i / SR * 70) for i in range(n(0.05))]
                add(tb + h * beat * 0.5, [x - 0.0 for x in seg], 0.08 if h == 0 else 0.13)
    save("music", buf, 0.8)

for f in (shot, npc_shot, reload, hit, explode, zap, hurt, jump, pickup, siren, win, lose, music):
    f()
    print("ok", f.__name__)
