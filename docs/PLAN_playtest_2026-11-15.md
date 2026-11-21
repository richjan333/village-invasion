# Plán po playtestu 2026-11-15

Zdroj: Richovy poznámky z dnešního testu (`PLAYTEST_POZNAMKY.md`, 58 bodů, níže jako **#1–#58** v pořadí v souboru) + dohledané starší poznámky (kap. 2).
Nic z toho zatím není implementováno; implementace začne až na výslovnou Richovu žádost. Úkoly se dělají **sériově**, jeden po druhém.

## 1. Jak se to bude dělat

**Vlastníci**
- **Codex** – kód v GDScriptu, dodělávky, textury, úpravy modelů v Blenderu (`AGENTS.md`, skilly v `.agents/skills`). Podle `TEAM_RULES.md` nesahá na `.tscn`, `project.godot` ani git metadata.
- **Hermes** – jen čtení a rešerše (inventury, grepy, seznamy textů/duplicit/psích bud, rešerše trávy). Na hotové úkoly stačí profil `worker`; drahý `planner` (GPT 6.1) jen pro rešerši, kde záleží na úsudku (tráva, kombajn/Tatra reference). Hermes nic nemění ve hře.
- **Claude** – složitější scény a příběh (Zetor, JZD/část 3, barikády, obchvat), rozhodnutí, a **ověření každého úkolu**.

**Definice hotovo (důležité):** u opakujících se bodů (kap. 2) bylo v gitu už jednou „opraveno“ a Rich to vidí znovu. Proto platí: úkol není hotový, dokud se nepodívám na screenshot z reálné trasy hry (`--start=…`, `--shot-…`, `--audit-overlap`, `--audit-look`, `--audit-texts`), ne jen na kód nebo test.

**Šetření tokenů:** Claude píše zadání (cíl, soubory, kritérium), Codex kóduje, Claude kontroluje diff + 1–3 screenshoty. Hermes dělá inventury předem, aby Codex nehledal naslepo. Dávky níže jsou řazené tak, aby každý agent dělal víc úkolů v řadě.

## 2. Ztracené / opakující se poznámky (dohledáno)

Prošel jsem `docs/`, `git log` větve `testing-v2` a 1161 Richových zpráv v historii sessions (`~/.claude/projects/-mnt-disk3-ai-projekty-richard*`). Hermes export na serveru je z července, nic k hře. Co se opakuje nebo se nikdy neudělalo:

| Bod | Dřívější zadání | Stav |
|---|---|---|
| Zaseknutí ve vodě (les, část 3) | 2026-11-06 session 075d82bd (les za JZD, „rybník první ledge“); commit `670167f` přidal `WaterHazard` (`scripts/part3/zones/water_hazard.gd`) + `scripts/dev/pond_probe.gd` | **Rich se zasekl znovu.** Oprava buď nepokrývá všechna místa (potok, břeh, kameny), nebo na `testing-v2` nefunguje. Viz A1. |
| Lávka v průmyslu ke zdi, elektrikář Kuba vidět | 2026-10-24 (session fd62c65c): „Kuba není skoro vidět, na lávce málo vetřelců, hlášky Kuby a vrátného“; 2026-10-30 (ad66a198): lávka 1 m, vrátný ve vrátnici | `cddd384`, `d503cde` tvrdí „visible Kuba“, ale Rich ho stále nevidí. Viz E1. |
| Psí boudy | 2026-11-06: psi se vrací do bud; commit `4767911` „no kennels“ / „two kennels by Boženka“ | Dnes zase moc (továrna, JZD). Viz E3, J2. |
| Moc textu / cedulí | 2026-10-22, 2026-11-01 (bubliny, fullHD), 2026-11-08 (čitelnost); `4767911` „fewer signs“ | Dnes znovu „všude moc textu“. Viz G2. |
| Psací stroj zapisovatelce | 2026-10-24 (session 18f2d63e); commit `b033039` | Dnes stroj levituje. Viz U2. |
| Mlékárenský vůz | 2026-10-24 (fd62c65c); `cddd384` „proper milk lorry“ | Dnes „pořád původní model“. Viz L1. |
| Civilní brána kolmo, dědeček vyklepává ufouna | 2026-10-30 (ad66a198) | Brána stále podélně, dědeček „později samostatné vlákno“. Viz U4, U5. |
| Lampy / izolátory | 2026-10-06, 2026-10-12, 2026-10-16 (lampy v ulici); dnes „pořád špatně, izolátory k drátům“ | V gitu žádná zmínka o izolátorech. Samostatné vlákno (A3). |
| Vetřelci střílí na domy, zanechávají stopy | 2026-10-24, 2026-11-05 | Hotovo (`bf7db22`, `2f4e353`). Jen související s #5 (poškození domů). |
| Náměstí: lidé proudí jedním směrem do uličky, NPC se hýbají nohama | 2026-10-22, 2026-11-05 | Dnes nezmíněno; po návratu k náměstí ověřit (S5). |
| Milanova nová chůze, nosiči na barikády +20 % rychle bez „zombie“ rukou | 2026-10-22 (fc657f71) | Větve `milan-walk`, `carrier-anim` existují; nezjištěno, zda jsou ve `testing-v2`. Ověřit (S6). |
| Pozadí sídliště/ÚV prázdné | 2026-10-22 | Částečně (homogenita, pozadí), dnes znovu #10. |
| Kája: telefon v ruce, peřina, pohled z okna, schody/žebřík animace, zaměřovač místo kurzoru | 2026-10-24 (18f2d63e) | Částečně; nezjištěno. Nízká priorita, ověřit (S7). |
| Důkazy: „kužel nad důkazem není třeba, stačí otazník“, babička s puškou za barikádou | 2026-10-24 | Ověřit (S8, nízká priorita). |
| „Stále nechápu ty uzly“ (hádanka/kabely?), když střílet po talíři a kdy je štít | 2026-10-24, 2026-10-30 | Nejasné, zeptat se Richa až při JZD (J7). |

Ostatní body z dnešního seznamu jsou nové a jsou jen v kap. 4.

## 3. Rozhodnutí Richa (odsouhlaseno 2026-11-15 21:10: D1, D2, D3 tak, jak je doporučeno)

- **D1 – ROZHODNUTO: obchvat boční uličkou před náměstím (#15) se ruší.** Rich se klonil ke zrušení, doporučení **zrušit** potvrzeno a jít rovnou na náměstí; tím odpadá spousta chyb (průchod panelákem, kolize, výhled do pozadí). Závisí na tom #7 (Milan, boční ulička): pokud obchvat zrušíme, přesune se záchrana Milana na travnatou odbočku mezi baráky s malým plácem (nová malá scéna), ne do „klasické ulice“.
- **D2 – ROZHODNUTO: Boženka v JZD (#48) bude uvnitř budky** (budka zůstává, okénko).
- **D3 – ROZHODNUTO: poškození rodinných domů (#5) se zkusí** na dvou až třech domech (ploty, ožehlá fasáda, hořící strom jen při dobře vypadajícím ohni), a pokud oheň nebude vypadat dobře, vypnout.

## 4. Plán po zónách (s prioritou)

Priorita: **P0** blokující/rozbité (hráč se zasekne, bliká, překrývání), **P1** nesmyslné/špatně navazuje, **P2** obsah a vylepšení, **P3** později/bonus.

### A. Napříč hrou
| ID | Bod | Pr. | Kdo | Zdroj |
|---|---|---|---|---|
| A1 | **Zasekne se ve vodě (les, část 3).** Reprodukovat `pond_probe.gd`, rozšířit `WaterHazard` (všechny kotliny/potok, nemožné břehy, kameny), nedovolit pád, pád ven spolehlivě. Test: hráč na každém metru vodní plochy. | **P0** | Claude (návrh, reprodukce) + Codex (oprava) | #58, 2026-11-06 |
| A2 | **Blikání (strobo) v polích** – podezření z z-fightingu/aliasingu tenkých drobností (možná stébla, antény); najít uzel, který bliká (`--audit-overlap`, `--audit-look`), vypnout/opravit. | **P0** | Codex + Claude (ověří) | #36 |
| A3 | **Duplicity a překryvy modelů** (primitiv + Tripo přes sebe): vysokozdvižný vozík, soustruhy v továrně, cokoli dalšího. Hermes napřed udělá inventář (kde je zároveň základní a Tripo model), pak Codex odstraní základní. | **P0** | Hermes (inventura) → Codex | #26, #30 |
| A4 | **Moc textu všude** – plošně ubrat cedule/nápisy (JZD vstup, továrna, za ÚV). Hermes vyjmenuje všechny `Label3D`/cedule po zónách (`--audit-texts`), Rich rozhodne, co zůstane (výchozí: max 1 cedule na scénu). | P1 | Hermes (inventura) → Codex | #19, #27, #45 |
| A5 | **Lampy a sloupy + izolátory až k drátům** – samostatné vlákno, nejdřív prozkoumat reálné sloupy (ČSSR), pak sjednotit modely (`lamp`, `pole`, izolátory) na celé trase. | P2 | Hermes (rešerše) → Codex/Claude | #2, 2026-10-06 |

### B. Část 1 – rodinné domy a barikády
| ID | Bod | Pr. | Kdo | Zdroj |
|---|---|---|---|---|
| B1 | Vetřelci po zásahu se rozpadají místo ragdollu → pád na zem (kolize/rozpad vypnout, ragdoll nebo animovaný pád). | **P1** | Codex (Claude ověří) | #3 |
| B2 | Max 2 lidé z jednoho domu zároveň nosí na barikádu (limit v `npc` spawnu/carry). | P1 | Codex | #4 |
| B3 | Barikády: víc naházených věcí (nádobí, příbory, židle, pytle…), variace. | P2 | Codex (+Hermes seznam rekvizit) | #1 |
| B4 | Chybí kanalizační roura pod silnicí – prověřit řez silnicí (zachovat „řez“ i v části se sídlištěm). | P1 | Codex prověří, Claude rozhodne | #6, #22 |
| B5 | Poškození rodinných domů čím dál víc (ploty, fasády, hořící strom). Zkouška na 2–3 domech, ohně musí vypadat dobře. | P3 | Claude (design) + Codex | #5, D3 |
| B6 | Za barikádou s dalším člověkem: jalové titulky dole (vojáci v zákopech). | P2 | Codex (texty) | #8 |
| B7 | Boční ulička s Milanem: předělat na travnatou odbočku s malým plácem. **D1 rozhodnuto (obchvat zrušen).** | P1 | Claude (scéna) | #7, D1 |
| B8 | Před náměstím hořící zničené auto (Škoda 105; model je). | P2 | Codex | #9 |
| B9 | **Obchvat před náměstím zrušen (D1)**; upravit přechod z ulice rovnou na náměstí. | **P1** | Claude + Rich (D1) | #15 |

### C. Sídliště, hospoda, obchoďák, náměstí
| ID | Bod | Pr. | Kdo | Zdroj |
|---|---|---|---|---|
| C1 | Sídliště vzadu: mezi prvními dvěma paneláky + hřištěm a dalšími dvěma prázdno → přidat paneláky (Tripo/instance), pohyb (probíhající vetřelci…). | P1 | Codex (modely/rozmístění) | #10, 2026-10-22 |
| C2 | Gag s vetřelcem v hospodě není vidět: zvětšit hospodu, průhledné okno. | P1 | Codex (Claude ověří) | #11 |
| C3 | Obchoďák: zvláštní vznášející se kuličky odstranit. | P1 | Codex | #12 |
| C4 | Vstup do obchoďáku: jasná motivace (proč tam jdu). | P2 | Claude (příběh/text) | #14 |
| C5 | **Codex:** projít každý model v obchoďáku, který není z Tripa, pochopit co je, vylepšit v Blenderu (skilly) k úrovni Tripo. | P2 | Codex | #13 |
| C6 | Náměstí – ověřit proudění lidí a animaci nohou (dříve zadáno); starší bod. | P3 | Codex/Claude | 2026-10-22, 2026-11-05 |

### U. ÚV a okolí
| ID | Bod | Pr. | Kdo | Zdroj |
|---|---|---|---|---|
| U1 | ÚV: ruce postav kolmo dopředu → přirozená póza. | P1 | Codex | #16 |
| U2 | ÚV: zapisovatelce se vznáší psací stroj → posadit na stůl. | P1 | Codex | #17, 2026-10-24 |
| U3 | Za ÚV: odstranit držák na barevný ručník; ubrat nápisy. | P1 | Codex | #18, #19 |
| U4 | První brána civilní obrany otočit kolmo na silnici (Kája jí projede). | P1 | Codex + Claude | #20, 2026-10-30 |
| U5 | Gag s dědou, co vyklepává vetřelce: samostatné vlákno, dodělat do detailu (animace, odnese ho). | P2 | Claude + Codex | #21, 2026-10-30 |
| U6 | Vysvětlit hráči, proč sbírá důkazy na papír. | P2 | Claude (příběh/text) | #23 |
| U7 | Hubáček: mává rukama a volá na Káju, aby bylo vidět, že mluví k němu. | P2 | Codex | #24 |

### E. Průmysl
| ID | Bod | Pr. | Kdo | Zdroj |
|---|---|---|---|---|
| E1 | **Lávku posunout dozadu ke zdi, aby byl elektrikář Kuba vidět** (poprvé 2026-10-24, pak 10-30; dnes 3. zadání). Ověřit screenshotem. | **P0** | Codex (+Claude ověří) | #28 |
| E2 | Důkaz s elektroměrem předělat; vylepšit vrátného Novotného (a hlášky Kuby). | P1 | Claude (příběh) + Codex | #29, 2026-10-24 |
| E3 | Továrna: max 1 psí bouda. | P1 | Codex | #25 |
| E4 | Továrna: detailní soustruh překrývá krabicový → smazat krabicový (součást A3). | P0 | Codex | #26 |
| E5 | Starší: začátek závodu – vetřelec se nepřibližuje a neodchází bez propustky; vetřelci přicházejí z míst mimo lávku; předěl pole/průmysl ostrý. | P2 | Claude | 2026-10-24, 2026-10-30 |

### F. Pole
| ID | Bod | Pr. | Kdo | Zdroj |
|---|---|---|---|---|
| F1 | Blikající „tentonanci“ (strobo) – viz A2, priorita 0. | **P0** | Codex | #36 |
| F2 | Kvalita u křižovatky prudce padá (~8/10 → 1/10) – dorovnat detail/textury/scatter. | P1 | Codex | #33 |
| F3 | Po otočení u křižovatky jiné pozadí/pohled → „teleport do jiného města“. Sjednotit pozadí a kontinuitu. | P1 | Claude (rozhodne) + Codex | #34 |
| F4 | Polní cesta: sjednotit prostřední část s krásnějším začátkem a koncem. | P1 | Codex | #35 |
| F5 | Tráva (styl Ghost of Tsushima): Rich dodal návod a kód z jiného projektu „Svědci bez významu“ (`docs/research/navod-trava-svedci-bez-vyznamu.md`, náhled `docs/research/trava-nahled.png`, three.js + sekce Převod do Godotu 4). Převod do polí a luk: 3 trsy (SurfaceTool), MultiMesh po 10 m úsecích se skrýváním > 24 m, trávní shader z návodu (vítr, gradient, šlapání), barva instance podle suchosti; zem/cesta se sdíleným šumem až v druhém kroku. Nutno hlídat výkon (Forward+, 1920x1080). | P2 | Codex (převod) + Claude (ověření výkonu a vzhledu) | #32 |
| F6 | Stodola/seník: z okna střílí obránce (Pepa s kulovnicí), přidat vetřelce. | P2 | Claude + Codex | #37 |
| F7 | Kombajn: použít všude hezký model z JZD (i v poli ve stodole); původní odstranit. | P2 | Codex | #39, #46 |
| F8 | Možnost sestřelit nízko letící ptáky. | P3 | Codex | #40 |
| F9 | Opilý Franta za povozem: mluvit s ním klávesou E. | P2 | Codex | #31 |
| F10 | Vesnická stavení (stodoly) se povedla – **zachovat styl** (jen poznámka). | – | – | #38 |

### L. Les před JZD (část 2)
| ID | Bod | Pr. | Kdo | Zdroj |
|---|---|---|---|---|
| L1 | Mlékárenský vůz → Tatra 813 (cisterna). Hermes najde reference, Codex model v Blenderu/Tripo. | P1 | Hermes (reference) → Codex | #41, 2026-10-24 |
| L2 | Postava bez smyslu před posedem – odstranit nebo dát důvod. | P1 | Codex | #42 |
| L3 | U hajného posedu hromada polen jako kryt. | P2 | Codex | #43 |
| L4 | Obrázek lesního přístřešku: Kája je ve dne a má 3 ruce → přegenerovat (noc, 2 ruce). | P1 | Codex (generace) | #44 |

### J. JZD a konec části 2
| ID | Bod | Pr. | Kdo | Zdroj |
|---|---|---|---|---|
| J1 | Vstup do JZD: ubrat cedule/text. (součást A4) | P1 | Codex | #45 |
| J2 | Psí boudy: max jedna na začátku a jedna na konci. | P1 | Codex | #47 |
| J3 | Boženka v budce nebo na střeše (viz D2; doporučení: dovnitř). | P2 | Claude + Codex | #48 |
| J4 | Po sestřelení talíře krávy zůstanou v ohradě (neutíkají). | P1 | Codex | #49 |
| J5 | Návrat Káji k Božence: animace chůze, ne posun modelu (`4767911` to tvrdí, ověřit). | P1 | Claude | #50 |
| J6 | Konec části 2/začátek 3: rozhovor s Boženkou nenavazuje; předěl textem, ne černou obrazovkou. | P1 | Claude (příběh) | #51 |
| J7 | Hláška o psech není synchronizovaná s průchodem psa. | P1 | Codex | #52 |
| J8 | Odchod z JZD: přidat vetřelce. | P2 | Codex | #53 |
| J9 | Starší: rozhovor Boženky na obrazovce s Kájou, není jasné, kdy střílet po talíři a kdy je štít, „uzly“. | P2 | Claude (Rich upřesní) | 2026-10-24, 2026-10-30 |

### Z. Jízda Zetorem a les před letištěm (část 3)
| ID | Bod | Pr. | Kdo | Zdroj |
|---|---|---|---|---|
| Z1 | Jízda Zetorem: celkově prodloužit, lepší pozadí, víc vetřelců, sražení vetřelce Zetorem. | P1 | Claude (scéna) + Codex | #54 |
| Z2 | Sražený ufon rozplácnutý naplocho jako palačinka. | P2 | Codex | #55 |
| Z3 | Všechny klády natočené podle svahu (teď vodorovné, zaseknuté v kopci). | P1 | Codex | #56 |
| Z4 | Kameny k přeskakování nahradit kládami přes celou cestu. (Souvisí s A1.) | P1 | Codex | #57 |

## 5. Pořadí sériového provádění

Každá dávka je jeden agent nebo jedna scéna. Mezi dávkami vždy ověření Claudem na screenshotu.

1. **Dávka 0 (P0, bez čekání):** A1 (voda) → A2/F1 (strobo) → E1 (lávka/Kuba).
2. **Dávka 1 (příprava, Hermes `worker`):** inventura duplicit (A3), textů (A4), psích bud (E3, J2), referencí Tatra/Z-37 (L1), rešerše trávy (F5).
3. **Dávka 2 (Codex, rychlé opravy):** A3/E4 duplicity, A4/J1 text, E3/J2 boudy, C3 kuličky, U2 psací stroj, U3 držák ručníku, L2 postava v lese, B2 max 2 lidé, B1 ragdoll.
4. **Dávka 3 (Rich rozhodne D1–D3, pak scény):** B9/B7 obchvat a Milan, U4 brána, J3/J4/J5/J6 JZD a přechod do části 3.
5. **Dávka 4 (detail zón):** pole (F2–F7, F9), sídliště (C1, C2), ÚV (U1, U7), les (L1, L3, L4, Z3, Z4), Zetor (Z1, Z2).
6. **Dávka 5 (později):** A5 lampy/izolátory jako samostatné vlákno, B3, B5, B8, C4–C6, U5, J8, J9, F8, a Codexův úkol C5 (modely obchoďáku).

## 6. Co ještě neověřeno

Starší body označené „ověřit“ (kap. 2) nejsou ověřené v běžící hře. Před zahájením jejich dávky je Hermes `worker` rychle zkontroluje v kódu a Claude jednou prohlédne screenshot; co je hotové, škrtneme.

## 7. Průběh (2026-11-16)

- **A1 voda** – hotovo (`fdb4eaa`): záchrana testuje polohu hráče vůči půdorysu vody. Čeká na Richův test.
- **E1 Kuba** – hotovo (`11cc62c`): Kuba a štítek před lávkou (z +1,3); lávku nelze posunout, hráč po ní chodí v z=0. Screenshoty `docs/playtest_2026-11-15/`.
- **E3/J2 boudy** – hotovo (`bcf4ba9`): 1 v továrně, 1 na začátku a 1 na konci JZD (měřeno `Part2Kit.placed`). Zbývají 3 boudy z `p3_dogs.gd` (dvůr JZD v části 3, ke kterým se psi vracejí).
- **A3/E4 duplicity v průmyslu** – hotovo (`3221c7c`): krabicové soustruhy a vozík pryč, maják na Tripo vozíku. Zbývá kombajn ve stodole polí (`fields_barns.gd:506`, F7).
- **A2/F1 blikání v polích** – NEVYŘEŠENO. Videa (`--write-movie`, analýza střídání pixelů) ukazují na pevných místech v pozadí u křižovatky (~1450) jasné bílé záblesky s tyrkysovými „očima“ (`A2_flicker_*`). Není to chmýří (`dust.gd`, vypnuto – beze změny), není to nic ve skupině `enemy`, v poli nejsou žádné `CPUParticles3D`. Další krok: najít uzel promítnutím na obrazovku (headless sonda visela) nebo bisekcí zapínání/vypínání podsystémů (LightFx, Ambient, drony z encounteru 1378/1492).
- **Inventury Hermes** (`/mnt/disk3/tmp_playtest_plan/inventory.md`): nápisy po zónách (např. 49 v sídlišti za ÚV) pro A4.
- **Codex** může od 2026-11-16 zapisovat do `richard-tv2` (`~/.codex/config.toml`); commity dělá Claude.

## 8. Další playtest 2026-11-16 (Rich: „je to skvělé, ale musí se dodělat vše, co jsem diktoval“)

Rich poslal 16 screenshotů věcí, které nesedí (`docs/playtest_2026-11-16/01–16.jpg`). Moje čtení je z náhledů, upřesnění od Richa vítána. Postupujeme sériově, kódování přes Codex.

| ID | Obr. | Co je vidět / požadavek | Pr. | Kdo |
|---|---|---|---|---|
| R1 | 06–13 | **Blikátka potvrzena**: bílé záblesky s barevnou tečkou (tyrkysová/zelená/černá) nad zemí v lese (06, 08–10) i na poli (11–13). Zdroj stále neznámý (není chmýří, není ve skupině `enemy`). Hledat dál: světla/„oči“ ve `LightFx`, glow billboardy `Fx`, Ambient. | **P0** | Claude (hledání) → Codex (oprava) |
| R2 | 08–10 | **Muž v lese → mysteriózní postava** (Richův nápad): hajný/muž u posedu stojí nehybně v lucernovém světle, mluví jen záhadně a po rozhovoru zmizí v mlze; viz R2 níže. | P2 | Codex + Claude (text) |
| R3 | 06–07 | Lesní brod: obří klády přes celý rybník/potok (v záběru dominují), vypadají nepřirozeně; zmenšit/zjemnit, ne tolik rovnoběžných kmenů. | P1 | Codex |
| R4 | 01 | JZD hra s kravami (talíř): plochá světlá denní barva, nesedí k nočnímu pozadí; sjednotit osvětlení/barvy. | P1 | Codex |
| R5 | 02–04 | Interiér talíře (hala dobytka, reaktorová věž, chudba): přeplněné nápisy/panely a nesourodá barva; vzhled i texty projít (viz A4). | P2 | Hermes (inventura) → Codex |
| R6 | 05 | Letištní věž: patra a okolní plochy působí neukončeně (otevřená kabina, plochá zem); dokončit. | P2 | Codex |
| R7 | 14 | Předseda ÚV: ruce/gesto a objekty na stole (kniha/pistole?) nesedí; sladit s N1 (ruce v ÚV). | P1 | Codex |
| R8 | 15 | Obchoďák: nápisy „AKCE“, ceduli a pokladny projít, vstup a motivace (C4). | P2 | Claude/Codex |
| R9 | 16 | Rodinné domky: poškození (B5), barikáda s vraky a nosiči, rozcestí; ověřit. | P2 | Claude |

**R2 – mysteriózní muž (návrh):** hajný (nebo „muž u posedu“) je tmavá, nehybná postava ve světle lucerny, obrácená zády nebo k lesu; při přiblížení do 8 m se otočí a řekne jednu záhadnou větu (např. „Kdo nejde po cestě, tomu cesta ujde.“), po vzdálení nebo druhé větě zmizí v mlze (fade + mlžný pramínek); nic nezodpoví. Nezasahuje do příběhové scény D4 s hajným na posedu (tu ponechat nebo napojit).

**R1 – stav hledání blikátek (2026-11-16 večer):** vyloučeno měřením (video 30 fps, 140 snímků, počet pixelů s ≥ 3 střídáními 4400): chmýří `dust.gd` (4469), vzdálené pozadí polí `FieldsDepthB` s traktory a vesnicí (4401), skupina `enemy` (prázdná), SparseFireflies (jen x 1528–1748). Codex headless sondou nic nenašel (živé uzly: vzdálený traktor s lampami, paprsky talíře `Beams`). Zbývá zapínat/vypínat po jednom: `Beams` + saucer, `Ambient` (ptáci), `LightFx`/`PlasmaFx` pool splashů, `Fx` glow billboardy, post-process glow (`WorldEnvironment`). Rich ať napíše, jak blikátko vypadá v pohybu (pulzuje na místě / létá / mizí při pohybu hráče).

## 9. Stav k 2026-11-17 odpoledne (testing-v2 `87e44af`)

**Hotovo (pushnuto, vzhled v pohybu ověřuje Rich):** A1 voda (position-based záchrana, sonda 0 uvíznutí z 102 pádů), E1 Kuba, psí boudy (1 továrna, 1+1 JZD), duplicity v průmyslu, A4 ubrání textů (415 → 336 nápisů), U2 psací stroj, ručník/koberec, U4 brána kolmo, B2 max 2 nosiči, B3 věci na barikádách, B6 hlášky obránců, F7 Tripo kombajn ve stodole, F9 Franta na E, U7 Hubáček, J4 krávy zůstávají, B1 pád vetřelců, M1 polena u posedu, Z3/Z4 klády podle svahu a kládové brody (R3 zjemněno), M4 hláška o psech, M5 hořící Škoda, F5 tráva v polích (Richův návod), R2 mysteriózní muž, R4 noční prostředí scény krav, L1 Tatra 813, Z2 palačinka a víc vetřelců v Zetoru, C1 pozadí sídliště, E2 Kubův list odběru + Novotný, A5 sloupy/izolátory/lampy, F6 Pepa ve stodole, F8 ptáci.

**Nedokončeno / čeká:**
- **R1 blikátka** – příčina nenalezena (vyloučeno: chmýří `dust.gd`, pozadí polí `FieldsDepthB`, rozsev `--no-scatter`, volumetrická mlha, nepřátelé, světlušky). Rich: body ve 3D světě, stroboskopicky blikají na místě, vypadá to jako světelný efekt. Další krok: bisekce podle uzlů (skript `bisect2.sh` měl technickou chybu – parametr `--hide=` shodil start na část 1) nebo uložit pozice a postavit znovu.
- Z1 prodloužení jízdy Zetorem (zasahuje souřadnice navazujícího lesa), N1 lokty u postav ÚV (model bez loktů), N2 hospoda s gagem (gag v kódu nenalezen), N5/J8 vetřelci při odchodu z JZD (po finále jsou encountery vypnuté), C4 motivace do obchoďáku, L4 přegenerovat obrázek lesního přístřešku (noc, 2 ruce), B5 poškození rodinných domů (D3), B7/B9 travnatá odbočka a zrušení obchvatu (D1), J3 Boženka v budce (D2), J5/J6 návaznost JZD→část 3, R5–R9.

**Doplněk 2026-11-17 večer (testing-v2 `0a3b2b2`):** hotovo navíc B9 zrušen obchvat před náměstím (Milan zůstává v boční ulici), B5 poškození rodinných domů (hořící strom a keř x 280–296, `--no-housedamage`), Z1 delší jízda Zetorem (bláto x 2233, rychlost 6, dvě překážky, dva střety navíc), J3/J5/J6 Boženka v budce, chůze k ní a plynulý přechod do části 3 (**bez karty „Zpráva pro ÚV“ a shrnutí části 2 – Rich rozhodne, zda vrátit jako text nad scénou**).

**Stále otevřené:** R1 blikátka, N1 lokty u postav ÚV, N2 hospoda (gag v kódu nenalezen; Rich napíše metr), N5/J8 vetřelci při odchodu z JZD, B7 přesun Milana na travnatou odbočku, C4 motivace do obchoďáku, L4 přegenerovat obrázek přístřešku, R5 interiér talíře (texty a barvy), R6 letištní věž, R8 obchoďák (nápisy), část 4 a „sjednocení vzhledu“.

**Rozhodnutí Richa 2026-11-17:** shrnutí důkazů („Zpráva pro ÚV“) po konci JZD se **nevrací**. **Otevřená otázka (později):** nechat důkazy ve hře, nebo je úplně odebrat (zasahuje ÚV, part2_evidence.gd, texty důkazů D1–D5, #23 vysvětlení důkazů).

## 10. Nové nálezy 2026-11-21 (Rich; zatím nespouštět, jen jedno vlákno naráz)

- **R1 blikání – nové vodítko:** bliká JEN na loukách a polích, kde je povrch vlnitý (např. u JZD). Podezření: z-fighting plochých překryvů (GroundScatter `Flat_*`, louže a koleje „lane wear“, záplaty pod trávou) na zvlněném terénu, nebo stínové akné na vlnách (shadow bias/normal bias slunce části 2/3). Postup: vrcholy překryvů kopírovat terén + offset, případně zvýšit normal bias; každou opravu s vypínačem.
- **Stromy v kameře (Polní cesta, jízda Zetorem):** stromy u cesty se dostanou mezi kameru a hráče a zakryjí výhled listím. Řešení: odsunout stromy z pásu před kamerou (z > ~+2) v zone_zetor / pole3, nebo stromy v dráze kamery zprůhlednit/skrýt.
