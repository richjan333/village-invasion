# Invaze nad Lhotou (ČSSR 1984) – level 1 (vertical slice)

Větev `testing-f3` integruje grafická vylepšení do hratelného základu `testing-f2`. Přehled změn, ověření a spuštění: [docs/GRAPHICS_F3.md](docs/GRAPHICS_F3.md).

Průběžný úplný seznam připomínek z hraní a ověření oprav: [docs/PLAYTEST_FIXES.md](docs/PLAYTEST_FIXES.md).

3D platformová střílečka z boku (2.5D). Československo, rok 1984: obtloustlý Kája (Karel) s walkmanem
a brýlemi se probudí v rodinném domku, z rozhlasu houká siréna civilní obrany. Podívá se z okna,
proběhne třípatrový dům (přízemí, patro, půda) a hledá dědovu brokovnici, potká strýce Milana
a probije se obcí Lhota až k tabuli „Konec obce“. Sousedé se brání z oken a za barikádami, roboti
a vetřelci se spawnují bez konce mimo obrazovku. Cíl není všechny postřílet, ale dojít na konec.

Dobová výbava: monoskop v televizích, sektorový nábytek a koberec na zdi, Škoda 120 a Trabant,
potraviny/hospoda/Tuzex, autobusová zastávka, transparenty (Spartakiáda), panelákové sídliště
a chladicí věž na obzoru, syntezátorový pop a siréna civilní obrany.

Engine: Godot 4.7 · modely z Blenderu (skript) · zvuky a hudba syntetizované Pythonem.

**Kája:** výchozí herní postava nyní používá texturovaný model a kostru z Tripo,
včetně opraveného úchopu obou zbraní. Používá ji hlavní hra, úvod i druhá část.
Zapojení, testy a původ assetů: [docs/TRIPO_KAJA.md](docs/TRIPO_KAJA.md).
Předání pro další práci: [docs/CLAUDE_KAJA_TRIPO_HANDOFF.md](docs/CLAUDE_KAJA_TRIPO_HANDOFF.md).
Vývojové porovnání s původním tělem: `godot --path . -- --legacy-hero`.

## Spuštění
**Windows:** stáhni Godot 4.7.x, rozbal ho do složky projektu a spusť `spustit_windows.bat` – podrobně v [docs/WINDOWS.md](docs/WINDOWS.md).

Linux / vývoj:

    godot --path .            # hlavní menu (Pokračovat, Nová hra, Načíst, Nastavení, Konec); vývojové přepínače za `--` menu přeskočí a hra začne rovnou
    godot --path . -- --skipintro     # bez úvodní scény
    godot --path . -- --start=<část>  # start na začátku části hry (dum ulice rodinne sidliste stara tuzex sidliste2 okraj namesti uv za-uv prumysl pole les jzd bozenka zetor les3 pole3 letiste vez hangar let; `--start=list` je vypíše)

## Ovládání
| | klávesnice + myš | gamepad |
|---|---|---|
| pohyb | A/D, šipky | levá páka |
| skok | mezerník / W | A |
| krčení | S | B |
| použít / prohledat (E) | E | Y |
| krýt se za barikádou | C / E (u barikády) | Y / LB |
| míření | myš | pravá páka |
| střelba | levé tlačítko | RT / RB |
| přebití | R | X |
| restart po konci | Enter | |
| pauza a menu (uložit, načíst, nastavení, konec) | Esc | Start |

Klávesy a tlačítka myši se dají přenastavit v Nastavení → Ovládání. Ukládání, menu a nastavení: [docs/SAVE_MENU.md](docs/SAVE_MENU.md).

Aktivní krytí: u barikády (pytle, prkna, betonové panely, balíky slámy) stiskni C – hrdina se přilepí ke krytu, je chráněn před střelami a pomalu se léčí. Střelba ho vykloní nad kryt (na chvíli je zranitelný), C + směr = přeběh k dalšímu krytu, C nebo skok = opustit kryt.
Barikády stavějí sousedé z krámů (kola, trámy, prkna, pletivo, kolečko, trpaslík…) během první minuty.
Rodinné domy (2–3 patra): u dveří E = vejít dovnitř, po 5 s jsi uzdravený (jednou na dům). Sousedé na vás volají hlášky (bubliny), za barikádou jsou v bezpečí a střely do ní tříští trosky.
Roboti: **běžec** (zblízka), **těžký** (pomalý, salvy), **dron** (létá, střílí shora).

## Struktura
- `scripts/` – hra (`main.gd` zapojení, `story.gd` úvod a interakce (E), `phases.gd` časové fáze, `window_view.gd` pohled z okna, `level.gd` svět, `player.gd`, `enemy.gd`, `npc.gd`, `spawner.gd`, `hud.gd`, …)
- `shaders/` – toon + obrys, CRT překryv
- `assets/models/*.glb` – generuje `tools/make_assets.py`
- `assets/audio/*.wav` – generuje `tools/make_audio.py`

## Galerie modelů (vývoj)
    godot --path . res://scenes/gallery.tscn -- --row=2 --cx=4 --dist=11 --shot=out.png
      (řádky 0–6: postavy, rekvizity, domy, stromy/lampy, auta, nábytek, ložnice; --cx/--dist = střed a vzdálenost kamery)

## Postavy a auta (modelované, ne skládané)
    blender -b --python tools/make_characters.py            # hrdina, strejda Milan, sousedé, vetřelci (nebo jen vybrané: -- hero milan)
    blender -b --python tools/make_cars.py                  # Škoda 120 + Trabant
Pomocná knihovna `tools/charlib.py` (loft, vymodelovaná hlava, vlasy); textury látek jsou procedurální (`shaders/fabric.gdshader`,
vzor se čte z názvu materiálu – žádné obrázky). Postavy v galerii: `gallery.tscn -- --row=15`.

## Znovu vygenerovat assety
    blender -b --python tools/make_assets.py [-- model1 model2]   # jen vybrané modely (jinak se přegenerují všechny)
    python3 tools/make_audio.py
    godot --headless --path . --import

## Testy a vývojové přepínače (za `--`)
    godot --headless --path . -- --selftest            # základní kontroly
    godot --headless --path . -- --skipintro --hometest   # vstup do rodinného domu a uzdravení
    godot --headless --path . -- --introtest           # úvod v domě (okno, hledání flinty, půda, dveře, Milan)
    godot --headless --path . -- --skipintro --phasetest   # fázový systém (1. minuta vs. barikády)
      (--phase2 = rovnou fáze 2; autoplay, selftest a --shot-cover ji zapínají samy)
    godot --headless --fixed-fps 60 --path . -- --autoplay   # bot projde level a vypíše výsledek
    godot --path . -- --skipintro --shot=out.png --shot-x=120 --shot-delay=1.5
      (--shot-spawn=runner,heavy,drone  --shot-fire  --shot-cover  --shot-win  --shot-dist=8  --shot-height=-1)
      (--shot-ui [--shot-ui-radio] = všechny druhy textu na obrazovce najednou, pro ladění HUD)
