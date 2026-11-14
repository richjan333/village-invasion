# PLAN v2: delší pole + stodoly (oprava po prvním posudku Codexu: NESCHVALUJI, chyběla migrační specifikace)

Repo/worktree: /mnt/disk3/ai/projekty/richard-fields (větev fields-barns z testing-v2, Godot 4.7). Čti scripts/part2/part2.gd (phys_x, route_of, world_x, route_x, set_frame_b, _build_fields, _trim_fields, build), zones/zone_fields.gd, fields_*.gd, nature.gd, nature_dressing.gd, camera_rig.gd:199, main.gd:2289-2305, part4_story.gd:166, part3 (zone_les3.gd, part3_tests.gd:211).

## Princip: souřadnice builderů se NEMĚNÍ, posune se jen svět
Zavádí se jediná nová veličina FIELD_EXTRA = E (200 m) a funkce `field_shift(r)` (route -> posun světa po natažení):
- r < 1485: 0; 1485 <= r < 1548: (r-1485) * E/63 (rovnoměrné natažení); r >= 1548: E.
- `world_x(r)` = (dnešní výraz) + field_shift(r) pro r >= JUNCTION_X; `route_x(wx)` je přesná inverze (stejná struktura jako route_of; neostré hranice ošetřit round-trip testem na 1485, 1548, 2240, 2400, 2720 a 5140).
- `phys_x/route_of` zůstávají beze změny = souřadnice builderů lesa 3 (zone_les3, nature.forest3, forest_run, p3_details se NEMĚNÍ).
- Do stejného vzoru `Shift_<id>` jako dnes pro x >= 2400: zóny se zónovým x0 >= 1548 (forest, jzd, zetor, les3, pole3, letiste, ...) se staví do uzlu s position.x = E (a pro >= 2400 navíc P3_EXTRA, jako dnes). Builder dostává stejné x0/x1 jako dnes.
- Natažený úsek 63 route metrů odpovídá 263 fyzickým (4,17x); gameplay zde nepoužívá route délky (kryty a encounters se zadávají fyzicky přes route_of: stejný vzor jako `Part2.route_of(2668.0)` v zone_les3.encounters).
- Nová geometrie prodloužení pole: nový builder ve frame B v builder souřadnicích 1548..1548+E (ne ořezávaný; kryty po 14 m fyzicky, např. COVER_B_X), terén `Nature.terrain` s lokálně vynucenou rovinou do 6 m od obou švů (aby navazoval na pole před a na les za); hluboké pozadí `fields_depth.build` pro rozšířený rozsah.

## Migrační seznam (co se musí upravit, ověřit)
1. part2.gd: ZONES (x0/x1 zůstávají, route čísla se nemění), `world_x`, `route_x`, `build()` (Shift_ uzly i pro zóny po poli), `set_frame_b` (level_max_x = world_x(MAX_X)), `_build_fields` (cover spany ve fyzických souřadnicích: `x + FRAME_B_X`, ne world_x!; `GroundScatter.add(b,"fields",...)` pro rozšířený rozsah).
2. main.gd:2293 `Game.level_max_x != Part2.MAX_X + FRAME_B_X` -> `Part2.world_x(Part2.MAX_X)`; camera_rig.gd:199 beze změny (jen přičítá FRAME_B_X při otočce v junction); part4_story.gd:166 `world.position.x = FRAME_B_X + P3_EXTRA` -> + field_shift(2400); part3_tests.gd:211 (rx = x - FRAME_B_X je fyzické x lesa) -> odečíst i E; dev/pond_probe.gd stejně.
3. animals.gd: místa s `_ground(rx…)` a `Part2.phys_x(rx) if forest3`: ověřit; spawny přes world_x jsou v pořádku.
4. beams.gd `_slot_route_x`, birds.gd, dust.gd, fires.gd, hero_light.gd, ambience.gd, hud.gd: čtou route_x(player) -> po úpravě route_x jsou správně.
5. fields encounters: x 1378 (frame A, route = svět) beze změny; x 1492 -> `Part2.route_of(1492.0)`... POZOR: v nataženém úseku route_x != fyzické x, proto encounters ve frame B zadávat přes pomocnou `Part2.route_at_phys_b(px)`; přidat 2 nové encounters (stodoly, garáž na kombajn).
6. Testy: round-trip world_x/route_x (hranice), --turntest (hlídá úsek/orbit), part2_walktest přes celé pole bez zaseknutí, part3/part4 testy (part3_tests, part4_tests), --audit-overlap, --audit-look, draw cally před/po, přejezd Zetoru a lesa 3.

