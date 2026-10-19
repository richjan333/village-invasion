# Kaja round 06

Baseline: round05 / `236b12e`. Result: **KEEP — SHIP WITH NOTES**.

- Grip hand: curled fingers with varied widths and a bent thumb fused into the palm,
  replacing the stacked knuckle bumps and detached-looking oval thumb.
  The first detail showed hard root seams; fusing the grip hand removes those.
- Support hand: staggered knuckles, shorter little finger, tapered hooked tips,
  and a thumb wrapping the opposite side. Palm/stock contact checks still pass.
- Higher trouser cuffs and forward flat lace ribbons reveal the three bands.
  The first shoe detail exposed upright tube ends; ribbons replace those tubes. Narrower
  hidden upper-leg rings remove the blue intrusion above the belt.
- Mouth is projected onto the fused face instead of sinking into the jaw.
  Front curls keep more geometry, while other hair stays within the 40k budget.

Compared all seven actual exported-GLB renders against round05 and the reference.
The initial batch ended with SIGTERM before the hand detail (cause unknown).
All final views were re-rendered in shorter batches after the lace and grip-root
fixes. A longer final batch also ended with SIGTERM; remaining views were completed
two at a time.
The studio, materials and original six cameras are unchanged between rounds.
No whole-round regression was identified; round06 was retained.

Newly noticed remaining differences: thin eyebrows / large eye whites give a more
surprised expression; the reference's laces are fuller and its shoe side panels
more detailed. Hair silhouettes are still angular, the inner ear simplified, the
support palm too small, jacket sleeves elongated and the bent trouser seam too
straight. The chosen double-barrel gun remains different from the reference.

`verify_kaja.py`: PASS, 39,034 triangles, 5 meshes, 22 opaque Principled materials,
1.6830 m height, feet at Z=0 within 0.004 mm, muzzle +X offset 1.055 m.
`geometry_audit.json`: no boundary/over-connected edges, zero-area faces or invalid
coordinates after welding a temporary audit copy. Intersecting closed shells are
intentional; this audit does not prove absence of all surface intersections.
Godot editor reimport exited 0 with sandbox socket errors; runtime preview exited
0 without errors and checked all pivots, toon materials and three aiming angles.

```bash
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_kaja.py -- --round=round06
python tools/codex/compare_kaja.py 06
```

A trial fused grip produced one degenerate triangle discarded by GLTF export,
leaving three boundary edges. Resampling that hand at 3.2 mm fixed this. The final
builder and GLB counts both equal 39,034, and the audit has no boundary edges.
