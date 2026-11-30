# Mimozemské písmo („kroužkopis“)

Nápisy na mateřské lodi (část 4 a přistávací paluba v letu) jsou psané vlastním písmem `assets/fonts/alien_script.ttf`.
Je to originální abeceda (nekopíruje Futuramu ani jiné fiktivní písmo): každý znak je pár tahů na mřížce 4 × 6 ze slovníku
páteř / kruh / oběžná dráha / tečka / háček. Zároveň je to **šifra české abecedy**: znak sedí na běžné kódy písmen, takže ve hře zůstává
český text a `Label3D` ho jen vykreslí tímhle fontem. Kdo najde klíč, přečte celou loď.

- Klíč: `docs/alien_script_key.png` (písmeno nad znakem). Generuje ho `python3 tools/alien_font/render_sheet.py`.
- Diakritika = základní znak + značka nad ním: háček = „v“, čárka = šikmá čárka, kroužek = malý kroužek (ů), ď / ť = zobáček vpravo.
- Číslice = pětkové vrubové číslice: 0 prázdný kroužek, 1–4 počet vrubů na základně, 5–9 kroužek nahoře + (n−5) vrubů.
- Písmo se staví skriptem `python3 tools/alien_font/make_alien_font.py` (potřebuje `fontTools`), který přepíše `assets/fonts/alien_script.ttf`.

## Ve hře

- `scripts/part4/alien_script.gd` (`AlienScript.apply(label)`) dá `Label3D` tenhle font a zachová velikost ve světě.
- Použito pro všechny cedule, obrazovky, štítky beden, nástěnku, vzorky, nápisy ve věži, kódy na deskách, jmenovku velitele a nápis na palubě v letu.
- Zůstává česky: HUD (název místnosti, cíl, dialogy), bubliny velitele při boji (`ZAMÍTNUTO`, `ŠTÍT: PORUCHA` – hráč podle nich pozná pravidla souboje)
  a lidské nápisy na lodi (ČMELÁK, prostor farmy v části 4 – ty nejsou mimozemské).
- Dev: `-- --no-alien-script` vykreslí původní české nápisy (před/po z jednoho buildu).

## Naučit se písmo – vedlejší úkol „Slabikář“ (2026-11-30)

Posádka se učí česky ze slabikáře ukradeného z vesnické školy a ke každému písmenu si připsala svůj znak.
Slabikář leží v bedně „ZEMĚ – ŠKOLA“ na přistávací palubě, vytrhané listy jsou po lodi (`scripts/part4/alien_primer.gd`, `AlienPrimer.PAGES`):

| List | Kde (route x) | Písmena |
|---|---|---|
| 1 (kniha) | paluba, bedna u startu (5012) | A E O M L S |
| 2 | chodba A, nástěnka posádky (5105) | I U Y P T N |
| 3 | laboratoř, vitrína „VZOREK Č. 12“ (5205) | V K D R J Z |
| počítání | hala dobytka, bedna „SČÍTÁNÍ KRAV“ (5461) | B C H + číslice |
| poslední | strojovna, na automatu na seno (5630) | F G W Q X + interpunkce |

- Každý list naučí svá písmena (s diakritikou: Č se naučí s C) a ta se od té chvíle na **všech** nápisech lodi píšou česky – nápis se dá číst postupně.
  Panel vpravo ukáže písmena se znaky posádky; v HUD je počitadlo „SLABIKÁŘ n/5“; po posledním listu +25 zdraví.
- Technika: písmo má každý znak navíc v soukromé oblasti Unicode (U+E000 + kód, znaky nad U+0FFF od U+F000, 1,2× větší).
  `AlienScript.apply()` dá nápisu běžný font se záložním písmem vetřelců a neznámá písmena zapíše jako PUA znaky (`AlienScript.encode`).
  Nápisy si pamatují český text (meta `alien_text`); text měněný za běhu přes `AlienScript.set_text()`.
- Při příletu na palubu si Kája bedny se slabikářem všimne. Kdo umí celé písmo, přečte na můstku certifikát „Zaměstnanec měsíce“
  a velitel na to v úvodu souboje odpoví (`Part4Story._start_boss`).
- Naučená písmena: `AlienScript.learned`, ukládají se do `Save.run.alien`.
- Dev: `--alien-learned=AEOMLS` nebo `--alien-learned=all`, test `--skipintro --primertest` (`tools/run_tests.sh primer`).
