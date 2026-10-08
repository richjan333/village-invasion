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

## Village batch (Codex assets only)

Six models are authored sequentially: villager_cap (blue shellsuit/cap),
villager_m3 (denim-vest rocker), villager_old (unarmed cardigan grandpa),
villager_scarf (headscarf/apron grandma), villager_f2 (pink housecoat/curlers),
villager_f3 (striped top/pink legwarmers/side ponytail).
The old shellsuit builder is armed too: retain its shotgun.
Wrappers `tools/codex/make_<model>.py` use shared `villagers.py` and additive
toylib helpers. `--round=01` and `--round=02` reproduce both authoring passes.
Targets are `docs/reference/<model>_target.png`; exports live under
`assets/models_codex/<model>_codex.glb`. No main-game integration is authorized.

All roots have direct empty LegL/LegR. Armed characters have GunPivot on
negative Blender Y (positive GLB Z), ArmB on the other shoulder, matching
shoulder X/Z. ArmB geometry is rest-encoded with Blender +pi/2 around Y;
aim it with Blender -(gun_angle+pi/2), equivalent to GLB Z +(gun_angle+pi/2).
GunPivot has independent `stock` and `barrel` meshes. Stock local X=.45;
barrel local X=.95, matching NPC hinge .62 plus .33 after reparenting.
Shotgun muzzle is +X, 1.30 m from shoulder, as in the old NPC gun.
Grandpa uses ArmL/ArmR; cane is separate under ArmL. Heights 1.55–1.75 m,
feet Z=0, <=40000 triangles, opaque Principled, no textures.
All lower garments, including split skirt/apron halves, belong to LegL/LegR
so window visibility works. Keep no static trouser pelvis under the torso.

`verify_chars.py` reads real exported GLBs: hierarchy, origins, Y-up bounds,
leg reflection including triangle topology, lower-garment window ownership,
head/face presence, material contract, and posed skin-to-gun surface distances
at five aim angles. Rest arm/body overlap is explicitly accepted by the user.
Important integration limitation: the read-only main `npc.gd` does NOT animate
ArmB, unlike `player.gd`. The NPC must synchronize it for the authored pose.
Do not claim this is already fixed in the game. Reload hands do not track the
opening foreend; independently hinged barrel permits the existing animation.

Render `render_chars.py --model=<model> --round=NN` in two short batches:
`--views=three_quarter,left_side,front`, then `--views=back,face_detail,hands_detail`.
`compare_chars.py <model> NN` makes the reference comparison. Review it before
writing review.json and archiving. `archive_chars.py <model> NN
'<model> round NN: ...'` commits in /tmp/codex-villager-history/repo.git and
writes docs/codex_chars/<model>-codex-rNN.bundle. Snapshot sources, renders,
contracts and reviews live in docs/codex_chars/<model>/roundNN/.
`verify_chars_regression.py --rebuild` uses isolated outputs to prove both
frozen builders stay binary-identical to Kaja r12 and Milan r03. Never edit
old toylib functions or change the frozen GLBs to conceal legacy QA failures.
Milan's original constructive export has unstable triangle order / unused UVs.
`preserve_frozen_vinyl_export` guards nodes/materials/oriented triangle positions
(<=1 nm cancellation noise) and normals (<=1e-6), then restores r03 serialization.
The returned GLB is byte-identical; a changed surface fails the guard. Kaja's
rebuild is already byte-stable without this step. See regression logs and hashes.
On this host Blender background shutdown hangs in PulseAudio. New village
wrappers exit with os._exit only after export/snapshots/log flushing are complete;
the isolated regression runner uses the same shutdown workaround.

Village lower footwear: scarf r03 and f2 r02 use a calf sweep down into low
clogs/slippers, not the trouser helper's high cuff. F2 heels remain exposed.
The verifier checks ankle vertical continuity; scarf r01/r02 and f2 r01
predate this added check and have a documented ankle gap. Scarf defaults to
round03, other village wrappers round02. Never overwrite existing round tags.
F3 r02 uses additive `striped_sweep` for smooth material boundaries on sleeves;
its torso and separate striped sleeves are excluded from the final collapse reduction.
Protect circumferential color boundaries instead of allowing random material
patches. Original toylib definitions remain AST-identical to Milan r03;
verify_chars_regression.py checks them as well as frozen output bytes.
