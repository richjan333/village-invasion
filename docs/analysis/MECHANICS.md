# Invaze nad Lhotou (ČSSR 1984) – popis mechaniky pro analýzu

Stav: větev `chars-01`, 8. 10. 2026. Engine Godot 4.7, GDScript, 2.5D (3D svět, boční kamera, hráč se hýbe jen po ose X).
Obrázky jsou ve složce `screens/` (seznam na konci). Dokument popisuje, co hra skutečně dělá podle kódu, ne co má dělat.

## 1. Koncept
Rok 1984, vesnice Lhota. Z nebe přiletí vetřelecké stroje a občanská obrana vyhlásí poplach. Kája (zavalitý nerd z 80. let) najde dědovu křesadlovku
a musí projít celou obec zleva doprava na ÚV (konec mapy na x = 445 m). Po cestě ho útočí vlny vetřelců, sousedé se brání z oken, balkonů a barikád
a vtipně na Káju pokřikují. Humor je dobově specifický (Tuzex, monoskop, Rozhlas, „plán splněn na 110 %“).

## 2. Ovládání
A/D nebo šipky chůze, mezerník/W skok, S dřep, levé tlačítko myši střelba (míření myší), R přebití, C nebo E úkryt (snap na nejbližší barikádu a „dash“ k další),
E interakce (hledání v domě, vstup do domu). Gamepad: levá páka pohyb, pravá páka míření, RT střelba, A skok, B dřep, Y úkryt/interakce, X přebití.

## 3. Hráč (Kája)
- Zdraví 100, rychlost 4,6 m/s (v dřepu 1,9), skok 7,6, gravitace 22. Kojot-čas 0,1 s, skokový buffer 0,12 s.
- Zbraň: dvouhlavňová křesadlovka, **brokovnice**: 9 broků v kuželu ±5° (3 poškození na brok, takže zblízka až 27, na dálku mnohem méně), 2 náboje, mezi ranami 0,6 s, přebití 1,1 s, dostřel 40 m, hlaveň 1,05 m od ramenního pivotu. Kopnutí odstrčí hráče o 2 m/s, kamera se zatřese.
- Úkryt: dřep za barikádou blokuje projektily a pomalu léčí. C se přichytí k barikádě (`covers`), střelba z krytu hráče na 0,5 s vysune; dash 9,5 m/s k další barikádě.
- Domácí odpočinek: na dveřích rodinného domu, paneláku, pošty, samošky nebo kina E → 5 s odpočinek (útok se během něj zastaví), plné uzdravení, dveře se pak zavřou (jednou na dům).
- Podpůrná ruka modelu (`ArmB`) se při míření otáčí jako úhel zbraně + π/2, nohy (`LegL/LegR`) a ruka se kývou při chůzi.

## 4. Nepřátelé (`enemy.gd`, spawner `spawner.gd`)
| Typ | HP | Rychlost | Útok | Poznámka |
|---|---|---|---|---|
| runner | 24 | 4,2 | blízký 6 dmg každou 1,0 s | skáče (7,6) |
| heavy | 70 | 1,5 | střela dělem, dostřel 15, 8 dmg, dávka 3, cooldown 3,4 s | pomalý tank |
| drone | 20 | 3,4 | střela, dostřel 11, 6 dmg, cooldown 2,6 s | létá |
Cíl si vybírají podle blízkosti: Káju nebo vesničany. Spawn mimo obrazovku (13,5 až 18,5 m před hráčem 68 %, jinak za ním), nepřátelé dál než 42 m se mažou.
**Smrt:** runner a heavy se převrátí na záda (0,5 s resp. 0,75 s), prach, zůstanou 2,6 s ležet a zapadnou do země; dron se točí k zemi, na dopadu exploduje. Sousedé nezanechávají mrtvolu (viz 5).
Tuning podle zóny (max živých, interval, váhy runner/heavy/drone): zóna 1 6/2,3 s/70-5-25, zóna 2 7/1,9 s/50-18-32, zóna 3 8/1,8, zóna 4 8/1,8, zóna 5 9/1,7, zóna 6 9/1,6.
Scénické přepadení: při překročení x = 34, 70, 105, 130, 160, 185, 205, 230, 258, 290, 320, 348, 372, 395, 415, 432 spadne balíček 3 + zóna (max 8) nepřátel na obě strany.

