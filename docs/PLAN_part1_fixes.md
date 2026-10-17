# Plán úprav 1. části (podle prohlídky po 10 m)

Zdroj: `docs/REVIEW_part1_meters.md` (komentáře k vzdálenostem). Pracuje se ve větvi `testing-f2` (worktree `/tmp/f2m`).
Svět se načítá z `scenes/scenery.tscn` (viz `docs/EDIT_IN_GODOT.md`), takže úpravy rozmístění dělá skript `tools/fix_part1.py`
(spustitelný opakovaně, idempotentní); věci řízené kódem (nápisy, pozadí, chování) se mění v `scripts/`.
Ověření: `godot --path . -- --skipintro --tour=<dir> --tour-step=10` a cílené snímky `--shot-x=`.

## Fáze A – rychlé, v kódu
- [ ] A1 Podzemí po celé délce (hlína + kanalizace); zelená plocha od 850 m ven (`underground.gd`, Underground uzly).
- [ ] A2 Nápisy na domech pryč (`signage.gd`: Zákaz kouření/parkování/stání, Pozor zlý pes, ...).
- [ ] A3 Krávy v pozadí pryč (`ambient.gd`).
- [ ] A4 „VZORNÁ OBEC / SPARTAKIÁDA" tabule oříznuté / přes sloup – zkontrolovat polohu.

## Fáze B – ulice rodinných domků (0–340 m)
- [ ] B1 Ploty bez mezer (navazují těsně, končí jen sloupkem u branky).
- [ ] B2 Mezera mezi domy na 0 m zaplnit.
- [ ] B3 Živé ploty (keře) z chodníku do zahrad.
- [ ] B4 Autobusová zastávka na chodník (Kája projde za ní).
- [ ] B5 Barikády širší, i na silnici.
- [ ] B6 Sousedé běží brankou, ne plotem.
- [ ] B7 Boční ulice: vetřelci přebíhají silnici a nikdy se nepřiblíží k hráči.

## Fáze C – sídliště (340–680 m, 813–855 m)
- [ ] C1 Žádné ploty; záhony u zdí paneláků.
- [ ] C2 Ploché balkony (paneláky šedé i růžové).
- [ ] C3 Chudé pozadí (410, 490, 540–560 m) doplnit.

## Fáze D – Stará obec / Tuzex / hasiči (680–855 m)
- [ ] D1 Zaplnit prázdný úsek 690–850 m (paneláky, trafika, hasiči, další zástavba).
- [ ] D2 Oranžový plech přes panelák 800–830 m (chyba modelu/měřítka) a přístřešky na silnici.

## Fáze E – okraj obce a náměstí (855–920 m)
- [ ] E1 Napojení 910 m → náměstí (panelák, obří prázdná zeď, „KONEC OBCE").
- [ ] E2 Závěrečná kontrola: celý tour po 10 m, porovnání se snímky ve `docs/review_part1_meters/`.
