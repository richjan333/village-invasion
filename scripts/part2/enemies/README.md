# Jezdec a Vrták – integrace

`Enemy.setup("rider")` / `Enemy.setup("burrower")`, včetně běžného
`Spawner._spawn_at(kind, x)`. Oba jsou pozemní, v Z = 0, pivot na podlaze.
Používají společné `Enemy.take_damage`, smrt, Fx, recyklaci a Game.kills.

- Jezdec: 40 HP, varování 0,8 s, přímý nájezd 7,5 m/s do 14 m,
  jediný zásah za 18. Výška 0,9 m. Po minutí / zdi otáčka 0,6 s,
  pak 2,4 s odpočinek. Při varování a nájezdu chrání předek štít.
  Bok, zadek a samostatná zásahová plocha oka jsou zranitelné;
  během odpočinku i otáčky je zranitelné celé tělo.
- Vrták: 36 HP, hrbolek jede 3,8 m/s, zastaví vedle hráče a ukáže
  nepohyblivý kruh na 1 s. Výstup otevře 2s okno; výpad po 0,3 s
  zasáhne jednou za 12 do 1,65 m na obě strany. Pak zajede za 0,35 s.
  Pod zemí nemá vrstvu pro střely a ignoruje běžné poškození.
  Fyzické tělo stále stojí na skutečné podlaze: zajíždí pouze model.

Varování, prach, zemina, bzukot a pískot používají stávající Fx/Sfx;
nevznikají další zvukové soubory ani trvalé globální zvukové smyčky.
Purge `take_damage(9999)` stejně jako ve stávajících dev testech funguje i
na skrytého vrtáka a štít. Normální boj takto vysoké poškození nepoužívá.

## Modely

Pokud existuje `assets/models/rider.glb` nebo `burrower.glb`, načte se přes
`Art.model`; jinak se sestaví pojmenované BoxMesh/CylinderMesh díly.
GLB musí zachovat podlahový pivot, metry, +X dopředu, +Z ke kameře,
rozměry jezdce do výšky 0,9 m a přibližně stejné umístění oka.
Volitelné uzly `Wheel`, `Drill`, `Eye` se hledají i v hlubší hierarchii.
Uzel `Wheel` má pivot ve středu kola a otáčí se kolem lokální osy Z.
Oko jezdce má samostatný ray collider na (±0,33; 0,77; 0), mimo tělesnou
kapsli; zbraň tak nemusí měnit své API bez bodu zásahu.
Směr běžného zásahu štítu vychází z `Game.player` (současné API zásahu
nepředává střelce). Pro případné budoucí NPC střelce je vhodné toto API rozšířit.

## Ověření

```bash
export XDG_DATA_HOME=/tmp/p2-enemies-data
export XDG_CONFIG_HOME=/tmp/p2-enemies-cfg
godot --headless --path . -- --skipintro --ridertest
godot --headless --path . -- --skipintro --burrowertest
```

Testy kontrolují spawn přes Spawner, skutečné paprsky, štít/oko/bok,
skutečný skok a náraz, maximální dosah, náraz do překážky, opakování výstupů,
poškození vrtáku z obou stran i úhyb, stabilitu podlahy, smrt a jediné započtení.
Pro snímek obou placeholderů jednotlivě (vyžaduje funkční display):

```bash
godot --path . -- --skipintro --ridertest --enemy-preview --shot=/tmp/rider.png --shot-delay=3
godot --path . -- --skipintro --burrowertest --enemy-preview --shot=/tmp/burrower.png --shot-delay=3
```

Encounter data zón vlastní jejich autoři. Zdejší les je zatím stub bez střetů;
po doplnění má vlny používat `burrower` místo `drone`. Zóny se touto změnou neupravují.

## Výsledky ověření (2026-10-17, Godot 4.7.2)

- Import: návratový kód 0, bez chyb parsování. Sandbox hlásí zákaz síťových
  socketů editoru (`ERR_CANT_CREATE`), import tím nebyl přerušen.
- `ridertest`, `burrowertest`, `part2test`, `navtest`, `covertest`,
  `barricadetest`, `arenatest`, `gagtest`: OK/PASS, návratový kód 0.
- `crowdtest`: první běh selhal na náhodné reakci jediného člověka u exploze;
  opakování OK, kód 0. Stávající `_on_shock` volí pád s pravděpodobností 65 %,
  zbývajících 35 % je úkryt nebo klopýtnutí, zatímco test požaduje alespoň jeden pád.
- Logy starších testů nav/barricade/arena obsahují také hlášky o úklidu
  resources/RID a uvolněných lambda captures. Nové dva testy tyto chyby nehlásí.
- Pokus o `--part2=industry --shot=/tmp/p2-industry.png --shot-delay=3`
  skončil na nedostupném X11/Wayland display. Ruční vizuální a poslechová
  kontrola ani měření draw calls nebyly v sandboxu možné.
