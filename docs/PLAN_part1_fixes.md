# Plán úprav 1. části (podle prohlídky po 10 m)

Zdroj: `docs/REVIEW_part1_meters.md` (komentáře k vzdálenostem). Pracuje se ve větvi `testing-f2` (worktree `/tmp/f2m`).
Svět se načítá z `scenes/scenery.tscn` (viz `docs/EDIT_IN_GODOT.md`), takže úpravy rozmístění dělá skript `tools/fix_part1.py`
(spustitelný opakovaně, idempotentní); věci řízené kódem (nápisy, pozadí, chování) se mění v `scripts/`.
Ověření: `godot --path . -- --skipintro --tour=<dir> --tour-step=10` a cílené snímky `--shot-x=`.

## Fáze A – rychlé, v kódu
- [x] A1 Podzemí po celé délce (hlína + kanalizace); zelená plocha od 850 m ven (`underground.gd`, Underground uzly).
- [x] A2 Nápisy na domech pryč (`signage.gd`: Zákaz kouření/parkování/stání, Pozor zlý pes, ...).
- [x] A3 Krávy v pozadí pryč (`ambient.gd`).
- [x] A4 „VZORNÁ OBEC / SPARTAKIÁDA" tabule oříznuté / přes sloup – zkontrolovat polohu.

## Fáze B – ulice rodinných domků (0–340 m)
- [x] B1 Ploty bez mezer (navazují těsně, končí jen sloupkem u branky).
- [x] B2 Mezera mezi domy na 0 m zaplnit.
- [x] B3 Živé ploty (keře) z chodníku do zahrad.
- [x] B4 Autobusová zastávka na chodník (Kája projde za ní).
- [x] B5 Barikády širší, i na silnici.
- [x] B6 Sousedé běží brankou, ne plotem.
- [x] B7 Boční ulice: vetřelci přebíhají silnici a nikdy se nepřiblíží k hráči.

## Fáze C – sídliště (340–680 m, 813–855 m)
- [x] C1 Žádné ploty; záhony u zdí paneláků.
- [x] C2 Ploché balkony (paneláky šedé i růžové).
- [x] C3 Chudé pozadí (410, 490, 540–560 m) doplnit.

## Fáze D – Stará obec / Tuzex / hasiči (680–855 m)
- [x] D1 Zaplnit prázdný úsek 690–850 m (paneláky, trafika, hasiči, další zástavba).
- [x] D2 Oranžový plech přes panelák 800–830 m (chyba modelu/měřítka) a přístřešky na silnici.

## Fáze E – okraj obce a náměstí (855–920 m)
- [x] E1 Napojení 910 m → náměstí (panelák, obří prázdná zeď, „KONEC OBCE").
- [ ] E2 Závěrečná kontrola: celý tour po 10 m, porovnání se snímky ve `docs/review_part1_meters/`.

## Stav práce (2026-10-17, druhá dávka; ověřeno snímky a testy)
Větev `testing-f2` (worktree `/tmp/f2m`). Kontrola: `--tour=<dir> --tour-step=10` (nově i `--tour-from=` / `--tour-to=` pro úsek),
testy `--selftest`, `--barricadetest`, `--covertest`, `--navtest` prošly.

### Hotovo
- A1 podzemí: souvislá kanalizace (1. dávka); zelená plocha od 850 m byl trávník před náměstím (`square.gd` `_floor`) – teď začíná až u náměstí (918 m).
- A2 nápisy: cedule „Zákaz parkování/stání" u ulice rodinných domků pryč (`signage.gd`); fasády domků jsou čisté.
- A3 krávy v pozadí pryč (1. dávka).
- A4 tabule VZORNÁ OBEC / SPARTAKIÁDA posunuté mezi lampy (`fix_part1.py banners` + `level.gd`); rudé transparenty na panelácích
  jsou mezi přízemím a 1. patrem přes okna (balkony je dřív překrývaly).
- B1 ploty: díra mezi Kájovou zahradou a západním okrajem (−19 m) zavřená (kód, `level.gd _layout`).
- B2 mezera mezi domy u 0 m: nový soused `house_a` na −13,4 m (součást KajaExterior, objeví se po složení řezu domu).
- B3, B5, B6 (1. dávka) ověřeno snímky.
- B4 zastávka: nápis, jízdní řád i cedule linek jsou s přístřeškem na chodníku (`Level.BUS_STOP_Z`).
- B7 boční ulice: vetřelci (runner, heavy) přebíhají silnici napříč a drží se v hloubce ≥ 12 m; dron jen ve vzdálené půlce.
- C1 sídliště: ploty, sloupky, podezdívky a živé ploty pryč; záhony u zdí paneláků (`fix_part1.py estate`).
- C2 balkony: v `tools/make_assets.py` skutečné vystupující balkony (deska, boční stěny, barevné zábradlí, madlo); vysoké paneláky mají
  okna i na zadní straně (obří prázdná zeď u náměstí).
- C3 pozadí: za parkovišti řady garáží a panelák, panelák za samoobsluhou (`fix_part1.py background`).
- D1 úsek 680–855 m: hospoda (684 m), panelák mezi kaplí a Tuzexem, MASO UZENINY, trafika u hasičárny, staré domky za návsí, zadní řada paneláků
  (`fix_part1.py old_village`, nápisy `level.gd OLD_VILLAGE_SIGNS`).
- D2 oranžový plech: v `testing-f2` už je lešení nové (Scaffold), plech tam není.
- E1 910 m: plovoucí nápis „KONEC OBCE" pryč (konec obce značí cedule LHOTA s červeným pruhem), zeď paneláku má okna.

### Zbývá / k posouzení uživatelem
- Na návsi 700–750 m stojí obchodní dům a velká kruhová budova (kód `village_green.gd` / `department_store.gd`), domky za návsí jsou za nimi skoro schované.
- Celá prohlídka 0–930 m najednou trvá přes 20 min (limit 900 s ji uťal na 640 m); úseky jdou po částech přes `--tour-from/--tour-to`.
