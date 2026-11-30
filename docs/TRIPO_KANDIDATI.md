# Kandidáti na převod do Tripo kvality (průběžný seznam)

Rich 2026-11-30: „sepisuj modely pro převod do Tripo kvality, jsem ochotný nakonec dát peníze na převod všeho“.
Seznam doplňuji průběžně při práci (co uvidím na snímcích jako „kostkaté“ nebo co nově přidám z kvádrů).
Navazuje na `docs/tripo_plan.md` (2026-11-06, ceny a postup) a `docs/tripo_status.md` (co už Tripo je).

**Ceny** (z `tripo_plan.md`, 1 kredit = 0,01 USD): **P** statická rekvizita 35 kr · **P+** kvalitní rekvizita 65 kr ·
**Ch** postava s kostrou 60–90 kr · rezerva na přegenerování ×1,3.
**Počty použití** = kolikrát se jméno modelu objevuje ve `scripts/` a `scenes/` (orientační; skript níže).

Legenda zdroje: **B** = Blender skript (`tools/make_*.py`, `assets/models/*.glb`), **K** = kvádry a válce přímo v kódu
(`Part2Kit.box/cyl`), **V** = „bevel/refined“ Blender verze (`assets/visual/`).

## 1. Nejvíc vidět (doporučuju jako první dávku)

| Co | Kde ve hře | Zdroj | Použití | Typ | Kr. | Pozn. |
|---|---|---|---|---|---|---|
| Brokovnice (`flintlock`) | v rukou Káji celou hru | B | 18 | P+ | 65 | nejvíc na očích; nutno zachovat úchyty (GunPivot, ústí) |
| Karabina (`carbine_e58`) | Kája od 2. části | B | 7 | P+ | 65 | dtto |
| Zbraně v `hero.glb` (pistole) | Kája | B | 29 (`hero`) | P+ | 65 | Kája sám je Tripo, zbraně ne |
| Ploty z drátu (`fence_wire`) | celá obec | B | 193 | P | 35 | jeden díl, opakuje se stovkykrát → velký zisk za málo |
| Sloupky bran (`gate_pillar`) + `gate` | obec | B | 77 + 4 | P ×2 | 70 | |
| Vrána (`crow`) | pole, ploty, letiště | B (C1) | 12 | P | 35 | dnes Blender z C1 |
| Čapí hnízdo s čápem (`stork_nest`) | začátek, pole, polní cesta | B (C1) | 3 | P | 35 | |
| Moped Pionýr (`moped`) | ploty v 1. části, JZD | B (C1) | 3 | P | 35 | |
| Dodávka Škoda 1203 (`van_1203`) | JZD, parkoviště | B (C1) | 3 | P+ | 65 | auta jsou Tripo, dodávka ne → rozdíl je vidět |

## 2. Budovy (Tripo staví jako jeden kus – nejdřív zkusit jeden dům)

| Co | Zdroj | Použití | Pozn. |
|---|---|---|---|
| Rodinné domy `house_b/d/e/f/g/h`, `house_kostka`, `house_kostka2`, `house_bungalow2` | B | 12–26 každý | ≈ 9 × 65 kr; dům musí mít okna/dveře na stejných místech kvůli sousedům v oknech |
| `house_a`, `house_c`, `house_bungalow` | V | | |
| Obchod `shop_a`, samoška, pošta, kulturák, hasičárna, kaple, kravín | B | 7–19 | ≈ 7 × 65 kr |
| Paneláky `panelak3`, `panelak3b`, `panelak_t5/t6/t7` | B/V | | velké, Tripo detail se na nich ztratí – nízká priorita |
| Trafo, anténa, studna, maják | B | 1–9 | P |

## 3. Ulice a drobnosti

`manhole` (25), `house_number_plate` (31), `hill` (36, kopce v pozadí – spíš nechat), `poster`, `poster_misha`, `poster_cs` (plakáty – spíš textura než model),
`bookshelf` (6), `mailbox_post`, `flower_box`, `planks`, `pitch` (hřiště), `hrbitov`.
Harampádí barikád: `junk_tire`, `junk_bucket`, `junk_bike`, `junk_planks`, `junk_barrow`, `junk_ladder`, `junk_beam`, `junk_wire`, `junk_gnome`, `pizza_pile` – ≈ 10 × 35 kr; barikády jsou blízko kamery, vyplatí se.

## 4. Mateřská loď (část 4) – kvádry v kódu

| Co | Soubor | Pozn. |
|---|---|---|
| Skříňky posádky (řada 4 skříněk, jedna otevřená s uniformou) | `ship_details.gd` `_crew_piece` (2026-11-30) | P; jedna skříňka jako model, řadu skládá kód |
| Výdejní pult jídelny s tácy sena a urnou | dtto | P |
| Uklízecí vozík (kbelík, mop, pytel) | `ship_details.gd` `_corridor` | P |
| Sloup chladiva s ventilem (opakuje se v každé chodbě) | dtto | P – opakuje se desítkykrát |
| Automat „JEN SENO“ se stoličkou a hrnkem | `ship_engine.gd` `_nook` | P |
| Portréty velitele v rámech (3×) | `ship_details.gd` `_bridge_approach` | spíš obrázek (textura) než model |
| Slabikář (otevřená kniha) a vitrína se vzorkem | `alien_primer.gd` | P ×2; malé, nízká priorita |
| Stoly a stojany v laboratoři, police s nádobami | `ship_details.gd` `_lab` | P ×2 |
| Koryto se senem, nádrž na mléko, stojan se zvonci | `ship_details.gd` `_hall` | P ×3 |
| Dveře a přepážky lodi, stůl velitele (fallback), ošetřovna | `saucer_kit.gd` | viz `tripo_plan.md` D4 (pozor na kolize a pohyb dveří) |

