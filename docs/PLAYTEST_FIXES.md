# Úplný seznam připomínek z hraní

Základ: `testing-f3` / `db3cf23`. Grafiku a výkon řeší Codex ve větvi `fixes/playtest-world-polish`, chování a příběh Claude Sonnet 5.5 ve větvi `fixes/playtest-behavior`. Stav se mění až po konkrétní opravě a ověření.

| ID | Připomínka | Odpovědnost | Stav |
|---|---|---|---|
| 01 | Smrti vetřelců působí divně. | Claude | Převzato; DEATHTEST OK |
| 02 | Tráva roste na kolmých silnicích. | Codex | Opraveno; test otočené silnice a asfaltu |
| 03 | Chybí tráva před sídlištěm. | Codex | Opraveno; registrace silnějšího podkladu trávníku |
| 04 | Divná okna paneláků; prověřit zbytky původních objektů. | Codex | Upraveno; odstraněno prosvítání protějších oken |
| 05 | Sousedé nosí věci příliš rychle a předměty nedrží správně. | Claude | Převzato; držení 10 605/10 605 vzorků OK, náklad 1,35 m/s |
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
| 27 | V průmyslu a dále klesá plynulost a hra se zadrhává. | Codex | Opraveno prohledávání světa při tvorbě trávy; změřen profil pěti zón, aktivní boje dále ověřit |
| 28 | Fialové boule v dálce a bubliny za zatáčkou. | Codex | Upraveno; nízké matné hřebeny místo svítících fialových kopulí |
| 29 | Není jasné, co jsou uzly a co s nimi. | Claude | Předáno Claude Sonnet 5.5; probíhá |
| 30 | V lese příliš mnoho světla za stromy. | Codex | Upraveno; tlumený noční horizont, herní náhled |
| 31 | V lese chybí textury na mnoha objektech. | Codex | Opraveno zachování materiálů; sjednocené procedurální povrchy |
| 32 | Hajný nemá jasnou roli; patří na posed. | Claude: chování; Codex: posed | Posed i role hotové; HUNTER test střelby OK |
| 33 | Ostré přechody mezi biomy. | Codex | Doplněno; 65m světelné prolnutí a 36m přechodové pásy terénu |
| 34 | Boženka by měla aktivně střílet. | Claude | Převzato; BOZENKA test střelby, míření a zásahů OK |
| 35 | JZD nemá dost detailů a textur. | Codex | Doplněno; materiály, palety, nádoby a zarostlé pásy |
| 36 | Rozuzlení působí divně; revidovat návaznost a vyznění. | Claude | Předáno Claude Sonnet 5.5; probíhá |

## Předchozí zadání: Kájův dům

Tyto body byly vyřešené před novým průchodem a jsou již součástí základu `testing-f3` / `db3cf23`:

- Doplněná futra mezi místnostmi a dveřní otvory zúžené na přibližně 1,1 m.
- Přepracované schody na dvě ramena s podestou a 26 stupni; návaznost pohybu přes interakci E.
- Upravené materiály, osvětlení, hrany nábytku a výraznost vzorů podle dokumentace nové grafiky.
- Zachované Claudovy úpravy úvodního telefonátu a plynulého odchodu z domu.
- Samostatná návrhová větev, následné sloučení a spuštěná testovací verze; ověřený průchod úvodem (`INTROTEST PASS`).

## Ověření prvního grafického balíku

- `PLAYTEST_WORLD PASS`: materiály po sloučení, tráva na otočené silnici, civilní paže, měřítko oka, parkovací desky, pomník, poškození bez kolizí, odstranění překryvu podlah.
- `GRAPHICS_F3 OK`: maska trávy, postavy, koruny a jehličí.
- `SQUARE_LAYOUT OK`: uložená mapa i generovaná mapa.
- `WALKTEST OK`: fyzický průchod 1010–1948 m, 13 střetů, 5/5 checkpointů, 4/5 stop po cestě, 59 zabití, tři ověřené respawny.
- `TURNTEST OK`: otočení kamery, přepnutí souřadnic a cesta do lesa.
- `RIDERTEST OK`: varování, útok, štít a zranitelnost jezdce.
- Výkon náměstí: původní `db3cf23` nesplnil limit (+534 draw calls); po finální opravě usazených trosek PASS (+349 při limitu +400). Klid/boj/trosky: 2487/2783/3021 → 2448/2705/2797 draw calls. Stejný host a stejný vestavěný test, postupné běhy. Frame time kolísala přibližně 10–14 ms; není to garance FPS na jiném stroji.

Úpravy se integrují do `fixes/playtest-world-polish`; samostatně se ověřují grafika, chování a návaznost příběhu. Stav jednotlivých bodů je v tabulce výše. Headless engine při ukončení některých testů stále vypisuje resource/ObjectDB cleanup warnings.

První Claudův balík: `3043f62`, převzatý do grafické větve jako `f58da34`. Integrované ověření: `DEATHTEST OK`, `BEHAVIORTEST[carry] OK`. Doplňková kontrola zajišťuje, že sousedům po odložení nákladu nezmizí ruce.

## Profil druhé části

Finální profil pěti zón se opakuje s vypnutým fyzikálním spouštěním střetů. První pomocný profil vypínal pouze `_process`; pro klidové srovnání proto není použitelný. Opravený profil navíc ověřuje nulový počet aktivních nepřátel. Původní verze v tomto opraveném testu: sídliště 5,81 ms, průmysl 4,17 ms, pole 26,51 ms, les 28,64 ms, JZD 5,10 ms (průměr; finální srovnání bude doplněno po integraci postav).

Opakovatelný profil: `godot --disable-vsync --path . scenes/tests/playtest_route_perf.tscn -- --skipintro`. Vizuální materiály rozlišují rezavou ocel, dřevo, vláknitou slámu a vlnitý eternit; lesní hlína nedostává mokrý asfaltový profil. Polím byly zklidněny původní neonové barvy oblohy a nízkým horizontům odstraněno fialové svícení.

Živé postavy: převzaté `84bccd8` a `ca04352`. V integrované verzi se původní Boženka vynechává již při stavbě scény, hajný je zachovaný jako samostatný uzel na posedu. Není potřeba dodatečně vyřezávat trojúhelníky okolního prostředí. Testy: INERT / INDUSTRY / GRANNY / HUNTER / BOZENKA OK.

Scéna ÚV a stopy: převzaté `7661eec` a `f74b651`. Integrované testy `BEHAVIORTEST[uv] OK`, `BEHAVIORTEST[uvskip] OK`, `BEHAVIORTEST[clue] OK`. Opakovaný průchod s živými postavami: `WALKTEST OK`, 13 střetů, 5/5 checkpointů, 59 zabití a tři respawny. Pátý důkaz se připisuje až po skutečné záchraně krav ve finále, které tento průchod nenahrazuje.

Finální kontrola náměstí po integraci: `PERFTEST OK`, nárůst +349 (limit +400). Do sdílených skupin trosek se ukládají také potrhané pytle, rozsypaná zemina, základ květináče a vyhořelý vrak. Při měření se nepoužívá `--autoplay`, aby automatický hráč nezměnil porovnávaný záběr. `PLAYTEST_WORLD PASS` v režimu s přeskočeným úvodem i explicitní výchozí suchý povrch v materiálech.
