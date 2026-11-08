# Sjednocení vzhledu hry (2026-11-08)

Cíl: grafika hry vypadá po celou dobu stejně kvalitně. Část 1 je doladěná (modely, texturované fasády, Tripo stromy a rekvizity),
části 2–4 jsou z velké části z plochých barevných kvádrů (`Block`). Tento dokument je audit, strategie a stav realizace.
Navazuje na `docs/audit_pruchodu.md` (věcné chyby) – tady jde jen o jednotnou kvalitu povrchů, materiálů a světla.

## 1. Audit (snímky ze skutečné hry, `--start=<úsek> --god --fireshots=…`)

| Část | Co vypadá dobře | Co vypadá hůř než část 1 |
|---|---|---|
| **1 – ulice, sídliště, náměstí** (x 0–1000) | Modelované domy s okny, parapety, taškami, omítka a beton s texturou (Codex dlaždice, `TileTex`), kulaté koruny stromů, teplé nízké slunce, jemná mlha, SSAO | – (referenční úroveň) |
| **2 – pole, les, JZD** (1000–1950) | Les se siluetami a světelnými kužely, Tripo traktor a stroje, tráva z geometrických stébel | Budovy JZD, ohrady, valníky a lavice jsou **holé jednobarevné kvádry**; kameny jsou tmavé fasetované kusy; noční ambient je plochý fialovo‑modrý bez povrchové struktury; velká tmavá plocha betonu pod hráčem |
| **3 – cesta k letišti, letiště** (1950–2760) | Letadlo Z‑37A (Tripo), brána, stromy | Strážnice, hangáry, sklady, oplocení a patky jsou **plochý šedý/růžový karton**; cesta je holá šedá deska; tráva je jasná a světlá (jiný jas než část 1 i 2) |
| **4 – loď, let** (5000+) | Husté detaily, desky na stěnách, světelné pruhy, hologramy; vnitřek lodi je stylově uzavřený | Barevnost je od části 3 jiná (fialová), ale to je záměr; chybí jen společná „pečeť“ (matný povrch, stejné SSAO) |

Společné rozdíly (příčiny, proč se části „nelepí“):

1. **Povrchy**: část 1 má na kvádrech textury v prostoru světa (metr = stejná zrnitost), kdežto `Block` v částech 2–3 jen barvu + šum 0.05.
2. **Rekvizity**: část 1 má stovky modelů (stromy, auta, rekvizity z Tripa), části 2–3 dosud často kvádry nebo válce.
3. **Světlo**: každá zóna má vlastní profil (`part2_env.gd`, `flight_level.gd`, `part4_landing.gd`), a to je dobře (den, noc, soumrak), ale ambient, SSAO a tonemap se u nich liší víc, než jak velký je dramaturgický rozdíl.
4. **Lesk**: opraveno už v auditu (Tripo matné), zbylé výjimky jsou kovová pochodeň a plamen.

## 2. Strategie

Tři vrstvy, od nejlevnější po nejdražší. Vždy nejdřív to, co je vidět ve většině snímků.

### A. Povrchy – jedna sada tileable textur, všude (hotovo v této větvi)
`TileClassify` (nový, `scripts/visual/tile_classify.gd`) při stavbě každého plochého `Block` v částech 2–3 podle barvy a rozměru vybere
stejný `TileTex` preset, který by měla taková plocha v části 1: šedá = beton, cihlově červená = cihla/taška, hnědá = dřevo, krémová = omítka.
Syté barvy (nápisy, výstražné pruhy), svítící prvky a drobnosti se nemění. Textura barvu jen strukturuje (vydělí se vlastním průměrem), takže
paleta úrovní zůstává. Loď (x ≥ 4000) má vlastní desky a je mimo. Vypnutí pro srovnání: `-- --no-tile-blocks`.

### B. Rekvizity – Tripo jen tam, kde to přinese nejvíc
Rozpočet ~1800 kreditů ⇒ cca 60–90 modelů. Přednost:
1. to, co stojí v zorném poli **v každém snímku** části 2–3 (strážní budka u brány, hangár/sklad v profilu, vodárna, sloupy a lampy, valníky, sudy, balíky, kameny),
2. věci, které jsou dnes válec nebo koule (balíky sena, sudy, nádrže, kameny),
3. nic, co je dům (domy ne v Tripu) a nic, co je vidět jen z dálky.
Vlákno „Vylepšit nejviditelnější objekty přes Tripo“ vyrábí rekvizity do `work/tripo-props/`; tento dokument je seznam priorit pro další dávky (viz §4).
Pravidla stejná jako dosud: matné (kovovost 0, drsnost ≥ 0.75, `villager_tripo.apply_skin`), měřítko ověřené proti originálu, žádné lesklé kovy.

