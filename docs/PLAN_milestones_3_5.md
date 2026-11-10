# Plán: milestone 3, 4, 5 (stav 11. 10. 2026)

Větve: `milestone3`, `milestone4`, `milestone5`, každá z předchozí. Po každé milestone: 4 headless testy (`--selftest`, `--phasetest`, `--exittest`, `--hometest`), snímky `--shot-x=40/85/170/252/318/420`, měření volání vykreslení (strop +400). Push jen po souhlasu.

## Milestone 3: silnice jako aréna + pohled z okna
**Stav (11. 10.): hotovo ve větvi `milestone3`, všechny 4 testy prošly.** Silnice se rozšířila na 2,8 m (`FACE_Z` 4,6), auta stojí na `CAR_Z` 2,15 a jsou kryt (`_parked_car`), nepřátelé chodí po `LANE_Z` 3,7 a při přiblížení ke Kájovi přejdou na z = 0 (`enemy.gd`, jen vizuálně), tracery a střely se naklánějí k silnici. Pohled z okna je 3D scéna `scripts/window_world.gd` v SubViewportu. Nedodělané drobnosti: natočení těla Káji/sousedů do hloubky (jen tracery jsou šikmé), měření volání vykreslení, snímky všech 6 míst.

### 3A. Silnice a auta
- Rozšířit silnici (dnes asfalt z ≈ 1,8 až 3,7, tj. 1,9 m; cíl 3 až 4 m): posunout `FACE_Z` a podzemní řez (`_ground`, `_underground_tiles`, `_street_dressing`).
- Auta (`level.gd`: `_gap_decor`, `_prop("car_*")` u x = 52, 236, END_X−12; `scenes/scenery.tscn`) přesunout tak, aby jedna řada kol stála na chodníku a zbytek na silnici. Kolidér `_solid` přepočítat.
- Auta jsou kryt: zapsat jejich x-rozsah do `cover_range_at`, aby je střely nepřátel pohltily jako barikádu (výška < ~1,35).

### 3B. Hloubka v boji
- Všechny postavy se hýbou v x a y. Hloubku jen nakreslíme:
  - nepřátelé chodí po pruhu na silnici (z ≈ 3,5, `enemy.gd` dnes drží `z = 0`),
  - Kája, sousedi i nepřátelé míří šikmo k silnici (vizuální úhel, tracery a střely dostanou z-komponentu, hit-testy zůstanou v 2D).
- Když se nepřítel přiblíží ke Kájovi (< ~3 m), plynule (lerp) přejde z pruhu na silnici na z = 0. Broky z brokovnice pokryjí rozdíl v z přes rozptyl, takže míření se nemění.
- Upravit pravidlo „nikdy před hrdinou“ v `_foreground_layer` (nepřátelé jsou teď před ním).
- Zkontrolovat, že auta nezakrývají Káju a sousedy; případně je posunout dál od kamery nebo snížit.

### 3C. Pohled z Kájova okna (`window_view.gd`)
Dnes: nakreslená noční ulice v 2D (`_blocks`, ufa, roboti, prchající sousedé), nesouhlasí s naší ulicí.
- Přestavět podle skutečné ulice: stejné domy (siluety domů a plotů ze scény), lampy, chodník, silnice s auty a sousedy.
- Nejlépe skutečná 3D scéna (druhá kamera ze stejné `Level` do `SubViewport` z pozice okna), ne nakreslený obrázek. Záloha: pre-render do textury.
- Animace: ufa přelétají, roboti na silnici, sousedé utíkají ke krytu.
- Test: snímek okna před a po, srovnat s `--shot-x=0`.

