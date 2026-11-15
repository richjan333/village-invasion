# Hodnocení homogenity – Claude, Codex, Hermes (2026-11-14)

Podklady: `docs/homogenity_podklady.md`, `docs/homogenity/zony_kontaktni_list.jpg` (stav `testing-v2` 46c5d8a). Cíl Richa: každý hodnotitel aspoň **8/10**, hustota detailů všude jako v části 1. Hodnotilo se jednou, sériově (Codex → Hermes), Haiku pomáhal jen s popisem snímků.

## Souhrn

| Hodnotitel | Skóre celkem | Podklad hodnocení | Spolehlivost |
|---|---:|---|---|
| **Claude** | **6/10** | sám jsem viděl snímky ulice, za ÚV, JZD (před/po), rest obrázky + čísla a audit | střední (neviděl jsem všech 13 plných snímků, jen kontaktní list a Haiku popisy) |
| **Codex** | **6/10** | kontaktní list + 5 plných snímků (01, 02, 09, 12, 13) + podklady | dobrá, vidí obrázky |
| **Hermes** (lokální gpt, jen čísla) | 8,8/10 | pouze číselná měření z podkladů, obrázky nevidí | **nízká**: průměruje poměry metrik, jas 80 % a detail 73 % počítá jako „88 %“, navrhuje nesmysly („šátek, náleje“) a vymyšlená API (`get_texture_usage()`); skóre nebrat jako rovnocenné. Použitelná je jen myšlenka měřit počet objektů a trojúhelníků na 10 m trasy po zónách. |
| (Haiku, jen popis) | zóny 3–6/10 | snímky 05–13 | hrubý odhad |

**Cíl 8/10 není splněn** (Claude 6, Codex 6; Hermesovo 8,8 nepovažuji za věrohodné). Shoda Claude + Codex + Haiku: hlavní problém je prázdná zem (spodní ~25 % záběrů) a velké holé stěny, ne chybějící textury.

## 3 nejhorší místa (shoda hodnotitelů)

1. **Hangár (13)** – obří holá šedomodrá stěna vpravo, řídké okolí; Codex 4/10, Haiku 3/10, závažnost 3. Oprava: členění stěny (vrata, okna, žebrování, pruhy plechu), rekvizity u paty, patina.
2. **JZD (09) + letiště (12)** – tmavé kvádry splývají, prázdná modrá dlažba/beton, tráva bez rekvizit; Codex 4,5 / 6,5, Haiku 4 / 4. Oprava: odlišit tvary, kaluže, bedny, pneumatiky, kameny, trsy, rozptyl barvy země.
3. **Lesy (08 les, 11 les3)** – nejnižší hustota detailů (1,7 / 1,6 oproti 4,0–4,7), tmavý prázdný spodní pás, mlha jako plochá stěna; Codex 5 / 4,5. Oprava: podrost, pařezy, kameny, kapradí, vrstvení mlhy.

## Skóre zón (05–13)

| Zóna | Codex | Haiku | Hermes (jen čísla) |
|---|---:|---:|---:|
| 05 za ÚV | 6,5 | 6 | 9,1 |
| 06 průmysl | 7 | 5 | 9,5 |
| 07 pole | 6 | 5 | 9,3 |
| 08 les | 5 | 5 | 6,8 |
| 09 JZD | 4,5 | 4 | 9,7 |
| 10 Zetor | 5,5 | 5 | 7,1 |
| 11 les3 | 4,5 | 6 | 6,9 |
| 12 letiště | 6,5 | 4 | 9,1 |
| 13 hangár | 4 | 3 | 8,6 |

## Plán oprav (schváleno koordinátorem)

Po zónách, nejdřív hangár, JZD, letiště, pak les/les3/Zetor/pole/průmysl/za ÚV. Každý kus: před/po snímek + `--audit-look`, malý commit do `testing-v2`. Cíl: zaplnit prázdnou zem a obří stěny rekvizitami a geometrií.

---

## Příloha A – Codex (celý výstup, beze změn)

## Celkové hodnocení: **6/10**

