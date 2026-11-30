#!/usr/bin/env python3
"""Turns the raw Codex images (generated with `codex exec`, kept outside the repo; folder = $TILES_RAW or tools/tiles_raw) into seamless tileable textures in assets/textures/world/.

1. structured textures (tiles, brick, planks, slabs): look for the period of the pattern per axis and crop to a whole
   number of repeats (the crop whose left/right (top/bottom) neighbours match best),
2. whatever seam is left is removed by cross-fading a half-shifted copy over a narrow band around the wrap line,
3. resize to SIZE and report the seam score (edge step / typical neighbouring-pixel step; ~1.0 = invisible seam).

Usage: python3 tools/make_tiles.py [name ...]   (no names = everything in the raw folder)
"""
import sys, glob, os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.environ.get("TILES_RAW", os.path.join(HERE, "tiles_raw"))
OUT = os.path.join(HERE, "..", "assets", "textures", "world")
SIZE = 512
STRUCTURED = {"roof_tiles", "brick", "fence_wood", "paving_slabs", "corrugated_metal",
              "formwork_concrete", "riveted_tank", "yard_concrete_muck", "factory_window", "sooty_brick",
              "old_shingles", "weathered_planks", "field_stone_wall"}


def seam_score(a):
    """edge step across the wrap line relative to the mean step between neighbouring pixels."""
    a = a.astype(np.float32)
    inner_x = np.abs(np.diff(a, axis=1)).mean()
    inner_y = np.abs(np.diff(a, axis=0)).mean()
    wrap_x = np.abs(a[:, 0] - a[:, -1]).mean()
    wrap_y = np.abs(a[0] - a[-1]).mean()
    return wrap_x / inner_x, wrap_y / inner_y


def best_period(a, axis, lo=0.45):
    """crop length along axis that makes the pattern repeat: minimises the difference between the image and itself shifted by P."""
    n = a.shape[axis]
    g = a.astype(np.float32).mean(axis=2)
    if axis == 0:
        g = g.T
    best, best_p = 1e9, n
    scores = {}
    for p in range(int(n * lo), n - 8):
        d = np.abs(g[:, : n - p] - g[:, p:]).mean()
        scores[p] = d * (n / (n - p)) ** 0.5          # mild penalty for short overlaps
    for p, d in scores.items():
        if d < best:
            best, best_p = d, p
    med = np.median(list(scores.values()))
    return best_p if best < 0.6 * med else n


def blend_seam(a, band=0.10):
    """cross-fade with a copy shifted by half the image so that the wrap line shows the original centre."""
    h, w, _ = a.shape
    f = a.astype(np.float32)
    sh = np.roll(np.roll(f, w // 2, axis=1), h // 2, axis=0)

    def ramp(n):
        x = np.minimum(np.arange(n), n - 1 - np.arange(n)) / (n * band)
        x = np.clip(x, 0, 1)
        return x * x * (3 - 2 * x)                  # 0 at the wrap line, 1 beyond the band

    m = (ramp(w)[None, :] * ramp(h)[:, None])[..., None]
    return (f * m + sh * (1 - m)).clip(0, 255).astype(np.uint8)


def main():
    names = sys.argv[1:] or [os.path.splitext(os.path.basename(p))[0] for p in sorted(glob.glob(os.path.join(RAW, "*.png")))]
    os.makedirs(OUT, exist_ok=True)
    for name in names:
        a = np.array(Image.open(os.path.join(RAW, name + ".png")).convert("RGB"))
        before = seam_score(a)
        # Preserve the requested full 6x4 window layout rather than reducing it to a smaller repeat.
        if name in STRUCTURED and name != "factory_window":
            px = best_period(a, 1)
            py = best_period(a, 0)
            cropped = a[:py, :px]
            # keep the crop only when it really joins better than the uncropped image
            if max(seam_score(cropped)) < max(before):
                a = cropped
        a = np.array(Image.fromarray(a).resize((SIZE, SIZE), Image.LANCZOS))
        mid = seam_score(a)
        # narrow band for patterns (the blend would smear their structure), wider for noise-like surfaces
        a = blend_seam(a, 0.08 if name in STRUCTURED else 0.15)
        after = seam_score(a)
        Image.fromarray(a).save(os.path.join(OUT, name + ".png"), optimize=True)
        print("%-16s raw %.2f/%.2f  cropped %.2f/%.2f  final %.2f/%.2f" % (name, *before, *mid, *after))


if __name__ == "__main__":
    main()
