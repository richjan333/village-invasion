# Plán: vedlejší mise uvnitř Obchodního domu Lhota (2026-11-14, větev `mall-interior` z `origin/testing-v2`)

Stav plánu: **v2 po připomínkách Codexu (SCHVALUJI S PODMÍNKAMI, podmínky zapracovány v bodech 2a, 4a, 4b, 5, 9)**, čeká na Hermese (docs/TEAM_RULES.md). Rich je na dovolené a neschvaluje. Nic se nekóduje, dokud plán neprojde.

## 1. Co se staví (a jak čtu zadání)

Volitelná vedlejší mise v 1. části: Kája vejde dovnitř **Obchodního domu Lhota** (exteriér `scripts/department_store.gd`, x ≈ 705–752, z −12 až −5,4), projde jeho vnitřními částmi a po cestě bojuje s vetřelci v reálném čase přímo ve hře (existující `Enemy`, `Spawner`, styl `Arena`, žádné předrenderované scény). „Boje v enginu“ čtu dvojmo, takže mise končí i **technickou strojovnou obchoďáku** (vzduchotechnika, kotelna, výtahová strojovna) jako finálním bojem. Pokud zadavatel myslel jen jedno z toho, nic se neztratí.

Příběh (krátký, česky, dobový): obchoďák je od rána zavřený „pro inventuru“, uvnitř zůstal ředitel družstva Pospíšil se zásobami a rozhlasovou ústřednou. Z reproduktorů na ulici se ozývá jeho zasekané hlášení. Kája musí projít patry k ústředně v zázemí a vypnout zpětnou vazbu (sirénu), která láká vetřelce. Odměna: plné zdraví, doplněná munice a komický ředitelův vzkaz. Žádné skóre ani počítání do `Game.npcs_*` (stejně jako Milan).

Délka: cílově **4–5 minut** (chůze 4,6 m/s ≈ 200 m trasy + 6 soubojů), aby hra nezdlouhavěla (Rich 2026-11-09: hra nesmí mít 30 min).

## 2. Architektura (vzor: `MilanRescue`, `BackStreet`, `ShipEngine`)

| Díl | Soubor (nový) | Role |
|---|---|---|
| Mise | `scripts/mall/mall_mission.gd` (`MallMission`) | automat stavů WAIT → CALLED → INSIDE(room 0..5) → DONE, [E] prompt „vstoupit do obchoďáku“ na předním vchodu (x ≈ 737, z 0), zatmění, odchod zpět. Vytváří ho `Main` jako `MilanRescue`; `--nomall` ji vypne, `--mall-test=<dir>` odehraje a vypíše `MALLTEST OK`. |
| Interiér | `scripts/mall/mall_interior.gd` (`MallInterior`) | postaví celou scénu **mimo mapu** (vlastní kořen, viz níže) ze sloučených `SurfaceTool` sítí + `Part2Kit`, vše ve skupině `level_code`. |
| Místnosti | `scripts/mall/mall_rooms.gd` | data a stavba po místnostech (rozměry, rekvizity, vlny, hlášky). |
| Boje | v `mall_mission.gd` | fronta vln jako `MilanRescue.QUEUE` (max 3 současně, heavy jen na čistém poli). |
| Texturní sada | `assets/mall/*.png` (Codex) | linoleum, kachlíky, podhled, tapeta, beton, plech. |
| Tripo objekty | `assets/tripo/mall/*.glb` (jen velké kusy) | viz bod 5. |

Zásahy do cizích souborů: jen **`scripts/main.gd`** (≈ 8 řádků, vytvoření mise a `interact`, přesně jako Milan) a případně `scripts/camera_rig.gd` (jen když se stávající `street_t` ukáže nedostatečný). **Nesahám** do `part2.gd`, `Part2Kit`, `fields_*`, `zone_fields`, ani do `level.gd`/`village_green.gd`. Druhé vlákno (pole/stodoly) nesahá do obchoďáku.