| Popředí lodi (pás před kamerou): bedny s pruhem, cívka kabelu, trojice plynových lahví, stojací lampa, poklop, cedule „mokrá podlaha“ s kbelíkem, ponk s nářadím, kufry, trpaslík s květináčem, chladicí box se zkumavkami, kolo z bicyklu, kbelík s vidlemi | `ship_polish.gd` `_ship_edge` (sady podle místností od 2026-11-30) | P ×12; jsou nejblíž kameře v celé 4. části – **vyplatí se** |

## 4c. Vraní paseka (2026-11-30, `crow_clearing.gd`, kvádry)
| Co | Pozn. |
|---|---|
| Opuštěná hájovna (zdi, propadlá střecha, komín, dveře) | P+; dveře nechat zvlášť (houpou se) |
| Studna s rumpálem a stříškou | P |
| Křivý dřevěný kříž s hrobečkem | P |
| Rozbitý laťkový plot (díl) | P |
| Vrána v letu | dnes procedurální pták s mávajícími křídly (`Birds.bird_mesh_p`) – Tripo by potřebovalo rig, nechat |

## 4b. Ze snímků kapitol (2026-11-30)
| Co | Kde | Pozn. |
|---|---|---|
| Dřevěné bedny a palety v průmyslové zóně | `zone_industry.gd` | P; hodně kusů v popředí |
| Pytle s pískem (kryt) | celá 2. a 3. část | Tripo `sandbags` už je – ověřit, že se všude používá |
| Kužely, sudy s chemií, větrný rukáv na letišti | `letiste_site.gd` | P ×3 |
| Hangár zvenku, vrátnice, provozní buňka | `letiste_hangar.gd`, `letiste_site.gd` | P+; velké, kvádrové stěny |
| Budka výdeje mléka, kravín JZD | `jzd_props.gd` | P+ |
| Paneláky na sídlišti (rovné šedé stěny) | 1. část | spíš textura fasády než Tripo |

## 5. Co už je dávno v plánu a pořád neuděláno
Z `tripo_plan.md`: D1 obývák a ložnice (část už má Tripo ekvivalent z ÚV – zdarma), D2 ulice, D4 loď a letiště (věž, hangár, vrata), D5 detaily částí 2–4.
`burrower` je vygenerovaný, ale nepoužitý.

## Připravená zadání (dávka C2)
Prompty pro první dávku jsou v `tools/tripo_props.py` (oddíl „Batch C2“): `crow`, `stork_nest`, `moped`, `van_1203`, `gate_pillar`,
`suitcase`, `garden_gnome`, `gas_cylinders`, `cable_coil`, `tool_bench`, `sample_cooler`, `wet_floor_sign`, `alien_lockers`, `mess_counter`,
`hay_vending`, `coolant_column` (16 × 35 kr ≈ 560 kr, s `hq` 16 × 65 ≈ 1 040 kr). Spuštění: `python3 tools/tripo_props.py <jméno> all [hq]`
(klíč dodává `tools/run_tripo.py`, nedávat do repa). Po vygenerování: velikost a natočení (`tools/prepare_uv_prop.py`), zapojit přes
`TRIPO_PROPS` v `scripts/art.gd`; tam, kde loď staví kvádry, nahradit voláním `prop()`.
Zbraně (`flintlock`, `carbine_e58`, pistole v `hero.glb`) potřebují vlastní postup (úchyty GunPivot, ústí, nábojnice) – nejdřív jedna zkušebně.
Ploty `fence_wire` jsou modulární (sloupky + pletivo po metrech) – Tripo vrací jeden kus, chce to zkusit jeden díl a vyzkoušet napojování.

## Jak seznam obnovit
Počty použití modelů z `assets/models/` (bez těch, které už mají Tripo/visual náhradu v `scripts/art.gd`):
```
python3 - <<'EOF'
import re,os,glob
art=open('scripts/art.gd').read(); tripo=set()
for c in ['UV_PROPS','TRIPO_PROPS','TRIPO_CARRIERS','TRIPO_VILLAGERS','VISUAL_MODELS']:
    m=re.search(r'const '+c+r' := \{(.*?)\}', art, re.S); tripo|=set(re.findall(r'"([a-z0-9_]+)":', m.group(1)))
src=''.join(open(f,errors='ignore').read() for f in glob.glob('scripts/**/*.gd',recursive=True)+glob.glob('scenes/**/*.tscn',recursive=True))
for c,n in sorted(((len(re.findall('"'+os.path.basename(p)[:-4]+'"',src)),os.path.basename(p)[:-4]) for p in glob.glob('assets/models/*.glb') if os.path.basename(p)[:-4] not in tripo),reverse=True):
    if c: print(c,n)
EOF
```

## Odhad celkem (bez rezervy)
| Skupina | Kr. |
|---|---|
| 1. Nejvíc vidět | ≈ 470 |
| 2. Budovy (bez paneláků) | ≈ 1 100 |
| 3. Ulice a harampádí | ≈ 600 |
| 4. Loď (vč. popředí) | ≈ 900 |
| 4b. Ze snímků kapitol | ≈ 500 |
| 5. Starší plán D1, D4, D5 | ≈ 1 600 |
| **Celkem** | **≈ 5 200 kr ≈ 52 USD**, s rezervou ×1,3 ≈ 68 USD |
