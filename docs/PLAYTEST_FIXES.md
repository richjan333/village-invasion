# Úplný seznam připomínek z hraní

Základ: `testing-f3` / `db3cf23`. Grafiku a výkon řeší Codex ve větvi `fixes/playtest-world-polish`, chování a příběh Claude Sonnet 5.5 ve větvi `fixes/playtest-behavior`. Stav se mění až po konkrétní opravě a ověření.

| ID | Připomínka | Odpovědnost | Stav |
|---|---|---|---|
| 01 | Smrti vetřelců působí divně. | Claude | Převzato; DEATHTEST OK |
| 02 | Tráva roste na kolmých silnicích. | Codex | Opraveno; test otočené silnice a asfaltu |
| 03 | Chybí tráva před sídlištěm. | Codex | Opraveno; registrace silnějšího podkladu trávníku |
| 04 | Divná okna paneláků; prověřit zbytky původních objektů. | Codex | Upraveno; odstraněno prosvítání protějších oken |
| 05 | Sousedé nosí věci příliš rychle a předměty nedrží správně. | Claude + Codex | Doplněné plynulé zatáčení, úchopy podle předmětu a modelu, tlačení kolečka a vedené položení; CARRY_REVIEW (6 × 12), BEHAVIORTEST[carry] a BARRICADETEST OK; viz BARRICADE_CARRY.md |
| 06 | Kája prochází zastávkou; posunout ji ke kameře. | Codex | Opraveno; přístřešek i popisky +1,1 m v Z |
| 07 | Ceduli parkoviště chybí deska. | Codex | Opraveno; 3 desky v uložené mapě i generátor |
| 08 | Postupně přidávat trosky a poškození domů. | Codex | Implementováno; poškození po 60/180 s, bez nových kolizí |
| 09 | Od hospody chybí chodník. | Codex | Opraveno; návazný chodník 680–857 m |
| 10 | Za hospodou zasahuje nápis do branky. | Codex | Opraveno; cedule mimo branku, doplněný sloupek |
| 11 | Obchodák nemá spodní výlohy; doplnit sklo a viditelné vybavení. | Codex | Opraveno; sklo, rámy a regály za výlohami |
| 12 | Pomník u obchodáku nutí skákat; posunout dozadu včetně kolize. | Codex | Opraveno; pomník i kolize Z −2,5 m |
| 13 | Červené kruhy na náměstí nemají jasný význam. | Codex | Opraveno; kruhy jen při varování, popisek a dopad |
| 14 | Špatná plynulost na náměstí. | Codex | Opraveny zjištěné příčiny; výkonový test PASS, další hraní žádoucí |
| 15 | Rozpohybovat scénu ÚV. | Claude | Převzato; gestikulace, pohledy, vstávání a reakce na výbuch, UV / UVSKIP test OK |
| 16 | Zlepšit modely ve scéně ÚV. | Codex | Upraveno; materiály, hrany, detaily obličejů |
| 17 | Kája potřebuje civilní vzhled beze zbraně v ÚV. | Codex | Opraveno; civilní paže a skrytá zbraň, test přepnutí |
| 18 | Po ÚV bliká zem. | Codex | Opraveno; odstraněn překryv podlah obou částí |
| 19 | Po ÚV prázdno; doplnit ulici, trávu a prostředí. | Codex | Doplněno; chodníky, trávníky, lavičky a servisní průchody |
| 20 | Děda po vyklepání vetřelce nečinně stojí; má klidně odejít. | Claude | Převzato; po scénce klidně odejde, GRANNY test OK |
| 21 | Není jasný cíl hledání podivností a stop. | Claude | Převzato; konkrétní interakce E, komentář podivnosti, značka a složka přes Tab; CLUE test OK |
| 22 | Prázdné plochy mezi paneláky. | Codex | Doplněno; nové zelené a obytné pásy mezi bloky |
| 23 | Průmyslové části chybí materiály, textury a barvy. | Codex | Opraveno; zachování materiálů při slučování, procedurální povrchy |
| 24 | Nečinný vetřelec v průmyslové části. | Claude | Převzato; vetřelec přichází k závoře a hledá propustku, INDUSTRY test OK |
| 25 | Nečinní civilisté v průmyslové části. | Claude | Převzato; svědci reagují a gestikulují, INERT test všech 8 rolí OK |
| 26 | Nový vetřelec vypadá jako žlutá koule. | Codex | Opraveno; animace zachovává měřítko oka jezdce, RIDERTEST PASS |
| 27 | V průmyslu a dále klesá plynulost a hra se zadrhává. | Codex | Opraveno prohledávání světa při tvorbě trávy; profil pěti zón a fyzický průchod 13 střety OK |
| 28 | Fialové boule v dálce a bubliny za zatáčkou. | Codex | Upraveno; nízké matné hřebeny místo svítících fialových kopulí |
| 29 | Není jasné, co jsou uzly a co s nimi. | Claude + integrace Codex | Hotovo; vysvětlení, 3 buňky, šipka, štít a odezva zásahů; NODES test OK včetně zhasnutí |
| 30 | V lese příliš mnoho světla za stromy. | Codex | Upraveno; tlumený noční horizont, herní náhled |
| 31 | V lese chybí textury na mnoha objektech. | Codex | Opraveno zachování materiálů; sjednocené procedurální povrchy |
| 32 | Hajný nemá jasnou roli; patří na posed. | Claude: chování; Codex: posed | Posed i role hotové; HUNTER test střelby OK |
| 33 | Ostré přechody mezi biomy. | Codex | Doplněno; 65m světelné prolnutí a 36m přechodové pásy terénu |
| 34 | Boženka by měla aktivně střílet. | Claude | Převzato; BOZENKA test střelby, míření a zásahů OK |
| 35 | JZD nemá dost detailů a textur. | Codex | Doplněno; materiály, palety, nádoby a zarostlé pásy |
| 36 | Rozuzlení působí divně; revidovat návaznost a vyznění. | Claude + integrace Codex | Revidováno; závěr podle stop, záchrana a zpráva ÚV; ENDING test s 5/5 důkazy i přeskočením OK |
| 37 | Kostrbaté a divné vyklánění sousedů z oken. | Codex | Přepracováno; plynulé stažení/otočení/vyklonění, ruka na předpažbí, skutečné ústí hlavně, odstraněné staré rámy paneláků; následně náklon 5,7°, menší posun a geometrické omezení trupu za fasádou/parapetem; WINDOW_TEST PASS pro šest modelů |

