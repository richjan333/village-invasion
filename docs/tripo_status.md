# Stav Tripo modelů — co je hotové a co ještě ne

Stav k 2026-10-30, větev `testing` (HEAD `f7d0448`). Zdroj pravdy: `scripts/art.gd`
(`TRIPO_HERO`, `TRIPO_VILLAGERS`, `TRIPO_CARRIERS`, `TRIPO_PROPS`, `UV_PROPS`),
`scripts/part2/zones/nature.gd` a složky `assets/tripo/`, `assets/nature/`.
Počet „použití“ = kolikrát se název modelu objevuje ve `scripts/` a `scenes/` (orientační váha, ne přesná statistika).
Kredity u Tripo jsou téměř vyčerpané, takže priority níže řadí to, co hráč vidí nejblíž a nejčastěji.

Legenda: **ANO** = ve hře se skutečně používá Tripo model · **ANO (nepoužito)** = vygenerováno, ale hra bere původní ·
**NE** = procedurální / Blender placeholder (`assets/models/*.glb`, generováno `tools/make_*.py`).

## 1. Postavy

| Objekt | Scéna / použití | Soubor | Tripo | Poznámka / priorita |
|---|---|---|---|---|
| Kája (hrdina) | celá hra, intro, část 2 | `assets/tripo/kaja_rig.glb` | **ANO** | Rig + IK, vstávání ve větvi `kaja-getup-f6`. Zbraně stále z `assets/models/hero.glb` (viz část 4). |
| Soused cap (modrá tepláková souprava) | NPC, Fanda, ulice | `assets/tripo/neighbours/villager_cap_{aim,carry,panic,tuck}.glb` | **ANO** | 4 pózy. |
| Soused m3 (rocker v džínové vestě) | NPC, ulice | `villager_m3_{aim,carry,panic,tuck}.glb` | **ANO** | 4 pózy. |
| Soused scarf (babička v šátku) | NPC, obrazovka odpočinku | `villager_scarf_{aim,carry,panic,tuck}.glb` | **ANO** | 4 pózy. |
| Soused f2 (růžový župan) | NPC | `villager_f2_{aim,carry,panic,tuck}.glb` | **ANO** | 4 pózy. |
| Soused f3 (pruhované tričko) | NPC | `villager_f3_{aim,carry,panic,tuck}.glb` | **ANO** | 4 pózy. |
| Soused old (dědeček) | NPC, důchodci v parku | `villager_old_{aim,carry,panic,tuck}.glb` | **ANO** | 4 pózy; hůl není samostatný model. |
| Strýc Milan | Milanova scéna | `assets/tripo/neighbours/milan_walk.glb` (+ `milan_tripo.glb`) | **ANO** | Z `TRIPO_VILLAGERS["milan"]`. |
| Úředníci ÚV: předseda, sekretářka, zapisovatel | ÚV scéna | `assets/tripo/uv/official_{chair,secretary,writer}.glb` | **ANO** | Tuhé pivoty Body/Head/ArmL/ArmR. |
| Dav / panika (6 postav) | `CrowdPerson` | `villager_*_panic.glb` | **ANO** | Tuhé meshe ~8 k trojúhelníků. |
| Dav v honičce (`chase_gag`, `CITIZENS`) | gag s honičkou | `assets/models/villager_*.glb` | **NE** | Vinylové Blender postavy; stačí přepnout na Tripo varianty. **Priorita 2.** |
| Alien runner | nepřítel | `assets/tripo/props/alien_runner.glb` | **ANO** | |
| Alien heavy | nepřítel | `alien_heavy.glb` | **ANO** | |
| Alien drone | nepřítel | `alien_drone.glb` | **ANO** | |
| Rider (jezdec) | nepřítel část 2 | `rider.glb` | **ANO** | |
| Burrower (vrták) | nepřítel část 2 | `assets/tripo/props/burrower.glb` | **ANO (nepoužito)** | V `art.gd` vyřazen: „burrower stays the original drill model“. Rozhodnout, zda ho zapojit. |
| Krávy `cow`, `cow2` | pole, únos | `assets/tripo/props/cow{,2}.glb` | **ANO** | |
| Potkan `under_rat` | podzemí | `assets/models/under_rat.glb` | **NE** | Priorita 3 (0 použití v kódu, skoro nevidět). |
| Fanda (opilý pod vlekem) | pole | – | **ANO (přes recyklaci)** | Používá `villager_cap`; vlastní unikátní model by byl bonus. Priorita 3. |
| Babička na gauči | obrazovka odpočinku | – | **ANO (přes recyklaci)** | Používá `villager_scarf_carry`. |

