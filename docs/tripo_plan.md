# Co by šlo ve hře zlepšit přes Tripo

Stav k 2026-11-06, větev `testing` (27d2b11). Zůstatek Tripo: **3 060 kreditů** (1 kredit = 0,01 USD). Nic z tohoto seznamu zatím není vygenerované.
Navazuje na `docs/tripo_status.md` (co už Tripo je) a bere v úvahu, co přidaly dávky z 5. 11. (loď, raketa, stromy, Čmelák, velitel lodi, strašák, slepice, paprskomet, talířek, lavička a další).

## Jak jsem odhadoval kredity

Jednotkové ceny jsou z toho, co repo skutečně utratilo (`provenance.json`, výpisy z generování):

| Typ | Kredity | Poznámka |
|---|---|---|
| **P** statická rekvizita, levně | **35** | obrázek 5 + model v3.1 30 (tak vznikly dávky z 5. 11.) |
| **P+** rekvizita, kvalitně | **65** | obrázek 5 + model „detailed“ 60 (sousedé, auta) |
| **Ch** postava s kostrou | **60–90** | obrázek 5 + model 30–60 + rig 25 |
| ×1,3 | | rezerva na přegenerování špatného pokusu (stává se asi u každého desátého modelu) |

Odhad u domů a velkých budov je nejistý: Tripo je staví jako jeden kus a fasáda z blízka vypadá jinak než dnešní kvádrové domy. Doporučuju před hromadnou objednávkou zkusit **jeden dům** a podle něj rozhodnout.
Orientaci modelu (kam míří „předek“) je potřeba po každém generování zkontrolovat, Tripo ji nedrží stejně.

## Souhrn podle priority

| Priorita | Co | Kusů | Kredity | Narůstající součet |
|---|---|---|---|---|
| **A** | postavy, zbraně, stroje JZD a talíř v JZD | 9 | ≈ 630 | 630 |
| **B** | budovy na náměstí a v obci, zeleň, ploty, lampy | 22 | ≈ 1 040 | 1 670 |
| **C** | rodinné domy a paneláky | 17 | ≈ 1 105 | 2 775 |
| **D** | interiéry, drobnosti na ulici, loď a letiště, detaily částí 2–4 | ≈ 60 | ≈ 2 400 | 5 200 |

Součty jsou bez rezervy na přegenerování (×1,3). Zůstatek 3 060 kreditů tak pohodlně pokryje **A + B a zkušební dům z C** (≈ 1 800 kr, s rezervou ≈ 2 300). Celé C a D by chtělo další dobití.

---

## A. Nejdřív: nejblíž kameře a nejdůležitější pro příběh (≈ 630 kr)

| Co | Kde je vidět | Dnes | Typ | Kr. | Poznámka |
|---|---|---|---|---|---|
| Brokovnice (křesadlovka) hráče | celá hra, hráč ji drží pořád | procedurální v `hero.glb` | P+ | 65 | Nejčastěji viditelná věc ve hře. Pěsti a pivot (`WeaponSocket`) je potřeba sladit s modelem. |
| Karabina Evidence 58 | část 2 až 4 v rukou | procedurální `carbine_e58.glb` | P+ | 65 | Animace zásobníku a závěru (`Magazine`, `Bolt`) musí zůstat jako samostatné uzly. Dnes 13 k trojúhelníků, Tripo by bylo méně. |
| Pistole VB | patrolka, krátce | kvádry v `player.gd` | P | 35 | Stejný socket jako paprskomet. |
| Operátor letového provozu | řídící věž, část 3 | recyklace souseda `villager_m3` | Ch | 90 | Postava se sluchátky, čepicí a puškou. Je to dialog zblízka. |
| Boženka (teta) | část 3, rozhovor | recyklace souseda | Ch | 90 | Jen pokud scéna zůstane zblízka. |
| Transportní talíř v JZD | finále JZD, souboj s talířem | devět kvádrů v `jzd_finale.gd` | P+ | 65 | Celá obrazovka souboje. Dá se použít `saucer_fighter` zvětšený (0 kr), ale silueta je jiná. |
| Kombajn a vlek JZD | dvůr JZD | kvádry v `jzd_props.gd` | P+ ×2 | 130 | Stroje stojí v popředí dvora. Traktor už je Tripo. |
| Údržbář (vetřelec s nářadím) | loď, interiér, část 4 | přebarvený `alien_heavy` | Ch | 90 | Nový nepřítel s vlastním modelem a pivoty jako `runner`. |

