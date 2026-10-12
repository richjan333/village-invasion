# Úprava světa v editoru Godotu

Celý statický svět je v `scenes/scenery.tscn` (textový soubor, jde commitovat). Hra ho načítá místo generování z kódu: co v editoru změníš, je hned ve hře.

## Jak na to
1. `godot --editor --path .` a otevři `scenes/scenery.tscn` (po přidání nového skriptu s `class_name` nejdřív jednou `godot --headless --path . --import`).
2. Uzly ve scéně (všechny jsou `@tool`, takže se v editoru kreslí samy):

| Uzel | Co to je | Co v něm měníš |
|---|---|---|
| `Prop` | dům, strom, plot, lampa, auto… (model z `assets/models`) | Model, Outline, Shadow; přesun / otočení / měřítko |
| `ParkedCar` (je to Prop) | zaparkované auto, které je zároveň kryt | Model, `cover_half` (půl délky krytu) |
| `Block` | kvádr nebo válec: silnice, chodník, obrubník, trávník, dlažba, sloup, lavička… | Shape, Size, Color, Look (Toon / Pattern / Soil / Shiny) a jeho parametry |
| `Solid` | neviditelný kolider (hráč, vetřelci i střely se o něj zastaví) | Size |
| `Underground` | pás podzemního řezu (cihlová zeď, hlína, trubky, kanál, kořeny, kosti) | x0, x1, seed, face_z; pás jde smazat, zkrátit nebo přidat |
| `NeighbourSpot` | soused v okně / na balkoně / na střeše / na lešení | Model, Armed, Mode, Face, Phase2, Open Window; poloha = kde stojí |
| `BarricadeSpot` | barikáda, kterou sousedé staví první minutu | Kind (pytle / seno / panely), Models (kdo se za ní schová); poloha x |

   Marker (NeighbourSpot, BarricadeSpot) je v editoru vidět jako model souseda nebo žlutý kvádr se jménem. Ve hře z něj vznikne skutečný soused / barikáda
   s krytem a marker zmizí. Smazáním markeru zmizí soused nebo barikáda; Ctrl+D udělá další.
3. Přidání nové věci: Ctrl+D na existující uzel, nebo nový uzel daného typu. Ulož (Ctrl+S) a spusť hru.

Co v souboru **není** a řídí to dál kód: interiér Kájova domu, nápisy (Label3D), světla lamp, nebe a pozadí, ambientní život (Ambient), odpadky (Litter),
cedule (Signage), sousedé v příběhu (strýc Milan), hráč, vetřelci, aréna na náměstí (`Square`: kryt a nábytek se generují v kódu).

## Generování z kódu (šablona)
- `godot --headless --path . -- --bake-scenery` znovu vygeneruje `scenery.tscn` z `level.gd`. **Odmítne přepsat existující soubor** (jsou v něm tvoje úpravy).
  Přepsat ho jde jen s `--force`: `-- --bake-scenery --force`. Ruční úpravy jsou pak pryč, proto je dobré nejdřív commitnout.
- `-- --codeworld` spustí hru bez `scenery.tscn`, jen z kódu (pro porovnání).
- Změníš-li v `level.gd` rozmístění, ve hře se to neprojeví, dokud se scéna nepřegeneruje. Nové věci si raději dodělávej v editoru.
- Pokud `scenery.tscn` neobsahuje žádné markery (starý soubor), sousedé a barikády se generují z kódu jako dřív.

## Starý snapshot celého světa
`-- --bake` uloží celý svět do `scenes/world_baked.scn` (36 MB, v `.gitignore`), jen pro prohlížení; hra ho nenačítá. `-- --viewbaked=obrazek.png` ho vyfotí.
