# Zadání pro Codex: textury pro Vraní paseku (strašidelná mýtina v nočním lese, 2. část)

Kontext: `scripts/part2/zones/crow_clearing.gd` (třída `CrowClearing`, route x 1628–1704). Hra Godot 4.7, stylizovaný „vinyl“ vzhled,
matné povrchy, Československo 80. let, noc, bouřka a mlha. Kulisy jsou z kvádrů `Part2Kit.box` a dnes jsou jednobarevné:
opuštěná hájovna (omítka `PLASTER` a39c8a, vlhká omítka `DAMP` 7a7466, šindel `SHINGLE` 34302c, prkna `PLANK` 4a3e32 a jejich
zesvětlené/ztmavené varianty), rozbitý laťkový plot (PLANK), studna (kámen 5e5a52), dřevěné kříže (PLANK ztmavené), cedule (3a3025, 2f4a34).
Dosavadní dlaždicové textury vznikly tak, že jsi je vygeneroval nástrojem `image_gen`, surové obrázky uložil do `tools/tiles_raw/`
a skript `tools/make_tiles.py` z nich udělal bezešvé 512px textury v `assets/textures/world/` (viz `work/codex_jzd_textury.md`, který
jsi úspěšně dokončil – postup je stejný).

## Úkol
1. Vygeneruj (image_gen) surové textury, pohled kolmo na plochu, rovnoměrné světlo, bez stínů a perspektivy, matné, mírně stylizované
   (ne fotoreal), střední kontrast, aby zrno bylo vidět i v nočním šeru:
   - `lodge_plaster_decay` – stará vápenná omítka hájovny: šedobéžová, opadané kusy s prosvítajícími cihlami, mapy vlhkosti, mech dole,
   - `old_shingles` – tmavý dřevěný šindel střechy, řady šupin, místy chybějící, mech a lišejník,
   - `weathered_planks` – zvětralá šedohnědá prkna (svislá), praskliny, hlavičky hřebíků, tmavé spáry,
   - `field_stone_wall` – kamenná zídka studny z nepravidelných polních kamenů, šedé s mechem ve spárách.
2. Spusť `python3 tools/make_tiles.py <jméno …>` (u strukturovaných vzorů – šindel, prkna, kámen – doplň jméno do `STRUCTURED`),
   zkontroluj seam score ~1.
3. Přidej presety do `scripts/visual/tile_tex.gd` (`PRESETS`: file, metres, amount – měřítka podobná stávajícím) a do
   `scripts/visual/tile_classify.gd` pravidla pro Vraní paseku: route x v rozsahu 1622–1710 (pozor, `classify` dostává x pozice kvádru
   v souřadnicích zóny = route x), podle barev výše (a jejich odstínů ±0,1 – v kódu jsou `lightened/darkened`). Nic mimo tento rozsah se
   nesmí změnit.
4. Uprav test `tools/check_codex_art_tiles.gd` (nové očekávané presety). Spustit ho nemusíš (Godot v sandboxu nepoběží), Claude ho spustí.

## Pravidla
- Měň jen: `tools/tiles_raw/`, `tools/make_tiles.py`, `assets/textures/world/`, `scripts/visual/tile_tex.gd`, `scripts/visual/tile_classify.gd`,
  `scripts/visual/tile_array.gd`, `scripts/visual/visual_style.gd`, `tools/check_codex_art_tiles.gd`, `work/PRUBEH.md`.
- Barvu úrovně neměň (textura je dělená svým průměrem – zachovej to). Část 1, loď a ostatní zóny nesmí být zasaženy (test to hlídá).
- Žádný git commit.
- Do `work/PRUBEH.md` (sekce „Běží (pozadí)“) připiš jeden řádek „Codex paseka: …“ s tím, co děláš, a na konci výsledek. Ostatní řádky neměň.
- Česky, stručně. Na konci shrnutí: soubory, presety, pravidla klasifikace, co má Claude ověřit ve hře.