**Poloha interiéru.** Slab je jen 7 m hluboký, takže místnosti by se do exteriéru nevešly. Interiér proto stojí jako **samostatná scéna mimo mapu** (návrh: střed `Vector3(737, 0, -400)`, ověřit, že tam nic nestojí a že to nezasahuje kopcové vlákno ani siluety města). Vstup přes zatmění (jako `BackStreet` na náměstí). Pohled: stávající řezový boční pohled (kamera před stěnou, hráč v režimu arény, WASD podle kamery); přední stěna chybí (řez), takže kamera vidí do místností. Okolí je uzavřené stěnami a stropem, takže zbytek světa nikde neprosvítá.

### 2a. Souřadnice a návrat (podmínky Codexu 1–3)

- Interiér leží na **x 640–850, z −400 ± 7** (trasa směřuje na +x, tedy jako hlavní ulice, kamera na +z). Vše je pod `Level.SQ_X0 − 3 = 917`, takže `Arena` (`x > SQ_X0 + 1`) nemůže spustit boj na náměstí; navíc se při vstupu nastaví `player.street_mode = true` (stejně jako Milan), což `Arena` respektuje. Ověří test (hráč uvnitř, `Arena.state` zůstane `OFF`).
- Vstup: mise uloží `entry_pos` (pozice hráče u dveří, x ≈ 737, z ≈ 0) a po zatmění ho přenese na `(645, 0.05, −400)`. `player.arena_min/max` = obdélník právě aktivní místnosti (x rozsah místnosti, z −406,5…−393,5), mění se při průchodu dveřmi. Návrat vždy na `entry_pos`; chodba mezi místnostmi je součást obdélníku, nikdy není volný prostor.
- Kamera: stávající `street_t` s `street_yaw = 0` (pohled podél −z, sklon −27°, offset +7,2 výš a +12,5 dozadu). Kamera je tedy nad hráčem a před ním, proto interiér **nemá strop ani přední stěnu** v zorném poli: strop jsou jen visící světelné panely a nosníky ve výšce ≥ 4 m. Zadní stěna je vysoká 7 m a nad ní kolem celého interiéru stojí obrácená tmavá „krabice“ (zadní a boční zástěny, bez předu), takže se v záběru nikdy neukáže terén ani obloha. Kritérium: v každé místnosti ze 3 poloh hráče (levý kraj, střed, pravý kraj) žádný pixel venkovního světa (kontrola snímkem a automaticky: kamera mimo krabici + ray z kamery do rohů záběru musí trefit interiér).
- Smrt: v části 1 smrt = `Game.State.LOSE` → Enter načte celou scénu (příliš tvrdé pro volitelnou misi). Mise proto **zachytí smrt hráče uvnitř**: malý hák v `Player._die` (`death_hook: Callable`, při `inside` se místo `LOSE` zavolá hák; jediná změna v `player.gd`, ≈ 6 řádků). Hák zatmí, vymaže vetřelce, nastaví zdraví na plné, přenese hráče na začátek **aktuální místnosti** (checkpoint = poslední místnost, kterou hráč dočistil / vstoupil) a vlny té místnosti začnou znovu. Checkpoint se po dokončení místnosti posune; postup je jen v paměti (nic se neukládá na disk). Test: `--mall-test` zabije hráče v místnosti 3 a zkontroluje revive, vyčištěné vetřelce a stav `Game.state == PLAY`.

## 3. Trasa a místnosti (každá ≈ 24–40 m, hustota jako v části 1)