## Milestone 4: předměstí s odbočkami
**Stav (11. 10.): hotovo ve větvi `milestone4` (z `milestone3`), všechny 4 testy prošly.** Předměstí má 4 bloky po 6 rodinných domech (`Level.BLOCK`, `BLOCKS`), vše za ním je posunuté o `Level.EX` = 190 m (zóny, vlny, ambient, nápisy). Po každém bloku je odbočka (`_side_street`, poslední přes `_side_street_end`): sjezd z chodníku, silnice, dva chodníky, domy čelem k ulici, lampy, zaparkovaná auta, honička ufonů se sousedy (`_street_actor`), vrtulník, talíř s paprskem. Zátaras (`_gap_decor`) zůstává v ústí. `scenery.tscn` je znovu vygenerovaný (`--bake-scenery --force`), takže ruční úpravy z editoru před tímto commitem by byly pryč (v gitu jich nebylo).

- Po každých 6 rodinných domech (v zóně `RODINNÉ DOMKY`, x 0 až 150, a dalších) vznikne odbočka (dnes `_side_street` jen nárazově, kolem řádku 1280).
- Předměstí: **4 bloky po 6 domech** (24 domů, zhruba 0 až 150 m dnes, délky se upraví).
- Odbočka je plnohodnotná ulice do hloubky z: **dva chodníky, silnice, domy podél**, lampy, zaparkovaná auta (kola na chodníku), ufa na obloze/na ulici, sousedi v oknech a na zahradách.
- Funkční, i když do ní hráč nevejde: sjednocená šablona `_side_street(gx)`, pevná kolize na vjezdu (např. zátarasy, auto zaparkované napříč), ať hráč nesejde z roviny.
- Výkon: stejné domy jako MultiMesh, LOD a mlha pro vzdálené, `Ambient` jen na viditelné odbočce.
- Test: snímek každé odbočky, měření volání vykreslení.

## Milestone 5: sídliště (hotovo 11. 10.) a centrum města
**Stav: sídliště hotovo ve větvi `milestone5` (z `milestone4`), 4 testy prošly.** Nové paneláky `panelak_t5/t6/t7` (5, 6, 7 pater; přísná síť panelů 2 × 3 m, okna uprostřed panelů, lodžie, schodiště, střecha s výtahovou strojovnou; `make_panelak_tall` v `tools/make_assets.py`) nahradily Codexovy s posunutými panely. Tři sídliště (`Level.ESTATES`, `_estates`) po cca 113 m: bloky, dvorek se střídavě hřištěm, pitch a lavičkami (`_courtyard`) a parkoviště (`_car_park`); samoska je v druhém, kino ve třetím. Vše za sídlišti se posunulo o `Level.ES` = 275 m. Chodník a asfalt vedou i sídlištěm.
Zbývá centrum města (náměstí, vyšší zástavba, tramvaj) – zatím jen stará pošta, kaple, Tuzex a hasiči.

- Za čtvrtým blokem předměstí začíná centrum: náměstí, vyšší zástavba, obchody, tramvaj/zastávka, kostel, radnice. Zatím se jen nastíní, bude se rozpracovávat až po 3 a 4.
- Návaznost na zóny `ZONES` (nová zóna za `RODINNÉ DOMKY`), `Spawner.TUNING`, `WAVES`.

## Pořadí práce
1. 3A, pak 3B, pak 3C.
2. Merge do `testing`, testy, snímky.
3. Milestone 4.
4. Milestone 5.