## Předchozí zadání: Kájův dům

Tyto body byly vyřešené před novým průchodem a jsou již součástí základu `testing-f3` / `db3cf23`:

- Doplněná futra mezi místnostmi a dveřní otvory zúžené na přibližně 1,1 m.
- Přepracované schody na dvě ramena s podestou a 26 stupni; návaznost pohybu přes interakci E.
- Upravené materiály, osvětlení, hrany nábytku a výraznost vzorů podle dokumentace nové grafiky.
- Zachované Claudovy úpravy úvodního telefonátu a plynulého odchodu z domu.
- Samostatná návrhová větev, následné sloučení a spuštěná testovací verze; ověřený průchod úvodem (`INTROTEST PASS`).

## Ověření integrovaného balíku

- `PLAYTEST_WORLD PASS`: materiály po sloučení, suchá lesní hlína, tráva mimo otočenou silnici, civilní paže, měřítko oka jezdce, cedule, pomník, poškození bez nových kolizí a odstranění překryvu podlah. Přidáno ověření skutečného směru spojenecké střelby a správné vzdálenosti po otočce.
- `GRAPHICS_F3 OK`; `SQUARE_LAYOUT OK` pro uloženou i generovanou mapu; `TURNTEST OK`.
- `WALKTEST OK`: fyzický průchod 1010–1948 m, 13 střetů, 5/5 checkpointů, 59 zabití a tři ověřené návraty po smrti. Čtyři stopy se sbírají po cestě; pátá až po skutečné záchraně krav ve finále.
- `DEATHTEST`, `CARRY`, `GRANNY`, `INDUSTRY`, `INERT`, `HUNTER`, `BOZENKA`, `RIDERTEST`, `CLUE`, `NODES`: OK. Náklad drží všechny měřené vzorky, rychlost s nákladem nejvýše 1,35 m/s, zpět 2,2 m/s. Střelba spojenců je podpůrná; běžný střet zůstává úkolem hráče.
- `UVTEST OK`, `BEHAVIORTEST[uv] OK`, `BEHAVIORTEST[uvskip] OK`: celá animace i přeskočení. Původní `UVTEST` byl aktualizovaný na platný návrat do druhé části místo starého místa na náměstí. `INTROTEST PASS` ověřuje také dřívější úpravy domu a odchod na ulici.
- `FINALETEST OK`: tři uzly, konečný počet posil, tři zachráněné krávy a stav WIN. `ENDING OK` s plnou složkou bez přeskočení (47,4 s do závěrečné karty) i s přeskočením. Zpráva rozlišuje 0–2 / 3–4 / 5 důkazů. Souhrn používá skutečně nalezené stopy.
- `COVERTEST OK`: pytle, květináč a vrak se rozpadají; usazené kusy se slučují a nepřidávají kolize.
- `SELFTEST PASS` a `PART2TEST OK`.

