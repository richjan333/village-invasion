## Chyby

- **`scripts/part2/part2.gd:163`** — plán v bodě 1 nastavuje `level_max_x = world_x(MAX_X)`, ale kód při otevřené části 3 používá `MAX_X3`. Tato větev musí zůstat zachována, jinak se po otevření části 3 zkrátí hranice levelu.
- **`scripts/part2/zones/zone_fields.gd:47`** — encounter na `1492` je už v route souřadnicích. Návrh jej převádí přes `Part2.route_of(1492)`, ale tato funkce v daném rozsahu vrací vstup beze změny (`scripts/part2/part2.gd:147–152`); novou deformaci pole neobrací. Je třeba jednoznačně určit, zda se zadává route X, nebo fyzické X, a podle toho použít správný převod.
- **`scripts/part2/part2.gd:83–98`** — les 3 se staví zvláštní větví před obecnou větví `Shift_<id>`. Seznam migrace říká posunout i `les3`, ale neříká, jak ho aplikovat na tuto zvláštní větev; pouhé rozšíření obecné podmínky ho mine.

## Co chybí

- Migrační inventář fyzických souřadnic není úplný. Například testy používají `x - FRAME_B_X` jako fyzické X lesa v [part3_tests.gd:211](</mnt/disk3/ai/projekty/richard-fields/scripts/part3/part3_tests.gd:211>) a [pond_probe.gd:39](</mnt/disk3/ai/projekty/richard-fields/scripts/dev/pond_probe.gd:39>); plán uvádí jejich úpravu, ale chybí pravidlo pro další přímé odečty a kontrola všech spotřebitelů fyzického X.
- U `animals.gd:639` plán žádá jen „ověřit“ převod přes `phys_x`; není stanoveno, zda po nové mapě zůstává správná i výška terénu a pohyb zvířat.
- Chybí přesná specifikace nové inverze `route_x` včetně hranice rámce B a chování při `part3_open`; pouhý odkaz na stejnou strukturu jako `route_of` tyto režimy nepokrývá.

## Verdikt

**NESCHVALUJI** v této podobě. Před implementací doplňte správné zachování `MAX_X3`, převod encounterů mezi route a fyzickým X a konkrétní posun větve `les3`. Prohlédl jsem plán i zdrojové soubory; nic jsem neupravoval.