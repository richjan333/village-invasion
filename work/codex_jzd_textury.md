# Zadání pro Codex: textury pro JZD (střední modely)

Kontext: `docs/JZD_STREDNI_MODELY.md`. Hra Godot 4.7, stylizovaný „vinyl“ vzhled, matné povrchy, československé družstvo 80. let, noc.
Dosavadní dlaždicové textury vznikly tak, že jsi je vygeneroval nástrojem `image_gen`, surové obrázky uložil do `tools/tiles_raw/`
a skript `tools/make_tiles.py` z nich udělal bezešvé 512px textury v `assets/textures/world/` (viz commit 6602ca2 a `scripts/visual/tile_tex.gd`).

## Úkol
1. Vygeneruj (image_gen) surové textury, pohled kolmo na plochu, rovnoměrné světlo, bez stínů a perspektivy, matné, mírně stylizované
   (ne fotoreal), střední kontrast, aby zrno bylo vidět i v šeru:
   - `formwork_concrete` – betonová stěna silážního žlabu s otisky prken bednění, pár odštípnutých míst, šedá s okrovými skvrnami,
   - `whitewash_lime` – vápenná omítka kravína, bílošedá s mapami vlhkosti, prosvítající hrubá omítka, šmouhy,
   - `corrugated_metal` – vlnitý plech, světle šedý/zelenkavý s pruhy rzi (název je už v `STRUCTURED` v `make_tiles.py`),
   - `riveted_tank` – nýtovaný ocelový plech nádrže, natřený šedozeleně, rez kolem nýtů,
   - `yard_concrete_muck` – betonové panely dvora se spárami, blátem a slámou ve spárách.
2. Spusť `python3 tools/make_tiles.py <jméno …>` (u strukturovaných vzorů doplň jméno do `STRUCTURED`), zkontroluj seam score ~1.
3. Přidej presety do `scripts/visual/tile_tex.gd` (`PRESETS`: file, metres, amount – drž se měřítek podobných stávajícím)
   a do `scripts/visual/tile_classify.gd` pravidla pro JZD (x v rozsahu zóny JZD – najdi ho v `scripts/part2/part2.gd`, zóna `jzd`):
   podle barev, které používají `scripts/part2/zones/jzd_details.gd`, `jzd_depth.gd`, `jzd_props.gd` (beton žlabů, bílá kravína, plech kůlny, nádrž, dvůr).
   Pokud potřebuješ, zapoj i `scripts/visual/tile_array.gd` / `visual_style.gd` stejně jako u commitu 6602ca2.
4. Uprav test `tools/check_codex_art_tiles.gd` (nové očekávané presety) – spustit ho nemusíš, Godot ve tvém sandboxu nepoběží; Claude ho spustí.

## Pravidla
- Měň jen: `tools/tiles_raw/`, `tools/make_tiles.py`, `assets/textures/world/`, `scripts/visual/tile_tex.gd`, `scripts/visual/tile_classify.gd`,
  `scripts/visual/tile_array.gd`, `scripts/visual/visual_style.gd`, `tools/check_codex_art_tiles.gd`, `work/PRUBEH.md`.
- Barvu úrovně neměň (textura je dělená svým průměrem – zachovej to), part 1 a loď nesmí být zasaženy (test to hlídá).
- Žádný git commit.
- Do `work/PRUBEH.md` (sekce „Běží (pozadí)“) průběžně připisuj jeden řádek „Codex: …“ s tím, co právě děláš, a na konci výsledek
  (které textury, seam score, co je napojené). Ostatní řádky souboru neměň.
- Česky, stručně. Na konci shrnutí: soubory, presety, pravidla klasifikace, co má Claude ověřit ve hře.
