# Podklady pro společné hodnocení homogenity (2026-11-14)

Stav: `testing-v2` po zapojení čtyř nových textur částí 2–3 (6602ca2), 17 obrázků PO a auditu `--audit-look`. Cíl Richa: všechny tři hodnotící (Claude, Codex, Hermes) aspoň 8/10, hustota detailů všude jako v části 1. **Tento dokument jsou jen podklady – nikdo zatím nehodnotil.**

Snímky: 13 zón, `1920x1080`, `godot --disable-vsync --resolution 1920x1080 -- --skipintro --god --nospawn --shot-delay=4 --start=<zóna>`, kontaktní list `docs/homogenity/zony_kontaktni_list.jpg`. Zóny 04_namesti a 13_hangar skončily při ukončování Godotu timeoutem 280 s, PNG ale vznikl.

## 1. Změřeno (PIL, výřez 2–98 % × 20–82 % snímku bez HUD a bubliny)

Jas = průměr max(R,G,B), sytost = průměr HSV, kontrast = směrodatná odchylka luminance, detail = průměrná velikost gradientu luminance ×100 (hrubý ukazatel hustoty hran/textur, ne vnímané kvality).

| Zóna | Jas | Sytost | Kontrast (σ jasu) | Detail (gradient) |
|---|---:|---:|---:|---:|
| 01_ulice | 0.68 | 0.23 | 0.17 | 4.14 |
| 02_rodinne | 0.65 | 0.25 | 0.18 | 4.72 |
| 03_sidliste | 0.67 | 0.17 | 0.17 | 4.23 |
| 04_namesti | 0.66 | 0.17 | 0.19 | 4.30 |
| 05_za-uv | 0.67 | 0.18 | 0.17 | 4.04 |
| 06_prumysl | 0.57 | 0.24 | 0.17 | 4.25 |
| 07_pole | 0.50 | 0.25 | 0.21 | 3.13 |
| 08_les | 0.25 | 0.27 | 0.14 | 1.67 |
| 09_jzd | 0.35 | 0.43 | 0.18 | 2.00 |
| 10_zetor | 0.45 | 0.20 | 0.14 | 2.25 |
| 11_les3 | 0.34 | 0.32 | 0.08 | 1.57 |
| 12_letiste | 0.58 | 0.18 | 0.21 | 3.62 |
| 13_hangar | 0.55 | 0.19 | 0.21 | 2.60 |
Čtení: část 1 (01–04) má jas 0,65–0,68, detail 4,0–4,7. Odchylky od ní: **les (08) a les za družstvem (11)** jsou výrazně tmavší (0,25 / 0,35) a mají nejnižší detail (1,7 / 1,6); **JZD (09)** je tmavé a sytě barevné (0,35 / 0,43, detail 2,0); **Zetor (10)** má detail 2,3; hangár 2,6. Pole (3,1), průmysl (4,3), letiště (3,6) jsou blízko. Tmavost lesa a JZD je dramaturgická (noc / les), proto ji měřit proti části 1 jen tam, kde přesahuje záměr.

## 2. Audit textur `--audit-look` (světové x, před = `--no-tile-blocks --no-tiles`, po = běžně)

| Úsek | tiled před → po | flat před → po | Tripo |
|---|---|---|---|
| pole / sídliště za ÚV (x 1000–1700) | 0 % → 16 % | 35 % → 34 % | 40 % |
| JZD (2700–2960) | 0 % → 6 % | 18 % → 16 % | 75 % |
| část 3 (2300–2760) | 0 % → 8 % | 11 % → 10 % | 78 % |
| letiště (3200–3500) | ~0 % | 3 % | 96 % |

