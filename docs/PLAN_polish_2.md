# Plán polish 2 (16. 10. 2026): obchoďák, smrt vetřelců, Kájův dům, náměstí, UV

Základ: větev `polish/all` (obsahuje i commit Paperclipu s UV scénou). **Až potom** odbočka s otáčením kamery (viz konec).
Pravidla stejná jako dosud: každý bod ve vlastním worktree `polish2/*`, nic se nesahá do sdílené kopie, nový obsah jako samostatné skripty
(vzor: `scripts/scaffold.gd`, `scripts/village_green.gd`: sloučené sítě s barvou ve vrcholech, uzly ve skupině `level_code`, staré díly vyřadit po načtení `scenes/scenery.tscn`).
Svět se načítá ze `scenes/scenery.tscn`: změna generátoru v `level.gd` sama nic neukáže.

Dělba: **Codex Luna** (`gpt-6-luna`) implementuje; free modely Hermesu už se nepoužívají (jednorázové podklady byly slabé; použité nápady jsou níže po kontrole); **Claude** kontroluje snímky, testy a commituje.

---

## 1. Brutalistní obchodní dům místo pomníku (x ≈ 705–752)

**Vzor:** foto z Karlových Varů: vlevo velký betonový válcový „buben“ se šikmým podřezem a ustoupenou skleněnou pásovou částí, vpravo dlouhá vodorovná deska s pásovými okny a sloupy
v přízemí, tmavě červenohnědá lišta pod deskou, malý druhý buben, vzadu věžák s pásy balkonů, před vchodem obdélníková vodní nádrž, tvarovaný jehličnan, kulaté betonové koše.

**Rozhodnutí:** pomník (x = 723, kolize 1,6 × 0,9 m) zůstává jako památník na plácku před obchoďákem; obchoďák stojí za ním jako velká kulisa (z ≈ −9), chalupy v jeho úseku mizí (zůstane `house_e` na 700,5).
Název budovy: **OBCHODNÍ DŮM LHOTA**.

| Úkol | Soubor | Ověření |
|---|---|---|
| 1a. `DepartmentStore.build(level)`: buben (eliptický válec, ~22 × 17 m, výška 9 m, vrchní lem a šikmý podřez), deska (30 × 7 m, horní patro beton se svislým dřevěným bedněním = tenké rýhy, přízemí tmavé sklo + sloupy), červenohnědá lišta, malý druhý buben, věžák (11 × 9 m, 14 pater, vodorovné pásy balkonů) | `scripts/department_store.gd` | snímek `--shot-x=723 CAMDIST=30`: tvar odpovídá vzoru |
| 1b. Plácek: vodní nádrž (ploché modrošedé zrcadlo), jehličnan, 2 koše, plakátovací sloup, 2 betonové truhlíky | tentýž soubor | |
| 1c. Nápisy (Label3D, jen dobové a logické): velký **OBCHODNÍ DŮM LHOTA** na liště; nad vchody krátké: POTRAVINY, TEXTIL, OBUV, ELEKTRO, HRAČKY, SPORT, KNIHY; vlajky a plakát k výročí | tentýž soubor | žádné nápisy mimo budovu |
| 1d. Světla: teplé emisivní pásy oken v přízemí (jeden materiál), žádná OmniLight | | výkon: `--perftest` v mezích (strop +400) |
| 1e. Vyřazení chalup v úseku 706–752 (`VillageGreen.COTTAGES`), zachovat lípy a úřední desku | `scripts/village_green.gd` | |

Z Hermes použito: oddělení (potraviny, textil, obuv, elektro, hračky, sport, knihy), plácek (novinový stánek, lavička, koš, květináče, fronta). Vynecháno: nesmyslné hlášky.

---

## 2. Lepší „smrt“ vetřelců

**Stav:** pád naplocho, prach a kaluž, hitstop, překryv ztmavení, talíř tělo odvede (`enemy.gd` `_die`, `Fx`).
**Cíl:** každý typ umírá jinak a čitelně, bez krve (barevný sliz a jiskry), s malým rozpočtem částic.

| Typ | Sekvence | Efekty |
|---|---|---|
| **runner** | zásah zablikání, trhnutí dozadu, přemet přes hlavu (rotace kolem z), dopad s odskokem, zmáčknutí | purpurová louže (plochý kvadr, ztmavne a zmizí za 6 s), 10 kapek, krátký „plesk“ |
| **heavy** | zachvění, podlomí kolena (squash), dělo odletí obloukem (tween na uzlu `_cannon`), trup padá dopředu, tři pláty pancíře odlétnou | prstenec prachu, otřes kamery 0,25, azurový sliz, dunivý „bum“ |
| **drone** | zhasne oko, spirála dolů s kouřem, na dopadu výbuch | úlomky (4 boxy se zavěšením), černá skvrna na zemi, praskot |

Společné: zásobník rozstřiků (max 24 plochých skvrn, kruhový buffer), mrtvola zůstane do odvozu talířem, dav zareaguje (existující `crowd_person`), žádný nový materiál na zabití.
Soubory: `scripts/enemy.gd` (jen `_die` a pomocné funkce), `scripts/fx.gd`, případně nový `scripts/death_fx.gd`.
Ověření: `--shot-spawn=runner,heavy,drone --shot-kill` v pěti zpožděních (0,3 / 0,8 / 1,5 / 3 / 6 s), `--navtest`, `--selftest`, bot (zabití v pásmu 110–160).

Z Hermes použito: rozpad pancíře heavyho na tři kusy, drone s kymácením a spirálou. Vynecháno: jednotky v pixelech, hlášky.

---

## 3. Kájův dům a přechod dům → ulice

