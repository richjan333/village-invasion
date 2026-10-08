# Vinyl village batch

Asset authoring only; the main game worktree and its Git metadata are read-only.
Each model is built and reviewed before the next one starts. Round bundles are
self-contained Git histories with tags; immutable source and GLB snapshots,
six rendered views, reference comparisons, QA and hashes are in each round.

```bash
blender -b -t 8 --python-exit-code 1 --python tools/codex/make_villager_cap.py -- --round=02
python tools/codex/verify_chars.py --model=assets/models_codex/villager_cap_codex.glb
blender -b -t 8 --python tools/codex/render_chars.py -- --model=villager_cap --round=02 --views=three_quarter,left_side,front
blender -b -t 8 --python tools/codex/render_chars.py -- --model=villager_cap --round=02 --views=back,face_detail,hands_detail
python tools/codex/compare_chars.py villager_cap 02
python tools/codex/verify_chars_regression.py --rebuild
```

The shellsuit neighbour is armed, as in the old builder. Grandpa is unarmed.
NPC shotgun origins match the existing runtime mutations. The main NPC script
does not rotate ArmB; synchronization `ArmB.rotation.z = GunPivot.rotation.z + PI/2`
is required for the authored two-handed aim. Preview renders and contact QA
apply this documented pose; they do not pretend the main script already does.
Pistol/rifle rescaling and reload are permitted by independent weapon meshes,
but hands are authored for shotgun aim, not every resized weapon or open reload.
Rest arm/body overlaps are accepted. No external textures or game-script changes.

| Model | Height | Character | Completed rounds |
|---|---:|---|---|
| villager_cap | 1.72 m | blue shellsuit, cap, brown moustache | r01, r02 |
| villager_m3 | 1.75 m | denim vest, brown mullet, earring | r01, r02 |
| villager_old | 1.59 m | cardigan, white hair, glasses, pipe, cane | r01, r02 |
| villager_scarf | 1.55 m | navy scarf, pink dress, cream apron | r01, r02, r03 |
| villager_f2 | 1.63 m | pink housecoat, blue curlers, slippers | r01, r02 |
| villager_f3 | 1.67 m | striped shirt, pink legwarmers, auburn ponytail | r01, r02 |

Latest comparisons: [cap](villager_cap/round02/comparison.png),
[rocker](villager_m3/round02/comparison.png), [grandpa](villager_old/round02/comparison.png),
[scarf](villager_scarf/round03/comparison.png), [curlers](villager_f2/round02/comparison.png),
[eighties](villager_f3/round02/comparison.png). [All six figures](overview.png).

Current assets pass the added ankle continuity check. Historical scarf r01/r02
and curlers r01 have a documented calf/low-shoe gap and predate this check;
use scarf r03 and curlers r02. Their immutable archived verifier snapshots
record what was actually tested at the time.

Frozen r12 Kaja still has its known 3448-sample rest arm/body collision failure
in verify_kaja.py; it is preserved rather than concealed. Current Milan contract
passes. Binary regression, including isolated rebuilds, is recorded in
regression/binary_and_geometry.json. Read-only game-source hashes are checked.

Bundles contain complete histories. Inspect/import them into a separate repo:
```bash
git bundle verify docs/codex_chars/villager_f3-codex-r02.bundle
git clone --bare docs/codex_chars/villager_f3-codex-r02.bundle /tmp/village-review.git
```

During this authoring batch the main repository independently advanced art.gd
at commit de22ccf (2026-10-08 10:25 CEST, vinyl shader experiment). Its hash differs
from the initial read-only baseline. See regression/read_only_source_audit.json;
the baseline is preserved and this observation is separate from frozen GLB QA.
This batch made no writes to main-game files or either active Git metadata.
