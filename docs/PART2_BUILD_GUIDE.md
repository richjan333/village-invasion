# Tajemství zmizelých krav – jak se staví zóna (příručka pro agenty)

Stav: základ je hotový (`scripts/part2/`). Příběh: `DESIGN_part2_dukazy_pribeh.md`, technika: `DESIGN_part2_codex.md` (příběh v něm o dohodě je neplatný).
Hra je 2.5D boční pohled: hrdina chodí po **x** (doprava), rovina hrdiny je **z = 0**, kamera je na +z (vzdálenost ~17 m, FOV 52°, v rovině hrdiny je vidět asi ±13 m na šířku
a ~9 m na výšku). Pozadí a kulisy patří do **záporného z** (−2 … −40, čím dál tím větší a plošší), drobný popředí smí do z +1 … +4. Výška hrdiny 1,7 m, skok 1,3 m.

## Trasa (X, metry)
SÍDLIŠTĚ 1008–1168 · PRŮMYSL 1168–1348 · POLE 1348–1548 · LES 1548–1728 · JZD 1728–1948. Start hrdiny `Part2.START` = (1010, 0.05, 0). Podlaha: `k.ground(x0, x1, barva)` (kolize + deska).

## Rámec (nemění se bez domluvy s vlastníkem)
- `Part2` (`part2.gd`): tabulka zón, `build()` staví všechny zóny pod jeden uzel `Level/Part2World` (líně, až po 1. části), `Part2.encounters()` a `Part2.evidence()` sbírají data zón.
- `Part2Kit` (`part2_kit.gd`): `box`, `cyl`, `solid` (kolizní kvádr, zastaví hrdinu, vetřelce i střely), `prop(model, pos, scale, yaw, outline, shadow)` (modely z `assets/models/*.glb`),
  `label`, `light`, `ground`. **Nic jiného nepoužívej** (nezapisuj do `Level`, nepřidávej do scenery bake).
- `Part2Director` (`part2_director.gd`): bojové střety ze zón. `Part2Evidence` (`part2_evidence.gd`): stopa ve světě + E se odemkne po boji.
- Zóna = `scripts/part2/zones/zone_<id>.gd` (`class_name Zone<Id>`), tři statické funkce:
  - `build(k: Part2Kit, x0, x1)` – kulisy, překážky, světla, nápisy. Vlastní soubor zóny je tvůj; pomocné soubory dávej do `scripts/part2/zones/<id>_*.gd`.
  - `encounters() -> Array` – střety: `{"x": 1040.0, "waves": [ [["runner",2,"R"]], [["drone",2,"both"],["rider",1,"R"]] ], "label": "text"}`. Vlna = seznam `[druh, počet, strana]`, strana `"R"` (před hrdinou),
    `"L"` (za ním), `"both"`. Další vlna přijde, až je předchozí zničena. Druhy: `runner`, `heavy`, `drone`, `rider`, `burrower` (poslední dva přidává agent nepřátel).
  - `evidence() -> Dictionary` – jedna stopa zóny `{"id","x","y","text" (zápis do složky),"line" (Kájova replika),"next" (nový úkol)}`; rekvizitu samotnou postav v `build()`.
- Střet vlevo od stopy ji odemkne; E u stopy je zamčené, dokud běží boj (`Part2Director.is_fighting()`).

## Pravidla kvality
- Styl: lowpoly, tepla hrany + studené stíny, čitelné siluety. Používej existující modely (`panelak_t5/6/7`, `trafo`, `crate`, `barrel`, `hay`, `tractor`, `kravin`, `pine*`, `oak*`, `fence*`, `hill`, `lamp`, `car_*`, `mothership`, `cow`, `cow2` …) a skládej z `box`/`cyl`.
- **Výkon:** strop ~400 volání vykreslení nad klidem; drobnosti slučuj (`Art.merge_static(root, [])` na uzlu s mnoha `Block`y), málo světel (max ~4 blízko hrdiny), stíny jen u velkých věcí.
- Bojový prostor hrdiny (z ≈ −3 … +3, výška do 4 m) nesmí být zahlcen: kryty po ~10–14 m, průchozí trasa pro heavy. Žádná kolize u dekorací.
- Vizuály pro hráče vždy čitelné: nepřátelé a kryty nesmí splynout s pozadím (kontrast, světlý okraj).
- Nové `class_name` → po přidání spusť jednou `godot --headless --path . --import`.

## Ladění a testy
- Skok do zóny: `godot --path . -- --skipintro --part2=industry` (estate | industry | fields | forest | jzd).
- Snímek: `godot --path . -- --skipintro --part2=fields --shot=/tmp/x.png --shot-delay=3` (okno, ne `--headless`; `--shot-x=1400` posune hrdinu).
- Testy: `--part2test` (rámec), `--navtest`, `--covertest`, `--crowdtest`, `--barricadetest`, `--arenatest`, `--gagtest` musí dál procházet. Headless: `godot --headless --path . -- --skipintro --test`.
- Sandbox nemusí dovolit okno; pokud ne, ověř headless a popiš, co jsi nemohl vyfotit.

## Hrbolatá cesta a stíny
- Pole, les a polní cesta / les v části 3 mají hrbolatou dráhu (±~15 cm, vlny 4–8 m): `Nature.lane_h` / `Nature.height` v `zones/nature.gd`. Rozsah je v `Nature.ROUGH`, klidná místa (důkazy, přístřešek, bláto, boudy) v `Nature.CALM`; město, průmyslovka, JZD a letiště zůstávají rovné.
- Cokoli stojí na dráze na úrovni země, dostane `y = Nature.height(x, z, Dressing.AMP_F | AMP_W)` (kryty, polena, traktor). Collider dráhy je `Nature.lane_collider` (přes `Part2Kit.ground(..., rough_amp)`), ne plochá deska.
- Cesta a koleje nejsou boxy, ale jsou namalované v shaderu terénu (`Dressing.FIELD_PATH`, `FOREST_PATH`, `road_path`); ploché boxy by hrbolky pohltily.
- Stíny: slunce stíny má od začátku (`Part2EnvController`, 2 kaskády do 55 m). Na poli je slunce výš (15°) a víc ze strany, v lese silnější měsíc; terén cesty a stromy (`tree_oak`, `tree_dead`, lesní řady) stíny vrhají, tráva a keře ne. Změřeno: GPU čas se kvůli stínům nemění (~5,5 ms).

## Vlastnictví souborů (aby se agenti nepřeli)
| Agent | Vlastní | Smí číst | Nesmí měnit |
|---|---|---|---|
| nepřátelé | `enemy.gd` (druhy `rider`, `burrower`), nové `scripts/part2/enemies/*`, testy | vše | zóny, `main.gd`, `player.gd` |
| prostředí | `scripts/part2/part2_env.gd`, `shaders/sky_p2.gdshader` | vše | `env.gd`, zóny |
| sídliště+průmysl | `zones/zone_estate.gd`, `zone_industry.gd` + jejich pomocné soubory | vše | rámec, ostatní zóny |
| pole+otočka | `zones/zone_fields.gd` + pomocné, `camera_rig.gd` (otočka) | vše | rámec, ostatní zóny |
| les+JZD | `zones/zone_forest.gd`, `zone_jzd.gd` + pomocné | vše | rámec, ostatní zóny |
Integraci (spojení větví, `main.gd`, `player.gd`, `level.gd`) dělá hlavní vývojář.
