# Kája — varianta Codex, kola r01–r05

Generátor: `tools/codex/make_kaja.py`; model: `assets/models_codex/hero_codex.glb`.
Blender 5.2.0 LTS, lokální headless Cycles, 800 × 800 px, 24 vzorků.
Výchozí estetika vychází z [uživatelem vybraného renderu](codex_kaja/user_pick_target_render.jpg),
cíl je [referenční list](reference/kaja_target.png). Upraveny jsou pouze soubory této varianty.

[Předloha, vybraný výchozí render a finální varianta vedle sebe](codex_kaja/comparison.png).

## Porovnání před úpravami

| Část | Rozdíl výchozího renderu od předlohy | Úprava |
|---|---|---|
| Hlava a tělo | Protáhlejší spodní obličej, užší hlava nad mohutnými rameny. | Širší lebka a čelist, kratší brada; zachovaná zavalitá silueta bundy. |
| Vlasy | Spojená pěnová hmota, nevýrazné hranice loken a holý týl. | Samostatné velké oblé lokny na skrytém vlasovém základu, doplněné zadní řady. |
| Brýle | Tenké obroučky; redukce deformovala kruhy. | Silnější černé obroučky a stranice, šetrnější redukce, uzavřená toroidní geometrie. |
| Výraz | Vystupující tváře, delší brada, drobný úsměv a větší nos. | Kratší čelist, menší nos, hladší povrch a drobná téměř neutrální ústa. |
| Límec | Zadní oblouk připomínal kapuci, přední konce byly nízko. | Nižší zadní objem, zvýšené přední konce stojacího límce. |
| Ruce a prsty | Pravá ruka připomínala kouli, podpůrné prsty byly malé a slité. | Vystupující klouby úchopové ruky, velké zahnuté podpůrné prsty se samostatnými povrchy. |
| Flinta a úchop | Hlavně byly subtilní a zbraň výrazně pod tváří. | Úchop a flinta o 60 mm výš, silnější duté hlavně a širší předpažbí. |
| Postoj a kolena | Zadní noha byla téměř přímá; natočené průřezy dělaly ostré zlomy. | Kolena před kotníky, zmírněný ohyb po prvním kole, vodorovné průřezy kalhot. |
| Tenisky | Nízké hranaté špičky, ztracené tkaničky a částečně skryté boční díly. | Oblé vyšší svršky, modré tkaničky a boční modré díly promítnuté na skutečný povrch. |
| Nášivka a pouzdro | Malá nášivka, příliš drobné pouzdro na pásku. | Větší zakřivená nášivka a mírně větší oranžové pouzdro; kontakt s povrchem a páskem zachován. |
| Vinylové stínování | Světlé vlasy, mintová bunda, příliš světlé odlesky. | Tmavší kakao a teal, roughness základních materiálů 0,56, slabší specular, neutrálnější klíčové světlo. |

## Čtyři skutečná kola renderů

[Kontaktní list všech 24 renderů](codex_kaja/iteration_sheet.png).

Každé kolo má šest pohledů, statistiky, kontrolu kontraktu a snímek zdroje generátoru
`builder_snapshot.txt`. SHA-256 zdroje je v `model_stats.json`; snímek je archiv,
ne samostatný spustitelný generátor. Celkové pohledy používají stejné kamery;
obličej a ruce mají vlastní detailní kameru.

| Kolo | Změny a zjištění po porovnání | Doklady |
|---|---|---|
| 01 | Širší, kratší hlava; oddělené lokny, silnější brýle, nižší zadní límec. Silueta se přiblížila cíli, ale pokrčení bližšího kolene bylo přehnané a průřezy tvořily ostrý záhyb. Zezadu se potvrdil holý týl, detail odhalil slité prsty a deformované obroučky. | [3/4](codex_kaja/round01/three_quarter.png), [bok](codex_kaja/round01/left_side.png), [čelo](codex_kaja/round01/front.png), [záda](codex_kaja/round01/back.png), [obličej](codex_kaja/round01/face_detail.png), [ruce](codex_kaja/round01/hands_detail.png) |
| 02 | Mírnější ohyb a vodorovné průřezy odstranily hlavní kolenní zlom. Vyšší zaoblené boty a větší prsty zlepšily siluetu. Detaily odhalily skryté boční díly bot, málo viditelné tkaničky a podpůrnou ruku slitou do ploché rukavice. | [3/4](codex_kaja/round02/three_quarter.png), [bok](codex_kaja/round02/left_side.png), [čelo](codex_kaja/round02/front.png), [záda](codex_kaja/round02/back.png), [obličej](codex_kaja/round02/face_detail.png), [ruce](codex_kaja/round02/hands_detail.png) |
| 03 | Vlasy zakrývají týl, flinta je blíž k tváři, obroučky a obličej mají více geometrie. Prsty zůstávají oddělené, manžety a lem zbavené vystupujících „stehů“. Modré boční díly bot kopírují svršek; tkaničky jsou výraznější. | [3/4](codex_kaja/round03/three_quarter.png), [bok](codex_kaja/round03/left_side.png), [čelo](codex_kaja/round03/front.png), [záda](codex_kaja/round03/back.png), [obličej](codex_kaja/round03/face_detail.png), [ruce](codex_kaja/round03/hands_detail.png) |
| 04 | Nová kontrola podpůrné dlaně odhalila ztrátu jejího posunu při převodu do zavěšené polohy: Blender ještě neaktualizoval `matrix_local` po editaci `location`. Aktualizace depsgraphu před převodem opravila kontakt s předpažbím. Znovu viditelný dřevěný boční panel a slabší odlesky vlasů. | [3/4](codex_kaja/round04/three_quarter.png), [bok](codex_kaja/round04/left_side.png), [čelo](codex_kaja/round04/front.png), [záda](codex_kaja/round04/back.png), [obličej](codex_kaja/round04/face_detail.png), [ruce](codex_kaja/round04/hands_detail.png) |

