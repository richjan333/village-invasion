# Rešerše: jak udělat dobrou animaci a ragdoll skinovaných vetřelců v Godotu 4.7

Jen čti a hledej na webu (`web_search`), **nic v projektu neměň** kromě výstupního souboru `work/rig-runner/RESERSE.md`.

## Situace
2,5D side-scroller v Godotu 4.7.1 (fyzika: zjisti z `project.godot`, zda Godot Physics nebo Jolt). Vetřelci jsou Tripo meshe
(~40k trojúhelníků, nemanifoldní), které jsme v Blenderu 5.2 headless origovali vlastním skriptem (`tools/rig_alien_runner.py`:
ručně umístěné klouby, váhy podle vzdálenosti ke kostem, 26 kostí). V Godotu je animujeme **procedurálně** (`scripts/alien_rig.gd`:
`set_bone_pose_rotation` podle fáze kroku z `scripts/locomotion.gd`) a smrt je ragdoll přes `PhysicalBoneSimulator3D` + `PhysicalBone3D`
(kód v `scripts/enemy.gd`, funkce `_start_bone_ragdoll`, `_pose_from_bones`, `_freeze_bone_ragdoll`).

Problémy podle hráče:
1. Běh runnera je „moc gumový“ (tělo se vlní a ohýbá jako guma).
2. Ragdoll se při pádu „rozlítá všude kolem“ (dřív se skin natahoval jako modelína; teď kopírujeme jen rotace, ale tělo pořád poskakuje / odlétá).

## Co zjistit (konkrétně, s odkazy na zdroje)
1. **Stabilní ragdoll v Godotu 4.3+ (PhysicalBoneSimulator3D)**: doporučené typy kloubů pro páteř, končetiny, kolena/lokty (cone vs hinge vs 6DOF),
   konkrétní hodnoty `joint_constraints/*` (swing/twist span, bias, softness, relaxation), poměry hmotností, tvary kolizí (kapsle, překryv),
   `body_offset` a `joint_offset`, počet iterací solveru / substeps, Jolt vs Godot Physics pro ragdolly, CCD, jak zabránit explozím při startu
   (překrývající se kolize mezi sousedními kostmi, `exclude` kolizí, vrstvy), jak předat počáteční rychlost z animace. Známé chyby / issues v Godotu 4.x.
2. **Jak ragdoll „zmrazit“** a ponechat pózu (čtení transformací fyzikálních kostí, `influence`, `active`, `physical_bones_stop_simulation` a co dělá s pózou).
3. **Animace: procedurální vs. předpřipravené klipy.** Pro 2,5D hru s malou postavou na obrazovce: je lepší nechat animovat klipy (Mixamo/Tripo
   auto‑rig + animace, AnimationTree s blendspace podle rychlosti), nebo procedurálně? Pokud procedurálně, jak udělat, aby nepůsobil gumově
   (ploché křivky, kratší amplitudy, pevné segmenty, které části nechat tuhé, frekvence a fáze, IK nohou na zem – `SkeletonIK3D` / `TwoBoneIK3D` v 4.7?).
   Existují v Godotu 4.7 nové `SkeletonModifier3D` (např. `LookAtModifier3D`, `SpringBoneSimulator3D`, IK modifikátory), které by pomohly (ocas, hlava, nohy)?
4. **Hybrid**: ragdoll + aktivní ragdoll / „partial ragdoll“ (zásah jen do části těla) – stojí to za to pro 2,5D?
5. Pokud existuje dobrý **hotový tutoriál nebo ukázkový projekt** pro Godot 4.3+ ragdoll/procedurální animaci, uveď ho a shrň klíčové kroky.

## Výstup
`work/rig-runner/RESERSE.md` česky, stručně a prakticky: doporučený postup krok za krokem pro náš případ (co konkrétně změnit v našem kódu
`scripts/enemy.gd` / `scripts/alien_rig.gd`, s čísly parametrů), seznam zdrojů (URL) a u každého doporučení, odkud je. Odliš ověřená fakta od odhadů.
Nedělej git commit.
