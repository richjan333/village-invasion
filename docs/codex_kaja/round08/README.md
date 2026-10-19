# Kája round 08

Baseline: round07 / `aed1bd0`. **QA: SHIP WITH NOTES.**

Oprava zadání r07: skutečné míření v hlavním `scripts/player.gd:421` používá
`ArmB.rotation.z = GunPivot.rotation.z + PI/2`. Hodnota 1,0 rad na řádku 410
patří skoku. Hlavní worktree i `player.gd` byly pouze čteny.

- Podpůrná paže je do klidu převedena inverzní rotací Blender Y = +π/2.
  Exportované pivoty mají nulovou rotaci. ArmB nyní sdílí X/Z souřadnice GunPivot
  `(0.035, 1.184)`; boční souřadnice ramene zůstala `Y=0.252`.
  Díky společné ose zůstává kontakt při kombinovaném natočení invariantní.
- Samotné vrácení π/2 nestačilo: původní předpažbí bylo uvnitř bočního obrysu
  trupu, takže po svěšení ruka i loket procházely tělem. Rigidní paže rotující
  jen kolem herní Z nemůže mezi klidem a mířením měnit hloubku. Zbraň a oba
  úchopy jsou proto posunuty v Blender Y o +0,480 m na vnější stranu vzdáleného
  ramene; oba rukávy mají upravený průběh. GunPivot, směr +X i podélná poloha
  ústí zůstaly zachovány. Toto je viditelná změna proti r07 i referenci.
- Dlaň a všechny čtyři prsty mají prostor pro předpažbí i hlavně, zadní
  kovové objímky a horní žebro. Dočasné rozšířené konvexní Boolean nástroje se
  neexportují; skutečné duté hlavně zůstávají stejné.
- Pásek r07 je zachován: všech 834 exportovaných souřadnic materiálu
  `belt_dark_brown` je přesně shodných. Ostatní části těla a vzhled nejsou
  cílem úprav tohoto kola. Hustota obou nových rukávů je nižší kvůli limitu.

`verify_kaja.py`: **PASS**, 39 112 / 40 000 trojúhelníků, pět sítí,
28 neprůhledných materiálů, výška 1,683 m, chodidla na Z=0 v toleranci
0,004 mm, ústí +X 1,055 m od GunPivot, bez externích textur.

| GunPivot Z (Godot) | ArmB Z (Godot) | Kontakt dlaně a každého prstu |
| --- | --- | --- |
| −0,6 | 0,970796 | 0,507–0,510 mm |
| 0 | π/2 = 1,570796 | 0,507–0,510 mm |
| +0,6 | 2,170796 | 0,507–0,510 mm |

Test transformuje **oba pivoty současně** z exportovaných GLB dat. Kontakt a
průnik do konvexního předpažbí kontroluje vůči jeho skutečným rovinám. Pro
každou ze tří poloh a klid `ArmB=0 / GunPivot=0` kontroluje parity raycastem
10 706 vzorků podpůrné paže proti tělu, hlavě a oběma nohám, dalších
7 426 kožních vzorků proti oceli a mosazi. Vzorkuje vrcholy, středy hran a
středy trojúhelníků. Nalezené průniky: **0**. Z kontroly těla je vyjmut pouze
spoj ramene do 145 mm od pivotu, kde se rukáv záměrně napojuje na bundu.
Klidový test navíc ověřuje, že dlaň visí pod ramenem a nevyčnívá dopředu.
Kontrola bez průniků se vztahuje k požadované podpůrné paži. Blízký rukáv
pod GunPivot při míření −0,6 rad stále zasahuje do trupu; stejný problém má
r07. Doplňkový raycast jeho povrchu zachytil 1177 vzorků v r08 proti 1198
v r07 (počty nejsou mírou objemu). Tato omezená rigidní animace blízké paže
zůstává poznámkou QA; její úplné přepracování není součástí opravy ArmB.
Minimální odstup pásku od pasu zůstal **2,277 mm** při 5640 vzorcích.

[Negativní regresní testy](regression_checks.txt) odmítají původní offset
1,0 rad (mezera dlaně 176,5 mm) a záměrné zasunutí klidové paže do těla.
[Topologický audit](geometry_audit.json) po importu GLB nezjistil otevřené ani
vícenásobné hrany, nulové plochy nebo neplatné souřadnice.
[Godot runtime](godot_runtime.txt): exit 0, pivoty, toon materiály a skutečné
kombinované rotace prošly. Editor import: exit 0; jeho log obsahuje omezení
socketů a uživatelského nastavení sandboxu, bez chyb skriptů.

[Porovnání všech tří úhlů a ruky](combined_aim_positions.png),
[porovnání reference / r07 / r08](comparison.png),
[detail úchopu](hands_comparison.png).
Každý úhel má 3/4, boční a čelní pohled a detail ruky v adresáři
`aim_-0.6`, `aim_+0.0`, `aim_+0.6`. Klidové pohledy jsou v `rest/`;
[zezadu](rest/back.png) je vidět svěšená vzdálená paže.
Rendery pocházejí z finálního přiloženého GLB: 800×800, Cycles 24 vzorků.

Snapshot: `hero_codex_r08.glb`, `builder_snapshot.txt`, `model_stats.json`,
`contract_check.json`, `geometry_audit.json`, náhledy a validační logy.
Commit `Kaja round 08: restore game aim support and clear resting arm`
a anotovaný tag `kaja-codex-r08` jsou uloženy v `../kaja-codex-r08.bundle`.
Commit a tag vznikají v samostatném dočasném Git repozitáři, protože sandbox
zpřístupňuje sdílená Git metadata tohoto worktree pouze pro čtení. HEAD
původního worktree se tedy neposouvá; všechny pracovní změny jsou zde zachovány.

```bash
python tools/codex/verify_kaja.py
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/make_kaja.py -- --round=round08 --export-only
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_kaja.py -- --round=round08 --aim=-0.6 --views=three_quarter,left_side,front,hands_detail
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_kaja.py -- --round=round08 --aim=0 --views=three_quarter,left_side,front,hands_detail
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_kaja.py -- --round=round08 --aim=0.6 --views=three_quarter,left_side,front,hands_detail
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_kaja.py -- --round=round08 --rest --views=three_quarter,left_side,front,back
python tools/codex/compare_kaja.py 08
git fetch docs/codex_kaja/kaja-codex-r08.bundle 'refs/tags/kaja-codex-r08:refs/tags/kaja-codex-r08'
```
