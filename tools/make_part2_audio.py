"""Dva lokální syntetické zvuky finále, ve stylu ostatních herních efektů."""
import math
import struct
import wave
from pathlib import Path

SR = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"


def save(name, samples):
    peak = max(max(abs(x) for x in samples), 0.001)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as stream:
        stream.setparams((1, 2, SR, 0, "NONE", "not compressed"))
        stream.writeframes(b"".join(struct.pack("<h", int(x / peak * 22000)) for x in samples))


def moo():
    phase = 0.0
    samples = []
    duration = 2.4
    for i in range(int(SR * duration)):
        t = i / SR
        phase += (86 - 19 * t / duration + 2.5 * math.sin(t * 17)) / SR
        envelope = min(t / 0.28, 1) * min((duration - t) / 0.65, 1)
        # Hluboký hlas s nosovými harmonickými; měkký náběh bez kliknutí.
        voice = sum(math.sin(math.tau * phase * h) * weight for h, weight in
                    [(1, 0.65), (2, 0.25), (3, 0.22), (5, 0.14), (7, 0.06)])
        samples.append(voice * envelope * (0.9 + 0.1 * math.sin(t * 11)))
    save("p2_moo", samples)


def signal():
    samples = []
    for i in range(int(SR * 1.6)):
        t = i / SR
        envelope = math.sin(math.pi * t / 1.6) ** 2
        tone = math.sin(math.tau * (310 * t + 160 * t * t))
        tone += 0.3 * math.sin(math.tau * 620 * t)
        samples.append(tone * envelope * (0.65 + 0.35 * math.cos(t * 22)))
    save("p2_signal", samples)


if __name__ == "__main__":
    moo()
    signal()