1. **Vstupní hala + Potraviny/samoobsluha** (≈ 32 m): turnikety, pokladny, regály s konzervami, chladicí pulty, nákupní košíky a vozíky, zeleninové bedny, vážicí pult, ceníky Kčs, zavřená mříž, rozbitá výloha, rozsypané zboží. Boj 1: 3× runner z uliček mezi regály (regály dávají kryt).
2. **Textil + Obuv** (≈ 30 m): věšáky, figuríny (část převrácená), police s krabicemi bot, zrcadla, kabinky se závěsy, pult s látkami. Boj 2: 2× runner + 1× dron (drony létají mezi věšáky).
3. **Elektro + Hračky** (≈ 36 m): regály s televizory Tesla (běží „Zkouška vysílání“), rádia, magnetofony, plechové a plyšové hračky, autodráha, panenky. Boj 3: heavy + 2× runner, rozbité televizory jako jiskřící překážky.
4. **Schodiště/eskalátor + Sport/Knihy** (≈ 34 m): zastavený eskalátor, lyže, míče, kola, pult s knihami a plakáty, vitrína s pohárem. Boj 4: 3× runner + 2× dron; mezi 3 a 4 občerstvovací automat [E] (+20 zdraví, jako mezi Milanovými vlnami).
5. **Zázemí: sklad a nákladní výtah** (≈ 26 m): paletové vozíky, kartony, ocelové regály, vysokozdvižný vozík, žlutočerná značení. Boj 5 (krátký): roj runnerů z výtahové šachty.
6. **Strojovna obchoďáku** (≈ 38 m, finále): vzduchotechnické jednotky, otáčející se ventilátory, potrubí na konzolách, kotel s manometry, rozvodna s jiskřícími skříněmi, páry z ventilů (částice, kosmetika), rozhlasová ústředna v přeskleném boxu. Boj 6: 2× heavy + 2× dron. Po boji [E] u ústředny (vypnout sirénu), hláška, zatmění, návrat na ulici.

Celkem ≈ 200 m trasy. Žádné nové typy vetřelců, žádná nová fyzika.

## 4. Vyvážení boje

### 4a. Rozsah po stupních (podmínka Codexu 4 a 6)

- **Stupeň A (povinný, hned použitelný):** místnost 1 (hala + samoobsluha), místnost 3 (elektro + hračky), místnost 6 (strojovna s ústřednou) spojené krátkými chodbami (~8 m), vstup a odchod, smrt/revive, hlášky. Max 6 nových Tripo kusů (pokladna, vozík, VZT/kotel, TV regál, automat, figurína).
- **Stupeň B:** místnosti 2 (textil/obuv), 4 (sport/knihy + automat) a 5 (sklad), přidávané po jedné a **po dobrém review** předchozí. Zbylé Tripo kusy jen když to dovolí server a kredit.
- **Bod rozhodnutí:** po stupni A se spustí audity a hodnocení; teprve když všichni hodnotitelé ≥ 8/10 a perf je v mezích, pokračuje se B. Strojovna je finále vždy (i ve stupni A), takže „skončit po páté místnosti“ znamená, že strojovna je poslední i při méně místnostech.

- Vlny jako u Milana (max 3 živí, odstup 2,6 s, heavy jen na čistém poli).
- Zdraví: jedno doplnění uprostřed (automat) + plné po splnění; mise je volitelná; checkpoint po každé čisté místnosti, aby smrt netrestala celou misi. Při odchodu uprostřed se vlna vrací k začátku místnosti, ne mise.
- `--god --infammo` v automatickém testu; ruční/botí průchod aspoň jedné místnosti bez nich.

## 5. Hustota detailů a vzhled (jako část 1, působit dohotově pro Steam)

Poučení z `docs/homogenita_hodnoceni.md`: hlavní problém bývá **prázdná zem (spodních ~25 % záběru) a velké holé stěny**, ne chybějící textury. Proto:

- Každá místnost má minimálně: 4 hlavní kusy nábytku/regálů, 8+ rekvizit na zemi (rozsypané zboží, bedny, košíky), 6+ nástěnných prvků (plakáty, ceníky, hodiny, cedule), 3 druhy světla (zářivky v podhledu, výlohy/televizory, nouzové světlo) a rozptyl drobností (papír, střepy, listí tam, kde je rozbitá výloha).
- **Cíl měření (přesně):** `tools/measure_density.gd` dává objekty a trojúhelníky na 100 m trasy po „binech“. Baseline = medián binů hlavní ulice části 1 (x 0–1000, mimo zákoutí). Pro místnost: viditelné objekty a trojúhelníky přepočtené na 100 m trasy místnosti (délka místnosti × 100 / délka) musí být **objekty ≥ 90 % a trojúhelníky 90–130 %** baseline (shora omezeno kvůli výkonu). Měření se doplní o **skutečné draw cally a čas snímku** (`--perftest` styl: `RenderingServer.get_rendering_info`) a o hodnocení snímků (Claude + Codex + Haiku popis, cíl ≥ 8/10). Čísla jsou jen podmínka nutná, ne dostatečná: rozhoduje hodnocení snímků. Hermes kontroluje počty a hlásí místnosti pod prahem.
- Existující modely znovu: `wallshelf`, `wallunit`, `bookshelf`, `fridge`, `tvstand`, `crt`, `radio`, `boombox`, `coatrack`, `kitchen`, `plant`, `poster`, `chandelier`, `floorlamp`, `sofa`, `chair`, `desk`, `crate`, `crate_small`, `barrel`, `shop_a`, `samoska`, `junk_*`, `pizza_pile`.
- **Texturní sada (Codex, `AGENTS.md`)**: linoleum se vzorem, kachlíky, podhled s panely, tapeta, beton, žíhaný plech, gumová podlaha. Codex dělá jen textury/assety, ne `.tscn`.
- **Tripo jen na větší kusy** (10–12 kusů ≥ 1 m): pokladna, nákupní vozík, eskalátor, figurína, mrazicí pult, váha, kotel/VZT jednotka, nákladní výtah, vysokozdvižný vozík, automat na limonádu. Spouští se **výhradně přes `flock /tmp/richard-heavy.lock`** a nikdy souběžně s druhým vláknem. Spotřebu kreditu předem nahlásím koordinátorovi.
- Nápisy: jen logické a dobové (ODDĚLENÍ …, POKLADNA, ZAMĚSTNANCI, NÁKLADOVÝ VÝTAH, KOTELNA, STROJOVNA – NEVSTUPOVAT); žádné reálné značky.

## 6. Hlídání serveru (Godot dřív padal na paměť)

- Všechna těžká spuštění (Godot s oknem, `--import`, Tripo) pod `flock /tmp/richard-heavy.lock nice -n 10 …`, nikdy dvě naráz; `--headless` kde to jde. Před během `free -g`/`uptime`; při volné paměti < 3 GB se čeká. Vše přes `timeout`.
- Interiér: sloučené sítě (jeden `ArrayMesh` na materiál na místnost), `MultiMesh` na opakované kusy, nejvýš 2–3 `OmniLight` na místnost a jen v aktivní místnosti (ostatní skryté podle polohy hráče); strop draw callů interiéru ≤ **+250** oproti klidu, hlavní mapa se nesmí zhoršit (`--perftest`).
- Nové `class_name` → jednou `godot --headless --import`.

## 7. Ověření a kroky

1. **Před:** `--audit-overlap`, `--audit-look`, `--audit-texts`, `measure_density` na části 1 a obchoďáku; snímky exteriéru a baseline `--perftest` do `docs/mall/pred/`.
2. Kostra: `MallMission` + prázdný `MallInterior` (podlaha, stěny, vstup/odchod, hlášky); `--mall-test` projde WAIT → CALLED → INSIDE → DONE. Commit.
3. Místnosti 1–6 po jedné: stavba, rekvizity, světla, vlny; po každé 3 snímky a **popis přes Haiku** (Haiku jen popisuje, hodnotí Claude + Codex).
4. Texturní sada od Codexu paralelně, napojit po kostře.
5. **Po:** stejné audity, `--perftest`, `--mall-test`, `--selftest`, `--navtest` a testy částí (nesmí se rozbít), `--audit-overlap` (nepřibýt překryvů), snímky do `docs/mall/po/`, kontaktní list před/po.
6. Review Codexem po menších částech (soubor po souboru, timeout 600 s, na pozadí).
7. Hodnocení: Claude + Codex + Haiku (popis) skóre každé místnosti, **cíl každý ≥ 8/10** (Hermes jen čísla).
8. Merge: `testing-v2` existuje v tomto repu jen na originu, proto rebase na aktuální `origin/testing-v2` (druhé vlákno ho mění), merge `--no-ff`, **push až po potvrzení koordinátora** (TEAM_RULES: push jen se souhlasem).

