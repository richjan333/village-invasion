# Úprava světa v editoru Godotu

Hra staví level z kódu (`scripts/level.gd`), takže ve výchozím stavu v editoru žádné domy nevidíš. Aby šlo svět otevřít a upravovat:

1. `godot --headless --path . -- --bake` (trvá pár sekund) uloží celý svět včetně oblohy a světel do `scenes/world_baked.scn`
   (17 700 uzlů, 36 MB, proto je soubor v `.gitignore` a generuje se lokálně).
2. Otevři projekt v editoru (`godot --editor --path .`), v souborech otevři `scenes/world_baked.scn` (první načtení trvá).
   Každý dům, plot, strom, nápis, lampa a soused je uzel pod `World/Level`. Kamera `PreviewCamera` stojí u x = 60.
3. Rychlá kontrola bez editoru: `godot --path . -- --viewbaked=obrazek.png` načte zapečenou scénu a uloží snímek.

Poznámky:
- Upravená zapečená scéna je jen snapshot. Hra ji nenačítá, pořád si staví level z kódu. Co v editoru doladíš, je potřeba přenést do `level.gd`
  (nebo mi řekni, ať změnu přepíšu, nebo ať hra začne načítat zapečenou scénu místo kódu).
- Po změně kódu levelu nebo modelů spusť bake znovu.
- Zapečená scéna nemá CRT filtr a barevné úpravy z hry (ty jsou v `main.gd`), takže vypadá trochu jinak než ve hře.