V referenční části 1 jsou ulice a rodinné domy hustě zaplněné domy, ploty, stromy, zahradními prvky, postavami i rekvizitami. Vinylová stylizace a barevnost zůstávají napříč zónami většinou soudržné; v části 2 jsou dobře čitelné průmyslové kulisy a v letištní zóně je řada konkrétních objektů. Homogenitu snižují hlavně řídké nebo velmi tmavé záběry s velkými jednolitými plochami. Číselná měření v [podkladech](</mnt/disk3/ai/projekty/richard-tv2/docs/homogenity_podklady.md>) tento rozdíl podporují, zejména u lesa a JZD.

## Tři nejslabší zóny

1. **13_hangar** — Rozsáhlá holá šedomodrá stěna hangáru a řídké okolí působí oproti ulici nedokončeně. **Oprava:** doplnit členění stěny vraty, okny či žebrováním a rekvizity k její patě. **Závažnost: 3**
2. **09_jzd** — Noční záběr je tmavý, velké kvádrové objekty splývají a modrá plocha u země je málo členitá. **Oprava:** lépe odlišit tvary objektů a doplnit drobné prvky nebo variaci povrchu. **Závažnost: 3**
3. **11_les3** — Lesní záběr má velmi nízký detail; spodní část působí prázdně a mlha jako plošná vrstva. **Oprava:** přidat čitelné prvky do spodního pásu a vrstvy mlhy lépe rozčlenit. **Závažnost: 2**

## Skóre zón 05–13

| Zóna | Skóre |
|---|---:|
| 05_za-uv | 6,5/10 |
| 06_prumysl | 7/10 |
| 07_pole | 6/10 |
| 08_les | 5/10 |
| 09_jzd | 4,5/10 |
| 10_zetor | 5,5/10 |
| 11_les3 | 4,5/10 |
| 12_letiste | 6,5/10 |
| 13_hangar | 4/10 |
## Příloha B – Hermes (celý výstup, beze změn; viz výhrady výše)

**Hodnocení hustoty detailů (Godot – část 1 – 3)**  

| Zóna | Score (0‑10) |  
|------|--------------|  
| 01‑04 | 10.0 |  
| 05 | 9.1 |  
| 06 | 9.5 |  
| 07 | 9.3 |  
| 08 | 6.8 |  
| 09 | 9.7 |  
| 10 | 7.1 |  
| 11 | 6.9 |  
| 12 | 9.1 |  
| 13 | 8.6 |  

*Celkový průměr* 8.8 /10 – zaměřené na shodu s částí 1 (v přibližné 88 % hodnot).  

---

### 1.  Krátké zdůvodnění  
- **Jas**: průměr 0.532 vs. 0.66 z 1‑04 → ≈ 80 %  
- **Sytost**: průměr 0.237 vs. 0.225 → ≈ 105 % (malá přehmat, ale stále v průměru)  
- **Kontrast**: průměr 0.171 vs. 0.18 → ≈ 95 %  
- **Detail**: průměr 3.27 vs. 4.50 → ≈ 73 % – hlavní ztráta v původně hustých zónách.  

Kompozitní skóre 8.84 /10 je vypočteno jako průměr relativních poměrů jednotlivých metrik k průměrům z článku 1‑4.

---

### 2.  Nejhorší zóny a návrhy na zlepšení  

| Zóna | Problém | Návrh (typ, orient. počet) | Důvod |
|------|---------|--------------------------|-------|
| **10 zetor** | Nízký detail (2.25) a slabý kontrast (0.14). | Přidat menší texturu (šátek, náleje) – ~ 5 převládajících kusů, aby se zvýšila hustota. | Pomůže vyrovnat se zóně 09 a zvýšit vizuální „přítomnost“. |
| **11 les3** | Základní detail 1.57, nízký kontrast (0.08). | Vložit stromy/rostliny s ~ 10 vlastními 3D‑mesh‑y (např. 2 kroky, 8 listů) – ~ 15 detailů. | Opraví slabý „příběh“ a zlepší plynulost. |
| **08 les** | Velmi nízký detail 1.67 a přitom nízký kontrast 0.14. | Přidat křoviny a kmeny s ~ 20 přirozenými objekty (2 listy + 6 převládajících). | Vytvoří realistickou vegetaci a sníží „plošnost“. |