Druhý běh ukončil SIGTERM po třech celkových pohledech. Zbývající pohledy byly
vyrenderovány ze stejného již exportovaného GLB pomocí `render_kaja.py`, se studiem
načteným z archivovaného generátoru. Také první dávka třetího kola skončila signálem SIGTERM; bok a čelo byly dokončeny další dávkou. Příčina ukončení není z logů známá. Finální kolo je rozdělené do kratších dávek.

## Navazující kola s commitem a anotovaným tagem

| Kolo / tag | Změny | Co zbývá |
|---|---|---|
| 04 / `kaja-codex-r04` | Výchozí commit `3d3848f`, zachovaný beze změny. | Boule tváří, nekrytý krk, roztřepený lem, stejné podpůrné prsty a strmý profil bot. |
| 05 / `kaja-codex-r05` | Tváře hlouběji spojené s lebkou, jemnější čelist a nos, zapuštěný vnitřek uší. Užší vyšší stojací límec. Vodorovné průřezy bundy, souvislý lem bez redukce; plnější podešev a pozvolnější nárt. | Úchopové prsty a palce; lokny jsou hranaté, tkaničky kryjí nohavice, nad páskem zůstává malý modrý výběžek horní části nohy. |

r05: [porovnání celku](codex_kaja/round05/comparison.png),
[obličej](codex_kaja/round05/face_comparison.png),
[ruce](codex_kaja/round05/hands_comparison.png),
[boty](codex_kaja/round05/shoe_comparison.png),
[záda](codex_kaja/round05/back.png).
Snapshot obsahuje sedm renderů, generátor, model `hero_codex_r05.glb`, statistiky,
kontrolu kontraktu a audit geometrie.

Příčina vady lemu byla dvojí: redukce deformovala hranici materiálů a nakloněné
průřezy zvedaly přední spodní okraj. V r05 zůstává plná, úsporně vzorkovaná
geometrie bundy s vodorovnými průřezy. První kontrolní dávka renderů byla přerušena
a po opravě nahrazena; nejde o samostatné archivované kolo.

r05: **38 998 trojúhelníků**, 5 sítí, 22 opaque materiálů, výška 1,6825 m,
Z chodidel přibližně 0, ústí 1,055 m od pivotu. `verify_kaja.py`: **PASS**.
Audit: žádné otevřené nebo vícenásobné hrany, nulové plochy ani neplatné souřadnice
po svaření dočasné auditní kopie. Godot náhled načetl GLB a ověřil pivoty,
toon materiály i míření po novém importu (běh bez chyb s logem v `/tmp`).
Editorový import skončil kódem 0, ale log hlásí omezení socketů a zápisu
nastavení mimo sandbox; nejde o chyby geometrie modelu.

## Technický kontrakt a QA kola r04 (historický)

- **39 446 trojúhelníků / limit 40 000**, výška **1.6825 m**, chodidla na Z = 0 (odchylka pod 0,01 mm).
- GLB Y-up; ústí **1.055 m** od `GunPivot` v ose +X.
- **22 neprůhledných Principled materiálů**, bez textur, kamer, světel, kostry a externích bufferů.
- `verify_kaja.py`: **PASS**, včetně kontaktu obou dlaní se zbraní.
- [Audit zpětně importované geometrie](codex_kaja/geometry_audit.json): všech pět sítí má po svaření duplicitních GLTF vrcholů v dočasné auditní kopii nula otevřených hran, nula hran s více než dvěma plochami, nula nulových ploch a žádné neplatné souřadnice. Export se auditem nemění.
- [Kontrola kontraktu](codex_kaja/contract_check.json) · [statistiky generátoru](codex_kaja/model_stats.json).

