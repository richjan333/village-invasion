# Vinyl characters – Codex branch (chars-codex)

Kája milestone1/r12 (`assets/models_codex/hero_codex.glb`, builder `tools/codex/make_kaja.py`) is geometrically frozen. Current pilot: Uncle Milan using the shared toylib.
The user picked `docs/codex_kaja/user_pick_target_render.jpg` as the closest render so far; keep its strengths, fix remaining differences from the reference.

Skills for Blender modeling live in `.agents/skills/` (character artist, stylized style, modeler, rigging, materials, hair, QA, Godot export...).
They are written for a Blender MCP server; here there is no MCP – run Blender headless instead (`blender -b --python script.py`) and render previews with it.

Game contract (must keep): empties `LegL`, `LegR`, `ArmB`, `GunPivot` directly under the root; gun points along +X, muzzle 1.05 m from `GunPivot`; Y-up GLB, feet on Z=0, ~1.7 m tall; opaque Principled materials, no external textures.
Keep `tools/codex/verify_kaja.py` passing. Do not touch the main worktree (`/mnt/disk3/ai/projekty/richard`).

## Reusable vinyl characters and Milan

`tools/codex/toylib.py` owns matte Principled materials, analytic sweeps,
continuous sleeves, capsule fingers / vinyl hands, head / eyes / hair / glasses,
trouser legs / work boots, rigid-pivot joining, exact reflection, and standard-library
GLB reading / surface collision helpers. Pass materials and parents explicitly.
Blender coordinates: forward +X, vertical Z, lateral Y. Export: Y-up, lateral -Z.
Milan's requested convention: ArmL at negative Blender Y, ArmR at positive Y.

Kaja r12 geometry is frozen. `verify_kaja_regression.py` compares every triangle,
node/pivot, material and bound with `round12/hero_codex_r12.glb`. Important:
archived r12 already FAILS `verify_kaja.py` on rest arm/body collision (3448 samples);
do not hide that failure or change geometry to make the extraction pass.

Milan: builder `tools/codex/make_milan.py`, model `assets/models_codex/milan_codex.glb`,
reference `docs/reference/milan_target.png`. Empty pivots LegL, LegR, ArmL, ArmR
are direct children of MilanCodex; no GunPivot. Both arms hang on their own sides;
legs/arms are reflected after triangulation. Walk rotation is Blender Y / GLB Z.
Height ~1.7 m; ground Z=0; <=40000 triangles; opaque, texture-free materials.
`verify_milan.py` checks the actual GLB, mirrored surfaces and rest collision samples.
`render_milan.py` renders six views of archived exports; `compare_milan.py NN`
creates comparison sheets. Rounds, snapshots and bundles live in docs/codex_milan.

Git metadata are read-only outside this workspace: create commits/tags in a
separate bare repository in /tmp and write round bundles to docs/codex_milan.
Never modify /mnt/disk3/ai/projekty/richard or its Git metadata.

Render long batches in separate `--views=three_quarter,left_side,front` and
`--views=back,face_detail,hands_detail` invocations. Review the comparison sheet
before archiving. `archive_milan.py NN 'Milan round NN: ...'` uses an isolated
bare repository and initializes its index from HEAD, preserving all other files.
The crotch bridge must fit between both mirrored leg solids; do not restore a
wide spherical pelvis that intersects the legs. Keep main game integration
separate from asset authoring.
