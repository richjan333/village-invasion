# Úprava světa v editoru Godotu

Domy, stromy, ploty, lampy, auta a další kulisy jsou v `scenes/scenery.tscn` (malý textový soubor, jde commitovat). Hra ho načítá místo
generování těchto věcí z kódu, takže co v editoru změníš, je hned ve hře.

## Jak na to
1. `godot --editor --path .` a otevři `scenes/scenery.tscn`.
2. Každá kulisa je uzel typu `Prop` (skript `scripts/prop.gd`) s polem **Model** (název souboru z `assets/models/` bez `.glb`). Model se v editoru
   vykreslí sám. Klikni na něj ve 3D pohledu, přesuň, otoč, změň měřítko, smaž.
3. Přidání nové věci: Ctrl+D na existující `Prop`, nebo nový uzel `Prop` a do pole Model napsat název. Pole Outline / Shadow řídí obrys a stín.
4. Ulož (Ctrl+S) a spusť hru.

Pozor: Prop uvnitř domku (interiér) a vnějšek Kájova domu (zahrada, plot) v souboru nejsou, ty generuje dál kód. Stejně tak
zůstávají v kódu věci s logikou: sousedi, barikády, bedny a sutiny z druhé fáze, zbraň, žebřík, dveře, nápisy, billboardy, chodník,
kanalizace a podzemí, pozadí a obloha.

## Generování z kódu
- `godot --headless --path . -- --bake-scenery` znovu vygeneruje `scenery.tscn` z `level.gd`. **Odmítne přepsat existující soubor** (jsou v něm
  tvoje úpravy). Přepsat ho jde jen s `--force`, tedy: `-- --bake-scenery --force`.
- `-- --codeworld` spustí hru bez `scenery.tscn`, jen z kódu (pro porovnání).
- Změníš-li v `level.gd` rozmístění kulis, ve hře se to neprojeví, dokud se scéna nepřegeneruje (to smaže ruční úpravy). Nové věci
  si raději dodělávej v editoru.

## Starý snapshot celého světa
`-- --bake` uloží celý svět do `scenes/world_baked.scn` (36 MB, v `.gitignore`), jen pro prohlížení; hra ho nenačítá.
`-- --viewbaked=obrazek.png` ho vyfotí.

Poznámka: po přidání nové `class_name` skriptu nebo po update projektu spusť jednou `godot --headless --path . --import`.
