# Kaja round 05

Baseline: `kaja-codex-r04` / `3d3848f`. Result: **KEEP — SHIP WITH NOTES**.

- Face: embedded cheek volumes remove the detached cheek bulge; smaller nose,
  broader jaw transition and recessed ear concha. The mouth remains hard to read.
- Collar: taller rear wall, narrower front ends; the back view covers the neck.
- Hem: horizontal rings and preserved body topology remove the broken lower edge.
  A smaller blue protrusion above the camera-facing belt remains (upper leg cap).
- Shoes: fuller sole and lower instep; laces remain covered by rolled cuffs.
- Hands are unchanged here; identical long support fingers still need refinement.

Compared actual exported-GLB renders against the reference, using the same studio
and full-body cameras as r04. Seven views include a new shoe profile detail.
The first partial render batch was replaced after fixing tilted jacket rings.
No whole-round regression was identified; r05 was retained.

`verify_kaja.py`: PASS, 38,998 triangles, 5 meshes, 22 materials.
`geometry_audit.json`: no invalid, zero-area, boundary or over-connected geometry
in the welded temporary audit copy. Separate intersecting stylized shells remain.
Godot reimport exited 0 with sandbox socket/config warnings; runtime preview exited
0 without errors after import and found pivots, toon materials and aiming rotations.

Re-render this snapshot without replacing the current model:

```bash
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_kaja.py -- --round=round05
python tools/codex/compare_kaja.py 05
```