Pět sítí: statické tělo s hlavou a doplňky, `LegL`, `LegR`, `ArmB` a část pod
`GunPivot`. Čtyři pivoty jsou přímo pod `HeroCodex`, s jednotkovým měřítkem
a nulovou rotací. Souřadnice ramenních pivotů se nezměnily; zvýšení úchopu je
v geometrii s přechodem do původní polohy ramen. Exportovaná `ArmB` visí;
Blender náhled ji předpaží rotací −π/2 kolem Y, Godot rotací +π/2 kolem Z.
Nejde o kosterní rig: herní ovládání používá pevné části zavěšené na empties.

Kontrola hotového GLB ověřuje hierarchii, materiály, rozměry, počet trojúhelníků,
polohu ústí, absenci externích bufferů a textur a rovinné barevné přechody bot
i lemu. Raycast přes skutečné exportované trojúhelníky ověřuje kontakt pravé
ruky s pažbou a podpůrné dlaně s předpažbím ve skutečné poloze míření. Testovací bod pravé ruky se zvýšil o stejných 60 mm jako ruka a zbraň.

Godot 4.7.2: finální GLB úspěšně importován, příkaz editorového importu vrátil
kód 0. [Import log](codex_kaja/godot_import.txt) obsahuje chyby otevření TCP socketů
kvůli síťovým omezením sandboxu; celý editorový běh tedy není bez chyb.
[Samostatná headless scéna](codex_kaja/godot_runtime.txt) skončila kódem 0,
načetla GLB, našla všechny pivoty, aplikovala skutečné herní toon materiály
a prověřila míření −0,5 / 0 / +0,5 rad. Tento běh byl bez chyb.

**QA: SHIP WITH NOTES pro současný herní kontrakt.** Blokující vady kontraktu
nejsou; referenční shoda stále vyžaduje další umělecké doladění. PBR studiové
rendery nejsou dokladem vzhledu herního toon shaderu. Importovaný model má navíc
[nezávislý Workbench náhled](codex_kaja/workbench.png).

## Co stále nesedí

- Obličej, vlasová linie a lokny zůstávají procedurální; předloha má jemnější
  přechody tváří, přirozenější asymetrii a přesnější výraz i směr pohledu.
- Tělo a ramena jsou stále protáhlejší vůči hlavě. Límec a střih bundy nejsou
  přesnou rekonstrukcí; záhyby, švy, žebrování a kapsy jsou zjednodušené.
  U zadního límce je vidět část krku a přechod lemu do pásku má příliš hluboký stín.
- Prsty jsou čitelnější, ale anatomie dlaně, palců a přesné obepnutí zbraně
  potřebují ruční modelování. Pevné herní díly neposkytují samostatné animování prstů.
- Tvar tenisek, podešví a tkaniček i profil ohnutých kalhot se stále liší.
  Detaily zblízka prozrazují omezený rozpočet geometrie.
- Měkkost, barvy a odlesky jsou přiblížené; přesný vinylový vzhled reference
  závisí také na osvětlení. Zůstala dvojice hlavní z vybraného modelu.

## Reprodukce

```bash
blender -b -t 8 --python tools/codex/make_kaja.py
python tools/codex/verify_kaja.py
blender -b --python tools/codex/audit_kaja.py
blender -b -t 8 --python tools/codex/render_workbench.py
godot --headless --path . --editor --import
godot --headless --path . res://tools/codex/preview_kaja.tscn --quit-after 3
```

Export bez renderů: `-- --export-only`. Pro kratší renderovací dávky aktuálního GLB:

```bash
blender -b -t 8 --python tools/codex/render_kaja.py -- --views=three_quarter,left_side,front
blender -b -t 8 --python tools/codex/render_kaja.py -- --views=back,face_detail,hands_detail
```

Při archivování dalšího kola lze přidat `--round=round05` a před renderováním
uložit příslušný generátor do `docs/codex_kaja/round05/builder_snapshot.txt`.
Archivní renderovací režim od r05 načítá `roundNN/hero_codex_rNN.glb`
a `builder_snapshot.txt`. U starších kol bez snapshotu GLB používá aktuální model.
Náhledy r05 a dalších kol lze tedy obnovit bez přepsání aktuálního exportu.

## Odevzdání

Změny jsou commitnuté přímo na `chars-codex`. Předchozí tvrzení o nemožnosti
zápisu Git indexu v tomto prostředí už neplatí. Starý bundle nebyl použit ani
aktualizován. `assets/models/hero.glb` a herní zdroje se neměnily; model je dostupný
v oddělené náhledové scéně. Do hlavního worktree se nezapisovaly pracovní soubory,
jen Git aktualizoval společná metadata při commitu. Nic se nepushovalo a sdílený
Blender MCP nebyl použit.