## 2. Vozidla a velké rekvizity

| Objekt | Scéna / použití | Soubor | Tripo | Poznámka / priorita |
|---|---|---|---|---|
| Škoda (`car_teal`) | ulice, zaparkovaná auta | `assets/tripo/props/car_skoda.glb` | **ANO** | |
| Trabant (`car_pink`) | ulice | `car_trabant.glb` | **ANO** | |
| Wartburg (`car_wartburg`) | ulice | `car_wartburg.glb` | **ANO** | |
| Traktor | pole, JZD | `tractor.glb` | **ANO** | |
| Mateřská loď (`mothership`, 13 použití) | obloha, okno, finále | `assets/tripo/story/mothership.glb` | **ANO** (2026-11-05) | Tripo model přes `Art.UV_PROPS`; ve vzdušném přeletu (`Ambient.bake`) a v paprscích zůstává zatím původní tvar. |
| Raketa (`raketa`) | náměstí | `assets/tripo/story/raketa.glb` | **ANO** (2026-11-05) | Na soklu, scale 0,6 (~8 m); štítek MÍR přesunut na sokl. Ve hře ještě nevidět zblízka, ověřit. |
| Vlek / přívěs, kombajn, kamion, další stroje JZD | pole, JZD | – (procedurálně v `zones/*.gd`) | **NE** | Vyžaduje projít `jzd_props.gd`. **Priorita 2.** |

## 3. Příroda (část 2: pole / les / JZD)

| Objekt | Soubor | Tripo | Poznámka |
|---|---|---|---|
| Dub | `assets/nature/tree_oak.glb` | **ANO** | MultiMesh přes `zones/nature.gd`. |
| Mrtvý strom | `tree_dead.glb` | **ANO** | |
| Keř | `bush.glb` | **ANO** | |
| Trs trávy | `grass.glb` | **ANO** | |
| Vesnické stromy `oak`, `oak2`, `oak3` (155/43/27 použití) | `assets/tripo/story/oak.glb`, `oak2.glb` (`oak3` = `oak`) | **ANO** (2026-11-05) | Dva modely na tři jména. |
| Borovice `pine`, `pine2` (133/62) | `assets/tripo/story/pine.glb`, `pine2.glb` | **ANO** (2026-11-05) | `pine` borovice, `pine2` smrk. |
| Ovocný strom `fruit_tree` (63), `bush_round` (44) | `assets/models/` | **NE** | Priorita 2. |
| Živé ploty `hedge`, `hedge2`, `hedge3` (212/67/64) | `assets/models/hedge*.glb` | **NE** | Hodně instancí, vhodné jako jedna Tripo textura. Priorita 2. |
| Květinový záhon `flowerbed` (128), `flower_box`, `plant` | `assets/models/` | **NE** | Priorita 3. |
| Seno `hay` (23), kopec `hill` (34) | `assets/models/` | **NE** | Priorita 3. |

## 4. Zbraně

| Objekt | Soubor | Tripo | Poznámka / priorita |
|---|---|---|---|
| Brokovnice, pistole a další zbraně hráče | součást `assets/models/hero.glb` | **NE** | Pozor: Tripo Kája zbraně nedodává, drží se procedurální. **Priorita 1** (hráč je vidí pořád). |
| Karabina `carbine_e58` | `assets/models/carbine_e58.glb` | **NE** | Část 2. **Priorita 1.** |
| Křesadlovka `flintlock` | `assets/models/flintlock.glb` | **NE** | Priorita 2. |
| Pytle s pískem `sandbags` (16) | `assets/models/sandbags.glb` | **NE** | Barikády. Priorita 2. |
| Bedny `crate`, `crate_small`, sud `barrel` (13), pytle | `assets/models/` | **NE** | Priorita 2. |

## 5. Budovy a okolí vsi (všechno procedurální)

