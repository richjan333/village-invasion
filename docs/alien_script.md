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