Dlouhé titulky a úkoly se zalamují, souhrn důkazů má čas podle délky. Během epilogu složka nepřekrývá repliky. Po záchraně se úkol změní; hra už nevyzývá k ničení vypnutých uzlů. Vzdálenost po otočce neobsahuje technický kilometr navíc.

## Výkon náměstí

Stejný vestavěný test a stejný host, stojící hráč bez `--autoplay`. Původní `db3cf23`: klid / boj / trosky **2487 / 2783 / 3021** kreslicích volání, nárůst **+534**, FAIL. Po úpravě trosek: **2448 / 2705 / 2797**, nárůst **+349**, PASS při nezměněném limitu +400. Čas snímku během těchto vzorků přibližně 10–14 ms.

Ke sloučení patří také potrhané pytle, zemina, základ květináče a vyhořelý vrak, které dříve zůstávaly samostatné. Trosky zůstávají viditelné.

## Profil druhé části

Krátký klidový profil používá skutečnou scénu, osvětlení, živé postavy a trávu. Spouštění střetů je vypnuté v `_process` i `_physics_process`; profil kontroluje nulový počet nepřátel, před každým vzorkem čeká na ustálení trávy a pak měří 120 snímků. První pokus vypínal jen `_process` a pro toto srovnání se nepoužívá.

Godot 4.7.1, Vulkan Forward+, AMD RX 7700 XT, stejná pozorovací místa a opravený profil pro původní i spojenou verzi:

| Zóna | Původní průměr ms | Po úpravách ms | Po úpravách p95 ms | Kreslicí volání před → po |
|---|---:|---:|---:|---:|
| Sídliště | 5,81 | 4,54 | 4,76 | 541 → 534 |
| Průmysl | 4,17 | 4,11 | 4,17 | 402 → 570 |
| Pole | 26,51 | 5,25 | 5,56 | 949 → 688 |
| Les | 28,64 | 5,72 | 6,06 | 919 → 827 |
| JZD | 5,10 | 3,95 | 4,17 | 458 → 430 |

Spuštění: `godot --disable-vsync --path . scenes/tests/playtest_route_perf.tscn -- --skipintro`.

Měření jsou orientační na tomto stroji, nikoli příslib FPS na jiném hardwaru. V průmyslu přibyly živé postavy; zlepšení se proto neposuzuje jen podle počtu kreslicích volání.

## Rozsah a předání

Grafiku, materiály, modely, prostředí a výkon upravil Codex; chování, stopování a příběh byly výslovně předané Claude Sonnet 5.5 a poté integrované a zkontrolované. Zachované jsou i dřívější Claudovy změny úvodu. Vývoj probíhal odděleně ve větvích `fixes/playtest-world-polish` a `fixes/playtest-behavior`, integrační cíl je `testing-f3`.

Statická Boženka se vynechává při stavbě scény a hajný je samostatný uzel na posedu. `BakedEraser` a dodatečné vyřezávání okolní geometrie byly odstraněné. Grafické změny jsou připravené k dalšímu hráčskému posouzení; automatické testy nehodnotí výtvarný vkus ani ideální obtížnost podpůrné palby. Skutečný zvuk bučení zatím není doplněný, v epilogu jej zastupuje text. Engine při ukončení některých testů stále vypisuje resource/ObjectDB cleanup warnings.

## Následná úprava: sousedé v oknech

Podrobnosti: `docs/NEIGHBOUR_WINDOWS.md`. Zmenšený náklon, plynulý rozjezd a dojezd, otočení uvnitř a opětovné vyklonění, ukotvení podle proporcí modelu a podpůrná ruka u předpažbí. Ve skutečných panelácích byly nalezeny a odstraněny staré nadměrné rámy ze saved scény; jde o další konkrétní příčinu původního bodu 04. Nová kontrola náměstí po této úpravě: PERFTEST OK, +329 při limitu +400.