## 5. Sousedé (`npc.gd`)
- Nemohou se pohybovat. Režimy: **window** (vyklání se z okna, nohy skryté, tělo přes parapet), **cover** (za barikádou nebo za zábradlím balkonu), **stand**.
- Zbraně: pistole (6 nábojů, 4 dmg, 0,42 s, přebití 1,0), brokovnice (2 nábojy, 7 dmg, 0,55 s, přebití 1,5, lámací), puška (4 nábojů, 9 dmg, 0,8 s, přebití 2,0). Dostřel 15, HP 30.
- Stavy: idle, peek (vyklonění a střelba), duck (schování), reload. Při přiblížení hráče pod 9 m vykřiknou jednu z deseti hlášek („Schovej se, ty blázne, zastřelí tě!“), jen jednou.
- Ve vilové čtvrti nejvýš **2 ozbrojení sousedé na dům** (včetně balkonu u domů typu kostka). Okna s sousedem jsou otevřená a vidět do bytu (interior mapping + záclony + otevřená křídla).
- Smrt souseda: zhroutí se, zmenší se a zmizí, „Ztratili jsme souseda!“, počítadlo OBČANÉ klesne. **Záměr: u sousedů žádné mrtvoly.**

## 6. Průběh hry
1. **Intro (řez domem)**: Kája se probudí v ložnici, siréna. Vyhledá z okna kuchyně, pak musí prohledat 4 místa (každé má vtipnou hlášku, flinta tam „být nemůže“), tím se rozloží žebřík na půdu, tam truhla s dědovou brokovnicí. Dům má 3 patra, schodiště a půdní padací dveře.
2. **Odchod z domu**: u dveří zavolá z ulice strýc Milan („Kájo, jsi doma?! Schovej se, jsou tu Američani!“), Kája odpoví („Jdu na ÚV…“). Pak zajde do hloubky domu, řez se změní na normální rodinný dům v řadě (vyroste) a Kája vyjde jeho dveřmi směrem ke kameře na chodník, odkud pokračuje doprava. Milan uteče.
3. **Fáze 1 (první minuta hry)**: sousedé jen v oknech a na balkonech, ulice bez barikád, Rozhlas každých ~12 s vybízí ke stavbě barikád. Cíl: „Sousedé staví barikády – hotovo za N s“.
4. **Fáze 2 (po 60 s)**: objeví se barikády (pytle s pískem, seno, panely, prkna), bedny, sutiny a hlídky na střechách, otřes a hláška „Barikády hotovy!“. Cíl „Dojdi na konec obce – na ÚV“. Sousedé za barikádami jsou nejdřív chránění a tvoří úkryty (`[C]`).
5. **Konec**: x ≥ 445 m (brána) → WIN („PLÁN SPLNĚN NA 110 %“, čas, počet sestřelených a živých občanů), všichni nepřátelé se zničí, hráč nezranitelný. Smrt hráče → LOSE, Enter = znovu.

## 7. Mapa (zleva doprava, `level.gd`)
DOMEK (−17,5 až 0), RODINNÉ DOMKY (0–150), SÍDLIŠTĚ (150–215, paneláky, samoška, kino), NÁMĚSTÍ MÍRU (215–300, pošta, studna, telefonní budka, kaple, barikády), TUZEX A HASIČI (300–348, trafostanice),
SÍDLIŠTĚ II (348–390, lešení „akce Z“), OKRAJ OBCE (390–460, další vilová část, hřiště, brána).
Pod silnicí je řez zeminou s trubkami, stokou a ukrytými relikviemi (dekor, zatím bez herní funkce).
Vilová čtvrť (x 6 až 150 a 392 až 447): chodník, obrubník, asfalt, sloupy s dráty, betonové podezdívky pod plotem, 10 typů domů (4 přibyly, část zrcadlená), zahrady a **nehratelná hloubka**
(druhá a třetí řada domů, boční ulice viditelné mezerami mezi domy). Vizuální kulisa dál: skyline sídliště, kopce, mateřské lodě na obloze.

## 8. Vizuální styl a technika
- Dusk (růžovo-oranžová obloha, teplé slunce), toon shader s obrysy, CRT filtr (scanlines, zrno, chromatická aberrace, vinětace), glow, SSAO, MSAA 2×.
- Postavy: vinylové figurky (velká hlava, tlusté končetiny, matné barvy), toon s měkčími pásmy a teplým okrajovým světlem.
  Modely Kájovy, Milana, 6 vesničanů a 3 vetřelců postavil Codex v Blenderu (tools/codex, tagy `milestone1`, `milan-codex-r*`, `villager_*-codex-r*`, `runner|heavy|drone-codex-r*`); staré verze jsou jako `*_v2.glb`.
