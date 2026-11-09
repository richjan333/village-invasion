# Po JZD: Čmelák a talíř – návrh dalších částí

Stav: **odsouhlaseno 2026-10-31**, staví se. Navazuje na konec 2. části
(JZD v2, `docs/DESIGN_jzd_v2.md`: Kája chytí Boženku za ruku, talíř odlétá k mateřské lodi).
Vychází z Richova náčrtu z 2026-10-31.

**Rozhodnutí (Rich, 2026-10-31):** souhlas se vším v tomto dokumentu, s jedinou změnou:
- Hra se dělí na **3. část „Čmelák"** (Boženka → letiště → let → přistání na talíři) a **4. část „Talíř"** (interiér → konec).
- **Zetor jen krátce:** asi minuta jízdy hned za JZD, pak Kája se Zetorem **zapadne do bláta** a dál jde pěšky.
  Les a pole se chodí pěšky (§3.2). Hláška o odezvě jako Zetor na konci zůstává.
- Objekty pro Tripo se průběžně zapisují do `docs/tripo_status.md` (oddíl „Plán pro 3. a 4. část").
- Pořadí realizace podle §5, začíná se prototypem letu (`scenes/tests/flight_test.tscn`).

## 1. Kostra příběhu (Richův náčrt)

1. **Boženka** po záchraně řekne, že viděla, jak krávy odvážejí do „toho velkého talíře na nebi".
   Rozhodnutí: na letiště, půjčit si práškovací letadlo a doletět tam.
2. **Les**, pak zase **pole**, nakonec **letiště**.
3. **Řídící věž:** Kája vyleze nahoru, operátor letového provozu brání vrcholek. Domluví se s ním, kde jsou klíče od hangáru.
4. **Hangár:** Kája odemkne, nasedne do práškovacího letadla.
5. **Let:** nová hratelnost, vzdušné souboje.
6. **Přistání na velkém talíři.**
7. **Interiér talíře:** probojovat se do skladu krav, cestou najde **UFO zbraň**.
8. **Sklad krav:** jak s nimi dolů? → **můstek**, souboj s **bossem**.
9. **Přistání s talířem** u JZD, krávy se snesou paprskem do ohrady. Hláška: řízení má **stejnou odezvu jako Zetor**.
10. **Zakončení:** otevřené, návrhy v §6.

## 2. Zpětná vazba

### Co je silné
- **Gradace sedí.** 1. část vesnice, 2. část stopy, 3. část protiútok. Hráč poprvé jde *za* vetřelci, ne před nimi.
- **Práškovací letadlo je skvělá volba.** Česky typické (Z-37 Čmelák z JZD letišť), směšné jako stíhačka,
  a dává přirozenou „zbraň": postřik. Drony se v oblaku chemie zadrhávají, to je vtip i mechanika zároveň.
- **Operátor na věži** je dobrá postava: člověk, který brání svůj kousek světa a nevěří nikomu. Hodí se k humoru
  hry (byrokracie, předpisy) a dává chvíli bez střílení.
- **Krávy se vrací do JZD.** Uzavře to smyčku z 2. části a hláška se Zetorem je přesně ten domácí humor, který hra má.
- **Míchání žánrů** je to, co Rich chtěl (viz JZD v2: líbily se mu všechny styly). Let je jeho přirozené místo.

### Rizika (upřímně)
1. **Let je nový žánr, technicky největší kus práce.** Nové ovládání, nová kamera, noví nepřátelé, kteří se chovají
   ve vzduchu, a hlavně svět, který se míjí 30–40 m/s místo 4,6 m/s. Za 3 minuty letu je to 6–7 km scenérie.
   Volné 3D souboje (jako letecký simulátor) by byly projekt sám o sobě a s bočním 2,5D pohledem hry se nesnesou.
   **Doporučení:** let jako **boční střílečka** (shmup) ve stejné rovině jako celá hra; letadlo se drží v okně
   obrazovky, svět pod ním „běží jako pás" (opakované dlaždice polí, lesů, mraků). Prototyp v šedých krabicích
   udělat **jako úplně první věc**, protože rozhodne, jestli celá třetí část funguje.
2. **Les a pole hráč zrovna prošel ve 2. části.** Další cesta stejnými kulisami bude působit jako opakování.
   Řešení: jiná denní doba (svítání po noční JZD), jiná trasa (lesní průsek, meliorační kanál) a minuta na Zetoru
   na začátku (§3.2, rozhodnuto); zbytek pěšky.
3. **Věž je další svislé stoupání hned po JZD v2.** Aby se to neopakovalo: věž *zevnitř* (schodiště, patra, operátor
   střílí shora a hráč se kryje), ne další schody po balících.
4. **Interiér talíře je celá nová sada grafiky** (sci-fi chodby). Tripo kredity jsou podle `docs/tripo_status.md`
   skoro vyčerpané a Tripo navíc neumí dobře modulární díly. Interiér bude procedurální / Blender sada s
   emisivními panely; Tripo jen pro postavy a pár hrdinských rekvizit.
5. **Rozsah.** Celé to dohromady je stejně velké nebo větší než 2. část (odhad 40–50 minut hraní).
   **Rozhodnuto: dvě části.** 3. část „Čmelák" (Boženka → letiště → let → přistání na talíři, cliffhanger)
   a 4. část „Talíř" (interiér → sklad → můstek → přistání v JZD → konec). Každá je pak dotažitelná zvlášť.
6. **Proč krávy?** Podle rozhodnutí z 2. části se to vysvětlí až později. Můstek s bossem je ideální místo.
   Návrh odpovědi v §6.

## 3. Části jednotlivě

Odhady délky jsou pro první průchod.

### 3.1 Rozhovor s Boženkou (1–2 min)
- Místo: JZD po odletu talíře, svítá (navazuje na kokrhání z JZD v2, akt 3).
- Forma: krátká scéna s bublinami jako ÚV / Milan (`UvScene`, `MilanScene`, `Hud.show_caption`, `card_in`).
  Kamera blíž (`cam.focus_*`). Boženka už ve hře je (`Part2Cast`, mluvčí `bozenka`).
- Obsah: „Já to říkám od jara!" (její hláška z 2. části) → viděla, kam je nosí: do toho velikánského nad mraky.
  Kája: tam se nedoskáče. Boženka: „Na letišti maj Čmeláka. Ten se tam vyškrábe." Cíl na HUD: *Letiště JZD*.
- Pokud hráč nasbíral 5/5 důkazů, Kája má navíc poznámku ke zprávě pro ÚV (odměna slíbená v 2. části).

### 3.2 Les a pole (5–8 min dohromady)
- Kit: `Part2Kit`, `nature.gd` (Tripo stromy, keře, tráva), `forest_*`, `fields_*`. Nová jen trasa a dressing.
- Denní doba: les za svítání (mlha, paprsky), pole dopoledne. `Part2Env` už umí měnit světlo podle zóny.
- Nepřátelé: drony a runneři, jezdec na polní cestě. Žádný nový druh, rozdíl dělá prostředí.
- **Zetor (rozhodnuto: jen minuta).** Boženka hráči půjčí JZD Zetor hned za vraty JZD. Asi minuta jízdy po polní cestě:
  traktor líně zrychluje, dlouho brzdí a pozdě reaguje, takže hráč tu „odezvu" zná z rukou a hláška na konci 4. části
  dostane pointu. Na rozbahněném úseku Zetor **zapadne do bláta** (kola se protáčí, bláto stříká, Kája zkusí ještě jednou,
  pak slézá: „Tak pěšky."). Traktor tam zůstane stát jako kulisa. Les a pole pak **pěšky**.
- Technika jízdy: hrdina sedí na traktoru (`player.locked`, traktor `tractor.glb` jede po ose x s vlastní setrvačností),
  žádné řízení do hloubky, jen plyn / brzda, výskok `jump` na traktoru nefunguje.

### 3.3 Letiště a řídící věž (5–7 min)
- Malé zemědělské letiště: travnatá dráha, větrný rukáv, sudy s chemií, buňka, hangár, věž (3–4 patra).
- Venku krátký boj (vetřelci hledají letadla, ať je nikdo nepronásleduje). Hangár je zamčený.
- **Věž zevnitř:** schodiště po patrech, každé patro krátká přestřelka nebo kryt. Shora střílí **operátor**
  (`StageShooter` jako Boženka v okně) na všechno, co leze nahoru, Káju nevyjímaje. Hráč se kryje (`C`, krytí už hra má).
- **Domluva:** nahoře operátor nevěří, že Kája není převlečený vetřelec. Krátká humorná výměna (předpis, heslo,
  „ukažte občanku"). Pak řekne, kde jsou klíče: např. „v hangáru na hřebíku, ale klíč od hangáru má vedoucí v šuplíku
  a šuplík je zamčený tím klíčem v hangáru". Kája rozbije šuplík pažbou. Krátký gag, žádná dlouhá hádanka.
- Interakce `E` s předmětem, stejně jako u důkazů (`Part2Evidence`).

### 3.4 Hangár a Čmelák (1–2 min)
- Kája otevře vrata (animace vrat, světlo dovnitř), Čmelák stojí uvnitř. Nasednutí jako scéna (stačí fade).
- Operátor z věže do vysílačky: povolení ke vzletu „nemáte, ale letíte". Start po dráze je první krok letového režimu.

### 3.5 Vzdušné souboje (6–8 min)
**Princip: boční 2,5D střílečka**, stejná kamera jako celá hra, jen dál (víc vidět dopředu).
- **Ovládání:** nahoru/dolů = výška, vlevo/vpravo = zrychlit / přibrzdit v rámci okna obrazovky. Letadlo se samo nese
  dopředu. Žádné přemety, žádné kolmé zatáčení. Gamepad i klávesy jako dnes (`GameInput`).
- **Zbraně:** *postřik* (krátký kužel za letadlem / pod ním: drony v oblaku zpomalí a spadnou) a Kájova karabina
  z kabiny dopředu (E58, 8 ran, přebíjení jako dnes). Chemie dochází, doplní se průletem přes sud vyhozený
  operátorem nebo nad letištěm.
- **Nepřátelé:** dnešní drony (`Enemy` `drone`, už létají), nový „stíhací talířek" (rychlý, přilétá zezadu),
  a paprsky mateřské lodi se stejným rytmem varování → aktivní → klid, jako únosový paprsek (`abduction_beam.gd`).
- **Úseky:** nad poli (rozjezd), v mracích (špatná viditelnost, talířky), nad mraky u lodi (paprsky, odhalení velikosti).
- **Selhání:** letadlo má zdraví; zásah do země = poškození, ne okamžitá smrt. Checkpoint na začátku úseku.
- **Technika:** letadlo stojí v okně kamery, scenérie se posouvá. Dlaždice pole/les/mraky po 100–200 m, recyklované.
  Pozadí parallaxou (mraky, obzor, mateřská loď roste). Žádné kilometry stavěného světa.

**Stav prototypu (milník 1, 2026-10-31): šedý box hotový a otestovaný.** Samostatná scéna, do hry pěšky zatím nesahá.
- Kód: `scripts/part3/flight/` (`FlightRoute` čísla a tabulka nepřátel, `FlightPlane`, `FlightEnemy`, `FlightScenery`,
  `FlightLevel`, autopilot `FlightBot`), scéna `scenes/tests/flight_test.tscn`.
- Hrát: `godot --path . res://scenes/tests/flight_test.tscn` (šipky / WASD, levé tlačítko karabina, Shift / pravé tlačítko
  postřik, R přebít, Enter po přistání znovu). `-- --flight-x=3700` začne jinde (pole 0, mraky 1800, loď 3600, paluba 5000),
  `-- --flightbot` letí autopilot, `-- --shot=f.png --flight-x=600` snímek.
- Test: `godot --headless --fixed-fps 60 --path . res://scenes/tests/flight_test.tscn -- --flighttest`
  (17 kontrol: náraz do země nezabije, strop, plyn 18–40 m/s, karabina, postřik zastaví talířek zezadu, talířek bez postřiku narazí,
  sud doplní chemii, varovný paprsek neublíží a aktivní ano, rychlé přistání odskočí, přelet paluby = nový nájezd, pomalé přistání,
  oživení na začátku úseku, autopilot proletí a přistane s nesmrtelností i bez ní). **Stav: prošel.**
- Délka letu autopilotem: ~3 min (186 s), cíl návrhu 6–8 min. Prodloužit až po Richově vyzkoušení (víc vln, delší úseky).
- Ladit ručně: tempo nepřátel, síla postřiku, jak čitelné jsou paprsky, jestli kamera ukazuje dost dopředu.

### 3.6 Přistání na talíři (1 min)
- Na konci letu se otevře přistávací plocha na hřbetu lodi. Hráč musí zpomalit a trefit pás (jednoduchá zkouška:
  výška a rychlost v toleranci, jinak průlet a nový nájezd). Letadlo dosedne, Kája vyskočí.
- Pokud se 3. a 4. část rozdělí, zde je konec 3. části („Pokračování příště").

### 3.7 Interiér talíře (8–10 min)
- Zpátky v bočním pohledu pěšky, ale **jiný svět:** zakřivené chodby, světelné pásy, průhledy do hlubin lodi.
  Patra nad sebou spojená výtahy z paprsků (krátký modrý paprsek nese hráče nahoru, recyklace únosového paprsku).
- Nepřátelé: runner, heavy, drony uvnitř; nový „údržbář" (pomalý, opravuje dveře, nevadí mu Kája, dokud nestřílí).
- **UFO zbraň:** v půlce v laboratoři / zbrojnici. Návrh: *zvedací paprskomet*: zvedne nepřítele nebo bednu do vzduchu
  a pustí. Je to nový záznam v `Player.WEAPONS` plus efekt z `abduction_beam.gd`. Dává smysl i později (krávy).
- Humor: cedule v cizím písmu, ale pod nimi dodatečně česky fixou „NEKOUŘIT", „STAV DOBYTKA ODPOVÍDÁ EVIDENCI".

### 3.8 Sklad krav (3–4 min)
- Velká hala, krávy v průhledných bublinách, jedna ve skafandru (vtip). Krávy jsou zdravé, žvýkají.
- Kája zkusí paprskomet: jednu krávu zvedne, ale ven to nejde, dveře jsou zavřené z můstku.
  „Takhle je nosit nebudu." → cíl *Můstek*.
- Krátký úkol bez boje (otevřít cestu dál, uvolnit první bublinu), ať je střídání tempa.

### 3.9 Můstek a boss (4–6 min)
- **Boss:** velitel lodi. Návrh: veliký, ale byrokrat jako ÚV: na každý zásah reaguje razítkem a hlášením.
- Souboj ve fázích: 1) kryje se za pultem a posílá drony, 2) zapne štít, hráč ho musí sejmout paprskometem (zvednout
  a hodit do něj panel), 3) zoufalý útok. Arénový režim z náměstí (`Arena`, pohled shora) je možnost pro změnu stylu,
  ale doporučuju **zůstat v boku**: arénu už hráč zná a boční souboj se lépe čte.
- Tady se vysvětlí **proč krávy** (§6).

### 3.10 Přistání a krávy do JZD (3 min)
- Kája ovládá talíř. Krátký hratelný kus: líné ovládání („stejná odezva jako Zetor") a úkol snést krávy paprskem do ohrady,
  jednu po druhé (jako automat s jeřábkem). Kráva mimo ohradu dopadne do hnoje, Boženka komentuje.
- Paprsek je dnešní `abduction_beam.gd` obráceně. JZD scéna už existuje, jen se ohrada zaplní.

## 4. Jak to sedne na engine

Stav kódu (větev `testing` / `fix-playtest-notes`, 2026-10-31):
- Celá hra je jedna scéna `scenes/main.tscn`, svět je dlouhá osa x. 2. část je `Part2` (x 1004–1952) se seznamem `ZONES`,
  každá zóna má `zones/zone_<id>.gd` se `build(kit, x0, x1)`, `encounters()`, `evidence()`.
  Boj řídí `Part2Director`, oživení `Part2Checkpoints`, scény `Part2Setpieces` / `Part2Cast`. Návod: `docs/PART2_BUILD_GUIDE.md`.
- Jiný styl uvnitř stejné scény už hra umí: náměstí v režimu `arena` (pohled shora), otočka kamery o 90° na polích
  (`frame_b`), šedý box stoupání `jzd_tower.gd` (`--jzdv2`).
- `--start=<část>` (main.gd, `START_PARTS` a `START_ALIASES`) skočí na začátek části.

Návrh struktury:
- **Pozemní části (Boženka, les, pole, letiště, věž, hangár)** = `Part3` podle stejného vzoru jako `Part2`:
  nové `ZONES` na ose x za JZD (např. x 2000–2600), stejný `Part2Kit`, Director, Checkpoints. Nic nového v enginu.
- **Let** = samostatný režim: nový `scripts/part3/flight/` s `Plane` (vlastní ovládání), letovou kamerou a pásem scenérie.
  Hrdina se při nasednutí skryje a vypne, jako při scénách (`player.locked`). Prototyp nejdřív jako samostatná testovací scéna
  `scenes/tests/flight_test.tscn` (`--flighttest`), ať neruší rozpracovanou JZD.
- **Talíř** = vlastní svět pod `Part3World/Saucer`, postavený mimo trasu (jinde na ose x nebo vysoko na y),
  přechod fade. Stejný kit hráče a nepřátel, nová sada dílů `saucer_kit.gd`.
- **Nové `--start=`:** `bozenka`, `les3`, `pole3`, `letiste`, `vez`, `hangar`, `let`, `talir`, `sklad`, `mustek`, `pristani`.
  Dále místa uvnitř části podle vzoru `--jzd=<místo>` (`STAGES` v `zone_jzd.gd`).
- **Testy podle vzoru 2. části:** `--flighttest` (bot proletí úsek, zásah do země nezabije, přistávací zkouška),
  `--towertest`, `--saucerwalktest`, `--bosstest`, `--cowdroptest`.

## 5. Pořadí realizace

Rizikové věci dopředu, levné až nakonec. Každý krok končí hratelnou ukázkou a Richovým odsouhlasením.

| # | Milník | Proč teď | Výstup |
|---|---|---|---|
| 0 | ~~Odsouhlasit tento náčrt, rozhodnout 3. + 4. část a Zetor~~ **hotovo 2026-10-31** | levné, ovlivní všechno | aktualizovaný dokument |
| 1 | **Prototyp letu v šedém boxu** (hotovo 2026-10-31) | největší neznámá; když nebude bavit, mění se plán | `--flighttest`, 1 úsek, krabice místo letadla |
| 2 | Boženka + minuta na Zetoru + bláto + `Part3` kostra + `--start=` (hotovo 2026-10-31) | levné, dá páteř | scéna, zóny v šedém boxu |
| 3 | Letiště, věž, operátor, klíče, hangár (hotovo 2026-10-31, šedý box) | pozemní hratelnost na známém enginu | hratelné od Boženky po vzlet |
| 4 | Let naplno (3 úseky, talířky, paprsky, přistání) | navazuje na prototyp | hratelný let až po dosednutí |
| 5 | ~~Interiér talíře + paprskomet~~ (hotovo 2026-11-04, šedý box) | nová sada grafiky | šedý box, pak kit |
| 6 | ~~Sklad + můstek + boss~~ (hotovo 2026-11-04) | závisí na paprskometu | souboj ve fázích |
| 7 | ~~Přistání v JZD, krávy do ohrady~~ (hotovo 2026-11-04), zakončení **dočasné** | uzavírá příběh | konec hry, finální podoba čeká na Richovo rozhodnutí (§6) |
| 8 | Grafika: Tripo dávka + procedurální díly | až když se nic nebourá | viz §7 |

Druhé rozpracované vlákno upravuje pole a JZD: milníky 1 a 2 do nich nesahají (let je samostatná scéna,
`Part3` je nový soubor). Na JZD se navazuje až v milníku 7.

### Stav ve hře (2026-10-31): 3. část od Boženky po přistání na talíři

- Konec 2. části: místo „hrát znovu" teď Enter pokračuje 3. částí. Rozhovor s Boženkou u výdejního okna (karta „3. část – Čmelák").
- Trasa 2. části pokračuje za JZD (`Part2.ZONES`, `part: 3`): **polní cesta** 1948–2240 (Zetor, bahno 2192–2232), **les** 2240–2420 (svítání,
  hájovna), **pole** 2420–2590 (dopoledne, kůlna), **agroletiště** 2590–2800 (věž 2626–2696, dílna, hangár). Do 3. části se dostane jen
  přes `Part3Story.begin()` (`Part2.part3_open`), 2. část dál končí u JZD.
- Kód: `scripts/part3/part3_story.gd` (Boženka, Zetor, operátor, šuplík, hangár, nástup), `zetor_ride.gd` (zpožděná odezva 0,45 s, bahno),
  `zones/zone_zetor|les3|pole3|letiste.gd` + `zones/p3_build.gd`, let ve hře `scenes/part3_flight.tscn` (`part3_flight.gd`, konec 3. části).
- Věž: ocelové schody nahoru po přední straně, prosklená kabina s operátorem, schody dolů na druhé straně. Kabina má dveře, které se otevřou
  až po rozhovoru. Na cestě nahoru operátor pálí varovné výstřely (0,9 s napřed varuje); přikrčení za zábradlím odpočívadla je kryje.
- Spuštění: `godot --path . -- --start=<místo>`, místa `bozenka`, `zetor`, `les3`, `pole3`, `letiste`, `vez`, `hangar`, `let` (rovnou let).
  F5 pokračuje i za JZD (zetor, les3, pole3, letiste). Test: `godot --headless --path . -- --skipintro --part3test`.
- Odpočívadla: hájovna (2408), kůlna (2578), dílna u hangáru (2718).

### Stav ve hře (2026-11-04): 4. část „Talíř" od přistání po konec

Hratelné od přistání Čmeláka po dočasný konec: `godot --path . -- --start=talir` (nebo let z 3. části). Uvnitř hlavní scény, žádný nový režim enginu.
- **Svět:** `scripts/part4/saucer_kit.gd` (`Part4Build`) staví loď pod `Part4World` v trase x 5000–5540 (v rámu B: lokální x = trasa), boční řez bez stropu.
  Místnosti: paluba (otevřená obloha, Čmelák) → chodba A → laboratoř → chodba B → hala dobytka → chodba k můstku → můstek (okno na moře mraků v soumraku, stůl velitele, kormidlo).
- **Příběh a boje:** `scripts/part4/part4_story.gd` (`Part4Story`). Boje běží přes `Part2Director` s vlastním seznamem (`ENCS`), oživení přes `Part2Checkpoints`.
  Ošetřovny (E, 3 s) jsou odpočívadla (uloží místo). Světlo lodi: `Part4Story.env_preset()` v `Part2EnvController`.
- **UFO zbraň „Paprskomet"** (`Player.WEAPONS.beam`, 6 ran, bezmezné přebíjení): zásah **zvedne** vetřelce (`Enemy.beam_hit`, 1,1 s ve vzduchu) a upustí ho za 1,5× poškození;
  drony dostanou rovnou poškození; štít velitele sundá jen on. Ve vitríně v laboratoři (E). Q / kolečko přepíná zbraň.
- **Sklad krav:** panel „Bubliny" zvedne zkušební krávu (scénka „Takhle je nosit nebudu"), panel „Můstek" spustí obranu (3 vlny) a otevře dveře na můstek.
- **Boss:** `scripts/part4/part4_boss.gd`. Fáze 1 se kryje za stolem a posílá drony/běžce, fáze 2 má štít („ZAMÍTNUTO") a padá jen na zásah paprskometem,
  fáze 3 běží na hráče, razítko a vějíře střel. Odpověď „proč krávy" = varianta A (nejvýkonnější obyvatelé), pointa „řízení jako traktor".
- **Přistání:** `scenes/part4_landing.tscn` / `scripts/part4/part4_landing.gd`: talíř nad dvorem JZD, řízení **se zpožděním 0,45 s jako Zetor**, paprsek spustí krávu (držet Mezerník / levé tlačítko / E),
  pustit = upustí. Pět krav v ohradě, pak spadne zbytek stáda. Mimo ohradu = pole nebo hnůj (Boženka komentuje).
- **Konec:** Rich vybral variantu 1 z §6 (2026-11-04). Po padnutí stáda: zápis předsedy do evidence, cedule „Stav dobytka odpovídá evidenci", noviny „Úspěšná sklizeň", záblesk nad lesem a KONEC (`Part4Landing._end_card`). Enter = nová hra. Titulky a hudba chybí.
- **Testy:** `godot --headless --path . -- --skipintro --part4test` (celá cesta od paluby po kormidlo včetně fází bosse) a
  `godot --headless --path . res://scenes/part4_landing.tscn -- --landingtest` (autopilot s tím zpožděním).
  `--start=` místa: `talir`, `chodba`, `laborator`, `sklad`, `mustek`, `pristani`; `--p4x=<x>` posune hrdinu pro snímky.
- **Zástupné modely** (kvádry, vše v seznamu Tripo, `docs/tripo_status.md` §9): velitel, paprskomet, Čmelák na palubě, talíř při přistání, kráva ve skafandru.

## 6. Zakončení a „proč krávy" – návrhy

**Proč krávy** (odpověď na můstku):
- **A – Nejlepší pracovníci (doporučuju).** Vetřelci odposlouchávají hlášení JZD. Podle statistik jsou nejvýkonnější
  obyvatelé Země krávy: „dojnice Jarmila, plán splněn na 140 %". Unáší tedy elitu. Satira na čísla, která neodpovídají
  skutečnosti, a sedí k humoru ÚV a evidence.
- **B – Diplomacie.** Krávy jsou jediní pozemšťané, kteří se na ně klidně dívají a nepanikaří. Vetřelci je mají za vládce.
- **C – Mléko.** Loď jede na mléko. Jednoduché, ale nejméně vtipné.

**Zakončení:**
1. **Zápis do evidence (doporučuju).** Přijede ÚV, předseda si připíše zásluhy, talíř se zapíše jako
   „zemědělský stroj, 1 ks", cedule u ohrady konečně platí: „Stav dobytka odpovídá evidenci". Kája odchází, za ním
   na nebi záblesk: mateřská loď. Uzavře to vtip z celé hry a nechá dveře otevřené.
2. **Dožínky.** Talíř jede v průvodu jako chlouba JZD, Kája dostane odznak „Vzorný pracovník", Boženka dojí.
   Po titulcích velitel lodi pracuje v JZD jako dojič.
3. **Noviny.** Ráno v novinách „Úspěšná sklizeň v JZD Rudý Říjen", o vetřelcích ani slovo. Kája noviny složí.
4. **Háček na pokračování.** Talíř v JZD začne vysílat, z vesmíru odpoví celá flotila. Jen pokud chceš další díl.

Kombinace 1 + 3 + krátký záblesk lodi dává uzavřený konec s úsměvem a necháš si možnost pokračovat.

## 7. Co přes Tripo a co jinak

Kredity jsou podle `docs/tripo_status.md` skoro pryč, takže jen věci, které hráč vidí zblízka a dlouho:

| Objekt | Jak | Priorita |
|---|---|---|
| Čmelák (práškovací letadlo) | **Tripo**, celý let je na obrazovce | 1 |
| Mateřská loď / velký talíř zvenku | **Tripo** (dnes `assets/models/mothership.glb`, už je v seznamu jako priorita 1) | 1 |
| Velitel lodi (boss) | **Tripo** postava, tuhé pivoty jako úředníci ÚV | 1 |
| Operátor letového provozu | **Tripo** postava, nebo recyklace souseda + sluchátka a čepice | 2 |
| Stíhací talířek | **Tripo** nebo zmenšená mateřská loď | 2 |
| Paprskomet | **Tripo** rekvizita | 2 |
| Zetor (minuta jízdy, zapadne do bláta) | dnešní Tripo `tractor.glb` + procedurální bláto | – |
| Boženka zblízka | dnes recyklace; vlastní Tripo model jen pokud bude scéna zblízka | 3 |
| Řídící věž, hangár, buňka | Blender / procedurálně (Tripo budovy nejsou dobré, potřebujeme vnitřek) | – |
| Interiér talíře | procedurální modulární kit `saucer_kit.gd` + emisivní materiály | – |
| Krávy v bublinách | dnešní Tripo krávy + procedurální bubliny | – |
| Dlaždice scenérie pro let | dnešní `nature.gd` (Tripo stromy) + pole z 2. části | – |

Odhad: 6–8 Tripo modelů, při 35–65 kreditech za model asi 300–500 kreditů.
