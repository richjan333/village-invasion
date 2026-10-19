# Kája round 10

Baseline: r09, `ab800fc`. **QA: SHIP WITH NOTES.**

Džíny, kolena a manžety mají oba vodorovné poloměry zvětšené na 120 %.
Řezy finálního GLB v Z=0,23 / 0,36 / 0,46 / 0,60 m a manžety v 0,165 m
potvrzují násobek 1,199–1,200 ([měření](leg_sections.json)). Výška kyčelního
pivotu zůstává 0,653 m, délka nohy se nemění. Kyčle jsou rozevřené o 1 cm
na každé straně; finální pravá síť je zrcadlenou kopií zjednodušené levé.
Boty jsou o 5 % širší, bez změny délky a výšky. Manžety překrývají jejich
horní límec. Chodidla jsou shodně 0,003 mm pod Z=0, v exportní toleranci.

Kvůli zachování původního pásku je skryté zasunutí kyčle od Z=0,625 m
plynule přizpůsobené původnímu pasu; od Z=0,650 m leží uvnitř jeho obrysu.
Tato skrytá část tedy nemá všude plný násobek 1,20. Pouzdro bylo odsazeno
od širšího stehna o 2 cm a úchyt prodloužen. Parametry a povrch pásku
zůstávají zachované; minimální odstup pásku od pasu je 3,197 mm.

[Kontrola průniků](leg_clearance.json): nulový průnik mezi nohama,
minimální mezera mezi zrcadlenými džínami **81,57 mm**. Nulový průnik
obou viditelných nohavic do bundy a pouzdra pod Z=0,625 m. Zasunutí horních
uzavřených skořepin do pánve a skrytý spoj pod bundou jsou zachovány jako
spoj pohyblivých dílů, nejsou vydávány za oddělené bezkontaktní objemy.
Symetrie rozměrů a zrcadlených hranic je přesná; rozdíl objemů je 0,00594 %.

Střelecký rukáv má kratší dráhu a měkký ohyb bez zvětšeného loketního
polštáře; průřez se zužuje k manžetě. Manžeta je posunuta o 3 cm blíž
k rameni a napojena krátkým zápěstím na původní dlaň. Dlaň, držadlo,
pažba i puška zůstaly na svých úchopových místech. Více geometrie zůstává
v rukávech, aby zjednodušovač nedeformoval jejich obrys.

[Měření středových křivek po zvednutí míření](arm_proportions.json):

| Rukáv | r09 rameno–loket / loket–zápěstí | r10 rameno–loket / loket–zápěstí |
| --- | --- | --- |
| Střelecký | 27,67 / 16,57 cm | 17,40 / 14,45 cm |
| Podpůrný pod ArmB | 32,08 / 27,68 cm | 23,65 / 23,61 cm |
| Vzdálený v ozbrojené póze | 33,45 / 51,11 cm | 35,86 / 35,37 cm |

U vzdáleného ozbrojeného rukávu je celková dráha kratší a loket vyrovnává
délky segmentů při zachování původních široce vzdálených koncových bodů.
Proporční regresní kontrola ověřuje zkrácení obou segmentů střeleckého
a podpůrného rukávu. Jsou to délky křivek rukávů, nikoliv anatomické kosti.

[verify_kaja.py](../../../tools/codex/verify_kaja.py): **PASS**.
**39 862 / 40 000 trojúhelníků**, pět sítí, 28 neprůhledných Principled
materiálů, výška 1,683 m, Y-up GLB, bez externích textur. Ústí je přesně
**1,050 m** od GunPivotu. Botka pažby stále dosedá na pravé rameno
(255 kontaktních vzorků). Pivoty zůstaly přímo pod kořenem.

Podpůrná dlaň a všechny čtyři prsty dosedají při −0,6 / 0 / +0,6 rad:
vůle 0,507–0,510 mm. Klid i všechny polohy míření prošly kontrolou
podpůrné paže proti tělu, hlavě a nohám; při míření i kůže proti kovu
zbraně. Nulové nechtěné průniky, se zachovanou výjimkou ramenního spoje.
Negativní symetrické testy odmítají změnu rozměrů i objemu jedné nohy.
[Topologický audit](geometry_audit.json): nula otevřených a vícenásobných
hran po svaření exportních švů, nula nulových ploch.

Schválený obličej, vlasy, brýle, límec a bunda používají finální povrchy
r09, aby změny ostatních objektů neovlivnily výběr hran zjednodušovače.
[Kontrola zachování](preserved_geometry.json) potvrzuje odchylku obličeje,
brýlí, bundy a límce menší než 1 µm; puška má shodné souřadnice.
Builder proto potřebuje verzovaný snapshot `round09/hero_codex_r09.glb`.

Rendery pocházejí z finálního snapshotu, Cycles 12 vzorků, 600×600:
`aim_-0.6/`, `aim_+0.0/`, `aim_+0.6/`, přední a zadní pohled nohou
v `rest/`, detail střelecké paže z boku a shora.
[Porovnání s referencí a r09](comparison.png),
[všechny polohy míření](combined_aim_positions.png),
[symetrie nohou](leg_symmetry.png),
[paže z boku](firing_arm_side.png), [paže shora](firing_arm_top.png).

Poznámka QA: zachovaný herní rig používá rigidní pivoty. Samostatný nový
Godot runtime nebyl spuštěn. Verifier testuje podpůrnou paži ve čtyřech
pózách; střelecká paže byla kontrolována obrazově z boku a shora.

Snapshot: `hero_codex_r10.glb`, builder, měření, audit, verifier, rendery
a manifest. Commit **`Kaja round 10: widen legs and shorten smooth sleeves`**,
tag **`kaja-codex-r10`**, bundle **`../kaja-codex-r10.bundle`**.
Git metadata sdíleného worktree jsou pouze pro čtení, proto commit a tag
vznikly v dočasném lokálním repozitáři a jsou předány bundlem. HEAD tohoto
worktree se neposouvá. Hlavní worktree ani `player.gd` nebyly měněny.

```bash
python tools/codex/verify_kaja.py --report=docs/codex_kaja/round10/contract_check.json
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/make_kaja.py -- --round=round10 --export-only
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/render_kaja.py -- --round=round10 --aim=0 --samples=12 --resolution=600 --views=three_quarter,left_side,front,back,hands_detail,firing_arm_side,firing_arm_top
ALSOFT_DRIVERS=null blender -b --python-exit-code 1 --python docs/codex_kaja/round10/geometry_checks.py
python docs/codex_kaja/round10/proportion_checks.py
python docs/codex_kaja/round10/preserved_checks.py
python tools/codex/compare_kaja.py 10
git fetch docs/codex_kaja/kaja-codex-r10.bundle 'refs/tags/kaja-codex-r10:refs/tags/kaja-codex-r10'
```
