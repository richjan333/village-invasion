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

## Druhá úprava: tělo vůči fasádě (19. 10. 2026)

Větev `fixes/neighbour-window-clearance`, základ `50da35e`.

- Náklon je nyní nejvýše 0,10 rad (5,7°), požadovaný pohyb boků v hloubce jen 18 cm místo 81 cm.
- Poloha se navíc omezuje podle konzervativních mezí skutečných importovaných meshů pánve, trupu, břicha a pásku. Části pod horní hranou parapetu zůstávají alespoň 6 cm za rovinou fasády. Výpočet zahrnuje průsečíky hran s parapetem, náklon, dech a celé otočení. Rodinný dům a panelák mají vlastní rovinu fasády vůči markeru.
- Obsazená okna mají skutečně otevřenou vizuální výplň: `WindowAperture` lokálně odstraní neprůhledné sklo, vnitřní výplň i původní plnou fasádu v obdélníku nad parapetem. Jinak by trup a hlava při správném stažení dovnitř mizely za původním povrchem. Materiály se kopírují jen pro konkrétní dům; ostatní okna zůstávají beze změny. Vnější ostění a parapety se zachovávají, staré panelákové rámy se nevracejí.
- Pozadí místnosti je posunuté dozadu a zvětšené; panelák dostává pozadí bez přídavných rámů. Omezení polohy drží rezervu také 14 cm nad parapetem, aby pas při vyhlédnutí nezpůsobil skok v hloubce. Zbraň i podpůrná ruka jsou předsazené vůči staženému trupu, aby hlaveň zůstala venku.
- Pružné přechody, stažení před otočením, úchop předpažbí a podélné sklopení pušky zůstávají zachované.
- `WINDOW_TEST PASS`: běžná mapa, panelák i `--codeworld`. Všech šest modelů prochází kontrolou mezí trupu a průsečíků s parapetem během vyhlédnutí, otáčení a schování. Kontrola ústí hlavně nyní měří vůči skutečné fasádě, nikoli vůči původnímu nadměrnému vysunutí postavy.
- Fixture podporuje `--window-model=MODEL` pro obrazovou kontrolu všech proporcí ve stejném skutečném okně; `--window-visual-only` uloží vzorky bez opakování celé testové sady. Krátká videa obsahují idle / peek / duck / reload / left pro dům a panelák.

## Omezené otáčení (19. 10. 2026)

Sousedé nyní míří trupem nejvýše 45° vlevo nebo vpravo od kolmice ven z okna, místo původních krajních poloh podél fasády a otočení o 180°. Při změně strany tedy projdou předním půlkruhem v rozsahu celkem 90°. Podélné uklizení pušky vychází ze skutečného úhlu vůči kolmici. Test během pohybu hlídá hranici ±45°, geometrii pod parapetem, plynulost a vyústění hlavně před fasádou v obou směrech.

## Pevný úchop a rozsah zbraně mezi rámy

Zbraň ani podpůrná paže už při změně směru nemění stranu těla a zbraň nemá vlastní otáčení v horizontální rovině. Celá sestava se otáčí společně s trupem. Krajní úhly se vypočítají z mezí skutečných meshů zbraně, včetně hlavně a pažby, s rezervou u ostění. Podle délky konkrétní zbraně tak mohou být menší než horní limit ±45°. Test hlídá stejnou polohu úchopu a meze obou rámů i během idle, vyhlédnutí, schování, přebíjení a otočení.