| Objekt | Použití | Tripo | Priorita |
|---|---|---|---|
| Rodinné domy `house_a` … `house_h`, `house_kostka(2)`, `house_bungalow(2)` | ulice, sídliště | **NE** | 2 (velké, od blízka vidět; kandidáty na Tripo textury). Varianty `_v4`, `_v6` jsou starší verze, nepoužité. |
| Paneláky `panelak_t5/t6/t7`, `panelak3`, `panelak3b` | sídliště | **NE** | 2 |
| Kulturák `kulturak`, `kulturni_dum`, obchodní dům `obchodni_dum`, hasičárna `hasicarna`, pošta `posta`, kaple `kaple`, samoška `samoska`, obchod `shop_a`, hřbitov `hrbitov`, hřiště `hriste`, kravín `kravin`, maják `lighthouse` | náměstí, vesnice | **NE** | 2 |
| Plot `fence`, drátěný plot `fence_wire` (186), brána `gate`, `gate_pillar` (72) | celé město | **NE** | 3 (levné, hodně instancí) |
| Lampy `lamp` (92), `lamp2`, trafo `trafo`, telefonní budka `phonebooth`, popelnice `trash_bin` (32), poštovní schránka, studna `well`, lavička | ulice | **NE** | 3 |
| Číslo domu `house_number_plate` (30), `manhole` (23), `panels`, plakáty `poster*` | detaily | **NE** | 4 |
| Odpadky `junk_*` (kolo, žebřík, pneumatika, trakař, kbelík…) | litter v ulicích | **NE** | 3 |
| Podzemí `under_*` | podzemní sekce | **NE** | 4 |

## 6. Interiéry

| Objekt | Soubor | Tripo | Poznámka / priorita |
|---|---|---|---|
| ÚV: stůl, sedák, projektor, psací stroj, lustr, reproduktor, dveře, hodiny, CRT, telefon, rádio, knihovna, věšák, rostlina, stojací lampa, koš | `assets/tripo/uv/uv_*.glb` (16 kusů) | **ANO** | Všech 19 ÚV rekvizit (s úředníky) hotových. |
| Interiér obývacího pokoje (obrazovka odpočinku): `sofa`, `sofa_cs`, `tvstand`, `coffeetable`, `crt`, `radio`, `floorlamp`, `bookshelf`, `wallunit`, `wardrobe`, `fridge`, `kitchen`, `bed`, `bunkbed`, `desk`, `kidsdesk`, `nightstand`, `chair`, `chandelier`, `guitar`, `boombox`, `amp`, `phonetable`, `wallshelf`, `coatrack` | `assets/models/` | **NE** | Rest screen je blízko kamery. **Priorita 2.** Část dílů má už Tripo ÚV analog (`uv_crt`, `uv_radio`, `uv_bookshelf`, `uv_coatrack`, `uv_floorlamp`, `uv_plant`), které se dají recyklovat bez nových kreditů. |
| `uv` (budova ÚV zvenku) | `assets/models/uv.glb` | **NE** | Priorita 2. |

## 7. Doporučené pořadí dál

1. **Zdarma (bez kreditů):** zapojit už vygenerovaný `burrower.glb`; použít Tripo `uv_*` rekvizity i v obýváku (`crt`, `radio`, `bookshelf`, `coatrack`, `floorlamp`, `plant`); přepnout honičku (`chase_gag`) na Tripo „panic“ modely.
2. **Priorita 1 (až budou kredity):** mateřská loď, raketa, vesnické `oak`/`pine`, zbraně (brokovnice, karabina).
3. **Priorita 2:** domy a paneláky (nebo jen Tripo textury na stávající tvary), obývací pokoj, vlek/stroje JZD, hedge, sandbags/bedny.
4. **Priorita 3–4:** ploty, lampy, odpadky, detaily, podzemí.

## 8. Jak pokračovat technicky

- Pipeline: `tools/tripo_specs.py` → `tools/tripo_character.py` / `tripo_neighbour.py` / `tripo_uv.py` → `tools/prepare_*_tripo.py` (Blender) → zápis do `art.gd`.
- Klíč dodává `tools/run_tripo.py`; **neukládat do repa**. Výstupy a hlášené kredity: `assets/tripo/provenance.json`, `assets/tripo/neighbours/provenance.json`, `tools/tripo_uv_tasks.json`.
- Starší dokumentace: `docs/TRIPO_KAJA.md`, `docs/CLAUDE_KAJA_TRIPO_HANDOFF.md`, `docs/tripo_neighbours/`.
- Statické Tripo props nahrazují původní modely přes `Art.TRIPO_PROPS`; `--legacy-props` / `--legacy-villagers` vrací původní pro porovnání.
- Tabulku aktualizovat při každém novém modelu (změnit sloupec **Tripo** a přidat soubor).

