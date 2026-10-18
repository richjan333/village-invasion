# Návrh Kájova domu

Základ: `origin/testing-f3`, commit `2c01671`. Větev: `proposal/kaja-house-frames-stairs`.

- Čtyři vnitřní průchody mají dřevěná ostění, dva sloupky, nadpraží a nízký práh. Světlý otvor 1,1 × 2,55 m. Přední část příček je řezaná na nízkou zídku, aby zůstalo vidět na Káju.
- Vstupní křídlo je široké 1,1 m místo 3 m, vysoké 2,5 m. Pant, výplň, klika, ostění a světlo odpovídají novému otvoru.
- Schody jsou dvouramenné s podestou, 26 stejnými stupni (výška přibližně 18,2 cm, nášlap 23,1 cm), šířkou ramene 1,1 m, madly a sloupky. Podlaha a strop mají odpovídající vizuální výřez.
- Interakce E vede Káju po obou ramenech a přes podestu. Horní interakce je u nového výstupu. Test úvodu čeká na dokončení delší trasy.

Návrh zachovává herní abstrakci původního domu: průchod patry používá původní souvislé kolizní desky a schody se procházejí skriptovaně přes E. Nejde o fyzikálně pochůzné schodiště. Velikost místností ani výšky pater se nemění.

Herní náhled: [overview.png](kaja_house_proposal/overview.png).

## Ověření

Godot 4.7.1: `--selftest` PASS a celý `--introtest` PASS při běhu v reálném čase. Herní náhled byl vykreslen přes Vulkan Forward+. Při ukončení headless testů engine hlásí resource/ObjectDB cleanup warnings.

## Dokončení interiéru a integrace Claudových změn

Návrh byl doplněn podle `graficka_verze_2.md`: dřevo futer a schodů používá explicitní materiál (roughness 0,82, směrová struktura); vybrané hrany mají geometrické sražení do 12 mm. Původní vzory tapet, koberců a podlah zůstávají, jejich barevný kontrast je o 22 % nižší. Okno má hlubší ostění a přesahující parapet. Studená ranní výplň doplňuje teplé lampy; jedna lokální lampa přidává stíny v hale. Úpravy jsou omezené na interiér domu.

Sedačka, televizní stolek a stojací lampa jsou přesunuté do přední části obytného prostoru, mimo obě ramena schodů. Zábradlí v patře lemuje skutečný vizuální okraj otvoru. Interakční popisky jsou menší; nadále se zobrazuje pouze nejbližší použitelný předmět.

Do vlastní větve je začleněn `879c59d` z `testing-f3`: zachována úvodní karta, telefon, Milanův hovor, zamčení okna před hovorem a plynulý odchod na ulici. Konflikty byly vyřešeny kombinací nového cíle schodů a původní logiky hovoru. Test úvodu dostává více času na delší průchod schodištěm.

Geometrická kontrola: `godot --headless --path . --script res://scripts/tests_house_finish.gd` ověřuje rozměry, sdílení meshů, úplnost sražených hran, orientaci a normály všech ploch.

Po integraci: `HOUSE FINISH PASS`, `SELFTEST PASS`, `INTROTEST PASS` (včetně telefonátu před oknem, půdy, brokovnice a odchodu). Náhled z aktuální hry je aktualizován. Headless engine při ukončení nadále vypisuje ObjectDB/resource cleanup warnings.
