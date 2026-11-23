# Zadání: kostra a animace pro vetřelce „runner“ (Blender 5.2, headless)

Cíl: z `assets/tripo/props/alien_runner.glb` (Tripo mesh rozřezaný na Body + LegL + LegR, ~40k trojúhelníků) udělat
**jeden skinovaný mesh s kostrou** a sadou animací pro Godot 4.7. Dnes jsou paže, hlava a ocas slité s trupem do tuhého kusu
a vetřelec se pohybuje toporně; po smrti se rozpadne na díly. Kostra to má vyřešit (v Godotu z ní bude i ragdoll přes PhysicalBone3D).

## Spuštění Blenderu
`flatpak run --filesystem=/home/deck/projekty/village-invasion org.blender.Blender -b -P <skript.py> -- <args>`
(Blender není v PATH, jen flatpak.) Vše dělej skriptem `tools/rig_alien_runner.py`, aby šel výsledek zopakovat.

## Postava (viz renders v `work/rig-runner/ref_*.png`)
Shrbený dvounožec, výška 1,5 m, dívá se po **+X** (v Blenderu po importu glTF), ocas míří do −X. Dlouhé paže s drápy visí před tělem,
hlava s hřebenem vpředu, ostny na zádech, zakroucený ocas. **Orientaci, měřítko a polohu počátku (chodidla na z=0) zachovej beze změny**, herní kód na ně spoléhá.

## Kostra (názvy přesně takto, deform kosti)
`Root` (na zemi) → `Hips` → `Spine1` → `Spine2` → `Spine3` → `Neck` → `Head` → `Jaw`;
`Spine3` → `Shoulder.L/R` → `UpperArm.L/R` → `ForeArm.L/R` → `Hand.L/R`;
`Hips` → `Thigh.L/R` → `Shin.L/R` → `Foot.L/R` (nohy jsou digitigrádní, ohyb kolen podle tvaru meshe);
`Hips` → `Tail1` → `Tail2` → `Tail3` → `Tail4`.
Kosti umísti podle skutečné geometrie (středy končetin, klouby v místě ohybu) – změř si mesh (bounding boxy řezů), nehádej.
L = strana +Y nebo −Y podle toho, kde je levá ruka postavy při pohledu po +X (postava hledí do +X, levá je tedy +Y).

## Skinning
Spoj tři meshe do jednoho (zachovej UV a materiály/textury). Automatické váhy (`ARMATURE_AUTO`); Tripo mesh bývá nemanifoldní – když
auto váhy selžou („Bone Heat Weighting failed“), použij fallback: dočasně slouč blízké vrcholy / voxel remesh kopie, spočítej váhy na ní a přenes
je Data Transfer modifikátorem (nearest face interpolated) na originál. Max 4 vlivy na vrchol, normalizované. Žádný vrchol bez váhy.
Kontrola: drápy a prsty patří celé k `Hand.*`, hřeben k `Head`, ostny k páteři, ocas plynule po článcích.

## Animace (akce v NLA, každá samostatná, 30 fps, smyčky kde dávají smysl)
- `idle` (2 s, smyčka): dýchání, pohupování ocasu, hlava se rozhlíží, prsty se lehce svírají.
- `run` (0,6 s, smyčka): rychlý shrbený běh, paže kmitají, ocas vyvažuje, celé tělo se vlní. Kořen na místě (in-place).
- `attack` (0,7 s): výpad a sek drápy pravou rukou, pak levou.
- `flinch` (0,35 s): zásah – trup cukne dozadu, hlava stranou.
- `leap` (0,8 s): odraz, natažení ve vzduchu, dopad (in-place).
Animace ať jsou živé a ne strojové: překrývání pohybu (ocas a hlava se zpožďují za trupem), ease in/out.

## Výstup
- `assets/tripo/props/alien_runner_rig.glb` (glTF binary, +Y up při exportu, skin, animace, textury vložené). Starý `alien_runner.glb` NEMĚŇ.
- `work/rig-runner/preview_<akce>.png` – pro každou akci list 4 snímků z boku (workbench render), plus `preview_weights.png` (barvy vah pro Spine3, UpperArm.L, Tail2).
- `work/rig-runner/REPORT.md` – co se povedlo, počet kostí, trojúhelníků, případné problémy s vahami a jak jsou vyřešené.

## Pravidla
- Zapisuj jen do `tools/rig_alien_runner.py`, `assets/tripo/props/alien_runner_rig.glb` a `work/rig-runner/`. Nic jiného v projektu neměň.
- Nedělej git commit (zapisovat do `.git` nesmíš), necommituj, nepushuj.
- Odpovídej a piš report česky.