## 9. Plán pro 3. a 4. část (zatím nevygenerováno)

Odsouhlaseno 2026-10-31, návrh v `docs/DESIGN_part3_talir.md`. Generovat až po šedém boxu příslušného milníku,
ať se nekupuje model, který pak hratelnost vyhodí. Odhad 8–10 modelů, asi 400–600 kreditů.
Nový objekt pro 3./4. část se zapisuje sem (sloupec **Stav**: PLÁN → ANO).

| Objekt | Část / použití | Stav | Poznámka / priorita |
|---|---|---|---|
| Práškovací letadlo Čmelák (Z-37A, žlutý OK-AIX) | 3. část: hangár, celý let, přistání na talíři | **ANO** (`assets/tripo/story/cmelak.glb`, od 2026-11-06 podle fotky skutečného Z-37A přes `tools/prepare_cmelak.py`, Tripo P1 image-to-model, vrtule useknutá; vrtule se točí v kódu jako zvláštní lopatka, hangár, let i paluba) | Hrdinský objekt, pořád na obrazovce. Vrtule a klapky jako samostatné uzly (točí se / hýbou v kódu). **Priorita 1.** |
| Mateřská loď / velký talíř zvenku | obloha 2. části, let, přistání, 4. část | PLÁN | Nahradí `assets/models/mothership.glb` (už výš jako priorita 1). Potřebuje přistávací plochu na hřbetu. **Priorita 1.** |
| Velitel lodi (boss) | 4. část: můstek | **ANO** (`uv_official_commander.glb`, pivoty Body/Head/ArmL/ArmR, razítko a podložka přidány v kódu) | Postava, tuhé pivoty Body/Head/ArmL/ArmR jako úředníci ÚV; razítko v ruce. **Priorita 1.** |
| Operátor letového provozu | 3. část: řídící věž | PLÁN | Postava se sluchátky, čepicí a zbraní; alternativa zdarma = soused + doplňky. Priorita 2. |
| Stíhací talířek | 3. část: let | PLÁN | Malý rychlý nepřítel; alternativa = zmenšená mateřská loď. Priorita 2. |
| Paprskomet (UFO zbraň) | 4. část: interiér, sklad, boss | PLÁN | Rekvizita do ruky (WeaponSocket jako karabina). Priorita 2. |
| Údržbář (vetřelec) | 4. část: interiér | PLÁN | Pomalý vetřelec s nářadím; alternativa = přebarvený `alien_heavy`. Priorita 3. |
| Kráva ve skafandru | 4. část: sklad krav | PLÁN | Gag; alternativa = Tripo kráva + procedurální helma. Priorita 3. |
| Boženka (vlastní model zblízka) | 3. část: rozhovor | PLÁN | Dnes recyklace; generovat jen pokud scéna bude zblízka. Priorita 3. |
| Sudy s chemií, větrný rukáv, vysílačka | 3. část: letiště | PLÁN | Malé rekvizity; nejdřív procedurálně, Tripo jen když zbydou kredity. Priorita 4. |
| Velitel lodi: stůl s razítkem | 4. část: můstek | PLÁN | Dnes kvádry v `part4_boss.gd` / `saucer_kit.gd`; razítko je hlavní útočná rekvizita bosse. Priorita 2. |
| Paprskomet ve vitríně (a v ruce) | 4. část: laboratoř | ZÁSTUP | Dnes kvádry (`Player._build_beam_gun`, vitrína v `saucer_kit.gd`); hotový model = jen výměna uzlu `BeamGun`. Priorita 2. |
| Čmelák na přistávací palubě | 4. část: paluba | ZÁSTUP | Kvádry a válec; stejný Tripo model jako v hangáru a v letu. Priorita 1 (už výš). |
| Kráva ve skafandru | 4. část: sklad | ZÁSTUP | Dnes Tripo kráva + kvádr jako helma (`_bubble(... suit)`); skutečná kráva ve skafandru = nový model. Priorita 3. |
| Velký talíř zblízka (přistání v JZD) | 4. část: přistání | ZÁSTUP | Procedurální válce + kopule (`part4_landing.gd`); po Tripo mateřské lodi nahradit jejím zmenšeným modelem. Priorita 2. |
| Ošetřovna lodi (panel s křížem) | 4. část: chodby | PLÁN | Dnes kvádry, 3 kusy. Priorita 4. |

