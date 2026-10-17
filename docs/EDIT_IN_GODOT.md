# Úprava světa v editoru Godotu

Celý statický svět je v `scenes/scenery.tscn` (textový soubor, jde commitovat). Hra ho načítá místo generování z kódu: co v editoru změníš, je hned ve hře.

## Rychlý start
1. `godot --editor --path .` (po přidání nového skriptu s `class_name` nejdřív jednou `godot --headless --path . --import`).
2. Vpravo nahoře je panel **Vesnice** (plugin `addons/village_editor`, zapnutý v Projekt → Nastavení → Pluginy):
   - **Otevřít mapu** – otevře `scenes/scenery.tscn` ve 3D.
   - **Zóny** – klik na zónu vybere její budovu uprostřed a zaměří na ni kameru (jako klávesa F).
   - **Metr na ulici + Jdi** – skočí na věc nejblíž danému metru (stejná čísla jako VZDÁLENOST ve hře a pravítko pod ulicí).
   - **▶ Hrát odtud** – uloží scénu a spustí hru bez úvodu přímo na x vybrané věci (nebo na zadaném metru).
   - **+ Model / + Nápis** – přidá vybraný model (seznam všech z `assets/models`) nebo nápis kousek vedle výběru, do stejné složky. Ctrl+Z vrací.
   - **Uspořádat do složek** – uloží, roztřídí nové věci do složek zón a druhů a scénu znovu načte.
3. Strom scény je rozdělený do složek: `00 CELÁ ULICE` (silnice, chodník, podzemí – dlouhé kusy), pak jedna složka na zónu
   (`03 RODINNÉ DOMKY (0–340 m)`, `04 SÍDLIŠTĚ (340–680 m)` …) a v ní podle druhu: Budovy, Ploty a živé ploty, Stromy a zeleň, Auta,
   Mobiliář, Nápisy, Sousedé, Barikády, Kvádry, Kolize. Uvnitř složky jsou věci seřazené zleva doprava.
   Složky jsou obyčejné `Node3D` bez posunu – věci v nich můžeš přesouvat mezi složkami, hra je najde všude.
4. Uzel `EditorLook` dává editoru stejné soumrakové světlo a nebe jako ve hře (bez mlhy). Ve hře nedělá nic; když tě ruší, skryj ho (oko ve stromu).

## Uzly ve scéně (všechny jsou `@tool`, takže se v editoru kreslí samy):

| Uzel | Co to je | Co v něm měníš |
|---|---|---|
| `Prop` | dům, strom, plot, lampa, auto… (model z `assets/models`) | Model, Outline, Shadow; přesun / otočení / měřítko |
| `ParkedCar` (je to Prop) | zaparkované auto, které je zároveň kryt | Model, `cover_half` (půl délky krytu) |
| `Block` | kvádr nebo válec: silnice, chodník, obrubník, trávník, dlažba, sloup, lavička… | Shape, Size, Color, Look (Toon / Pattern / Soil / Shiny) a jeho parametry |
| `Solid` | neviditelný kolider (hráč, vetřelci i střely se o něj zastaví) | Size |
| `Underground` | pás podzemního řezu (cihlová zeď, hlína, trubky, kanál, kořeny, kosti) | x0, x1, seed, face_z; pás jde smazat, zkrátit nebo přidat |
| `NeighbourSpot` | soused v okně / na balkoně / na střeše / na lešení | Model, Armed, Mode, Face, Phase2, Open Window; poloha = kde stojí |
| `BarricadeSpot` | barikáda, kterou sousedé staví první minutu | Kind (pytle / seno / panely), Models (kdo se za ní schová); poloha x |
| `StreetSign` | nápis: název obchodu, zastávka, transparent, cedule LHOTA, P na parkovišti… | Text (víc řádků), Font Px, Pixel Size (velikost písmen), Color, Outline; Plate = deska za textem (velikost, barva) |

   Marker (NeighbourSpot, BarricadeSpot) je v editoru vidět jako model souseda nebo žlutý kvádr se jménem. Ve hře z něj vznikne skutečný soused / barikáda
   s krytem a marker zmizí. Smazáním markeru zmizí soused nebo barikáda; Ctrl+D udělá další.
Přidání nové věci: Ctrl+D na existující uzel, tlačítka + Model / + Nápis v panelu Vesnice, nebo nový uzel daného typu. Ulož (Ctrl+S) a spusť hru (F5 nebo ▶ Hrát odtud).
U `Prop` vybíráš model ze seznamu (pole Model nabízí všechny soubory z `assets/models`).

Co v souboru **není** a řídí to dál kód: interiér Kájova domu a jeho zahrada se sousedním domem (x −18 … 0, objeví se až po úvodu), světla lamp,
nebe a pozadí, ambientní život (Ambient), odpadky (Litter), sousedé v příběhu (strýc Milan), hráč, vetřelci, život v bočních ulicích,
náves s obchodním domem (`village_green.gd`, `department_store.gd`), lešení (`scaffold.gd`) a aréna na náměstí (`Square`).

## Údržba z příkazové řádky
- `godot --headless --path . -- --organize-scenery` – totéž co tlačítko Uspořádat do složek (scéna nesmí být zrovna neuložená v editoru).
- `tools/fix_part1.py` a `tools/scenery_edit.py` upravují soubor skriptem (opravy z prohlídky); nové uzly přidávají na nejvyšší úroveň,
  po nich spusť `--organize-scenery`. Kroky v `fix_part1.py` jsou jednorázové (už jsou ve scéně), znovu je nespouštěj.

## Generování z kódu (šablona)
- `godot --headless --path . -- --bake-scenery` znovu vygeneruje `scenery.tscn` z `level.gd`. **Odmítne přepsat existující soubor** (jsou v něm tvoje úpravy).
  Přepsat ho jde jen s `--force`: `-- --bake-scenery --force`. Ruční úpravy jsou pak pryč, proto je dobré nejdřív commitnout.
- `-- --codeworld` spustí hru bez `scenery.tscn`, jen z kódu (pro porovnání).
- Změníš-li v `level.gd` rozmístění, ve hře se to neprojeví, dokud se scéna nepřegeneruje. Nové věci si raději dodělávej v editoru.
- Pokud `scenery.tscn` neobsahuje žádné markery (starý soubor), sousedé a barikády se generují z kódu jako dřív.

## Starý snapshot celého světa
`-- --bake` uloží celý svět do `scenes/world_baked.scn` (36 MB, v `.gitignore`), jen pro prohlížení; hra ho nenačítá. `-- --viewbaked=obrazek.png` ho vyfotí.