## Milestone 6: náměstí jako aréna (hotovo 11. 10., větev `milestone6` z `milestone5`)
Náměstí Míru (`Level.SQ_X0` = 920 až 996) je konec první části. Za okrajem obce se kamera plynule zvedne a sklopí (`camera_rig.gd`, `ARENA_PITCH`), Kája se pohybuje v x a z (WASD, myš míří po zemi, `Player.set_arena`) a ze všech ulic a průchodů (`Square.SPAWNS`) na něj chodí tři vlny (`Arena.WAVES`: runneři, těžcí, dronové; `Enemy.arena`, volný pohyb, kličkování, kroužení dronů). Kryt: pytle s pískem, květináče, vraky aut, kiosek a raketa (`Square`), jejich kolidéry zastaví střely (`Projectile.arena`). Po poslední vlně se otevřou dveře ÚV (zelené světlo) a vstupem končí hra (`Arena.finished` → `_win`). Modely: `raketa`, `kulturni_dum` (brutalistní), `obchodni_dum` (zavřený), `uv` (`tools/make_assets.py`). Test: `-- --arenatest`; snímky `--shot-arena --shot-ax= --shot-z=`, `--shot-win`.
Staré náměstí (pošta, kaple, studna) se jmenuje „STARÁ OBEC“ a je pořád před Tuzexem; brána na konci obce zmizela.
Nápady na příště: talíř jako bonus (zdraví/náboje), obchodní dům s vchodem, interiér ÚV, zničitelné pytle, mini-boss v páté vlně.

## Editace mapy v Godotu (hotovo 12. 10., větev `testing-tour`)
Etapa 1: statická geometrie je ve scéně (`Block`, `Solid`, `Underground`: silnice, chodník, trávníky, dlažba, podzemí). Etapa 2: logika je v markerech (`NeighbourSpot`, `BarricadeSpot`, `ParkedCar`); `level.gd` je při startu přečte a vytvoří z nich sousedy, barikády a kryty. Popis a seznam toho, co v souboru není: `docs/EDIT_IN_GODOT.md`. Zbývá: nápisy a světla lamp jako uzly, aréna `Square` jako scéna, nástroj „přegeneruj jen jeden úsek“, případně editor přímo ve hře.

## Boční ulice: živé scény (2026-11-09)
Odložená položka z playtestu 22. 10. („animace v bočních ulicích trošičku zlepšit“). Každá odbočka přehrává vlastní smyčku (`scripts/side_street_life.gd`, `SideStreetLife`, volá ji `Level._side_street`): 1. přestřelka přes ulici (sousedé a ufon, střely oběma směry, záblesky, úhyb), 2. únos (paprsek zvedá souseda, střelec na chodníku pálí na talíř), 3. honička (soused prchá k brance, ufon ho dohání, přestřelí a vrací se), 4. dron s reflektorem a sousedé před ním. Pořadí podle polohy (`variant_for`). Scény leží kousek za ústím (z −6 až −30), protože dál je ulice schovaná za hořící zátarasem. Nic není v `scenery.tscn` a nic se nepočítá do `Game.npcs_*`; mimo dosah hrdiny (55 m) se nic nehýbe.


## Vedlejší úkol: zachránit strejdu Milana (2026-11-09)
Volitelný úkol v 1. části (`scripts/milan_rescue.gd`, `MilanRescue`, vytváří ho `Main`). Milan je zahnaný hluboko ve skutečné druhé boční ulici (x ≈ 165, z −36) a z hlavní ulice volá o pomoc. U ústí je [E] „odbočit do uličky“: otočení na místě jako na louce v části 2 (kamera obkrouží Káju o 80° a zvedne se na ~27° pohled shora, `CameraRig.street_t` → `view_yaw`, `STREET_OFFSET`, `STREET_PITCH`, bez zatmění a bez přesunu na jiné místo mapy). Kája jde dál ve skutečné ulici v režimu náměstí (`Player.set_arena`, `street_mode`; WASD se otáčí podle kamery, myš míří po zemi). Domy, okna s sousedy, boční stěny a talíř na straně kamery (x > osa ulice + 3,3, z −70 až 1,5) jsou po dobu pobytu skryté jako řez (`_hide_decor`). Dvě vlny vetřelců od konce ulice (3× runner, pak heavy + 2× runner, mezi vlnami +20 zdraví), pak [E] u Milana (prompt má i hloubku `z`, `Level.nearest_interactable`): Milan poděkuje a uteče, Kája dostane plné zdraví. Chůzí zpět k ústí (z > 1,3) se pohled otočí zpět. Když hráč odejde dřív, boj se příště začne od první vlny; když úkol vůbec nevezme a vzdálí se o 38 m, Milan se vytratí. `Arena` kvůli tomu nevypíná arénu při `player.street_mode`. Jen stávající modely, nic se nepočítá do `Game.npcs_*`; přidané jsou jen neviditelná podlaha a zdi (`Solid`). Dev: `--milan-test=<dir>` (s `--skipintro --infammo`) odehraje úkol sám a vypíše `MILANTEST OK`; `--nomilan` úkol vypne.