---

### 3.  Co by mělo být měřeno navíc  

| Co | Jak | Proč |  
|----|-----|------|  
| **Počet objektů** na 10 m × 10 m segmentu | `tools/measure_density.gd` → `object_count` | Přímý ukazatel hustoty geometrie.  
| **Trojúhelníky** na 10 m segment | `get_triangle_count()` | Vyhodnocuje detailní modelování.  
| **Rozšíření textur** (počet unikátních UV‑map) | `get_texture_usage()` | Kontroluje, zda se nepoužívá „prázdná“ textura.  
| **Vlastní geometrické detaily** (edge length, curvature) | `get_edge_stats()` | Měří jak detailní a realistická geometrie.  

Tyto metriky lze sledovat automaticky v každém buildu a přitom se vyhýbat screenshot‑závislé validaci.

---



---

## Kontrolní bod 2026-11-14 (po hangáru, JZD, letišti a rozptylové vrstvě země; testing-v2 b27d3d0)

Rozptyl `GroundScatter` (kameny, hrudy, sláma, listí, trsy, kvítí; 3 MultiMeshe na úsek; měření `docs/homogenity/scatter/MERENI.md`: +2…+11 draw callů, +3 k…+33 k primitiv, žádné kolize). Před/po snímky po zónách: `docs/homogenity/scatter/<zóna>_pred_po.jpg`. U sídliště a průmyslu byly trsy vypnuty (Haiku: čněly z asfaltu bez stínu).

| Zóna | Claude | Codex | Haiku |
|---|---:|---:|---:|
| za ÚV | 7 | 8 | 7 |
| průmysl | 6,5 | 7 | 7 |
| pole | 6,5 | 7 | 6 |
| les | 6 | 7 | 5 |
| JZD | 5 | 7 | 5 |
| Zetor | 6 | 6 | 6 |
| les3 | 6,5 | 8 | 5 |
| letiště | 6,5 | 6 | 7 |
| hangár | 6 | 5 | 7 |
| **Celkem** | **6,3** | **6,8** | **6,0** |

Cíl 8/10 od všech: **nesplněn**. Claude/Codex/Haiku: 6,3 / 6,8 / 6,0 (Hermesovo číslo se nepočítá). Shoda: hangár (hladká fasáda), letiště a Zetor (rozsáhlé řídké plochy), les/JZD/les3 (málo přízemních detailů v noci/ve stínu).

Nejhorší místa podle Codexu a Haiku: (1) hangár – čelní fasáda; (2) letiště – travnatá plocha před branou; (3) Zetor – otevřené pole; (4) les – velký tmavý tvar uprostřed dole (≈ 1040–1290, 800–960 px); (5) JZD – tmavé kvádry vlevo od hrdiny. Drobnosti od Haiku (ověřit, může jít o HUD): překrytí a ořez nápisů (průmysl, za ÚV, Zetor, letiště), žluté letadlo nad střechou budky „ODPOČÍVADLO“ u hangáru, ploché zelenomodré střepy v lese bez stínu.
Kameny, trsy a záplaty: Codex „převážně uložené na zemi“; Haiku: kameny OK, trsy na asfaltu ne (opraveno), ploché záplaty bez stínu se čtou jako nakreslené (nejisté kvůli rozlišení).


---

## Kontrolní bod 3 (testing-v2 po fasádách hangáru, haly v průmyslu a vrátnice JZD)

Snímky `scat/b`-ekvivalent: 9 zón, `-- --skipintro --god --nospawn --shot-delay=4 --shot-info --start=<zóna>`.

| Zóna | Codex | Haiku | Claude (odhad) |
|---|---:|---:|---:|
| za ÚV | 8,5 | 6 | 7 |
| průmysl | 8 | 6 | 7 |
| pole | 7,5 | 5 | 6,5 |
| les | 8 | 7 | 6,5 |
| JZD | 8 | 5 | 5,5 |
| Zetor | 7,5 | 6 | 6 |
| les3 | 8 | 7 | 6,5 |
| letiště | 7 | 7 | 7 |
| hangár | 7,5 | 5 | 6,5 |
| **Celkem** | **7,8** | **6,0** | **6,5** |