**Stav:** řez dvoupatrovým domkem (ložnice, kuchyň, obývák, půda), úvod `story.gd`. Po odchodu z domu se řez „přepne“ na normální dům a Kája vyjde dveřmi; přechod je prudký.

| Úkol | Soubor | Ověření |
|---|---|---|
| 3a. Dobové rekvizity (kazeťák Kája na nočním stolku, rádio Tesla, televizor Tesla na stolku, háčkovaná dečka, smaltovaný hrnec na sporáku, kalendář 1984, plakát skupiny, věšák s kabátem v předsíni, šlapky/pantofle u dveří, rodinné foto) | `scripts/level.gd` (jen funkce domu), `scripts/story.gd` | snímek `--shot-window`, snímek řezu |
| 3b. Plynulý přechod: kamera najede ke dveřím, dveře se otevřou (světlo na ulici), Kája vyjde a **řez domu se zavře plynulým posunem stěn/fade (ne přepnutím)**, střelba z dálky se zesílí, kamera se vrátí na boční pohled | `story.gd`, `camera_rig.gd` | `--introtest` (dnes selhává už na základu: opravit nebo označit) |
| 3c. Interaktivní drobnosti (E): rádio (siréna utichne), televizor „Zkouška vysílání“, kalendář (hláška), lednice | `level.gd`/`story.gd` | `--hometest` |

Z Hermes použito jen: rádio Tesla, televizor Tesla, deka, plakát, kabát na věšáku, čaj. Vynecháno: smyšlené značky a tituly.

---

## 4. Náměstí na konci (aréna před ÚV)

**Stav:** velká dlážděná plocha shora, ÚV, barikády, lavičky; aréna s pěti vlnami (6/8/10/13/17).
**Cíl:** víc života a čitelné herní prostředí, bez rozbití arény.

| Úkol | Soubor | Ověření |
|---|---|---|
| 4a. Tribuna s vlajkami a transparenty (ne Stalin: pomník „Přátelství“/socha dělníka), vlající vlajky (shader `ambient_cloth`), plakáty, mobiliář (lavičky, koše, stánek), kiosk, autobus a tramvaj jako kulisa | `scripts/square.gd` | `--shot-arena` a `--shot-win` |
| 4b. Fasáda ÚV: štít s hvězdou, nápis, sloupy, osvětlená okna, schodiště | `square.gd` | |
| 4c. Atmosféra: dlažba se vzorem a poškozením, dlouhé stíny, lehký kouř z hořících vraků | `square.gd`, `env.gd` | `--perftest` |
| 4d. Herní: 2 nebezpečné zóny (vyznačený kruh, opakující se dopad lodi), kryty rozmístit po obvodu, rytmus vln 3 slabé + 1 těžká, oddech s hláškou | `arena.gd` | `--arenatest`, bot v aréně (`--autoplay --arenatest`) |

Z Hermes použito: transparent, kiosk, tribuna, tramvaj/autobus, dlouhé stíny. Vynecháno: pomník Stalina (v roce 1984 anachronismus), „stojan se socialistickým kupcem“.

---

## 5. UV animace (vylepšit prototyp od Paperclipu)

**Stav:** `scripts/uv_scene.gd`: místnost z boxů, tři „figuríny“ z kapsle a koule, titulky a slidy jako text, skip na Enter. Návaznost z `arena.finished`.
**Cíl:** scéna vypadá jako zbytek hry a má animaci.

| Úkol | Soubor | Ověření |
|---|---|---|
| 5a. Skutečné postavy (modely úředníků: oblek, brýle; použít `villager_*` varianty a `Locomotion`), gesta: kývání tajemníka, psaní zapisovatelky, předseda si upravuje kravatu | `uv_scene.gd` | snímky 0 / 5 / 15 / 40 s |
| 5b. Kamera: najetí na dveře, panorama přes stůl, střih na plátno, detail Kájova obličeje | `uv_scene.gd`, `camera_rig.gd` (focus) | |
| 5c. Projektor: kužel světla, plátno jako textura s kresbou (graf, mapa, prázdná ohrada, „krávy 0 ks“), cvaknutí a zaseknutí snímku | `uv_scene.gd` | |
| 5d. Rekvizity a zvuky: psací stroj, telefon, hodiny, razítko; razítko „SPECIÁLNÍ VYŠETŘOVATEL KRAV“ při předání průkazu | `uv_scene.gd`, `sfx.gd` | |
| 5e. Test: `--uvtest` spustí scénu, projde všechny repliky a skončí s `UVTEST OK` | `main.gd` (malý blok) | |

Z Hermes použito: zasekávání projektoru (kladívko), zapisovatelka přepisuje jinak, razítko na konci. Vynecháno: „guma na míčky“, „punčochy za odměnu“.

---

## Po tomto: kolmá ulice s otočením kamery

Prototyp na větvi `polish/turn`: v zóně Sídliště hrdina dojde k rohu domu a kamera se v ~2 s otočí o 90° kolem rohu; hra pokračuje stejně doprava, ale v druhé ulici.
Technicky přechod mezi dvěma úseky úrovně (teleport za otáčkou), kamera už umí plynulý přechod boční ↔ aréna (`camera_rig.gd`, `_arena`).

## Rizika
- Paperclip dál mění `main.gd`, `level.gd` (`_ruler`), `story.gd`, `uv_scene.gd`: každé zadání smí na těchto souborech jen malé lokální zásahy.
- Codex v sandboxu neumí commitovat ani udělat snímek s oknem: ověřuje headless, vizuál kontroluje Claude.
- Free modely halucinují (značky, tituly, jednotky): jejich text je jen inspirace.