Poznámka: do A nezapočítávám nic, co už z dávek 5. 11. existuje.

---

## B. Budovy, zeleň a ploty v dosahu kamery (≈ 1 040 kr)

| Co (modely) | Kde je vidět | Použití v kódu | Typ | Kr. |
|---|---|---|---|---|
| `uv` budova Ústředního výboru zvenku | konec části 1, náměstí | 31 | P+ | 65 |
| `kulturak`, `kulturni_dum`, `obchodni_dum` | náměstí | 11 / 5 / 5 | P+ ×3 | 195 |
| `posta`, `samoska`, `shop_a`, `hasicarna`, `kaple` | ulice a náměstí | 10 / 10 / 18 / 9 / 10 | P+ ×5 | 325 |
| `kravin`, `hrbitov`, `lighthouse`, `well` | okraj vsi, JZD | 4 / 2 / 1 / 3 | P ×4 | 140 |
| `fruit_tree`, `bush_round` | zahrady, celá část 1 | 67 / 49 | P ×2 | 70 |
| `hedge`, `hedge2`, `hedge3` | živé ploty, nejčastější věc vůbec (213/67/64) | | P ×3 | 105 |
| `fence_wire`, `lamp`, `lamp2` | celé město (186 / 92 / 18) | | P ×3 | 105 |
| `flowerbed` | záhony (129) | | P | 35 |
| **Celkem** | | | | **≈ 1 040** |

Hodně opakované kousky (`hedge`, `fence_wire`, `lamp`) mají nízký počet trojúhelníků a jsou v `MultiMesh`. Tripo model sem přinese hlavně lepší texturu a tvar, ale musí zůstat levný na vykreslení (Tripo nabízí `face_limit`, dávat ~3 000).

---

## C. Rodinné domy a paneláky (≈ 1 105 kr)

| Co | Použití | Typ | Kr. |
|---|---|---|---|
| `house_a` … `house_h` (8 variant) | 11–27 každý | P+ ×8 | 520 |
| `house_kostka`, `house_kostka2`, `house_bungalow`, `house_bungalow2` | 26 / 20 / 6 / 4 | P+ ×4 | 260 |
| `panelak_t5`, `panelak_t6`, `panelak_t7`, `panelak3`, `panelak3b` | 31 / 31 / 20 / 8 / 5 | P+ ×5 | 325 |
| **Celkem** | | | **≈ 1 105** |

Domy dnes stojí 18 000 až 29 000 trojúhelníků a jsou ladění na okna s okenicemi a sousedy (`NEIGHBOUR_WINDOWS.md`). Tripo dům tyhle „zásuvky“ pro sousedy nemá, takže by se musely sladit ručně. Rizikovější než A a B. Tip: zkusit jeden `house_a` a podle něj rozhodnout, jestli nahrazovat celou řadu.

---

## D. Později nebo jen když zbudou kredity (≈ 2 400 kr)

### D1. Obývák a ložnice (rest screens a Kájin dům) – ≈ 875 kr, P ×25
`sofa`, `sofa_cs`, `tvstand`, `coffeetable`, `bed`, `bunkbed`, `desk`, `kidsdesk`, `nightstand`, `wardrobe`, `fridge`, `kitchen`, `wallunit`, `bookshelf`, `chair` (36), `chandelier`, `guitar`, `boombox`, `amp`, `phonetable`, `wallshelf`, `coatrack`, `radio` (16), `crt`, `plant`.
Vzhledem k tomu, že odpočinkové obrazovky jsou teď statické obrázky, se interiéry vidí jen v Kájině domě. Několik kusů má Tripo ekvivalent z ÚV (`uv_crt`, `uv_radio`, `uv_bookshelf`, `uv_coatrack`, `uv_floorlamp`, `uv_plant`), takže zdarma jde přepnout bez generování.