- Okna všech budov blikají společně jako nouzové vysílání (shader `tvwindow`), okna se sousedy mají místnost uvnitř (`window_room`).
- Výkon (RX 9060 XT, okno, bez vsync): kolem 11 000 volání vykreslení a ~33 ms na snímek před úpravou; dvě stíny cascade (45 m) = ~6 700 volání a ~21 ms. S vsync v neviditelném okně kompozitor škrtí na 1 snímek/s (týká se jen snímkování z příkazové řádky).

## 9. Známé nedostatky a otevřené otázky
- Auta jsou zatím stará a „hrozná“ (přijde po postavách podle fotek z internetu), zbytek světa (paneláky, náměstí) je stylově plošší než postavy.
- Levá podpůrná ruka Káji v klidové póze prochází trupem (z boční kamery neviditelné), příčně dlouhá při pohledu zepředu.
- Počet občanů ve HUD klesl (kolem 68 oproti dřívějším 96) kvůli limitu 2 sousedů na dům; není jasné, jestli to ovlivňuje cíl hry.
- Okno s místností uvnitř je zatím bledé, málo kontrastní. Boční ulice a hloubka jsou jen kulisa.
- Test `--phasetest` selhává už před těmito změnami. Při startu je v logu chyba „no meta values with the key junk“.
- Mrtví vetřelci zmizí po ~3,6 s, hlavní otázka je, zda mají zůstat déle, nebo se hromadit.
- Další kandidáti: animace přebíjení sousedů s novými modely, obličejové výrazy, zvuky pro nové animace smrti, balance po změnách počtu sousedů.

## 10. Co chceme od analýzy
1. Je smyčka (chůze doprava, vlny, kryt, barikády, domy na léčení) zábavná a srozumitelná? Co chybí, co přebývá?
2. Je obtížnost vyvážená (HP, damage, četnost vln, zóny), hlavně s ohledem na pouhé 2 náboje a hitscan?
3. Fungují sousedé jako herní prvek (úkryty, hlášky, riziko), když nemohou umřít natrvalo vizuálně a jsou nepohyblivý?
4. Je vizuální styl sjednocený (vinylové postavy vs. plochý toon svět), co upravit nejdřív?
5. Technika: výkon, struktura kódu (level.gd má přes 1 600 řádků), rizika.
6. Konkrétní návrhy na dalších 5 kroků.

## Seznam snímků (`shots/`)
01 intro probuzení, 02 řez domem, 03 pohled z okna, 04 až 09 odchod z domu (Milan volá, Kája vstoupí do hloubky, dům se změní, vyjde ke kameře, chodník, Milan uteče),
10 začátek ulice, 11 detail otevřeného okna, 12 balkon, 13 boční ulice, 14 zahrady a další řady domů, 15 příchod vetřelců, 16 střelba, 17 až 19 pád vetřelců (3 okamžiky),
20 fáze 2 s barikádami, 21 úkryt, 22 až 26 zóny (sídliště, náměstí, Tuzex, sídliště II, okraj obce), 27 brána, 28 podzemí.

## Změny po první analýze (9. 10. 2026)
Opravené chyby: počítání zabití při výhře, chyba „junk“ v barikádách, `--phasetest` a `--hometest`, přepadení respektují strop, hitscan z kapsle nepřítele,
runneři se nenavrství na hráče, dron padá na skutečnou zem, Milan se nepočítá mezi občany, sousedé míří většinou na nepřátele (94 %).
Herní změny: brokovnice s kuželem broků, hotová barikáda je kryt okamžitě (ne až po 60 s), další místa k odpočinku, spawn vždy mimo obraz podle poměru stran,
kamera nižší (podzemí ~25 % obrazu) s delším výhledem, Rozhlas komentuje každou zónu, konec ukazuje „skutečně X %“.
Vizuál: každý druh vetřelce má vlastní odstín (runner vínový, heavy zelený, dron oranžový), obrysy světa tenčí než postav, hloubková mlha, blikání oken zklidněné a vypínatelné klávesou F,
Kája je za barikádou vidět jako průsvitná silueta. Záměrně nezměněno: rychlý postup doprava je žádoucí a kryt proti střelám a dronům zůstává silný.
Nezpracováno: tuzexové bony, sousedé házející zásoby, walkman jako zpomalení, rozdělení `level.gd`, bubliny sousedů se stále mohou překrývat.
