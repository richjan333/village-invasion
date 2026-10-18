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