Zbylé ploché trojúhelníky: okenní rámy modelů paneláků (#d2cdbb, 162 k), materiál modelů v `EstateCourtyard1` (#515854, 115 k), signální červená (#c82c2d, záměr), hlína v `JzdDressing` (~8 k). Žádný velký plochý povrch bez textury. Rozdíl před/po u nočního JZD je záměrně jemný.

## 3. Analýza snímků (Haiku, vizuální odhad, nic neměřeno)

Pozor: jde o hrubý odhad levného modelu; ruší hlavně body typu „plocha/prázdno“. Některé „překryvy nápisů“ jsou HUD šipka nebo záměrné cedule – před opravou ověřit na snímku. Čísla pixelů jsou přibližná.

| Zóna | Skóre Haiku (1–10) | Hlavní důvody |
|---|---:|---|
| 05 za ÚV | 6 | velké béžové fasády bez balkonů/květin, široký šedý asfalt bez rekvizit, nápis „ZA ÚV“ částečně zakryt deskou |
| 06 průmysl | 5 | světlá betonová plocha, kolejiště bez detailu, velká tmavě modrá stěna haly, nápisy překryté šipkou |
| 07 pole | 5 | rozlehlá prázdná tráva dole, tmavý asfalt s plochými kameny, hala s plochou stěnou, překrývající se cedule JZD |
| 08 les | 5 | tmavý prázdný pás země dole, tmavý plochý útvar, kmeny splývají |
| 09 JZD | 4 | tmavé kvádry rozlišené jen barvou, prázdná modrá dlažba, nápisy zakryté/ořezané |
| 10 Zetor | 5 | ostrá hrana šedý povrch × louka, prázdná šedá plocha, nápis překrytý traktorem |
| 11 les3 | 6 | mlha jako plochá stěna, prázdná spodní třetina |
| 12 letiště | 4 | prázdný beton a trávový pás, budova „ODPOČÍVADLO“ bez detailu |
| 13 hangár | 3 | **obrovská stěna hangáru bez detailu (ruší 3/3)**, prázdná zelená plocha, letadla se překrývají se střechou |

Detailní tabulky míst po zónách (kde, co, jak ruší) – viz sekce 4.

## 4. Seznam míst, která vypadají ploše / nesmyslně (kandidáti na opravu)

1. **Hangár (13)**: velká šedomodrá stěna vpravo (≈ x 1150–1920 px, y 180–690) jen spáry a dveře → okna/vrata/pruhy plechu, patinu, rekvizity u paty. Závažnost 3.
2. **Prázdné pásy země** (05 asfalt, 07/08/11/12 spodní třetina trávy/hlíny, 06 beton, 09 modrá dlažba, 10/12 šedá plocha): spodních ~25 % záběrů je bez rekvizit. Částečně je to záměrné (prostor pro HUD bublinu), ale v částech 2–3 je pás větší než v části 1. Kandidát: drobné rekvizity (kameny, trsy, bedny, kaluže, koleje, odpadky) a barevný rozptyl země.
3. **JZD (09)**: tmavé kvádry rozlišené jen barvou (vlevo dole a ve středu dole), světle modrá plochá dlažba.
4. **Les (08)**: tmavý plochý útvar uprostřed dole (≈ 1040–1290, 790–970 px) s ostrými hranami; černé pahýly bez kůry.
5. **Za ÚV (05)**: velká béžová fasáda vlevo bez balkonů/květin; dvě šedé desky vyčnívající z fasády (stříšky/balkony bez nosníku?) a částečně zakryté „ZA ÚV“.
6. **Zetor (10)**: ostrá diagonální hrana mezi šedým povrchem a zelenou loukou (≈ 800–910 px).
7. **Letiště (12)**: budova „ODPOČÍVADLO“ vlevo s tmavými stěnami a dvěma okny; závora zakrývá část nápisu „AGROLETIŠTĚ JZD RUDÝ ŘÍJEN“.
8. **Nápisy**: na několika zónách se nápisy překrývají nebo jsou u okraje záběru ořezané (06 STROJ 01…, 07 JZD RUDÝ ŘÍJEN × PLÁN POKRAČUJE, 09 VRÁTNICE, 13 sudy). Ověřit na snímku, zda jde o chybu hry, nebo o šipku/HUD.
9. **Hangár (13)**: letadla se překrývají se střechou budovy, oranžovo-bílý předmět na tyči vlevo působí jako neuchycený.

## 5. Co dál

- Opravy 1–9 jsou dobře malé kusy (po jedné zóně, před/po snímek + `--audit-look`).
- Hlavní rozdíl proti části 1 je **hustota rekvizit**, ne chybějící textury; k textuře patří hlavně velké stěny (hangár, hala za průmyslem) – tam pomůžou geometrické detaily (vrata, okna, žebrování) ze `Part2Kit`, ne další dlaždicová textura.
- Další hodnocení: Codex (textury/review), Hermes (kontrola hustoty detailů, `tools/measure_density.gd`).
