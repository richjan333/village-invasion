# Strejda Milan — pilot sdílených vinylových postav

Finální výstup: `assets/models_codex/milan_codex.glb`.
Předloha: [milan_target.png](../reference/milan_target.png), generovaná vestavěným
image_gen podle Káji jako stylové kotvy; [úplný prompt](../reference/milan_target_prompt.txt).
Milan je neozbrojený, má šedivé vlasy, husté obočí a velký knír s koutky dolů,
modré oči, zelený baret, otevřený hnědý kabát, světlou košili, červené šle,
kožený pásek, tmavé kalhoty a hnědé pracovní boty s gumovým dezénem.

| Kolo | Výsledek | Změna |
|---|---|---|
| [01](round01/README.md) | NO-SHIP | Sdílená knihovna, předloha, kompletní sestava; průnik kabátu/nohavice |
| [02](round02/README.md) | NO-SHIP | Souvislý knír, širší hlava, ramena a manžety; kabát opraven, odhalen překryv pasu |
| [03](round03/README.md) | SHIP WITH NOTES | Profil pasu a košile bez kolizí s nohavicemi, plnější knír, tmavší baret a dezén |

Každé kolo má šest renderů skutečného archivovaného GLB (3/4, bok, předek,
záda, obličej, ruka), porovnání s předlohou, zdrojové snapshoty a kontrolní
SHA-256 manifest. Kola jsou commity `Milan round NN: ...` a tagy
`milan-codex-rNN` v odpovídajících bundlech; Git metadata pracovního stromu
se nemění. Bundly obsahují celou historii a nejsou přidávané samy do sebe.

Bundly: [r01](milan-codex-r01.bundle), [r02](milan-codex-r02.bundle), [r03](milan-codex-r03.bundle).

## Výsledné kontroly

35 404 trojúhelníků z limitu 40 000; výška 1,7229 m, chodidla 0,020 mm
nad nulou. Hlava s baretem odpovídá přibližně 30 % výšky.
LegL, LegR, ArmL, ArmR jsou prázdné přímé děti MilanCodex.
ArmL je Blender Y=-0,32 m, ArmR Y=+0,32 m; +X je dopředu,
rotace pro chůzi kolem Blender Y / Godot GLB Z. Žádný GunPivot.
Obě paže jsou v klidu na svých stranách, nohy i paže jsou přesná zrcadla
s odchylkou exportu pod 1 µm. 16 neprůhledných Principled materiálů,
žádné textury, kamery, animace ani skinning.

Verifier používá skutečné trojúhelníky GLB, obousměrné vzorkování povrchů
(vrcholy, středy hran a trojúhelníků) a parity rays. Výjimkou jsou pouze
připojené ramenní spoje do 14 cm a kyčle do 11 cm, stejné od round01.
Je to geometrická kontrola klidové pózy; není to záruka všech animovaných
póz ani přesný objemový solver. Topologický audit po svaření GLB švů
kontroluje otevřené/hraniční hrany, vícečetné hrany, nulové plochy a NaN.
Godot import a sestavení scény s rotací všech čtyř pivotů je ověřené
v samostatném projektu pod /tmp; hra ani hlavní worktree se neupravovaly.

## Kája a reusable základ

`tools/codex/toylib.py` obsahuje původní r12 výpočty materiálů, loftu,
rukávu, kapslí, vinylové ruky, brýlových kruhů a studia; dále helpery
hlavy a obličeje odvozené z konstrukce Káji, nohavic/bot, rigidních pivotů,
zrcadlení a kontroly GLB. Ve standardním Pythonu funguje QA část bez bpy.
Nové postavy předávají rodiče a materiály explicitně. Kája používá adaptér
původních výchozích rodičů a nadále načítá zachované archivované tělo r11.

Kája je **i binárně totožný** s `round12/hero_codex_r12.glb`:
SHA-256 `e18bdb2580e74fcc5aed57f77e12ebf83297d0d8c0ee57ed76c42433c076221f`.
Regresní kontrola PASS pro všech 39 336 trojúhelníků, bounding boxy,
uzly/pivoty a materiály. Archiv r12 už měl `verify_kaja.py` FAIL na 3448
vzorcích podpůrné paže v těle v klidu; nynější kontrola selhává stejně.
Současně zachovat geometrii a opravit tuto chybu na PASS je neslučitelné.
Výjimky ani kontroly nebyly oslabené. Podrobnosti v `kaja_regression/`.

## Co zobecnit dále

- Datové presety proporcí, palet, obličejových rysů, vlasů a oděvů pro sousedy
  a sousedky; použít stejné materiály, sweepy, kapsle a zrcadlené končetiny.
- Společný čtyřpivotový neozbrojený kontrakt a profilový pas/otevřený oděv;
  ruce a rukávy oddělit od parametrů konkrétní postavy.
- Vetřelci mohou měnit tvar hlavy, počet očí a barvy, zatímco nohy, pivoty,
  export a QA zůstanou společné. Asymetrické doplňky musí být explicitní.
- Pro větší počet postav dále sjednotit statické díly podle materiálu a
  přidat LOD. Model je zatím rigidní figurka bez deformujícího skeletu.

Vizuální poznámky: tvíd je bez mikrotextury podle kontraktu; baret, klopy
či huňatý knír mohou dostat další ruční sculpt. Generovaná předloha je
stylový a proporční cíl, ne přesná kopie pixelů.

## Reprodukce

```bash
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/make_milan.py -- --round=03 --export-only
python tools/codex/verify_milan.py
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/render_milan.py -- --round=03 --views=three_quarter,left_side,front
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/render_milan.py -- --round=03 --views=back,face_detail,hands_detail
python tools/codex/compare_milan.py 03
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/audit_milan.py -- --round=03
python tools/codex/verify_kaja_regression.py
```

Import tagů je následná operace mimo tento sandbox:

```bash
git fetch docs/codex_milan/milan-codex-r03.bundle 'refs/tags/milan-codex-r03:refs/tags/milan-codex-r03'
```