Bez Tripa (procedurálně / Blender): řídící věž zevnitř, hangár s vraty, buňka, dráha, interiér talíře (`saucer_kit.gd`),
bubliny na krávy, dlaždice krajiny pro let, bláto pro Zetor. Zetor = dnešní Tripo `tractor.glb`.

## 10. Detailová vrstva části 2 (2026-10-31)

`scripts/part2/zones/detail_pass.gd` doplňuje za ÚV, v průmyslu, polích, lese a JZD drobné rekvizity (odpadky, lavičky, palety, strašáky, kapličky,
houby, slepice, konve, cedule). Vše je zatím procedurální z kvádrů a válců, bez kolizí a světel. Co má smysl později nahradit Tripo modelem
(řazeno podle toho, jak blízko u kamery to stojí a jak často se to opakuje; kredity jsou omezené, takže jen začátek seznamu):

| Objekt | Kde | Stav | Poznámka / priorita |
|---|---|---|---|
| Strašák | pole | **ANO** (`assets/tripo/story/scarecrow.glb`) | Dnes kvádry v modrém kabátě a klobouku. Stojí v popředí, dobře čitelný. **Priorita 1.** |
| Slepice a kohout | JZD, dvorek | **ANO** (`hen.glb`, `rooster.glb`, jedna póza stojící) | Dnes kvádry; potřebují 2 pózy (klove, stojí). **Priorita 1.** |
| Boží muka / kaplička u cesty | pole | PLÁN | Dnes čtyři kvádry. Priorita 2. |
| Včelí úly (3 barevné) | pole | PLÁN | Dnes kvádry. Priorita 3. |
| Trepák s přehozeným kobercem | sídliště | PLÁN | Dnes trubky a plocha. Priorita 2. |
| Lavička (parková, dřevo+železo) | sídliště, průmysl | PLÁN | Dnes `Detail.bench` z kvádrů; opakuje se nejčastěji. Priorita 2. |
| Kočka na popelnici | sídliště | PLÁN | Gag. Priorita 3. |
| Dřevěná bouda pro psa | průmysl, JZD | PLÁN | Priorita 3. |
| Mléčná konev (jednotná s D1) | JZD | PLÁN | Dnes válce; D1 už Tripo má, stačí znovu použít. Priorita 2. |
| Pneumatiky na hromadě | JZD | PLÁN | Dnes válce. Priorita 3. |
| Krmelec se senem | les | PLÁN | Priorita 3. |
| Houby (3 druhy, svítící) | les | PLÁN | Dnes válce; zvážit i jako MultiMesh. Priorita 3. |
| Kabelový buben, palety s pytli | průmysl, JZD | PLÁN | Priorita 4. |
| Kulaté balíky sena | pole, JZD | PLÁN | Dnes válec s kruhy; stačí procedurálně. Priorita 4. |

## 11. Dávka 2026-11-05 (priorita 1)

Vygenerováno skriptem `tools/tripo_props.py` (statické rekvizity: text → obrázek 5 kr, obrázek → model v3.1 30 kr, normalizace `tools/prepare_uv_prop.py`)
a `tools/tripo_uv.py uv_commander` (postava s rigem). Zapojení: `Art.UV_PROPS` (přepisuje model stejného jména, `--legacy-uv` vrací původní).
Výstupy v `assets/tripo/story/`. Zbývá z priority 1: zbraně (brokovnice, karabina) a první várka priority 2 (viz výše).

### Dávka 2 (2026-11-05, večer)
Další statické rekvizity v `assets/tripo/story/`: `saucer_fighter` (nepřítel v letu, `FlightEnemy` kind saucer), `beamgun` (paprskomet v ruce, `Player._build_beam_gun`),
`cow_suit` (kráva ve skafandru v bublinách, `Part4Build._bubble`), `bench` (`Detail.bench`), `shrine` (boží muka), `beehives` (3 úly), `carpet_rack` (trepák), `doghouse` (bouda; dvě místa v `detail_pass.gd`).
Všechno má ve skriptech záložní kvádrovou verzi. Orientaci (kam míří „předek“ modelu) je u každého modelu potřeba ověřit Blenderem, Tripo ji nedrží stejně.
Dev flag `--p4beam` drží paprskomet v ruce při `--start=mustek`. Zbraně hráče (brokovnice, karabina) zůstávají procedurální: jsou svázané s pěstmi a animací zásobníku/závěru.

