# Vynášení věcí na barikády

Úprava 19. 10. 2026 ve větvi `fixes/barricade-carry-animation`, základ `13fb1a2` (přijaté úpravy sousedů v oknech).

## Pohyb a úchop

- Nosič se natáčí podle celé trasy v X/Z, včetně cesty od dveří a návratu. Na rohu nejprve plynule otočí tělo; nezrcadlí se a neposouvá bokem. Rozjezd a zastavení mají rampu a krokový cyklus používá okamžitou rychlost.
- `CarrierPose` hledá středy skutečných kožních ploch rukou v importovaném modelu. Každý typ nákladu má vlastní kontaktní body; stejná ruka zůstává u stejného bodu i při pokládání. Mírná úprava délky paže zachovává kontakt při různých proporcích modelů.
- Trám, prkna a žebřík se nesou napříč před tělem, dveře a matrace vzpřímeně. Kolo se drží za rám, židle u sedáku, kbelík jednou rukou za ucho. Kolečko se tlačí za držadla, kolo zůstává na zemi a otáčí se. Zbraně a vycházková hůl jsou při této práci skryté.
- Běžné rychlosti zůstávají 1,35 m/s s nákladem, 1,1 m/s s těžkými věcmi a 2,2 m/s při návratu. Na místě nosič drobným krokem upraví vzdálenost podle skutečného místa úchopu.

## Pokládání

Postava pokrčí kolena a předkloní se v kyčlích, náklad vede rukama až do klidové polohy a teprve potom jej pustí. Předmět už neodskočí z rukou do hromady. Ruce se plynule vracejí podél těla a nosič se narovná. Míra pokrčení vychází z výšky cíle; při práci v horním patře hromady nezaklekává k zemi. Dlouhé kusy v nejvyšším patře leží více vodorovně, aby je bylo možné položit v přirozeném dosahu.

Poloha uloženého předmětu zohledňuje jeho skutečné meze po natočení: nejnižší bod leží na dané vrstvě, místo aby trám nebo dveře procházely pod zem. Přechod do druhé fáze ruší i probíhající pokládací tween a nosič uvolní náklad před odchodem domů.

## Ověření

- `CARRY_REVIEW PASS`: kontakty rukou a průběh pokládání; všech šest modelů × dvanáct předmětů, včetně horní vrstvy. Test rovněž přeruší rozpracované položení a ověří dokončení barikády i odchod nosiče. Největší naměřený poměr délky paže při zátěžové sadě 1,471.
- `BEHAVIORTEST[carry] OK`: 4 095 vzorků skutečného úchopu, žádný chybný; nejvyšší rychlost 1,35 / 2,20 m/s. Za prvních 40 s položeno 9 z 18 kusů. Při přechodu do druhé fáze všech 18 slotů vyplněných a žádný zbylý nosič.
- `BARRICADETEST OK`: stupně poškození, tři varování, zhroucení a ztráta krytu.
- Obrazová kontrola všech šesti modelů s trámem, dveřmi a kolečkem. Krátký film zachycuje trám, kbelík a kolečko včetně zatáčení, položení a návratu.

Spuštění:

```
flatpak run org.godotengine.Godot --headless --fixed-fps 60 --path . scenes/tests/barricade_carry_test.tscn -- --skipintro --carry-stress
flatpak run org.godotengine.Godot --headless --fixed-fps 60 --path . -- --skipintro --behaviortest=carry
flatpak run org.godotengine.Godot --headless --fixed-fps 60 --path . -- --skipintro --barricadetest
```

`--carry-film` přehraje tři ukázkové cesty, určené pro `--write-movie`. `--carry-gallery --carry-review=/ABS/DIR` uloží obrazové vzorky šesti modelů se třemi typy nákladu. Bez `--carry-film` se zároveň kontrolují všechny kontakty a přerušení pokládání.

## Přirozená chůze nosičů (22. 10. 2026)

- Nosiči mají nové těla `villager_*_tuck.glb` (Tripo, 6 postav): lokty pokrčené, předloktí vpřed v pase, pěsti drží náklad u břicha. Stejné tělo funguje při nošení i při svižném běhu s prázdnýma rukama zpět; starší `_carry` (ruce natažené jako zombie) zůstává jen jako záloha.
- Rychlosti o 20 % výš: 1,62 m/s s nákladem, 1,32 m/s těžké věci, 2,64 m/s zpět, 3,84 m/s domů při fázi 2. Locomotion styl `hauler` má menší krok pro ohnuté držení.
- `CarrierPose._body_motion` točí trupem (`Upper`) proti kroku, naklání ho na stranu nosné nohy, s nákladem se mírně zakloní a prázdný se předkloní; náklad lehce poskakuje. Před odchodem ode dveří nosič náklad „vyzdvihne" (`_heave`).
- Postup výroby těl: `tools/tripo_character.py NAME_tuck`, `rebake_neighbour_texture.py`, pak `split_neighbour_aim.py` s `FORWARD_AXIS=+Y` a `HIP_FRACTION=0.44` (sukně a plášť `0.36`, m3 `0.47` s `SLIVER_CLEAN=25`). Pózy a prompt jsou v `tools/tripo_specs.py` (`TUCK_POSE`).
- Náhled: `godot --path . scenes/tests/carrier_view.tscn -- --model=villager_cap --kind=beam --shotdir=DIR`.
- Známá vada: vestě m3 vlají tenké pásky látky u kolen (artefakt Tripo sítě po rozdělení na nohy).
