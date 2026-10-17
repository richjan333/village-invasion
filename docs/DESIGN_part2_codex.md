# 2. část: Kam zmizely krávy?

> **Pozor:** příběh (dohoda ÚV s vetřelci, manifest „CELÝ OKRES") byl autorem **zamítnut**. Platí `DESIGN_part2_dukazy_pribeh.md`: krávy unášejí mimozemšťané, žádná dohoda, nový nepřítel „Jezdec", otočka kamery na polní křižovatce. Technické části tohoto dokumentu (zóny, zbraň, obtížnost, milníky) zůstávají v platnosti.

**Stav:** návrh k implementaci. Žádné soubory nebyly změněny; Godot ani testy nebyly spuštěny.

**Záměr:** po obraně obce dostane Kája úřední pověření, náhradní zbraň a zdánlivě banální úkol. Cesta přes sídliště, průmysl, pole a les postupně prokáže, že někdo odváží krávy vzduchem. V JZD Rudý Říjen Kája zastaví poslední nakládku, zachrání několik opozdilých krav a zjistí, že většina stáda už míří k mateřské lodi.

**Cílová délka:** 25–35 minut při prvním hraní, přibližně 15–20 minut při znalosti trasy. Nová cesta měří 940 m; samotný běh rychlostí 4,6 m/s zabere přibližně 3,4 minuty. Zbytek tvoří boj, průzkum, rozhovory a finále.

## 1. Návaznost na skutečný stav projektu

Podklady: `NOTES.md`, `docs/DESIGN_uv_cutscene.md`, `docs/analysis/MECHANICS.md`, všechny současné `docs/PLAN_*.md`, herní skripty a seznam `assets/models/*.glb`.

Paměťové stránky Hindsight byly vyhledány a relevantní stránky přečteny, ale obsahují pouze „Generating content…“. Návrh proto vychází ze souborů repozitáře.

| Oblast | Ověřený stav | Důsledek pro návrh |
|---|---|---|
| Souřadnice | `EX = 190`, `ES = 275`, `END_X = 910` | Starý konec na X = 445 m už není platný. |
| Náměstí | `SQ_X0 = 920`, `SQ_X1 = 996`, Z od −46 do +10 | Druhá část naváže za pravým okrajem náměstí. |
| Hranice světa | `MAX_X = 1004` | Novou cestu nestačí pouze dekorovat; potřebuje vlastní hranice a kolize. |
| Zóna náměstí | Poslední položka `ZONES` sahá až na X = 1065 | Před přidáním sídliště upravit konec této položky, jinak se zóny překryjí. |
| Kamera | `_arena_blend()` roste podle X a za náměstím zůstane na 1 | Je nutné explicitně přepnout režim kamery. |
| ÚV | `uv_scene.gd` už obsahuje briefing, samostatnou kameru a izolovaný interiér | Rozšířit existující scénu. |
| Odchod z ÚV | Vrací původní flintu, původní arénový režim a pozici za ÚV | Nahradit společným přechodem do druhé části. |
| Nezranitelnost | `main.gd::_play_uv_scene()` ji zapíná | Po briefingu ji výslovně vypnout. |
| Rok | Starší dokumentace i některé nápisy používají 1984/1985 | Pro tento návrh platí autorovo zadání **1989**. Staré nápisy lze ponechat jako zašlou výzdobu. |

Doporučená atmosféra: zachovat dusk, teplé hrany, čitelné siluety a současné vinylové postavy. Nové prostředí stavět úsporně a stylově sjednotit s existujícími modely.

## 2. Výzbroj: služební karabina „Evidence 58“

### Doporučení

**Fiktivní poloautomatická karabina občanské obrany**, vizuálně inspirovaná dobovou služební výzbrojí. Ve hře označená jako **Evidence 58**, podle inventárního čísla na pažbě.

Po brokovnici mění rytmus: méně plošného zásahu, více přesnosti a kratších výpadů z krytu. Nevytváří další systém granátů, fyzikálních projektilů ani zásob munice.

### Staty a dvě alternativy

Všechny nové hodnoty jsou výchozí tuning pro prototyp.

| Parametr | Současná flinta | **Evidence 58 — doporučeno** | Signální pistole „Plán B“ | Montážní hřebíkovačka „Akce Z“ |
|---|---:|---:|---:|---:|
| Zásobník | 2 | **8** | 1 | 12 |
| Paprsky na výstřel | 9 | **1** | 1 | 1 |
| Poškození | 3/brok, maximum 27 | **14** | 32 | 8 |
| Interval střelby | 0,60 s | **0,28 s** | 1,00 s | 0,16 s |
| Přebití | 1,10 s | **1,65 s** | 1,80 s | 2,10 s |
| Dostřel | 40 m | **40 m** | 25 m | 22 m |
| Poloviční úhel rozptylu | 0,09 rad | **0,012 rad** | 0,02 rad | 0,025 rad |
| Posun rychlosti zpětným rázem | 2,0 m/s | **0,45 m/s** | 1,3 m/s | 0,2 m/s |
| Režim | Držení tlačítka | **Jednotlivé stisky** | Jednotlivé stisky | Držení tlačítka |

**Proti dnešním nepřátelům:**

| Nepřítel | HP | Flinta při zásahu všemi broky | Evidence 58 |
|---|---:|---:|---:|
| Runner | 24 | 1 rána | 2 zásahy |
| Drone | 20 | 1 rána | 2 zásahy |
| Heavy | 70 | 3 rány | 5 zásahů |

Flinta si zachová silný zásah zblízka. Karabina nabídne spolehlivější střelbu na drony a umožní zlikvidovat jednoho heavy bez přebití, pokud hráč přesně míří.

**Zásoba nábojů zůstává neomezená**, jako nyní. Řeší se kapacita zásobníku a čas přebíjení, nikoli hledání munice. HUD ukazuje `8/8` a stav přebití.

- **Plán B:** výrazný zvuk a dobrý gag, ale pomalá jednoranná zbraň by příliš připomínala omezení flinty. Pro tuto variantu ponechat hitscan; světlicový tracer je vizuální.
- **Akce Z:** silná identita průmyslové zóny, ale kratší dostřel by komplikoval drony. Vhodnější jako pozdější bonusová zbraň.

### Model a animace

Nový model: `assets/models/carbine_e58.glb`.

- Délka přibližně 0,95 m.
- Zaoblený hranol závěru, jednoduchá hlaveň z 10–12stranného válce, pažba a předpažbí z tvarovaných hranolů.
- Ocelová šedomodrá, tmavě hnědá pažba, krémová inventární páska „58 / NEODEPISOVAT“.
- Cíl do 2 500 trojúhelníků, nejvýše 4 materiály.
- Pivoty `Magazine`, `Bolt`; marker `Muzzle`; úchopový marker `SupportGrip`.
- Prototyp lze sestavit z `BoxMesh` a `CylinderMesh`; finální export generovat novým `tools/make_part2_assets.py`.

**Nutná úprava Kájova modelu:** aktuální `hero.glb` obsahuje pod `GunPivot` společný mesh `Near_arm_and_flintlock`. Nestačí připojit jinou zbraň ani skrýt celý pivot.

Při reexportu oddělit:

```text
GunPivot
├── NearArm
└── WeaponSocket
    └── aktuální zbraň
```

Zachovat `ArmB`, `LegL`, `LegR` a jejich současné animační vazby. Připravit i samostatnou flintu pro první část; `flintlock.glb` už existuje, ale její měřítko a úchop je nutné porovnat s dosavadním modelem.

### Zvuk a přebíjení

Nové soubory v `assets/audio/`:

- `e58_shot.wav`: krátké kovové prásknutí, méně basů a kouře než flinta.
- `e58_mag_out.wav`, `e58_mag_in.wav`: suché cvaknutí a výrazné zasunutí.
- `e58_bolt.wav`: krátký kovový závěr.
- `e58_empty.wav`: tlumené cvaknutí při neúspěšném stisku.

Přebití 1,65 s:

1. 0,00–0,30 s: sklopení zbraně.
2. 0,30–1,10 s: vyjmutí a vložení zásobníku.
3. 1,10–1,40 s: manipulace závěrem.
4. 1,40–1,65 s: návrat do míření.

Hráč může chodit a krýt se. Náboje se doplní až na konci; střelba přebití nepřeruší. Prázdný zásobník spouští automatické přebití stejně jako dnes.

### Změny v `player.gd`

Přidat `scripts/weapon_def.gd` a dva profily:

- `assets/weapons/flintlock.tres`
- `assets/weapons/evidence58.tres`

Do profilu přesunout kapacitu, počet paprsků, damage, interval, rozptyl, dostřel, délku hlavně, recoil a zvuky.

V `player.gd`:

- Doplnit `equip_weapon(id)` a `refill_magazine()`.
- Upravit `_weapon()`, `_start_reload()`, `shoot()`, `_arena_shoot()` a výpočet průběhu animace přebíjení.
- U poloautomatu rozlišovat nový stisk od držení tlačítka; zachovat původní chování flinty.
- Používat marker `Muzzle`, s náhradní délkou hlavně pro testy.
- Zachovat raycast od těla/pivotu, aby hlaveň prostrčená zdí neumožnila střelbu skrz překážku.
- Signál `ammo_changed` zachovat, ale předávat kapacitu aktuální zbraně.
- Upravit také externí použití `Player.MAX_AMMO`, zejména doplnění zásobníku v `arena.gd` a testech.
- Cheat F2 doplňuje aktuální zbraň, nikoli pevně dva náboje.
- Sdílet výpočet zásahu mezi boční a arénovou střelbou; zachovat obsluhu zničitelných krytů.

### Převzetí v ÚV

Flinta zůstane na stole pod kartičkou **ZAREGISTROVÁNO**.

> **Kája:** „A dědovu flintu?“  
> **Tajemník:** „Ta už je v evidenci. Nemůžeme s ní teď hýbat.“  
> **Předseda:** „Dostanete služební. Osm ran.“  
> **Zapisovatelka:** „Dvě jsou vyhrazené pro kontrolní orgán.“  
> **Kája:** „Takže šest?“  
> **Předseda:** „Osm. Statisticky.“

Hráč skutečně dostane osm nábojů. Vtip nemění skrytě pravidla.

Předání prodlouží briefing nejvýše o 10–12 sekund. Dokončení i přeskočení scény zavolá stejnou funkci přechodu; výzbroj nesmí záviset na tom, kolik dialogu hráč viděl.

## 3. Trasa a souřadnice

Souřadnice jsou globální, bez posunu již existující obce.

| Úsek | Rozsah X | Délka | Hlavní funkce |
|---|---:|---:|---|
| Výstupní spojka ÚV | 996–1008 | 12 m | Přechod kamery, načtení druhé části |
| **SÍDLIŠTĚ ZA ÚV** | **1008–1168** | **160 m** | Naučení nové zbraně, první svědectví |
| **PRŮMYSLOVÁ ZÓNA** | **1168–1348** | **180 m** | Kombinace krytů, stopa k dopravě |
| **POLE** | **1348–1548** | **200 m** | První viditelný únosový paprsek |
| **LES** | **1548–1728** | **180 m** | Ztišení, přepadení, definitivní důkaz |
| **JZD RUDÝ ŘÍJEN** | **1728–1948** | **220 m** | Vyšetření kravína a finále |

Po titulní kartě začíná hráč na **`Vector3(1008, 0.05, 0)`**, s plným zdravím a karabinou. Krátký záběr dvora nebo průchod podloubím vysvětlí změnu směru ze zadních dveří ÚV na cestu doprava.

Celá druhá část včetně finále používá **boční 2.5D pohyb v X/Y**. Hloubka Z zůstává scénografická, obdobně jako na ulici v první části.

## 4. Herní smyčka a rozsah nových mechanik

Zavést pouze **dvě nové herní mechaniky**.

### A. Důkazy a svědectví

Smyčka:

**viditelná nesrovnalost → krátký boj nebo průzkum → E pro prohlédnutí → Kájův závěr → konkrétní další cíl.**

- Pět hlavních důkazů, jeden v každé zóně.
- Interakční dosah přibližně 1,5 m.
- Prohlídka zabere nejvýše 1 s; popis a replika běží za pohybu.
- HUD ukazuje pět stručných záznamů ve složce „TAJNÉ — MLÉKO“.
- U důkazu lze současně zobrazit nejvýše jednu repliku a jeden objective.
- Povinné důkazy jsou na hlavní trase a nelze je zničit.
- Při minutí důkazu dát před koncem zóny jednorázovou nápovědu; nevyžadovat návrat přes celou mapu.
- Cesta není zamčená počtem nalezených předmětů. Finální manifest může doplnit přehlédnutá fakta; nalezení všech pěti přidá úplnou závěrečnou zprávu.

Důkazy nejsou pět klíčů k pěti branám. Každý má změnit hráčovu představu o tom, co se stalo.

### B. Přerušení únosového paprsku

Poprvé na poli, podruhé ve finále:

- Paprsek vždy varuje **1,2 s** světelným kuželem a stoupajícím tónem.
- Poté je aktivní **2,5 s**, následuje alespoň **3 s** klidu.
- Aktivní kužel dává hráči 10 damage za sekundu; neodnáší mu ovládání.
- Zářivý napájecí uzel má 42 HP: tři zásahy karabinou.
- Zničení uzlu paprsek bezpečně vypne.
- První ukázka proběhne bez dalších nepřátel a bez časového limitu na záchranu krávy.

Checkpointy jsou rozšíření dosavadního odpočinku. Nová zbraň je obměna existující střelby. Nepřidávat současně crafting, řízení traktoru, stealth ani ekonomiku munice.

### Co se přenáší z první části

- Pohyb, skok, dřep, míření, přebíjení, úkryt a dash mezi kryty.
- Zdraví 100, dosavadní regenerace a pětisekundové ošetření.
- Runner, heavy a drone v původních bojových rolích.
- Sousedé jako pomoc, svědci a zdroj humoru.
- Dobové hlášení rozhlasu; za obcí postupně slábne.
- Celkový čas, počet zabití a výsledek záchrany občanů.

Počet občanů zachráněných v první části se zachová jako uzavřený výsledek. Nové příběhové NPC nesmějí zpětně měnit jeho jmenovatel.

## 5. Zóny

### 5.1 Sídliště za ÚV — X 1008–1168

**Identita:** poslední obydlená část obce. Tři panelové bloky, prádelní šňůry, parkoviště a dvůr. Okna ještě svítí, ale lidé už přestávají věřit rozhlasu.

- **Paleta:** šedobéžový beton, vybledlá cihlová, teplá okna `#E5AF68`, modrošedé stíny `#56616F`.
- **Světlo:** ponechat směr západního slunce; místní světla nejvýše dvě současně.
- **Mlha:** výchozí hloubkový rozsah přibližně 38–95 m.

**Existující modely:** `panelak_t5.glb`, `panelak_t6.glb`, `panelak_t7.glb`, `hriste.glb`, `trash_bin.glb`, `car_teal.glb`, `car_pink.glb`, `lamp.glb`, `sandbags.glb`.

**Nové:** společný `milk_can.glb`; prádelní šňůry a klepač sestavit v kódu. Nevyrábět další panelák.

**Boj:**

- X 1018: bezpečné seznámení s karabinou, terč z prken.
- X 1044: 3 runneři.
- X 1120: 3 runneři + 1 drone.
- Nejvýše 5 současných bojových nepřátel; žádný ambientní spawn během první ukázky přebíjení.

**Důkaz D1, X 1100:** mléčná konev propadlá do střechy auta, u ní svědek z balkonu.

> „Nevzali je po silnici. Šly nahoru. I s dojicí přestávkou.“

**Závěr:** nejde o běžnou krádež; světla přišla od průmyslové zóny.

**Gag:** babička na klepači vyklepává vetřelce jako koberec. Využít princip `chase_gag.gd`; gag je v pozadí, neblokuje boj a nenahrazuje hráčovo vítězství.

**NPC:** dva ozbrojení sousedé v oknech, jedna svědkyně. Příběhová svědkyně je chráněná a není cílem nepřátel.

**Odpočinek/checkpoint:** X 1148, kočárkárna. Pět sekund ošetření, plné zdraví a zásobník.

**Zvuk:** vzdálený rozhlas, zabouchnutá okna, klepání topení. Hudba: řídký syntezátorový motiv kolem 88 BPM; při rozhovoru stáhnout podkres.

### 5.2 Průmyslová zóna — X 1168–1348

**Identita:** opravárenský závod, nakládací rampa, potrubí a opuštěná vrátnice. Výroba stojí; tabule stále hlásí „Prostoj: 0 minut“.

- **Paleta:** rezavá `#925E45`, petrolejová `#426B70`, špinavě žlutá.
- **Světlo:** ostrůvky žlutého světla, svařovací záblesky pouze v pozadí.
- **Mlha:** přibližně 30–80 m, lehce šedozelená; nepřátele ani varování nezakrývat.

**Existující modely:** `trafo.glb`, `barrel.glb`, `crate.glb`, `crate_small.glb`, `panels.glb`, `junk_wire.glb`, `junk_beam.glb`, `fence_wire.glb`. Potrubí lze odvodit z existujících tvarů `under_pipe_*`, ale pro nadzemní variantu ověřit materiály a zakončení.

**Nové:** `industrial_hall.glb`, `pipe_rack.glb`. Vrátnice vznikne ze stejného stavebního modulu haly.

**Boj:**

- X 1208: 3 runneři + 1 heavy.
- X 1298: 3 runneři + 1 heavy + 2 drony, příchod postupně.
- Strop 6 živých; další členové vlny čekají ve frontě.
- Kryty přibližně po 10–14 m. Heavy musí mít průchozí trasu; plnou překážku přes celý koridor neumí boční AI obejít.

**Důkaz D2, X 1284:** přepravní list a poškozená bedna s odnímatelným únosovým uzlem.

> „Příjemce: Rudý Říjen. Způsob dopravy: svisle.“

**Závěr:** zařízení směřuje k JZD; potrubí a vedení pokračují přes pole.

**Gag:** vrátný před rozbitou závorou nepustí vetřelce bez propustky. Vetřelec spořádaně couvá a hledá razítko. Děj běží v oddělené vrstvě pozadí.

**NPC:** vrátný jako svědek, elektrikář za krytem jako krátká bojová pomoc.

**Odpočinek/checkpoint:** X 1328, závodní ošetřovna.

**Zvuk:** plech ve větru, ventilátor, praskání trafostanice. Hudba: kovová rytmika kolem 96 BPM; na konci náhlý přechod do větru otevřeného pole.

### 5.3 Pole — X 1348–1548

**Identita:** sklizené pole, balíky sena, polní cesta a vzdálená silážní věž JZD. Poprvé se hráči otevře horizont.

- **Paleta:** sláma `#B69A61`, hlína `#6F594D`, fialovošedý horizont.
- **Světlo:** nízké teplé slunce, výrazné siluety; cizí technika studeně tyrkysová.
- **Mlha:** přibližně 45–110 m, s klidnou světlou vrstvou nad vzdáleným polem.

**Existující modely:** `hay.glb`, `tractor.glb`, `fence.glb`, `planks.glb`, `hill.glb`, `cow.glb`.

**Nové:** `beam_anchor.glb`, `crop_patch.glb`. Obilí použít jen na okrajích a v pozadí; aktivní cesta je sklizená a čitelná.

**Boj:**

- X 1388: 4 runneři + 2 drony.
- X 1432: samostatná výuka přerušení paprsku, bez bojové vlny.
- X 1488: 4 runneři + 1 heavy + 2 drony, postupný příchod.
- Strop 7 živých. Otevřené mezery mezi bezpečnými pozicemi přibližně 12–16 m.

**Důkaz D3, X 1468:** stopy kopyt končící uvnitř vypáleného kruhu; nad místem visí utržený kus ohrady.

**Závěr:** krávy byly zvedány paprskem. Hráč už zná zařízení, které to dělá.

**Set-piece:** paprsek zvedá traktor místo krávy. Družstevník křičí:

> „To není dobytek! To je základní prostředek!“

Po zničení uzlu traktor dosedne na předem dané místo. Animace je řízená tweenem, bez simulace těžkého vozidla.

**NPC:** traktorista pod převráceným přívěsovým rámem, jedna krátká rada k uzlu.

**Odpočinek/checkpoint:** X 1528, polní bouda s termoskou a lékárničkou; stejný pětisekundový princip jako v domech.

**Zvuk:** vítr ve strništi, plechové klepání traktoru, vzdálené bučení shora. Hudba: úsporný puls kolem 100 BPM, při odhalení stop na několik sekund úplně ustoupí.

### 5.4 Les — X 1548–1728

**Identita:** lesní cesta, ztracená dodávka mléka a cizí odrazky na kmenech. Les má skrývat příčinu zvuků, ale nesmí skrývat zásahové plochy.

- **Paleta:** tmavá zelená `#30483E`, švestková `#514859`, bledé tyrkysové body.
- **Světlo:** poslední oranžové průsvity mezi korunami; cesta světlejší než pozadí.
- **Mlha:** přibližně 24–65 m; přechod nastavení alespoň 20 m dlouhý.

**Existující modely:** `pine.glb`, `pine2.glb`, `oak.glb`, `oak2.glb`, `oak3.glb`, `bush_round.glb`, `junk_planks.glb`.

**Nové:** pouze společné důkazové rekvizity `ear_tag.glb` a `milk_can.glb`; přístřešek poskládat z prken.

**Boj:**

- X 1584: 4 runneři + 1 drone.
- X 1630–1678: nejméně 15–20 s prostoru na vyšetření bez nové vlny.
- X 1688: 4 runneři + 1 heavy + 2 drony.
- Strop 7 živých. Obtížnost roste kombinací směrů a krytů, nikoli snížením viditelnosti.

**Důkaz D4, X 1668:** kravská ušní známka v koruně stromu a záznam lesníka.

> „Stádo nad pasekou. Bez pastýře. Letová výška přibližně dva smrky.“

**Závěr:** únosy směřují přes les do prostoru za kravínem.

**Gag:** babička s hráběmi vyžene vetřelce z hub a strčí mu do ruky košík. Jednorázové pokračování známého motivu, nikoli opakování stejné honičky.

**NPC:** lesník a babička; žádná skupina ozbrojených sousedů. Kája poprvé citelně přichází o podporu obce.

**Odpočinek/checkpoint:** X 1708, lesnický přístřešek. Krátká replika místo dlouhé cutscény.

**Zvuk:** větve, kroky, praskající rádio a vzdálené bučení bez jasného směru. Hudba: dlouhé tóny a nepravidelný puls; před výhledem na JZD zůstane jen ventilace a elektrické hučení.

### 5.5 JZD Rudý Říjen — X 1728–1948

**Identita:** známý hospodářský areál přestavěný na nakládací stanici. Cedule „Stav dobytka odpovídá evidenci“ stojí před prázdnou ohradou.

- **Paleta:** omítka `#C3B699`, rezavá červeň, silážní olivová, tyrkysový paprsek.
- **Světlo:** teplá provozní světla proti studenému talíři.
- **Mlha:** přibližně 35–85 m; osvětlený kravín zůstává orientačním bodem.

**Existující modely:** `kravin.glb`, `tractor.glb`, `hay.glb`, `cow.glb`, `cow2.glb`, `fence.glb`, `gate.glb`, `barrel.glb`, `mothership.glb`.

**Nové:** `silage_silo.glb`, `silage_bunker.glb`, `ufo_milk_tender.glb`; sdílený `beam_anchor.glb`.

**Rozložení:**

| X | Obsah |
|---:|---|
| 1744 | Vrátnice, odpočinek a checkpoint |
| 1770 | Vstupní boj: 4 runneři + 1 heavy + 1 drone |
| 1790–1828 | Kravín v pozadí, prohlídka otevřeného výdejního okna |
| 1816 | Důkaz D5 — manifest nakládky |
| 1832–1924 | Bojiště: traktor, silážní beton, ohrada a talíř |
| 1932 | Závěrečné svědectví zachráněné dojičky |
| 1940–1948 | Cliffhanger, uzavření části |

Kravín nestavět přes hlavní koridor. Prohlídka může použít malý cutaway interiér, ale nevyžaduje další plnohodnotnou lokaci.

**Důkaz D5:** cizí přepravní manifest přeložený lidským úředníkem. „Mléčná jednotka“ je živá kráva. Aktuální nakládka je poslední svoz, předchozí zásilky už odletěly.

**NPC:** dojička a opravář. Dojička je příběhová postava; její přežití nesmí být podmínkou dokončení náročného boje.

**Zvuk:** ventilace kravína, volná řetězová vrata, kravské zvonce a hluboký motor talíře. Hudba: variace hlavního motivu kolem 112 BPM; po boji se rozpadne do pomalé, nedokončené fanfáry.

## 6. Finále: „Poslední svoz“

Doporučuji **souboj s nakládacím talířem jako prostorovým bossem**. Nepotřebuje novou chodící příšeru; prověří naučené míření, přebíjení, kryt a přerušování paprsku.

### Průběh

1. **Odhalení, 10–15 s:** otevřený kravín je prázdný. Za siláží visí malý transportní talíř; v kleci čekají poslední tři krávy.
2. **První uzel:** 42 HP, při vstupu jsou přítomni 2 runneři a 1 drone. Talíř poprvé zapne známý paprsek.
3. **Druhý uzel:** po zničení prvního se odkryje další. Přijdou 2 runneři a 1 heavy, ale až po pětisekundové pauze.
4. **Třetí uzel:** přijdou 2 runneři a 2 drony. Paprsek může přesunout cílové místo, vždy se stejným varováním.
5. **Porucha nakládky:** třetí uzel vypne zařízení, otevře klec a spustí krátkou animaci nouzového odletu.

**Tvrdý strop:** 6 bojových nepřátel současně, navíc boss. Posily každé etapy jsou konečné; žádné nekonečné doplňování.

- Vždy je zranitelný pouze jeden uzel.
- Uzly jsou ve výšce přibližně 2,5–3,5 m a viditelné z alespoň dvou bezpečných pozic.
- Přímá střelba do trupu talíře vyvolá jasné odražení, ne falešný damage.
- Beton silážního žlabu slouží jako trvalý kryt. Seno a plech poskytují dočasný kryt; pletivo střely nezastavuje.
- Traktor je kryt a satirická rekvizita, nikoli řiditelné vozidlo.
- Krávy nejsou bojové cíle a nemají escort AI.
- Neúspěch znamená návrat na checkpoint u X 1744, nikoli opakování lesa.

**Cílový čas:** 3–5 minut při prvním pokusu; prototyp musí ověřit, zda uzly nejsou příliš snadné zasáhnout z jediného místa.

### Konec a cliffhanger

Kája zachrání **tři krávy z poslední nakládky**. Většina stáda už byla odvezena.

> **Dojička:** „Tři? Ráno jich bylo osmdesát.“  
> **Rozhlas:** „Díky rozhodnému zásahu se stav dobytka zvýšil z nuly na tři sta procent.“

Poškozený talíř při odletu vyšle souřadnice. Nad mraky odpoví silueta existující `mothership.glb`; z více míst se ozve bučení.

Kája otevře manifest: **„Další příjem: CELÝ OKRES.“**

Karta:

> **2. část — KONEC**  
> Krávy nalezeny. Většina mimo katastr.

Závěrečný přehled ukáže 3 zachráněné krávy, důkazy z 5, čas a bojové výsledky. Další část může začít hledáním přístupu k mateřské lodi.

## 7. Obtížnost, odpočinek a checkpointy

Po velké bitvě na náměstí záměrně snížit tlak. První minuta druhé části musí umožnit pochopit novou zbraň.

| Zóna | Strop živých | Typická směs | Hlavní nárok |
|---|---:|---|---|
| Sídliště | 5 | Runneři, jeden drone | Přesnost a osm ran |
| Průmysl | 6 | Runner + heavy, později drony | Volba cíle, přebití v krytu |
| Pole | 7 | Více dronů, jednotlivý heavy | Delší vzdálenost, paprsek |
| Les | 7 | Smíšené skupiny | Čtení prostoru, méně podpory |
| JZD | 6 + boss | Konečné posily po etapách | Střídání cíle, krytu a uzlu |

Základní HP ani damage známých nepřátel nezvyšovat. Obtížnost má růst situací a kombinací rolí.

**Spawner druhé části:** konečné, scénářem řízené skupiny. Nepoužívat zároveň nekonečné ambientní spawnování z první části. Vyčištěný úsek musí zůstat chvíli bezpečný pro vyšetřování.

**Odpočinek:**

- Pět sekund ošetření, plné zdraví a zásobník.
- Bezpečné místo se aktivuje až po vyřešení příslušného střetu.
- Během ošetření nevznikají nové útoky.
- Uloží se po dokončení odpočinku; při návratu se obnoví konzistentní stav okolního úseku.

**Checkpoint obsahuje:** část hry, pozici, zbraň, důkazy, dokončené střety, stav jednorázových interakcí a výsledky první části. Prototyp stačí v paměti; finální verze lokálně do `user://checkpoint_v1.json`.

Při smrti zahodit statistiky a stav od posledního checkpointu. Obnovení nesmí znovu přičíst stejné zabití nebo nalezený důkaz.

## 8. Technické provedení

### Oddělení části od časové fáze

`Game.phase` dnes znamená stav obrany obce před/po 60 sekundách. Nepoužívat jej pro číslo kapitoly.

Do `scripts/game_state.gd` přidat samostatné `chapter`, například `VILLAGE` a `COWS`.

- `phases.gd::_process()` provádí původní časový scénář pouze v první části.
- Při začátku druhé části zůstávají kryty již hotové.
- Nové rozhlasové repliky klíčovat stabilním ID zóny a kapitolou.
- Současný filtr `Game.time < 20` nesmí blokovat repliky při přímém vývojovém startu druhé části.
- Objective řídí příběh druhé části; původní `phases.gd` jej nesmí přepsat.

### `level.gd` a načítání světa

Doplnit konstanty odvozené od `SQ_X1`:

```text
P2_X0       = SQ_X1 + 12 = 1008
P2_ESTATE_END            = 1168
P2_INDUSTRY_END          = 1348
P2_FIELDS_END            = 1548
P2_FOREST_END            = 1728
P2_END_X                = 1948
```

**Neměnit prostě `MAX_X` z 1004 na 1948.** `_ground()`, `_walls()`, `_backdrop()`, skyline a další generátory používají tuto hodnotu pro celý původní svět. Samotné prodloužení by vytvořilo další městské pozadí i pod polem a lesem.

Doporučení:

- Zachovat původní hranice pro builder první části.
- Přidat `build_part2()` delegující na nový `scripts/part2_world.gd`.
- Novému builderu předávat konkrétní rozsah úseku.
- `ZONES` může zůstat společný registr, ale přidat stabilní `id` a `chapter`.
- Původní náměstí ukončit na X 996; spojku vést jako technickou zónu 996–1008.
- Herní hranice nastavovat přes `Game.level_min_x` a `Game.level_max_x`.

Při kartě mezi částmi odpojit první prostředí a jeho AI, načíst druhé. Aktivní rozsah druhé části nastavovat přibližně na **996–1980**; za herním koncem ponechat obrazovou rezervu. Samotný konec spouští příběhová událost, nikoli neviditelná zeď.

### Kamera a ovládání

V `scripts/camera_rig.gd` nahradit čistě souřadnicové rozhodování režimem `SIDE`, `ARENA`, `CUTSCENE`.

- Náměstí zůstane jedinou herní arénou první a druhé části.
- Výstup z ÚV zavolá `player.set_arena(false)` a zvolí `SIDE`.
- Z = 0, nulová rychlost a vyčištěný stav krytu.
- Výchozí boční kamera: nynější FOV 52°, vzdálenost 17 m, výška 4,6 m.
- U finále lze plynule ustoupit na 20–22 m, zachovat boční míření.
- Přechodový stav nastavovat před `cam.snap()`.

Pozor: `arena.gd` dnes kontroluje X a může hráči arénový režim znovu zapnout i za náměstím, ještě před návratem ze stavu `DONE`. Po briefingu arénový controller výslovně deaktivovat a jeho vstupní logiku omezit na první část.

### Přechod z ÚV

`uv_scene.gd` má řešit scénu a emitovat dokončení. `main.gd` následně zavolá jedinou funkci `start_part2()`:

1. Zastavit původní spawnování a arénu.
2. Zrušit střely, gagy a dočasné efekty.
3. Přepnout prostředí a hranice.
4. Vybavit karabinu a doplnit zdraví.
5. Nastavit boční pohyb i kameru.
6. Nastavit `invulnerable = false`, `locked = false`, `resting = false`.
7. Zapsat úvodní checkpoint a nový objective.

Flinta zůstává ve fikci uložená v ÚV; při úklidu interiéru může být jeho model normálně uvolněn. Trvalý je příběhový stav, ne povinnost držet celou kancelář v paměti.

### Řízení střetů a interakcí

Nový `scripts/part2_director.gd`:

- Obsluhuje ID střetů, jednorázové spouštěče a frontu posil.
- Používá `Enemy.setup()` pro dosavadní tři typy.
- V `spawner.gd` doplnit režim scénářem řízeného spawnování a sdílet ověření podlahy a bezpečné pozice.
- Nedovolit starému `TUNING[z]` indexovat nové zóny.
- Strop uplatnit i na přepadení; nevynucovat nejméně dva nové nepřátele při již plném limitu.
- Pozastavit další spouštěč při rozhovoru, odpočinku a prohlídce důkazu.
- Spawnovat mimo záběr včetně 21:9; viditelný vstup je přípustný jen s jasným varováním.
- Cull dál než 42 m nesmí automaticky znamenat splněný příběhový střet. Opuštěné střety ukončovat podle explicitního pravidla při přechodu do dalšího bezpečného úseku.

Nové soubory:

- `scripts/evidence.gd` — ID a prezentace důkazu.
- `scripts/checkpoint.gd` — uložení a obnovení.
- `scripts/abduction_beam.gd` — varování, damage a uzel.
- `scripts/jzd_finale.gd` — stavy finále.
- `scripts/part2_audio.gd` — změny ambientu a hudby.

Vstup E má dnes současně akce `interact` a `cover`. Doplnit prioritu: **důkaz/NPC/dveře → spotřebovat interakci → teprve bez cíle nabídnout kryt**. Zabrání se současnému prohlížení konve a dashování do pytlů.

## 9. Scenérie, objekty a výkon

**Limit je nejvýše +400 draw calls proti klidu stejného záběru**, nikoli 400 celkově. Rozpočet neznamená povolení přidat +400 v každé zóně do trvale aktivního světa.

### Rozpočty pro prototyp

| Prvek | Cíl |
|---|---:|
| Aktivní scenérie | Úsek pod hráčem a sousední úseky, obvykle do 160 m celkem |
| Viditelné statické skupiny/instance v běžném záběru | 60–100 |
| Viditelné statické skupiny/instance v JZD | Do 140 |
| Bojoví nepřátelé | 5–7, v JZD 6 + boss |
| Další animované postavy v záběru | Nejvýše 4 |
| Trosky | Nejvýše 24 |
| Stopy zásahů | Nejvýše 32 |
| Současné částicové emitery | Nejvýše 12 |
| Místní světla | 2–3 účinná v záběru; stín nejvýše jednomu |

**Rozdělení rezervy +400:** nepřátelé do +200, boss a paprsek do +70, destrukce a efekty do +70, rezerva +60. Jde o měřený cíl, nikoli o převod počtu modelů na draw calls.

Samotné GLB už ukazují důvod k opatrnosti: `kravin.glb` má 23 meshů a 23 materiálů, `tractor.glb` 9/9. Přidání několika kopií bez slučování může rozpočet rychle spotřebovat.

### Baking a členění

Nové scény:

```text
scenes/part2/estate.tscn
scenes/part2/industry.tscn
scenes/part2/fields.tscn
scenes/part2/forest.tscn
scenes/part2/jzd.tscn
```

Každou členit na přibližně 40m bloky:

- Sloučit statickou geometrii podle materiálu uvnitř bloku.
- Trávu, stromy, plotové dílce a balíky opakovat přes `MultiMesh`; odděleně po blocích kvůli cullingu.
- Pohyblivé, zničitelné a interaktivní prvky ponechat samostatně.
- Obrys hlavně u postav a blízkých rekvizit.
- Vegetaci zachovat bez nákladných stínů podle stávajícího `Art.NO_SHADOW_MODELS`.
- Seno ani beton nesmějí vizuálně slibovat jiný kryt než jejich skutečná kolize.
- Paprsek realizovat jednoduchým meshem a `Area3D`; volumetriku nevyžadovat.

Navrhnout nový export `--bake-part2=<zone>` do nového výstupu. **Nepřegenerovávat automaticky `scenes/scenery.tscn` pomocí `--force`** — obsahuje editorové úpravy první části.

Baking zde znamená uložení scenérie a sloučení statických meshů. Přechod na kompletní lightmapové osvětlení není podmínkou druhé části.

Zvuk využije současné `Sfx`, které načítá WAV. Nové smyčky připravit jako mono PCM WAV; pro přechody stačí řídit jejich hlasitost. Nepřidávat kvůli tomu nový zvukový middleware.

## 10. Ověření a vývojářské přepínače

Následující nové přepínače jsou **návrh, zatím neexistují**:

| Přepínač | Účel |
|---|---|
| `--part2` | Přímý start po briefingu |
| `--p2-zone=forest` | Start s konzistentním stavem před zvolenou zónou |
| `--p2-seed=1989` | Opakovatelné pořadí a rozptyl |
| `--p2-noambient` | Izolované měření bez gagů a ambientních aktérů |
| `--p2-final=stage2` | Přímý start fáze finále |
| `--part2test` | Přechod, zóny a herní stav |
| `--weapontest` | Zásobník, damage, přebití a výměna zbraně |
| `--evidencetest` | Důkazy a interakční priorita |
| `--checkpointtest` | Smrt, obnova a neduplikované statistiky |
| `--p2-navtest` | Průchodnost boční trasy |
| `--jzdtest` | Paprsek, uzly, posily a dokončení |
| `--p2-perftest` | Klid, maximální boj a trosky ve všech zónách |

### Podmínky přijetí

- **Přechod ÚV:** dokončení i skip mají stejnou zbraň, pozici, zdraví, kameru a objective. Hráč je zranitelný a není v arénovém režimu.
- **Zbraň:** runner potřebuje 2 zásahy, heavy 5; devátý stisk bez dokončeného přebití nevystřelí. Jeden stisk nevytvoří dvě rány.
- **Interakce:** E sebere důkaz přesně jednou a současně neaktivuje kryt.
- **Checkpoint:** obnoví stav před bojem, nezdvojí zabití ani důkazy a nenechá aktivní staré střely.
- **Průchodnost:** player, runner a heavy projdou požadované úseky bez zaseknutí déle než 3 s; dron dosáhne hráče a neuvízne ve střeše kravína.
- **Finále:** uzly se odemykají ve správném pořadí, střelba do trupu neodebírá jejich HP, bezpodmínečně dodržen strop posil.
- **Výkon:** stejná kamera a prostředí pro klid/boj/trosky; měřit průměr i maximum alespoň přes 120 snímků.

Stávající `--navtest` prověřuje navigaci náměstí v X/Z. Nový `--p2-navtest` musí ověřovat boční trasu a skoky; samotná existence navmesh cesty nestačí.

Po implementaci:

```bash
godot --headless --path . --import

for test in selftest phasetest exittest hometest arenatest navtest covertest; do
    godot --headless --path . -- "--$test" || break
done
```

Nové testy po jejich doplnění:

```bash
for test in part2test weapontest evidencetest checkpointtest p2-navtest jzdtest; do
    godot --headless --path . -- --part2 --p2-seed=1989 "--$test" || break
done
```

Vykreslované měření:

```bash
godot --disable-vsync --path . -- \
  --part2 --p2-seed=1989 --p2-perftest
```

Vedle headless testů provést ruční průchod myší a gamepadem v 16:9 i 21:9. Snímky porovnat mezi uloženými scénami a jejich kódovým builderem. Výkon ani čitelnost mlhy nelze potvrdit headless během.

## 11. Milníky po hratelných řezech

Odhady jsou **člověkodny**, zahrnují implementaci, jednoduché modely a lokální ověření. Počítají se současnou in-engine prezentací a titulky, bez plného dabingu.

| Řez | Hratelný výsledek | Hlavní soubory | Odhad |
|---|---|---|---:|
| **1. ÚV → dvůr → první boj** | Skip i běžný briefing předají karabinu; 40m úsek s třemi runnery a návratem po smrti | `uv_scene.gd`, `main.gd`, `game_state.gd`, `camera_rig.gd`, `arena.gd`, `player.gd`, `weapon_def.gd`, export Káji | 3–4 dny |
| **2. Celé sídliště** | Dva střety, první důkaz, svědek a funkční checkpoint | `part2_world.gd`, `part2_director.gd`, `evidence.gd`, `checkpoint.gd`, `hud.gd`, `spawner.gd`, `estate.tscn` | 2–3 dny |
| **3. Průmysl** | Hotový průchod od ÚV k závodní ošetřovně; heavy, druhý důkaz, vrátný | `industry.tscn`, `part2_director.gd`, `make_part2_assets.py`, audio | 2–3 dny |
| **4. Pole a paprsek** | První úplná ukázka nové mechaniky, traktor a třetí důkaz | `fields.tscn`, `abduction_beam.gd`, `beam_anchor.glb`, test paprsku | 2–3 dny |
| **5. Les → brána JZD** | Změna tempa, čtvrtý důkaz a souvislá cesta až do JZD | `forest.tscn`, `part2_audio.gd`, `part2_director.gd`, gag | 2–3 dny |
| **6. Finále v JZD** | Kompletní druhá část s třemi uzly, zachráněnými krávami a cliffhangerem | `jzd.tscn`, `jzd_finale.gd`, manifest, talíř, silážní modely, `jzdtest` | 3–4 dny |
| **7. Vyvážení a výkon** | Ověřený průchod, checkpointy, gamepad, rozpočet draw calls | Testy, mesh baking, scény, `sfx.gd`, `hud.gd`, tuning | 3–4 dny |

**Celkem:** přibližně **17–24 člověkodnů**, s rezervou kolem 20 % počítat **21–29 člověkodnů**. Největší nejistota je oddělení zbraně od ruky, kvalita existujících hospodářských modelů v herní kameře a výkon finále.

Každý mezikrok zakončit dočasnou kartou konce rozpracovaného úseku. Hratelnost nesmí čekat na dokončení všech pěti prostředí.

### Co lze paralelizovat mezi agenty

Po prvním řezu a odsouhlasení rozhraní lze práci rozdělit:

- **Integrace:** stav hry, kamera, checkpointy a `main.gd`.
- **Prostředí:** jedna konkrétní zóna a její vlastní `.tscn`; druhý agent může současně dělat jinou zónu.
- **Modely:** samostatný Blender generátor, nové GLB a náhledy; export Káji má jediného vlastníka.
- **Audio a texty:** WAV, tabulka dialogů a evidence bez zásahů do centrálního controlleru.
- **Ověření:** testy podle předem daných podmínek přijetí a měření hotových řezů.

Centrální `level.gd`, `player.gd`, `main.gd` a registr zón mají mít vždy jednoho vlastníka. Sdílené ID důkazů, střetů, markerů a stavů checkpointu domluvit před rozdělením práce. Integrátor přebírá jednotlivé řezy až jako hratelné celky.

## 12. Rizika a otevřené otázky pro autora

1. **Zbraň:** schválit Evidence 58 jako přesnou poloautomatickou karabinu s 8 ranami? Doporučený výchozí stav je neomezená zásoba a žádné přepínání zpět na flintu.
2. **Forma finále:** schválit boční souboj s transportním talířem? Doporučení drží jednotné ovládání celé druhé části a snižuje cenu další arény.
3. **Rozsah odhalení:** schválit záchranu tří krav a zjištění, že hlavní stádo je na mateřské lodi? Tím druhá část svůj detektivní úkol zodpoví a ponechá konkrétní pokračování.
4. **Důkazy:** mohou přehlédnuté stopy doplnit závěrečný manifest? Doporučení brání dlouhému povinnému návratu; úplný průzkum odmění lepší zpráva a další repliky.
5. **Produkční rozsah:** je cílem 25–35 minut a přibližně 21–29 člověkodnů včetně rezervy? Při menším rozpočtu zkrátit počet střetů a variant scenérie; zachovat všech pět zón, dva nové herní principy a finále.