### Dávka 3 (2026-11-06, kola detailů za JZD)
`tools/tripo_props.py` + `tools/prepare_uv_prop.py`, 5 × 35 kr (zbývá ~3060 kr): `high_seat` (posed v lese, `P3Details._high_seat`), `fuel_bowser` (cisterna PHM na letišti),
`alien_crate` (bedny v lodi a na palubě, `ShipDetails._crates`), `milk_churn` (všechny konve přes `Detail.milk_can` v části 2, 3, v lodi i u přistání), `feeding_rack` (krmelec v lesích části 2 i 3).
Všechny mají záložní kvádrovou verzi a jsou v `Art.MATTE_TRIPO` (matný materiál: Tripo bake byl lesklý, Rich 2026-11-06 „stromy z tripa byly lesklé“).

### Dávka 3 (2026-11-06)
Schváleno bez rodinných domů a paneláků (skupina C z `docs/tripo_plan.md`). Nové v `assets/tripo/story/`:
- `zetor.glb` (otevřená kabina, nahrazuje `tractor` v `Art.TRIPO_PROPS`; `ZetorRide.CAB_OPEN` vypíná výřez okna, `SEAT_F` přeladěno), `jzd_saucer.glb` (finále JZD), `combine.glb` (kombajn v hale JZD),
- `uv_official_operator.glb` (operátor věže, tuhé pivoty jako úředníci; Tripo textura se u prvního pokusu nevygenerovala šedá, `model texture` 20 kr + nový rig 25 kr to opravily),
- `fruit_tree`, `bush_round`, `lamp`, `lamp2`, `trash_bin`, `flowerbed`, `phonebooth`.
Nezavedeno: živé ploty a drátěný plot (musí na sebe navazovat v řadě), `hay`, zbraně hráče, údržbář, domy a paneláky.

### Dávka 4 (2026-11-06): let Čmelákem a interiér lodi
Nové v `assets/tripo/story/`: `farmhouse`, `church`, `haystack` (krajina pod letadlem, `FlightScenery._glb_mesh` je bere jako meshe pro MultiMesh), `parachute_barrel` (sud na padáku v letu),
`command_desk` (stůl velitele), `console_bank` (pult můstku, 2×), `helm` (kormidlo), `specimen_tube` (zkumavky v laboratoři), `heal_station` (3 ošetřovací stanice). Všude je záložní verze z kvádrů.
Velikosti jsou přefitované na původní rozměry (stůl 3,6×1,6, pult 8×1,5, kostel 16 m na délku, dům 6,4×5,8×5,2).

### Dávka 5 (2026-11-08): kryty a ulice v části 1
Podle screenshotů části 1 (ulice, sídliště, stará obec) zbývaly z kvádrů/procedurálně nejčastější a nejviditelnější věci. Nové v `assets/tripo/story/` (`tools/tripo_props.py`, `tools/prepare_uv_prop.py` na rozměry původních modelů, `Art.UV_PROPS` + `Art.MATTE_TRIPO`):
`sandbags` (3,4×1,35×0,95), `hay` (3,2×1,5×1,3), `panels` (3,0×1,7×1,0), `crate` a `crate_small` (jeden model, dvě velikosti), `barrel`, `car_vb` (policejní auto VB, „detailed“ 60 kr, nápis „VB SNB“ dál přidává `vb_car.gd`),
`hedge`, `hedge2`, `hedge3` (`hedge3` = `hedge` zploštělý). Cena ≈ 310 kr (zůstává ≈ 1820). Živé ploty jsou po osách natažené, aby navazovaly jako původní segmenty.
Nezavedeno: `fence_wire` (průhledná síť, Tripo ji udělá plnou), zbraně hráče (pěsti a zpětný ráz jsou děti uzlu zbraně), domy a paneláky, veřejné budovy (kino, pošta, samoška), interiér domu.

