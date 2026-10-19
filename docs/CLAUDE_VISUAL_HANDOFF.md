> **Integrované:** následující poznámky zachycují původní předání z oddělené větve. Posed, civilní Kája, modely ÚV a vynechání statických dvojníků jsou již dodané. `BakedEraser` byl odstraněn a nesmí se vracet; v aktuální verzi se okolní síť dodatečně nevyřezává.

# Předání pro Codex (vizuální větev) – co potřebuje chování z větve `fixes/playtest-behavior`

Žádný z vizuálních souborů (`level.gd`, `square.gd`, `block.gd`, `art.gd`, `scripts/visual/*`, `shaders/*`, `scenery.tscn`, `part2_kit/env/part2.gd`, `tools/*`, `*_details/*_scenery/*_foreground`, `zone_*.gd`) nebyl upraven. Níže je vše, co je potřeba při integraci udělat ve vizuální větvi.

## 1. Živí herci nahrazují zapečené postavy (StageActor)
Zónové skripty pečou postavy do statických chunků (`Art.merge_static`). Chování je proto řešeno živými `StageActor` (`scripts/part2/actors/`).

* **Sídliště + průmysl** (`zone_estate.gd`, `zone_industry.gd`): `Life.finish()` (`estate_life.gd`) sám vymění postavy `villager_*` v chunku za živé herce (role podle modelu a x: babička 1074, Hubáček 1102, hlídač 1173.2, Kuba 1238, Novotný 1288). Nic dělat netřeba; případné nové postavy v těchto chunkách se převedou také. Postava `runner` u závory (`NoPassGag`) a vetřelec na stojanu (`EstateLife`) se berou jako děti těchto uzlů.
* **Les / JZD** (`forest_details.gd`, `jzd_details.gd`): postavy jsou zapečené. Dokud je builder nevynechá, `Part2Cast` jejich trojúhelníky maže (`BakedEraser`: 16 526 trojúhelníků u Hajného, 18 580 u Boženky; tento postup byl při integraci odstraněn, protože může zasáhnout okolní geometrii). **Doporučení:** v `forest_details.gd` vynechat prop `hajny` (+ rotaci nohou) a v `jzd_details.gd` prop `bozenka`; živí herci stojí na stejných místech.
* Popisky `Label3D` nad postavami („HAJNÝ: …“, „BOŽENKA: …“) v builderech zůstávají; herci mají vlastní bubliny. Případně popisky odstranit.

## 2. Hajný na posedu
`Part2Cast._make_hunter()` hledá v `FrameB` uzel **`HajnyOnStand`** (`find_child`, rekurzivně). Pokud existuje, živý lovec se postaví na jeho `position` (lokální souřadnice FrameB = trasové x; očekáváno `(1665.8, 2.8, -4.5)`) a všechny `GeometryInstance3D` pod markerem se skryjí (aby nevznikl dvojník). Bez markeru stojí na pařezu `(1665.8, 0.75, -2.8)`.
Požadavky na vizuál: označit uzel jako běžný `Node3D` mimo statický merge; plošina posedu v úrovni y = 2.8; dolet palby 26 m ve směru x, ±9 m ve výšce, takže posed nesmí zakrývat výhled do pasáže x 1640–1692. Puška je existující `carbine_e58.glb` (držená v obou rukou); pokud bude jiný model, stačí ho předat metodě `StageActor.give_rifle(model, scale)`.

## 3. Výbor ÚV (uv_scene.gd / uv_committee.gd)
Animace běží na pojmenovaných pivotech každého úředníka: kořen `Official_<kind>` (`chair|secretary|writer`) musí mít dítě **`Body`** (pivot boků v y = 0.75, kořen stojí na podlaze), jeho dítě **`Head`** (pivot krku, y = 0.9 od `Body`) a děti kořene **`ArmL`/`ArmR`** (pivot u předloktí v `(±0.42·bulk, 1.07, 0.03)`; předloktí míří +z; `rotation.x < 0` zvedá ruku). `UvCommittee.register()` tyto uzly bere přes `get_node`, bez nich spadne. Pokud `uv_finish.apply(_room)` jména/hierarchii zachová, lze ho zavolat na konci `_build_room()`; jinak je třeba pivoty doplnit. Také nutné: razítko `_stamp_mark` je schované do prvního úderu tajemníka.

## 4. Uzly / paprsek (abduction_beam.gd)
Uzel má nové prvky (popisek „NAPÁJECÍ UZEL“, tři buňky, žlutá šipka, plovoucí texty). Jde o pomocné značky bez finálního vzhledu – případně přestylovat, ale zachovat: tři buňky = tři zásahy, šipka jen nad aktuálním cílem, `Block.color/energy` buněk se mění za běhu.

## 5. Epilog finále (jzd_finale.gd)
Používá existující `mothership.glb` jako dvě tmavé siluety (`EpilogueShip1/2`, materiál přes `material_override`, unshaded). Vizuální větev může siluety přebarvit; kód předpokládá jen uzly s těmito jmény. V `jzd_details.gd` už existuje statická vzdálená loď na `(1866, 20, -43)`; talíř při odletu míří právě tam (`(1866, 24, -43)`).

## 6. Hráč bez zbraně
Kódy chování nijak nemění `player.gd`. Kája v ÚV bez zbraně (`set_gun(false)`) – civilní vzhled řeší Codex.