### D2. Ulice a obec – ≈ 420 kr, P ×12
`trash_bin` (33), `phonebooth`, `trafo`, `mailbox_post`, `antenna`, `manhole` (23), `house_number_plate` (30), `sandbags` (18), `crate`, `crate_small`, `barrel` (16), `hay` (27), `hill` (34), `gate` a `gate_pillar` (72), `panels`, plakáty.

### D3. Odpadky a drobnosti – ≈ 350 kr, P ×10
`junk_bike`, `junk_barrow`, `junk_ladder`, `junk_tire`, `junk_bucket`, `junk_gnome`, `pizza_pile` a podobně. Malé a málo vidět.

### D4. Loď a letiště (části 3 a 4) – ≈ 350 kr
Stůl velitele s razítkem, kormidlo, vitrína s paprskometem, tři ošetřovací panely, dveře lodi, přepážky v `saucer_kit.gd`; v letišti řídící věž zvenku (`_tower`), hangár, vrata, windsock a sudy s chemií. Vše je z kvádrů a válců. Kvůli kolizím a pohybu vrat to vyžaduje pečlivé zapojení, ne jen výměnu modelu.

### D5. Zbytek detailů částí 2–4 – ≈ 400 kr
Seznam z `docs/tripo_status.md` §10 a §9, co ještě nebylo vygenerováno: kočka na popelnici, krmelec se senem, houby (3 druhy), pneumatiky na hromadě, kabelový buben, palety s pytli, kulaté balíky sena, trubky, vlajky, stožáry.

### D6. Podzemí a nepoužité – ≈ 0 kr nebo nízká hodnota
`under_*` (každé 1 použití), `under_rat`, `door_lamp`, `drainpipe`, `mailbox_wall`, `junk_chair`, `junk_door`, `junk_mattress`, `hedge_end`, `hedge_gate`, `hero_ms1/toy/v2_realistic` (0 použití). Nedoporučuju generovat.

---

## E. Co už Tripo je, ale mohlo by být lepší (jen když kredity zbudou)

| Co | Důvod | Typ | Kr. |
|---|---|---|---|
| `oak3` | dnes jen alias na `oak`, stromy v řadě se opakují | P | 35 |
| Dub `oak2` | z dávky 5. 11. vyšel žlutozelený „zelí“ strom; stojí za zkoušku druhého pokusu | P | 35 |
| Borovice `pine` | vyšla s oranžovým kmenem, přijatelné | | 0–35 |
| Sousedé (6 postav, 4 pózy) | už „detailed“, dá se doplnit hůl dědy a oči pod brýlemi | | nevyplatí se |
| Kája | rig je hotový; zbraně viz A | | |
| Burrower (vrták) | vygenerován, ve hře vyřazen. Rozhodnout, jestli ho zapojit. | zdarma | 0 |

---

## Doporučený postup

1. **Zdarma hned:** zapojit `burrower` a Tripo rekvizity ÚV v obýváku, přepnout honičku na `*_panic` modely (viz `tripo_status.md` §7).
2. **Dávka A** (≈ 630 kr) – zbraně a postavy, nejvíc viditelný zisk.
3. **Dávka B** (≈ 1 040 kr) – budovy a opakované kusy.
4. **Test C**: jeden `house_a` (65 kr), pak rozhodnout, jestli pokračovat celou řadou.
5. Zbytek D podle toho, co se při hraní nejvíc ukáže jako „kostkaté“.

Pozn.: v souhrnu jsem u A nepočítal již hotové věci z 5. 11. (viz `tripo_status.md` §11 a „Dávka 2“).