### Dávka 6 (2026-11-08): sjednocení vzhledu, části 2–4
Rich uvolnil zbytek kreditů; 18 modelů za ≈ 635 kr (zůstává ≈ 1175). `tools/tripo_props.py` (prompty), `tools/fit_batch6.sh` (velikosti přes `prepare_uv_prop.py`), zápis do `Art.UV_PROPS` + `MATTE_TRIPO`.
Nasazeno ve hře (vždy se záložní verzí z kvádrů, když model chybí):
`rock_a`, `rock_b`, `rock_moss`, `stump`, `log` (lesní podlaha, `forest_foreground.gd`), `silo` (JZD x 1832, letiště x 2645), `water_tower` (JZD x 1940, letiště x 2760), `trailer` (vlek na seno na JZD),
`cargo_robot`, `cleaning_robot`, `camera_drone` (loď, `ship_density2.gd`), `terminal` (každá druhá pracovní stanice na můstku), `drone` v letu (`flight_enemy.gd` bere stejný Tripo dron jako na zemi).
Vygenerováno, zatím nepoužito: `fern`, `round_bale`, `windsock` (stávající je animovaný), `stasis_pod`, `centrifuge` (stávající se točí), `holo_table` (stávající má točící se mrak hvězd). Dají se zapojit, až se rozhodne, jak je spojit s animací.
Silo je při fitu zúžené (Tripo ho postavilo moc tlusté, 6,5 × 13 × 5,8 m).

### Dávka 7 (2026-11-09): interiér Kájova domu
18 nových Tripo kusů + 6 převzatých z Committee roomu (televize, rádio, lampa, květina, věšák, lustr), vše pod stejnými jmény jako staré modely (`Art.UV_PROPS`, `--legacy-uv` vrací původní).
Nové: `bed` (s květovanou peřinou, polštářem a dekou; hq), `wardrobe`, `nightstand`, `desk`, `chair`, `fridge`, `kitchen`, `sofa`, `sofa_cs`, `tvstand`, `coffeetable`, `wallunit`, `bunkbed`, `kidsdesk`, `wallshelf`, `guitar`, `amp`, `boombox`, `phonetable`.
`tools/tripo_props.py` (prompty), `tools/fit_house.sh` (velikosti = rozměry starých modelů, yaw −90, ÚV kusy bez yaw). Cena ≈ 785 kr (zůstává ≈ 390).
Kovové (lesk podle mapy kovu): `chair`, `fridge`, `kitchen`, `boombox`, `amp`, `floorlamp`, `coatrack`, `chandelier`; ostatní matné.
`wallunit` vyšel nízký a široký (po přefitování 3,71 × 1,9 × 0,55 m), druhé vygenerování bylo bokem, ponecháno první (`work/tripo-props/wallunit_v2` není použito). Tripo postel má vlastní peřinu: ve filmu probuzení (`story.gd`) se ruční peřina nestaví a Kája leží níž (`BED_HIP_TRIPO`).
Nekontrolováno: druhé patro (patrová postel, dětský stůl, obývací stěna, TV stolek) ve hře.

### Dávka 8 (2026-11-09): opravna, nástroje, mléčné auto, kontejner
Osm modelů (≈ 315 kr, zůstává ≈ 75): `lathe`, `milling_machine`, `workbench`, `forklift`, `wheelbarrow`, `crane_trolley` (kočka s hákem, 2,4 m), `milk_truck` (8 m, nos vpravo = +X), `waste_container` (1,2 × 1,4 × 1 m). `tools/fit_batch8.sh`; všechny jsou v `METAL_TRIPO` (lesk jen tam, kde to říká mapa kovu).
Napojeno: stroje podél zadní stěny hal opravny (`zone_industry.gd` `_machines`), převrácený vozík u Fandy je Tripo `trailer` (`fields_details.gd`, otočený o 152°). Tripo sloup (`lamp`) je teď 6 m (`Art.LAMP_LOW` 1,2, `LAMP_THIN` 0,6) místo 4,25 m.
Zatím nenapojeno (čeká na vlákna zón): `milk_truck` v lese, `waste_container` na sídlišti, `crane_trolley` místo ručně stavěné kočky v `_gantry` (houpavý hák dělá `MechLife`, takže model s vlastním hákem je třeba spojit s ním).
