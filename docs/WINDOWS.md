# Spuštění pod Windows

**Testeři:** stačí ZIP s hotovou hrou (`Invaze.exe` + `Invaze.pck`), Godot není potřeba – návod je v [PRO_TESTERY.txt](PRO_TESTERY.txt).
ZIP se vyrábí na Linuxu skriptem `tools/export_windows.sh` (větev `testing-C1` a novější).

Níže je postup pro spuštění **z projektu** (vývoj): hra běží přímo v Godotu, nic se nekompiluje ani neinstaluje.

## Co je potřeba
- **Windows 10 / 11, 64bit.**
- **Grafika s podporou Vulkanu nebo DirectX 12** (zhruba GeForce GTX 900 / Radeon RX 400 / Intel UHD 600 a novější). Starší grafika: viz Problémy.
- **Git** (https://git-scm.com/download/win), nebo stáhnout ZIP přímo z GitHubu (zelené tlačítko *Code → Download ZIP*).
- **Godot 4.7.x – Windows 64-bit, standardní verze (ne .NET)**: https://godotengine.org/download/windows/
  (soubor `Godot_v4.7.x-stable_win64.exe.zip`).
- Asi **3 GB místa** (projekt + importované assety).

## Krok za krokem
1. **Stáhni projekt.** V PowerShellu nebo Git Bash:
   ```
   git clone --branch testing-v4 https://github.com/richjan333/village-invasion.git
   ```
   (nebo rozbal ZIP větve `testing-v4`).
2. **Rozbal Godot** do složky `village-invasion` (vedle `project.godot`), nebo do složky nad ní.
   V ZIPu jsou dva soubory: `Godot_v4.7.x-stable_win64.exe` a `Godot_v4.7.x-stable_win64_console.exe` – nech oba.
3. **Spusť `spustit_windows.bat`** (dvojklik).
   - Při **prvním spuštění** Godot naimportuje modely, textury a zvuky. Trvá to **pár minut** (na SSD asi 2 min, na pomalém disku déle) a vidíš průběh v černém okně. Dělá se jen jednou.
   - Během importu se v okně objeví několik červených řádků `SCRIPT ERROR … kaja_rig.glb` / `Failed to compile depended scripts` – to je v pořádku (skripty se načtou dřív než modely), po importu zmizí.
   - Pak se otevře hlavní menu hry.
4. Windows může při prvním spuštění Godotu ukázat *„Systém Windows ochránil váš počítač“* – klikni *Další informace → Přesto spustit* (Godot není podepsaný).

## Spuštění na konkrétním místě
Z příkazové řádky ve složce projektu:
```
spustit_windows.bat -- --start=let
```
Místa: `dum ulice rodinne sidliste stara tuzex sidliste2 okraj namesti uv za-uv prumysl pole les jzd bozenka zetor les3 pole3 letiste vez hangar let talir mustek`
(`-- --start=list` je vypíše). `-- --skipintro` přeskočí úvodní scénu.

## Bez skriptu (ručně)
Když máš Godot jinde, nastav cestu do proměnné `GODOT`, nebo spusť ručně:
```
Godot_v4.7.x-stable_win64_console.exe --headless --path . --import     (jen poprvé)
Godot_v4.7.x-stable_win64.exe --path .
```
Případně otevři Godot, *Import → vyber project.godot → Upravit*, a hru pusť klávesou **F5**.

## Ovládání
Klávesnice + myš nebo gamepad, tabulka je v [README.md](../README.md#ovládání).

## Problémy
- **„Nenašel jsem Godot 4.7“** – Godot není ve složce projektu ani nad ní. Rozbal ho tam, nebo nastav proměnnou prostředí `GODOT` na celou cestu k `.exe`.
- **Černé okno se zavře / chyba Vulkanu** – stará grafika nebo ovladač. Aktualizuj ovladače; jinak zkus:
  `spustit_windows.bat --rendering-method gl_compatibility` (jednodušší vykreslování, horší vzhled).
- **Hra hlásí chybějící soubory po aktualizaci** – smaž složku `.godot` ve složce projektu a spusť skript znovu (import proběhne znovu).
- **Pomalé** – v menu *Nastavení* sniž kvalitu; běží i na integrované grafice, ale plynule až na samostatné.
- **Uložené hry a nastavení** jsou v `%APPDATA%\Godot\app_userdata\Invaze nad Lhotou (ČSSR 1984)\`.
