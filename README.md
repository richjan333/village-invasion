# Soumrak nad vesnicí – level 1 (vertical slice)

3D platformová střílečka z boku (2.5D) ve stylu cassette punku 80. let.
Obtloustlý hrdina v brýlích vstane z postele, ozvou se sirény, vezme dědovu flintu
a probije se vesnicí až k bráně. Vesničané se brání (okna, barikády), roboti
se spawnují bez konce mimo obrazovku. Cíl není všechny postřílet, ale dojít na konec.

Engine: Godot 4.7 · modely z Blenderu (skript) · zvuky a hudba syntetizované Pythonem.

## Spuštění
    godot --path .            # hra
    godot --path . -- --skipintro     # bez úvodní scény

## Ovládání
| | klávesnice + myš | gamepad |
|---|---|---|
| pohyb | A/D, šipky | levá páka |
| skok | mezerník / W | A |
| krčení (kryt) | S | B |
| míření | myš | pravá páka |
| střelba | levé tlačítko | RT / RB |
| přebití | R | X |
| restart po konci | Enter | |
| konec | Esc | |

Krčení za barikádou (pytle s pískem, prkna) tě chrání před střelami a pomalu léčí.
Roboti: **běžec** (zblízka), **těžký** (pomalý, salvy), **dron** (létá, střílí shora).

## Struktura
- `scripts/` – hra (`main.gd` zapojení, `level.gd` svět, `player.gd`, `enemy.gd`, `npc.gd`, `spawner.gd`, `hud.gd`, …)
- `shaders/` – toon + obrys, CRT překryv
- `assets/models/*.glb` – generuje `tools/make_assets.py`
- `assets/audio/*.wav` – generuje `tools/make_audio.py`

## Znovu vygenerovat assety
    blender -b --python tools/make_assets.py
    python3 tools/make_audio.py
    godot --headless --path . --import

## Testy a vývojové přepínače (za `--`)
    godot --headless --path . -- --selftest            # základní kontroly
    godot --headless --path . -- --introtest           # úvod, sebrání flinty
    godot --headless --fixed-fps 60 --path . -- --autoplay   # bot projde level a vypíše výsledek
    godot --path . -- --skipintro --shot=out.png --shot-x=120 --shot-delay=1.5
      (--shot-spawn=runner,heavy,drone  --shot-fire  --shot-win)