## Stodoly (nový soubor scripts/part2/zones/fields_barns.gd, batchované boxy + MultiMesh)
Seník (otevřený přístřešek, plechová střecha, stoh, balíky), velká garáž na kombajn (hala ~14x8 m, vrata dokořán, kombajn uvnitř, sudy, žebřík, olejové skvrny), 1-2 dřevěná stavení (stodola 12x7 m, deskování s mezerami, vrata, štít, kamenná podezdívka, dřevník, žlab, studna, plot). Hustota detailů jako část 1: v každém záběru u stavby aspoň 15-20 drobných rekvizit v pásu před silnicí. Tripo jen stodola jako velký objekt (až po schválení plánu, přes flock /tmp/richard-heavy.lock). Draw cally: nárůst po stavbě max +40 v celém úseku (MultiMesh, merge_static), trojúhelníky přes `--audit-look`.

## Postup (sériově, malé commity ve větvi fields-barns)
0 audit před (snímky 07 pole a 10 Zetor, --audit-look, --audit-overlap, draw cally, Haiku popis). 1 FIELD_EXTRA mapování + testy bez nového obsahu. 2 prodloužené pole (kryty, terén, rozptyl, stohy, plot, sloupy, encounters). 3 seník, garáž na kombajn, stodoly. 4 navázání Zetoru. 5 audit po + hodnocení Claude/Codex/Haiku + Codex review po malých commitech. 6 merge do testing-v2 až po Richově souhlasu (CLAUDE.md zakazuje merge/push bez něj).

## Otázky ke kontrole
Je nový návrh bezpečný? Co ještě bere route x jako fyzické (jmenovitě, soubor:řádek)? Je to lepší než vložit E do route číslování? Verdikt SCHVALUJI / S PODMÍNKAMI / NESCHVALUJI.

## DODATEK v3 (rozhodnutí po druhém posudku Codexu, která doplňují chybějící specifikaci)
- level_max_x zůstává `world_x(MAX_X3 if part3_open else MAX_X)`; main.gd:2293 kontroluje `Part2.world_x(Part2.MAX_X)`.
- Encounters v nataženém úseku: zadávají se jako route x z pomocné funkce `ZoneFields.ext_route(p)` = 1485 + (p-1485)*63/(63+E) pro fyzické p v 1485..1548+E; encounter 1492 se přepíše na `ext_route(1492.0 + 0)` tj. beze změny fyzického místa. `route_of` se nemění (platí jen pro les 3).
- Les 3 (zvláštní větev v build()): builder dostává stejné fyzické souřadnice, ale celý se přidá do uzlu `Shift_les3_field` s position.x = E; obecné Shift_ větve (zetor, pole3, letiste) dostanou position.x = E + P3_EXTRA tam, kde to dnes platí jen P3_EXTRA, a E tam, kde dnes posun není (forest, jzd, zetor).
- route_x(wx): u = wx - FRAME_B_X; nejdřív odečíst field_shift (inverzí po úsecích: u < 1485 beze změny; 1485..1548+E odmapovat zpět na 1485..1548; u >= 1548+E: u-E), potom použít dnešní route_of. Round-trip test world_x(route_x(w)) a route_x(world_x(r)) na hranicích 1485, 1548, 1548+E, 1952, 2240, 2400, 2720, 2804 a s part3_open = true i false.
- Fyzické odečty `x - FRAME_B_X` v kódu: grep celého repa a každý nález zařadit (route vs fyzické vs svět) do tabulky v docs; part3_tests.gd:211 a dev/pond_probe.gd:39 odečtou i field_shift(2400).
- animals.gd: terén lesa 3 se počítá z fyzické x přes phys_x (beze změny), zvířata před lesem počítají z route x (pole, les 1) a terén je spojitá funkce, takže se po posunu nic nemění; test: spawny zvířat v lese 1 a lese 3 se vykreslí (snímek).
