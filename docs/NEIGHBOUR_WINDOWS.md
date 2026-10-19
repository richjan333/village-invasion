# Plynulejší sousedé v oknech

Navazuje na hráčskou připomínku ke kostrbatému vyklánění. Větev `fixes/neighbour-window-motion`, základ `testing-f3` / `73d78df`.

## Co se změnilo

- Maximální náklon těla klesl z přibližně 46° na 16°. Poloha boků vychází ze skutečných proporcí modelu, místo společné výšky 0,82 m.
- Vyklánění a stahování mají plynulý rozjezd a dojezd. Při změně strany soused ustoupí dovnitř, otočí se a znovu vyhlédne. Tělo se okamžitě nezrcadlí.
- Podpůrná ruka míří k předpažbí podle konkrétního modelu. Zbraň se drží na straně ulice v obou směrech. Před stažením se dlouhá hlaveň natočí podélně do okenního otvoru. Při přebíjení se méně sklápí do parapetu; vycházková hůl zůstává uvnitř.
- Výstřel čeká na dokončení vyklonění a otočení. Záblesk a stopa střely začínají na skutečném konci hlavně. Výhled se kontroluje směrem ven do ulice a překážka střelbu zastaví.
- Soused dokončuje míření na platný cíl, místo aby každou kontrolou přeskakoval mezi oběma stranami.
- Při načtení nových paneláků se odstraní původní nadměrné rámy, okenice a závěsy uložené ve staré mapě. Ty překrývaly skutečné otvory a dělaly z okolí sousedů nepřehlednou směs oken. Běžné domy si ponechávají vlastní rámy.

## Ověření

`scenes/tests/neighbour_window_test.tscn` používá skutečnou mapu. Kontroluje všech šest modelů sousedů, náklon a ukotvení, držení zbraně, otočení do obou směrů, přerušené otočení, načasování výstřelu a schování. Zvlášť ověřuje nalezení cíle v ulici ze skutečného okna a zablokování střelby překážkou.

- `WINDOW_TEST PASS`: rodinný dům i panelák (okno v 18,9 m, cíl ve vzduchu).
- `SELFTEST PASS`; `BARRICADETEST OK`.
- `PERFTEST OK`: klid / boj / trosky 2391 / 2705 / 2720 kreslicích volání, největší nárůst +329 při nezměněném limitu +400. Krátký kontrolní běh na stejném stroji.
- Obrazově zkontrolované vyklonění, schování, přebíjení a střelba vlevo i vpravo; krátký klip ukazuje přechody v rodinném domě.

Spuštění:

```
godot --headless --path . scenes/tests/neighbour_window_test.tscn -- --skipintro
godot --headless --path . scenes/tests/neighbour_window_test.tscn -- --skipintro --codeworld
godot --headless --path . scenes/tests/neighbour_window_test.tscn -- --skipintro --window-x=500
```

Pro obrazové vzorky bez `--headless` přidej `--window-review=<adresář>`. `--window-film` přehraje přechody v reálných snímcích a je určený pro Godot Movie Maker.
