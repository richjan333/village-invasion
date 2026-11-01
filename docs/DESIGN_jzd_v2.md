# JZD Rudý Říjen v2 – návrh (hratelnost, mapa, Tripo)

Stav: **návrh k odsouhlasení**, nic z toho zatím není ve hře. Navazuje na D5 „Poslední svoz"
v `docs/DESIGN_part2_dukazy_pribeh.md` a nahrazuje dnešní finále popsané ve
`scripts/part2/FINALE.md` (sestřelování talíře).

## 1. Proč a co se mění

- **Sestřelování talíře působí divně** (rozhodnutí uživatele). Talíř zmizí z role „terč".
  Staví se ze tří napájecích uzlů na zemi, jak původně stálo v D5 („Kája zničí tři napájecí uzly").
- **Boženka nepřichází, Kája k ní přiskočí.** Závěr je skok a chycení za ruku, ne chůze.
- **Míchání stylů uvnitř zóny:** klidný průzkum dvora → svislé stoupání → skok a záchrana.
  Boční 2,5D pohled zůstává základem, mění se kamera a tempo.
- **Vzhled:** všechny budovy a rekvizity se předělají přes Tripo (stejně jako sousedé, auta, traktory, krávy, vetřelci).
- **Příběh se nemění:** únos krav, tři zachráněné kusy, talíř odlétá, silueta mateřské lodi, cliffhanger „proč krávy?".
  D5 se zapíše až po záchraně a finále musí fungovat i bez předchozích důkazů (jako dnes).

## 2. Čísla, podle kterých se mapa staví

Z `scripts/player.gd` a `scripts/part2/part2.gd`:

| Veličina | Hodnota | Důsledek |
|---|---|---|
| Rychlost | 4,6 m/s | |
| Výskok | 7,6 m/s, gravitace 22 → **1,31 m** | římsy nejvýš **1,1 m** nad předchozí |
| Doba ve vzduchu | ≈ 0,69 s → **≈ 3,2 m** vodorovně z běhu | mezery nejvýš **2,6 m** (rezerva) |
| Coyote / buffer | viz `COYOTE_TIME`, `JUMP_BUFFER` | stoupání nesmí spoléhat na pixel-perfect skoky |
| Zóna JZD | x 1728 – 1948 (220 m) | tři akty se vejdou, stoupání vede cik-cak po ose x |

Pravidla stoupání: nikdy dva těžké skoky po sobě bez rovné plošiny, každá plošina aspoň 2 m široká,
každé ~8 m výšky checkpoint, pád nesmí vracet hráče o víc než jeden úsek.

## 3. Mapa a tři akty

```
x 1728      1770    1815   1832          1880        1948
 |  vrátnice | dvůr  | okno | kravín      | silo/věž  | nakládací rampa → pole
 [ AKT 1: průzkum ][        AKT 2: stoupání       ][ AKT 3: skok ]
```

### Akt 1 – „Prázdná ohrada" (x 1728–1832), klidný průzkum
- Vrátnice, ohrada s cedulí „Stav dobytka odpovídá evidenci", kancelář, dvůr s traktory.
- Kamera se po vstupu plynule přesune z boku do **volnějšího šikmého záběru** (3/4), hráč se může
  pohybovat po dvoře i do hloubky o několik metrů, vyhýbá se pátracím světlům talířových hlídek.
- Boj: dnešní dva střety (x 1770, 1792), jen na větší ploše. Beze změny tvrdosti.
- Boženka v okně (x ≈ 1814, dnes `part2_cast.gd`) pokřikuje a střílí na vetřelce; **zde se nesbírá nic nového**,
  jen D5 přijde až na konci.
- Konec aktu: talíř se objeví nad kravínem, zapne se paprsek, tři zbylé krávy stoupají. Kája: „Oni je… odvážejí."
  Kamera se plynule zvedne do vyššího záběru (bez otočky rámce, viz §4).

### Akt 2 – „Nahoru" (x 1832–1920), svislé stoupání
- Rámec se **neotáčí** (rozhodnutí iterace 1). Zůstává boční pohled a kamera sleduje výšku s předstihem nahoru.
- Trasa: sudy a bedny → balíky sena → střecha přívěsu → střecha kravína → žebřík na silážní věž →
  ochoz věže. Lávka v průmyslu (`industry_climb.gd`, `--climbtest`) je vzor pro stavbu i test.
- **Tři napájecí uzly** (`BeamNode1–3`, dnes jen značky na x 1850/1880/1910) leží na třech výškách
  stoupání: spodní u přívěsu, prostřední na kravíně, horní na věži. Zničit je jde výstřelem (1–3 zásahy),
  ale **Kája je musí předtím dosáhnout**, nic se nesestřeluje ze země do vzduchu.
- Tlak: paprsek pulzuje (varování → aktivní → klid, jako dnes), krávy stoupají pomalu k talíři.
  Čas je měkký, žádná prohra časem; příliš pomalé stoupání jen znamená, že drony stíhají víc.
- Boj: 2 runnery a 1 heavy na úrovních (ne všechno na zemi), 3–4 drony okolo věže. Jezdec a burrower zůstávají dole a nehrají.
- Mezi uzly jsou klidné plošiny s checkpointem a vodou/náboje.

### Akt 3 – „Božena nepustí" (vrchol věže), skok
- Boženka dojde nahoru (po žebříku, v akci to hráč vidí ze spodu) a **drží poslední krávu za provaz**.
  Paprsek ji zvedne ze země.
- Kája má na ochozu jednu věc: **skočit**. Tlačítko skoku spustí scénu: rozběh, skok přes mezeru
  mezi věží a nakládacím ramenem, chycení Boženky za ruku (animace chycení – nová práce), stažení zpět.
  Při neúspěchu se skok opakuje od posledního checkpointu, ne od začátku aktu.
- Po třetím uzlu padá štít talíře. Talíř pustí krávy (dnešní tween), vydá signál a odlétá; nad mraky silueta
  mateřské lodi; z dálky bučení. Karta „2. část – KONEC" a zápis D5 zůstávají.

## 4. Rozpočet výšky a pravidla trasy (iterace 1: proveditelnost)

Kritika první verze: svislý rámec by byl nová kamera i nová sada zón. Pole mají otočku o 90° (`frame_b`),
svislé stoupání ale ne, a každá nová kamera je největší riziko celého JZD.

**Rozhodnutí:** žádná otočka rámce. Zkouška v šedém boxu ukázala, že ani **cik-cak po ose x** (schodiště tam a zpátky nad sebou)
v rovině jedné hloubky nejde postavit: horní rameno by stálo nad dolním a hrdina by narážel hlavou do desek. Stavba je proto
**diagonální stupňovitý kopec** (`scripts/part2/zones/jzd_tower.gd`): široká patra, mezi nimi řada schodů, každý stupeň je skok.
Vše je plné až dolů k zemi, takže pod stavbu nelze vlézt a pád nikdy nenechá hrdinu v díře.

| Pravidlo | Hodnota (v kódu `JzdTower`) |
|---|---|
| Výška věže | 16,8 m: 4 patra po 4,2 m (pět stupňů po 0,84 m), x 1832 až 1937 |
| Patro | podlaha 12 m široká, za ní 4 schody po 2,4 m, pak další patro |
| Stoupání | každý stupeň 0,84 m (limit 1,1 m, výskok je 1,31 m); mezi stupni žádná mezera |
| Hloubka (z) | 5 m jako lávka v průmyslu; plné bloky od země (spawner hledá nejvyšší kolizi) |
| Jediná mezera | závěrečný skok k nakládacímu rameni, 2,4 m (limit 2,6 m); pád do ní vrátí hrdinu na horní patro |
| Checkpoint | na každém patře (zatím jen značka, ukládání se napojí při přepisu finále) |
| Čas | akt 1: 60–90 s, akt 2: 120–150 s, akt 3: 30–45 s, celkem 3–4 min (cíl původního finále 3–5 min) |
| Boj | patro 1: runnery, patro 2: drony, patro 3: heavy s dronem, patro 4: bez bojové vlny (příprava na skok) |
| Kamera | sleduje výšku s předstihem nahoru; ověřit v šedém boxu, že hráč nevidí „díru" pod sebou ani se mu nezakrývá cíl |

Šedý box se zapíná `--jzdv2` (nebo místem `t1`–`t4` / `leap` u `--jzd=`), bez přepínače je hra beze změny a dnešní finále
zůstává. Test `--jzdclimbtest` nejdřív ověří pravidla z čísel (`JzdTower.validate`) a pak bot fyzicky vyskáče všech 21 ploch
až k nakládacímu rameni a zkouší pád do mezery. **Stav: prošel (21/21, pád vrací na patro 4).**
Zbývá nápad na variabilitu: stupně jsou zatím stejné, zábavu mají přidat různé výšky, přesah a krátké mezery nad mělkou jámou.

Nejvyšší riziko: **kamera ve vyšších patrech** a čitelnost, kde je další cíl. Rozhoduje šedý box (milník 2).

## 5. Živost JZD (iterace 2)

Dnes už žije (`jzd_life.gd`, vše procedurální, jeden `_process`, běží jen u hráče, dosah 60 m): můry u lamp, vadná lampa,
vlajka, kouř z komína, maják na siláži, vrány co uletí, Boženka v okně, traktory na volnoběh, vzdálená loď, sláma ve větru,
lucerna, nízká mlha, pátrací světla na obzoru.

Pravidla z vrstvy živého světa (`alive-world`), která platí i tady:
- vše používá sdílený vítr (`shaders/wind.gdshaderinc`), žádný druhý systém;
- nic nesmí **držet pozici vůči hrdinovi** ani se k němu **sunout** (majitel to nesnáší);
- vše má vypínač pro ladění (`--nojzdlife`, `--noanimals`, `--nomech`, `--nobeams`);
- žádné alokace v `_process`, pevné počty, dosah podle vzdálenosti.

### Hlavní nápad: dvůr reaguje na paprsek a na uzly
Paprsek **saje proud z celého dvora**. Hráč to vidí i bez nápisu:

| Stav | Dvůr |
|---|---|
| Před paprskem | lampy svítí rovně, rádio v okně hraje vysílání, traktory na volnoběh |
| Paprsek aktivní | lampy ztlumí a bliknou, rádio zadrhne a zašumí, motory traktorů kašlou, psi štěkají nahoru |
| Uzel zničen | v nejbližším úseku se rozsvítí lampy zpět, jiskry z uzlu, jedno okno naskočí (světlo rámuje další cíl) |
| Poslední uzel | všechna světla naskočí naráz, rádio dohraje píseň, krátké ticho, pak kokrhání |

To spojuje hratelnost s živostí: počet svítících lamp je ukazatel postupu.

### Akt 1 (dvůr)
- **Prázdná ohrada:** zvonec na kůlu se houpe ve větru, jedna zapomenutá kráva stojí a přežvykuje, pak zvedne hlavu k talíři.
- **Drůbež:** slepice se rozutečou před hráčem (jako vrány, vždy pryč od něj), kohout na plotě. Pevný počet 6–8 kusů.
- **Pes** u boudy: štěká, při paprsku couvá a kňučí. Kočka na plotě a střeše je už v `animals.gd`, jen je tam povolit.
- **Prádlo** na šňůře u kanceláře (sdílený vítr), plechová vrata bouchají, konve na mléko cinkají při průjezdu větru.
- **Rádio** v Boženčině okně: tlumené 80. léta, při paprsku zadrhne; kancelář má televizor se sněhem.
- **Traktory** s kouřem z výfuku, jeden má zapnutá světla a míří světlem na obzor.

### Akt 2 (stoupání)
- Vítr **zesiluje s výškou** (flex podle y), plachta na věži, houpající se hák jeřábu, skřípění plechové střechy.
- **Holubi** vzlétnou ze střechy před hráčem, až když přijde blízko (ne předem).
- Pohled z věže ukazuje **prázdná pole** s dálkovými požáry a tmavou siluetou mateřské lodi nad mraky: odměna za výšku.
- Dron hlídkuje po pevné dráze (ne sleduje hráče). Při přeletu po kravíně zabliká střecha a prach se zvedne.
- V kuželi paprsku **plují věci**: kýbl, čepice, plechová konve, slepice, která se hlasitě nelíbí. Na hráče nesmí létat.

### Akt 3 (skok a odlet)
- Krávy mají **kroužící nohy**, kývající se ocas a bučení, které se zvedá výškou tónu.
- Boženčina šátek a sukně se ve větru paprsku napínají nahoru.
- Po odletu: **první kokrhání**, obloha se o něco rozjasní (ověřit v `part2_env.gd`, JZD je noc a před úsvit),
  ptáci se vrátí (`birds.gd`), lampy blikají zpět do klidu, Boženka si utře ruce o zástěru.

### Rozpočet a vypínače
Nové živé prvky: kolem 8 uzlů navíc, ≤ 40 částic, ≤ 12 zdrojů světla v dosahu (viz `ACTIVE_RANGE`). Vše dostane
sekci v `jzd_life.gd` (nebo nový `jzd_react.gd` pro reakce na paprsek) a hlásí se na `Game.noise` pro psy a ptáky.

## 6. Humor a čitelnost (iterace 3)

### Byrokratický humor, který se dá hrát
- **Ceduli „Stav dobytka odpovídá evidenci"** u ohrady mění stav: na začátku rovně, po odletu talíře
  je překřížená a Boženka přibije papír „Stav dobytka: 3 (slovy: tři)". Sedí k závěrečné zprávě pro ÚV
  („Stav dobytka se zvýšil z nuly na tři sta procent").
- **Krávy mají ušní známky a jména** (Růža, Straka, Kopretina). Tři zachráněné jsou ty, které se při D5 ozvou jménem.
- **Razítko** u okna kanceláře: jednou, v klidné pasáži, se samo zvedne a spadne. Bez komentáře.
- Návrh replik (k doladění, vždy krátké, jedno vysvětlení):
  - Boženka u okna: „Já to říkám od jara. Ptali se mě, jestli jsem nepila."
  - Kája při uzlu: „Dobře. Tohle je zásuvka. Velká zásuvka."
  - Boženka nahoře: „Pusť mě, já ji nepustím!"  Kája: „Držím!"
  - Po odletu: „Prý odpovídá evidenci."  Boženka: „Tak ať si to zapíšou."

### Čitelnost cíle (aby hráč nehádal)
- Uzly **tyrkysové** a pulzují, stejně jako kužel paprsku (shoda s dnešním varováním); stopa světla od nejbližší lampy vede nahoru.
- Teplé lampy (`WARM`) lemují nejbližší římsu k dalšímu cíli; ostatní trasu neřeší nápisy.
- HUD cíl se mění po fázích: „Dostaň se k přívěsu" → „Zničit uzel 1/3" → „Nahoru na kravín" → … → „Boženka! Skoč!".
- Nápověda po 20 s bez postupu v patře ukáže šipku k další římse (ne k celé trase).
- Paprsek vždy varuje 1,2 s (stejný tvar a barva, jako dnes). Žádná prohra časem, jen tlak.
- Skok k Božence: výrazná výzva pro skok (tlačítko a krátké zpomalení), aby nešel promarnit náhodou.

### Co se **nezmění** (ochrana proti přílišné změně)
Příběh D5, počet tří zachráněných krav, odlet talíře se signálem a silueta lodi, zápis do složky „D5 – Únos".
Finále funguje i bez předchozích důkazů.

## 7. Dnešní kód: co zůstane a co se mění

| Soubor | Osud |
|---|---|
| `jzd_finale.gd` (435 řádků) | přepsat: etapy podle uzlů, žádné `hit_saucer`, skok a záchrana |
| `jzd_finale_fx.gd` (227) | zachovat tween záchrany, odletu a třesení kamery; upravit pro vyšší záběr |
| `abduction_beam.gd` | zachovat; uzly už jsou 3×HP 42, varování, odražení zásahů |
| `abduction_tests.gd`, `--finaletest` | upravit: ověřit uzly ve výšce, skok, checkpoint, smrt |
| `zone_jzd.gd`, `jzd_details/props/foreground/depth` | zachovat strukturu, vyměnit modely za Tripo, doplnit trasu |
| `jzd_life.gd` | rozšířit o reakce na paprsek a uzly, drůbež, psa, holuby; nový `jzd_react.gd` jen pro stav paprsku |
| `part2_cast.gd` (`BOZENKA_AT = 1814,6`) | Boženka dostane druhé stanoviště nahoře |

## 8. Tripo soupis (nové modely)

Existuje: traktory, krávy, vetřelci, Rider, Burrower, sousedé (Boženka je dojička, model ověřit).
Chybí: kravín (přístupná střecha), silážní věž s žebříkem a ochozem, přívěs, balíky, bedny, sudy,
nakládací rameno, vrátnice, kancelář, ohrada s plotem, napájecí uzel, talíř (dnes devět primitivních meshů) a
mateřská loď jen jako silueta. Dub a tráva z `work/tripo-nature` jsou už rozdělané.

Postup (stejný jako dosud): `tripo_specs.py` → `run_tripo.py` → rebake → ruční kontrola vzorku → `Art.TRIPO_*`.
**Nejdřív vzorek** (kravín + věž + přívěs), potvrzení úrovně detailu, až potom dávka.
Pozor: svět se načítá z `scenery.tscn`, který přebíjí kód levelu – model se musí změnit i tam.

## 9. Milníky

1. **Vzorek:** kravín, věž, přívěs v Tripu + srovnání s dnešním vzhledem. *(ověřit detail)*
2. **Šedý box:** celá trasa ve 3 aktech bez finálních modelů (proxy kvádry), dojezd a checkpointy; rozhoduje se podle pocitu z hraní.
3. **Finále:** uzly na výškách, skok a chycení Boženky (animace), odlet.
4. **Tripo dávka:** výměna proxy za modely (po schváleném vzorku).
5. **Živost:** reakce dvora na paprsek a uzly, drůbež, pes, holubi, odlet s kokrháním (§5).
6. **Testy a ruční průchod:** `--jzdclimbtest`, `--finaletest`, test výkonu (§10), ruční měření délky (cíl 3–4 minuty).

Ladicí spuštění bez průchodu hrou (`--jzd=<místo>`, `--finale=`, `--clues=`) je popsané ve `scripts/part2/FINALE.md`.
Tabulka míst `ZoneJzd.STAGES` se po stavbě nového JZD přepíše (`act1`–`act3` a nová patra).

## 10. Kritéria přijetí

| Oblast | Kritérium |
|---|---|
| Hratelnost | všechny římsy dosažitelné (`--jzdclimbtest`), pád nevrací víc než jedno patro, žádná prohra časem |
| Finále | tři uzly na třech výškách, skok k Božence se dá zopakovat z checkpointu, odlet i bez předchozích důkazů |
| Délka | ruční průchod 3–4 min bez bloudění, změřeno minimálně třemi lidmi nebo třemi průchody |
| Živost | dvůr reaguje na paprsek i na uzly, nic nehlídá polohu hrdiny ani se k němu nesune, všechny prvky se dají vypnout |
| Výkon | stabilních 60 fps na cílovém stroji (sekce `JzdSection0–3` zůstávají odděleně vybírané), ≤ 12 světel v dosahu |
| Vzhled | vzorek v Tripu schválen před dávkou; nové budovy se čtou v siluetě i z dálky |
| Kamera | z patra 3 a 4 je vidět další římsa i cíl; při skoku se neztratí Boženka |
| Zvuk | psi, kohout, rádio a bučení slyšet, nikdy ne naráz; vše přes stávající `Sfx`/`Ambience` |
| Regrese | `--finaletest`, `--beamtest`, `--part2test`, `--walktest` projdou po úpravě |

## 11. Otevřené otázky

- Je Boženka model už v Tripu a má rig pro chycení za ruku? Jinak se skok obejde bez chycení jen s gestem.
- Má být šikmý záběr v aktu 1 volně ovladatelný, nebo jen jako filmový pohyb?
- Má se nahoře ukázat mateřská loď jako cíl Part 3, nebo jen silueta jako dnes?
- Kokrhání a rozednívání po odletu: potvrdit, že osvětlení JZD (noc před úsvitem) to snese, nebo zůstat u zvuku?
- Má mít zapomenutá kráva v ohradě vlastní chování (zvedne hlavu k talíři), nebo stačí zvuk a otočení hlavy?

(Dříve otevřená otázka o pádu mezi akty je vyřešena v §4: patro s plnou podlahou a checkpoint v každém patře.)

## 12. Příloha – později (dohodnuto, zatím mimo JZD)

Hráč chce časem použít všechny: taktika s družinou (Last Train Home / Commandos), hold-the-line obrana,
jízda traktorem, pohled shora, klikací adventura, střelba z obrazovky (rail shooter). Podrobnosti a přiřazení k levelům se řeší samostatně.

## 13. Historie iterací

1. **Proveditelnost (§4).** Zrušena otočka na svislý rámec; stoupání vede cik-cak po ose x ve čtyřech patrech po 3,5 m.
   Doplněna pravidla pádu, checkpointů, časů a bojů po patrech, plus test `--jzdclimbtest`.
2. **Živost (§5).** Dvůr reaguje na paprsek a uzly (lampy, rádio, motory), živé prvky po aktech
   (drůbež, pes, holubi, prádlo, plující předměty), odlet s kokrháním. Pravidla z `alive-world` a rozpočet.
3. **Humor, čitelnost, přijetí (§6, §10).** Cedule a krávy se jmény, repliky, vedení cíle světlem a barvou,
   kritéria přijetí, přečíslování oddílů a oprava otevřených otázek.
