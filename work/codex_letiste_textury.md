# Zadání pro Codex: textury letiště (část 3, route x 2590–2800)

Stejný postup jako u JZD a průmyslu (`work/codex_jzd_textury.md`, `work/codex_prumysl_textury.md`): barvy kvádrů z `scripts/part3/zones/zone_letiste.gd`
klasifikuj v `scripts/visual/tile_classify.gd` na textury (blok s `LETISTE_X0 = 2590.0`, `LETISTE_X1 = 2800.0`, před obecnými pravidly, jako JZD/průmysl).
POZOR: klasifikátor dostává **world x**; část 3 leží v rámci B: world x = route x + 1200 (Part2.FRAME_B_X 1000 + Part2.FIELD_EXTRA 200), tedy world 3790–4000.
Ověř si to v `scripts/part2/part2_kit.gd` (`box()` volá `TileClassify.classify(color, size, pos.x)` – zjisti, zda je `pos` v souřadnicích rámce, nebo světa, a podle toho nastav rozsah).

## Mapování (použij EXISTUJÍCÍ textury, nové negeneruj, pokud nebude nutné)
- `Color("8f9a96")` stěny hangáru, `Color("6d7774")` pilastry a střecha → `corrugated_metal`
- `Color("93a39d")`, `Color("6a7771")`, `Color("7d8b86")` pásy a křídla vrat hangáru → `painted_sheet`
- `Color("8d8f88")` (CONCRETE) beton plochy a patek → `concrete`
- `Color("777a74")` podlaha hangáru → `factory_floor`
- barvy budov věže, dílny a odpočívadla: najdi je v `zone_letiste.gd` (`_tower`, `_office`, `_rooms`, `_gate`) – omítky na `plaster` / `damp_plaster`, prkna na `barn_boards`, plech na `corrugated_metal`.
Nevýrazné drobnosti (pruhy, značení, lampy, nápisy) neklasifikuj.

## Pravidla
- Měň jen `scripts/visual/tile_classify.gd` a `tools/check_codex_art_tiles.gd` (doplň očekávané presety) a `work/PRUBEH.md` (jeden řádek „Codex letiště: …“).
- Žádný git, česky, stručně. Na konci: které barvy → které presety, a co má Claude ověřit snímkem.