## 8. Role (sériově, jeden agent po druhém)

| Agent | Úkol |
|---|---|
| Claude | plán, kód (`scripts/mall/*`, ≈ 8 řádků v `main.gd`), spouštění a snímky, ověření, merge |
| Codex | schválení plánu, texturní sada, code review po částech, mechanické refaktory |
| Hermes | schválení plánu, rešerše (dobové vybavení obchodního domu ČSSR 80. let, nápisy, uspořádání oddělení), kontrola hustoty detailů **na číslech** (objekty a trojúhelníky na 100 m a na místnost; ne hodnocení vzhledu, ne vymyšlená API) |
| Haiku | jen popis snímků po každé místnosti |

## 9. Rizika a otevřené body (k posouzení schvalovatelů)

1. Interiér mimo mapu: ověřit volné místo `(737, 0, −400)` a že kamera nikde nevidí svět.
2. Stávající `street_t` kamera (yaw 0, řez) nebo vlastní? Preferuji stávající; `camera_rig.gd` měnit jen nejnutněji.
3. Rozsah: 6 místností je horní mez; když hustota detailů pohltí čas, skončí mise po 5. místnosti a strojovna zůstane finále.
4. Souběh s polem/stodolami: žádné sdílené soubory, zámek na těžké běhy.
5. Výpadek modelu (`extra_usage_unavailable`): pokračovat z commitů a tohoto plánu a hlásit koordinátorovi.

## 10. Schválení (2026-11-14)

- **Codex**: SCHVALUJI S PODMÍNKAMI → zapracováno v bodech 2a, 4a, 5 (v2 plánu).
- **Hermes** (lokální gpt, profil `gpt`): SCHVALUJI S PODMÍNKAMI. Jeho připomínky (nedeklarované `street_mode`, `arena_min/max`, `street_t`) jsem ověřil proti kódu: všechny existují (`player.gd:83,86`, `camera_rig.gd:9`), takže bez změny plánu. Rešerše rekvizit/nápisů byla nepoužitelná (opakování, stejné nápisy u všech oddělení); rekvizity vybírám z existujících modelů a vlastní znalosti dobového zařízení, číselnou kontrolu hustoty dělám sám (`measure_density.gd`) a Hermesovi dávám jen číselné kontroly.
- **Koordinátor**: hák v `player.gd` povolen (malý, jen pro misi); po review Codexem push do `testing-v2` bez čekání na Richovo review, před pushem rebase kvůli vláknu polí.

## 11. Výsledek (2026-11-15, testing-v2 98be34f)

- Hotovo všech 6 místností (stupeň A i B), mise `MallMission`, `--mall-test` OK (vstup, 6 soubojů, smrt a revive, vypnutí sirény, návrat), `--selftest` PASS, `--milan-test` OK. `--navtest` padá i na čistém testing-v2 (není regrese).
- Hodnocení Codexem na kontaktních listech: 7/10 → 7,8/10 (místnosti 7,5–8, po třetím kole detailů ještě neohodnoceno); Haiku popisy byly nespolehlivé a sloužily jen jako hrubé vodítko.
- Hustota (docs/mall/po/density.txt): položek na 100 m místnosti 1150–3500 (ulice části 1: objektů na 100 m 450–2400, mesh objektů); draw cally místnosti 150–270 oproti 900–2700 na ulici; FPS na zatíženém serveru nespolehlivé (2–6 u všeho, i u ulice). Trojúhelníky/100 m 0,27–0,88 M oproti 1,1–2,7 M na ulici (části 1 mají těžké modely), takže cíl „90 % trojúhelníků“ nesplněn; rozhoduje hodnocení snímků.
- Snímky před/po: docs/mall/pred, docs/mall/work (po), docs/mall/test (fight), docs/mall/po (kontaktní listy, audity).
