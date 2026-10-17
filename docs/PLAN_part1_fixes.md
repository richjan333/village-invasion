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

## Stav práce (zastaveno na pokyn uživatele; nic z níže uvedeného zatím nebylo ověřeno spuštěním hry)
Větev `testing-f2` (worktree `/tmp/f2m`). Důležité: prohlídka po 10 m (`docs/review_part1_meters/`, 92 snímků, jen v sdíleném checkoutu, necommitnuto)
byla pořízena z větve `testing-testing`, ne z `testing-f2`. `testing-f2` má jiný kód (např. čisté fasády bez nápisů v `signage.gd`, jiná kamera a HUD),
takže některé věci z prohlídky tu už mohou být opravené. Základní procházka pro `testing-f2` (`--tour=/tmp/f2base --tour-step=10`) byla přerušena.

### Hotovo v kódu / scéně (neověřeno ve hře)
- A1 podzemí: `scripts/underground.gd` – kanalizace je v každém pásu jedna souvislá trubka (dřív úseky 18–34 m s mezerami 10–22 m); okno + šachta + mřížka
  každých ~20 m (`_shaft()`), myši úměrně délce. Zbývá: zelená plocha pod ulicí od ~850 m (zdroj nenalezen, patrně `village_green.gd` nebo Block v `scenery.tscn`).
- A3 krávy: `scripts/ambient.gd` – pasoucí se krávy za vesnicí odstraněny; zůstaly dva příběhové gagy (unášená kráva, kráva v panice).
- B1 ploty: `tools/fix_part1.py fences` (aplikováno na `scenes/scenery.tscn`) – díry <6 m vyplněny natažitelnými panely, konce plotu u bočních ulic dostaly sloupek.
- B3 keře/živé ploty na chodníku: `tools/fix_part1.py pavement` (aplikováno) – smazáno 28 uzlů (hedge*, bush_round na z 1.1–1.4, x<920).
- B4 autobusová zastávka: `tools/fix_part1.py busstop` (aplikováno) – 10 bloků zastávky u x=68.5 posunuto o +1.8 v z na chodník. Pozor: `Signage.attach`
  (`scripts/signage.gd`) dává cedule s čísly linek podle `level.bus_stop_x` (kód, ~77.5), zastávka ve scéně je na x 68.5 – zkontrolovat.
- B5 barikády širší: `scripts/barricade_site.gd` – 18 slotů (dřív 9), 6 z nich venku na silnici (z +1.5), `HALF_COVER := 2.4`;
  `level.gd` a `barricade_spot.gd` používají `BarricadeSite.HALF_COVER`.
- B6 sousedé brankou: `scripts/level.gd` `nearest_door()` – opraveno znaménko u zrcadlených domů (dřív nosiči šli na jiné x, než má branka, a prošli plotem).
- Pomocné: `tools/scenery_edit.py`, `tools/fix_part1.py`; `scripts/main.gd` přepínač `--tour-step=N`.

### Nezačato / zbývá
- A2 nápisy na domech (v `testing-f2` už patrně pryč – ověřit snímkem), A4 tabule „VZORNÁ OBEC / SPARTAKIÁDA" (oříznuté, přes sloup).
- B2 mezera mezi domy na 0 m (v `testing-f2` je tam volný trávník mezi domy – ověřit, co uživatel myslel).
- B7 boční ulice: vetřelci mají přebíhat, ale nesmí se přiblížit. Život v bočních ulicích je v `ambient.gd` `_side_street_life()`;
  vetřelci na snímcích jsou nejspíš skuteční `Enemy` ze spawneru (`spawner.gd`, LANE_Z 3.7) – omezit spawn/pohyb v ústí bočních ulic.
- C1 sídliště bez plotů + záhony u zdí; C2 ploché balkony (modely `panelak_*`/`panelak3*`); C3 chudé pozadí (410, 490, 540–560 m).
- D1 prázdný úsek 690–850 m (paneláky, trafika, hasiči…); D2 oranžový plech přes panelák 800–830 m + velké přístřešky (`scaffold.gd`, `Scaffold.strip_old`).
- E1 napojení 910 m → náměstí (panelák, obří prázdná zeď, „KONEC OBCE"); E2 závěrečný tour a porovnání.
- Po změnách spustit testy: `--selftest`, `--barricadetest`, `--covertest`, `--navtest` (mění se barikády a kryt).