Úpravy téhož dne: lampa `lamp` (Tripo) je štíhlejší a nižší (`Art.LAMP_THIN` 0,5, `LAMP_LOW` 0,85, škáluje se vnitřní model). Podloží pod silnicí (`Underground`): jednobarevné vrstvy místo oranžových dlaždic (cihly, pás štěrku, tři pásy tmavě hnědé hlíny, tmavší s hloubkou), kameny po celé hloubce a trubky v nich; za řezem plná hmota hlíny (`Level._ground`), aby kamera při otočení neviděla prázdnou zadní stranu.

Boční ulice mají zahrádky jako hlavní ulice (`scripts/side_street_polish.gd`, `SideStreetPolish`, volá `Level.build` po načtení `scenery.tscn`, nic se v `scenery.tscn` nemění): nízká zídka podél chodníků se odstraní a místo ní stojí červený drátěný plot na podezdívce s mezerou a dvěma kamennými sloupky u dveří každého domu, cestička ke dveřím, záhonky a keře, u některých domů živý plot a strom, na chodnících koše, na silnici kanál. Jen stávající modely. `Level.side_streets` si pamatuje x všech bočních ulic. Pozor: po přidání nové třídy je nutné jednou `godot --headless --import`.

## Povinná zadní ulice před náměstím (2026-11-09, `scripts/back_street.gd`, `BackStreet`)
Hlavní ulice je u hřiště (x ≈ 846, rovina 765–1008) zatarasená (neviditelná zeď `CX + 6,6`, vraky aut a bedny). Kolmá ulička na x = `CX` (kopie `Level._side_street()` v obalu `Node3D`, plus plot a zahrádky z `SideStreetPolish.dress_local`) vede 73 m do zadní „hlavní“ ulice na z = −73 (dva obaly otočené o −90°, bez domů na straně kamery), ta 130 m na východ a pak ulička na x = 940,75 až k zadnímu průchodu mezi Domem kultury a ÚV; tam se hrdina přes zatmění přenese na náměstí a začne `Arena`. Vše přímo v mapě (kamera `street_t` / `street_yaw` jako u Milanovy uličky, pohyb v režimu náměstí, `Player.street_mode`); `Arena._begin` a `CameraRig._arena_blend` na to čekají. Při vstupu se skryjí objekty na hlavní ulici v ústí ulice a domy na straně kamery, na zadní ulici i siluety města a konec skutečné boční ulice na 897,5. Vlny vetřelců: v uličce 3×, na zadní ulici třikrát (3× runner; heavy + 2× runner; 3× runner + heavy). Jen stávající modely, přidané jsou neviditelné podlahy a zdi. Dev: `--backstreet-test=<dir>` (s `--skipintro --god --infammo --nospawn`) projde celou trasu teleporty a vypíše `BACKTEST OK`; `--nobackstreet` ji vypne. Terén (vlákno s kopci) tu musí zůstat rovný (x 765–1008).

Oprava 2026-11-09 (večer): v bočních a zadní ulici je za ploty trávník (`SideStreetPolish.lawn`, stejná zelená jako u hlavní ulice, dřív prosvítalo tmavě šedé pole) a v zahrádkách přibyly záhonky a keře. Autoplay bot prochází zadní ulici: `Player` nerotuje vstup bota podle kamery, `Bot._arena_step` jde po trase podle `BackStreet.bot_dir` a zdi kolmé uličky se staví až při vstupu (dřív stály přes hlavní ulici).