### C. Světlo a barva – malé, společné minimum
Zóny si nechávají své nálady, ale mají sdílet: tonemap Filmic, stejné SSAO a SSIL (radius 0.65 / intenzita ≥ 1.0), matný povrch,
stejnou sílu hloubkové atmosféry (`fog_aerial_perspective ≥ 0.3`), a **spodní mez ambientu** v nočních zónách, aby plochy z textur nebyly černé.
Sledovat měřením (`--audit-look`, §3), ne dojmem.

## 3. Nástroje

* `-- --no-tile-blocks` – snímek bez klasifikace (před/po).
* `-- --no-tiles` – snímek bez všech dlaždicových textur (z vlákna sídliště).
* `-- --start=<úsek> --audit=x0,x1 --audit-look` – podíl trojúhelníků v úseku podle povrchu (tile / vlastní textura / ploché / Tripo / jiné) a nejčastější ploché barvy. Slouží k měření před a po (`--no-tile-blocks`).

## 4. Stav realizace

**Hotovo (větev `unify-look`, vychází z `testing` f4d32b0 + commity textur ze `sq2`):**

* `TileClassify` + hák v `Part2Kit.box` (tudy se staví všechny budovy a ploty částí 2–3) a v `Block._rebuild`. První pokus jen v `Block` se neprojevil, protože `Part2Kit.box`
  materiál po sestavení přepisuje; teď se klasifikuje až tam. Snímek letiště (x 2594, `docs/unify_look/`): zadlážděná apron, beton strážnice, patky brány a hangár mají zrno betonu,
  barva zůstala. Měření `--audit-look` 2500–2800: povrchy s texturou 3256 → 5304 trojúhelníků (+63 %); velká většina zbývajících plochých povrchů jsou drobnosti (papír, lampy, sudy, signální pruhy).
* Noční JZD (x 1900): rozdíl je vidět jen jemně, protože textura je dělená svým průměrem a v noci je málo světla; to je záměr (barva úrovně se nemění).
* `--audit-look` (měření), `--no-tile-blocks` (srovnávací snímek).

**Záměrně ponecháno / další kroky:**

* Světlo a barevné ladění zón (`part2_env.gd`, let, přistání) se nemění: každá zóna je několikrát doladěná na náladu (den/noc/soumrak) a změna naslepo by ji rozbila. Další krok: měřit průměrný jas a sytost
  snímků po zónách a srovnat je k části 1 jen tam, kde je rozdíl větší než dramaturgie vyžaduje (část 3 pole je zjevně světlejší než část 2).
* Tripo (§2B): po dokončení dávky z vlákna „nejviditelnější objekty“ doplnit rekvizity z části 3 (strážní budka, sudy, balíky, kameny, sloupy brány); žádné kredity zde zatím nebyly utraceny.
* Zbytek plochých kvádrů v `zone_*` skriptech, které nejdou přes `Part2Kit.box` (`depth_batch.gd` kmeny, kameny a kříže ze sloučených vrcholových barev), vyžaduje buď Tripo nebo úpravu `surface.gdshader` pro vertex-color meshe.

### Tripo dávka 6 (viz `docs/tripo_status.md`)
Rich dal všechny zbylé kredity. Dávka 6 má 18 modelů (≈ 635 kr, zbývá ≈ 1175). Nasazeno: lesní kameny, pařezy a klády, sila a vodárny (JZD, letiště), vlek, nakladač, uklízecí robot a dron na lodi, terminály na můstku
a létající dron při letu (dřív šedá krabice s červeným okem, teď stejný Tripo dron jako na zemi). Zbylé přehledně v tripo_status.

### Pozadí: textury pro dávkové meshe (2026-11-08)
Vzdálené budovy (stodoly, kůlny, hangár, dvůr, pole) jsou meshe z jedné barvy na vrchol (`depth_batch.gd`). Nový `batch_detail.gdshader` + `TileArray` je otexturují bez jediného polygonu navíc:
z barvy vrcholu pozná povrch (šedá = beton / vlnitý plech / ocel, červená = cihla/taška, hnědá = dřevo, zlatá = sláma, zelená = tráva, tmavá hnědá = hlína) a položí na něj odpovídající zrno ve světových souřadnicích.
Textury `corrugated_metal`, `rust_metal`, `straw`, `gravel` vygeneroval Codex (`codex exec`, surové obrázky v `/mnt/project-files/textures_raw`, seamless úprava `tools/make_tiles.py`). Vypnutí: `-- --no-tiles`. Snímek: `docs/unify_look/hangar_pred_po.jpg` (nahoře před, dole po).
Lesk: `Art.METAL_TRIPO` + `villager_tripo.shine()` — kovové modely (auta, traktor, kombajn, roboti, sudy…) mají lesk tam, kde to říká vypálená mapa kovu, vše ostatní zůstává matné; galerie `scenes/gallery.tscn --row=16..19`.