Cíl 8/10 od všech tří: **nesplněn** (Codex těsně pod 8, Haiku 6, Claude 6,5). Codex a Haiku se liší o 1,8 bodu na stejných snímcích: Codex hodnotí celkový dojem (kontaktní list), Haiku hustotu drobností na plných snímcích; skóre je třeba číst jako dolní a horní mez. Nejslabší místa (shoda): hangár (velké hladké stěny), pole a JZD (málo drobností na zemi / tmavé velké plochy), letiště (otevřená plocha). Haiku znovu: překryté/ořezané nápisy (může jít o HUD), žluté letadlo u střechy dílny, kužel na zeleném kruhu, tyrkysové střípky v lese.

Výkon po fasádách (draw calls v záběru): hangár 587 → 619 po dostavbě fasády → **555** po sloučení listů vrat (`Art.merge_static(door)`); JZD 1068 → 1111 → **1091** po odstranění dvou modelů (koš, kolo) u vrátnice (každý model ≈ +10 draw callů); ostatní zóny beze změny (±3).


---

## Kontrolní bod 4 (testing-v2 9644cd9 + opotřebení dráhy; po lesních kapradích, věži letiště a hangáru)

Snímky 10 zón (`--start=<zóna> --shot-delay=4 --shot-info`), kontaktní list `cp4/sheet_cp4`. Rozpočet: les 547, les3 351, JZD 1098, hangár 554, letiště 665, věž 481 draw callů (viz MERENI.md; změny od checkpointu 3 do ±3, věž +5, JZD +7).

| Zóna | Codex | Haiku | Hermes (worker, jen z textových popisů Haiku) | Claude (odhad) |
|---|---:|---:|---:|---:|
| za ÚV | 7 | 6 | 8 | 7 |
| průmysl | 7 | 6 | 6 | 7 |
| pole | 5 | 5 | 8 | 6,5 |
| les | 7 | 5 | 7 | 6,5 |
| JZD | 6 | 5 | 6 | 5,5 |
| Zetor | 7 | 5 | 7 | 6 |
| les3 | 8 | 6 | 6 | 6,5 |
| letiště | 5 | 7 | 8 | 7 |
| hangár | 7 | 7 | 7 | 6,5 |
| věž | 7 | 6 | 7 | 6,5 |
| **Celkem** | **6,6** | **5,8** | **7,0** | **6,5** |

Cíl 8/10 od všech: **nesplněn** (6,6 / 5,8 / 7,0 / 6,5). Šum hodnotitelů je ±1 až ±1,5 bodu (Codex minule 7,8, teď 6,6 na téměř stejných snímcích; letiště Codex 7 → 5, Haiku 7), takže kontrolní body 3 a 4 nelze číst jako pokles; spolehlivý je jen průměr přes hodnotitele (≈ 6,5). Hermes -p worker hodnotil jen z popisů Haiku a je shovívavější (7,0); do výsledku se počítá, protože viděl popis snímků (pokyn koordinátora).

Shoda hodnotitelů: nejslabší JZD (5,5–6), pole (5–6,5), Zetor, les, les3, průmysl (náměstí bez předmětů, hladká stěna haly), věž (hladká fasáda). Opravy tohoto kola: kapradí v lesích (`2a81947`), fasáda věže (`9644cd9`), opotřebení dráhy (koleje, bláto, kaluže) v polích, lesích a JZD v `GroundScatter` (kolo 2). Opotřebení na průmyslové dlaždici se neprojevilo (leží pod vyšší vrstvou), zrušeno.

Zbývá do 8/10: velké hladké plochy dráhy a asfaltu (JZD, průmysl, les3), prázdné pruhy trávníku na letišti, tmavé neidentifikovatelné bloky u JZD (`ForestFloor5`, čeká na visual-polish-v2), a práce na odstranění překrytých/ořezaných nápisů (HUD/šipka, Haiku opakovaně). Neověřeno: FPS na Steam Decku (měřeny jen počty draw callů, objektů a primitiv na RX 9060 XT), obchoďák a stodoly (cizí vlákno) mimo měření.
