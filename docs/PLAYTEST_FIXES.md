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
| 15 | Rozpohybovat scénu ÚV. | Claude | Předáno Claude Sonnet 5.5; probíhá |
| 16 | Zlepšit modely ve scéně ÚV. | Codex | Upraveno; materiály, hrany, detaily obličejů |
| 17 | Kája potřebuje civilní vzhled beze zbraně v ÚV. | Codex | Opraveno; civilní paže a skrytá zbraň, test přepnutí |
| 18 | Po ÚV bliká zem. | Codex | Opraveno; odstraněn překryv podlah obou částí |
| 19 | Po ÚV prázdno; doplnit ulici, trávu a prostředí. | Codex | Doplněno; chodníky, trávníky, lavičky a servisní průchody |
| 20 | Děda po vyklepání vetřelce nečinně stojí; má klidně odejít. | Claude | Předáno Claude Sonnet 5.5; probíhá |
| 21 | Není jasný cíl hledání podivností a stop. | Claude | Předáno Claude Sonnet 5.5; probíhá |
| 22 | Prázdné plochy mezi paneláky. | Codex | Doplněno; nové zelené a obytné pásy mezi bloky |
| 23 | Průmyslové části chybí materiály, textury a barvy. | Codex | Opraveno; zachování materiálů při slučování, procedurální povrchy |
| 24 | Nečinný vetřelec v průmyslové části. | Claude | Předáno Claude Sonnet 5.5; probíhá |
| 25 | Nečinní civilisté v průmyslové části. | Claude | Předáno Claude Sonnet 5.5; probíhá |
| 26 | Nový vetřelec vypadá jako žlutá koule. | Codex | Opraveno; animace zachovává měřítko oka jezdce, RIDERTEST PASS |
| 27 | V průmyslu a dále klesá plynulost a hra se zadrhává. | Codex | Opraveno prohledávání světa při tvorbě trávy; změřen profil pěti zón, aktivní boje dále ověřit |
| 28 | Fialové boule v dálce a bubliny za zatáčkou. | Codex | Upraveno; nízké matné hřebeny místo svítících fialových kopulí |
| 29 | Není jasné, co jsou uzly a co s nimi. | Claude | Předáno Claude Sonnet 5.5; probíhá |
| 30 | V lese příliš mnoho světla za stromy. | Codex | Upraveno; tlumený noční horizont, herní náhled |
| 31 | V lese chybí textury na mnoha objektech. | Codex | Opraveno zachování materiálů; sjednocené procedurální povrchy |
| 32 | Hajný nemá jasnou roli; patří na posed. | Claude: chování; Codex: posed | Posed hotový; chování a role u Clauda |
| 33 | Ostré přechody mezi biomy. | Codex | Doplněno; 65m světelné prolnutí a 36m přechodové pásy terénu |
| 34 | Boženka by měla aktivně střílet. | Claude | Předáno Claude Sonnet 5.5; probíhá |
| 35 | JZD nemá dost detailů a textur. | Codex | Doplněno; materiály, palety, nádoby a zarostlé pásy |
| 36 | Rozuzlení působí divně; revidovat návaznost a vyznění. | Claude | Předáno Claude Sonnet 5.5; probíhá |

## Ověření prvního grafického balíku

- `PLAYTEST_WORLD PASS`: materiály po sloučení, tráva na otočené silnici, civilní paže, měřítko oka, parkovací desky, pomník, poškození bez kolizí, odstranění překryvu podlah.
- `GRAPHICS_F3 OK`: maska trávy, postavy, koruny a jehličí.
- `SQUARE_LAYOUT OK`: uložená mapa i generovaná mapa.
- `WALKTEST OK`: fyzický průchod 1010–1948 m, 13 střetů, 5/5 checkpointů, 4/5 stop po cestě, 59 zabití, tři ověřené respawny.
- `TURNTEST OK`: otočení kamery, přepnutí souřadnic a cesta do lesa.
- `RIDERTEST OK`: varování, útok, štít a zranitelnost jezdce.
- Výkon náměstí: původní `db3cf23` nesplnil limit (+534 draw calls); po opravě usazených trosek PASS (+357 při limitu +400). Klid/boj/trosky: 2487/2783/3021 → 2451/2661/2808 draw calls. Stejný host a stejný vestavěný test, postupné běhy. Frame time kolísala přibližně 10–13 ms; není to garance FPS na jiném stroji.

Úpravy jsou zatím v oddělených větvích. Chování předané Claudovi není označené za hotové. Headless engine při ukončení některých testů stále vypisuje resource/ObjectDB cleanup warnings.

První Claudův balík: `3043f62`, převzatý do grafické větve jako `f58da34`. Integrované ověření: `DEATHTEST OK`, `BEHAVIORTEST[carry] OK`. Doplňková kontrola zajišťuje, že sousedům po odložení nákladu nezmizí ruce.

## Profil druhé části před přidáním živých svědků

Stejný host, Vulkan Forward+, 1280 × 720, vsync vypnutý. V každé zóně 4 s na ustálení a pak 120 snímků, hráč stojí a střety jsou pozastavené. Profil zachycuje i průběžné dosazování trávy. Není to slib FPS v boji; finální živé postavy mohou výsledky změnit.

| Zóna | Původní průměr / p95 | Upravený průměr / p95 |
|---|---:|---:|
| Sídliště | 6,57 / 6,82 ms | 4,76 / 4,76 ms |
| Průmysl | 6,01 / 6,10 ms | 5,01 / 6,06 ms |
| Pole | 32,16 / 51,85 ms | 3,98 / 4,17 ms |
| Les | 32,24 / 51,39 ms | 5,41 / 5,56 ms |
| JZD | 6,30 / 6,67 ms | 5,04 / 5,56 ms |

Opakovatelný profil: `godot --disable-vsync --path . scenes/tests/playtest_route_perf.tscn -- --skipintro`. Vizuální materiály rozlišují rezavou ocel, dřevo, vláknitou slámu a vlnitý eternit; lesní hlína nedostává mokrý asfaltový profil. Polím byly zklidněny původní neonové barvy oblohy a nízkým horizontům odstraněno fialové svícení.
