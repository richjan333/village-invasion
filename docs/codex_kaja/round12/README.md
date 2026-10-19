# Kája round 12 — levé rameno a ověření rigidního rigu

**QA: NO-SHIP. Milestone1 není splněný.** R12 je diagnostický kandidát,
nikoli schválený herní model. `verify_kaja.py` končí FAIL na průniku
podpůrné paže do těla v klidu. [Log](validation.txt),
[celá diagnostika](candidate_checks.json), [všechny pohledy](all_pose_views.png).

ArmB je na skutečném levém rameni: Blender y = +0,300 m, proti
GunPivot y = −0,261 m. X/Z ArmB odpovídají GunPivot, proto úchop
sleduje zbraň při herním vztahu `ArmB = GunPivot + π/2`.
Mesh se jmenuje `Left_support_arm`. Jména a hierarchie pivotů jsou zachované;
GunPivot, LegL, LegR a kořen mají přesně původní transformace.

Builder načítá archivované r11. Střelecká paže, celá puška, statické tělo,
hlava, brýle, vlasy, nohy a boty jsou zachované do 1 µm. R11 podpůrná
ruka je přesně zrcadlená na vzdálenou stranu předpažbí, bez změny velikosti
nebo povrchu. Jednotný sweep rukávu zachovává profil, materiály a konstrukci
manžety r11; vede od levého ramene přes loket dopředu k ruce.
[Kontrola zachování](preserved_geometry.json).

Nové testy ověřují opačné boční znaménko ArmB/GunPivot a převahu plochy
podpůrné paže na straně ArmB v klidu. Souřadnice bočního Blender y je
v Y-up GLB záporné Z; GLB Y je výška. R12 má 64,43 % plochy podpůrné
paže na levé straně. Původní r11 nový test správně odmítne:
[r11_expected_failure.txt](r11_expected_failure.txt).

| Póza | Kontakt kůže/předpažbí | Vzorky v trupu/hlavě | Vzorky v levé noze |
|---|---:|---:|---:|
| −0,6 rad | 0,301 mm | 687 | 0 |
| 0 rad | 0,301 mm | 41 | 0 |
| +0,6 rad | 0,301 mm | 0 | 0 |
| ArmB = 0 | — | 3448 | 620 |

Povrchové vzorky zahrnují vrcholy, středy hran a trojúhelníků, s původní
výjimkou ramenního spoje do 14,5 cm. Jsou diagnostikou, nikoli objemovým
měřením. V míření se podpůrná paže neprotíná se střeleckou paží ani kovem
zbraně. Manžeta má navíc 27 vzorků v předpažbí v každé zamířené póze.
To je další nevyřešená vada kandidáta. Průniky nebyly potlačené úpravou
prahů verifieru. Čtyři čitelné prsty obou rukou a stávající kontroly
kontraktu, pažby a úchopu proběhnou před první chybou v klidu.

## Proč nelze zachovanou r11 ruku spustit k levému boku

Skutečný `scripts/player.gd` byl pouze čtený. Nastavuje rotaci GunPivot
kolem Godot Z a ArmB kolem téže osy, s přičtením π/2. V Blenderu jde o
rotaci kolem Y. Každý bod ruky při této rotaci zachovává své boční y.

Předpažbí má Blender y od −0,3930 do −0,2790 m. Horní mez průměru r11
ruky je 0,23689 m (diagonála jejího bounding boxu). I při libovolném
přeorientování tak celá ruka dotýkající se předpažbí zůstává na záporném y:
nejvyšší možná souřadnice kteréhokoliv bodu je
`−0,27898 + 0,001 + 0,23689 = −0,04110 m`, včetně 1 mm kontaktní tolerance.
Současná ruka má y od −0,33670 do −0,23619 m a stejné y i v klidu.
Žádná změna úhlu lokte ani přesun pivotu na +y tuto invariantnost nezmění.

Kombinace zachované velikosti r11 ruky, pušky na pravém rameni a téže
rigidní geometrie v klidu tedy neumožňuje ruku visící na levém boku.
Samostatná klidová paže/póza nebo skutečný kloubový rig s přizpůsobením
herního řízení by tento blokátor odstranily. Tato volba čeká na rozhodnutí
uživatele; hlavní worktree ani `player.gd` nebyly upravené.

## Artefakty a reprodukce

`hero_codex_r12.glb` je shodný s exportovaným kandidátem
`assets/models_codex/hero_codex.glb`. Topologický audit je bez otevřených
hran po svaření exportních švů, vícenásobných hran, nulových ploch
nebo neplatných souřadnic. Pět sítí, pod 40 000 trojúhelníků, neprůhledné
Principled materiály, žádné externí textury. Ústí zůstává 1,050 m.

Každá složka `aim_-0.6/`, `aim_+0.0/`, `aim_+0.6/` a `rest/` obsahuje
boční pohled, tříčtvrteční pohled zepředu, pohled shora a zezadu.
Rendery pocházejí ze skutečného finálního GLB; v klidu je GunPivot
skrytý stejně jako v předchozích kontrolách. Samostatný Godot runtime
nebyl spuštěný.

```bash
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/make_kaja.py -- --round=round12 --export-only
python tools/codex/verify_kaja.py --report=/tmp/kaja-r12-contract.json  # očekávaný FAIL
python docs/codex_kaja/round12/preserved_checks.py
python docs/codex_kaja/round12/candidate_checks.py
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/audit_kaja.py
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/render_kaja.py -- --round=round12 --aim=-0.6 --views=left_side,three_quarter,top,back
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/render_kaja.py -- --round=round12 --aim=0 --views=left_side,three_quarter,top,back
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/render_kaja.py -- --round=round12 --aim=0.6 --views=left_side,three_quarter,top,back
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/render_kaja.py -- --round=round12 --rest --views=left_side,three_quarter,top,back
python docs/codex_kaja/round12/comparison_sheets.py
```

Commit `Kaja round 12: move support shoulder left and document rigid rest conflict`,
tag `kaja-codex-r12`, bundle `../kaja-codex-r12.bundle`.
Git metadata tohoto worktree jsou v hlavním worktree pouze pro čtení;
commit a tag vznikly v samostatném dočasném repozitáři. Bundle obsahuje
celou historii tagu. Lokální HEAD sdíleného worktree zůstává na r11.

```bash
git fetch docs/codex_kaja/kaja-codex-r12.bundle 'refs/tags/kaja-codex-r12:refs/tags/kaja-codex-r12'
```
