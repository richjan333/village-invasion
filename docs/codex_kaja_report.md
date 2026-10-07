# Kája — varianta Codex, kola r01–r07

Generátor: `tools/codex/make_kaja.py`; model: `assets/models_codex/hero_codex.glb`.
Blender 5.2.0 LTS, lokální headless Cycles, 800 × 800 px, 24 vzorků.
Výchozí estetika vychází z [uživatelem vybraného renderu](codex_kaja/user_pick_target_render.jpg),
cíl je [referenční list](reference/kaja_target.png). Upraveny jsou pouze soubory této varianty.

[Předloha, r06 a finální r07 vedle sebe](codex_kaja/round07/comparison.png).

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

V původních kolech r01–r04 druhý běh ukončil SIGTERM po třech celkových pohledech. Zbývající pohledy byly
vyrenderovány ze stejného již exportovaného GLB pomocí `render_kaja.py`, se studiem
načteným z archivovaného generátoru. Také první dávka třetího kola skončila signálem SIGTERM; bok a čelo byly dokončeny další dávkou. Příčina ukončení není z logů známá. Finální kolo je rozdělené do kratších dávek.

## Navazující kola s commitem a anotovaným tagem

| Kolo / tag | Změny | Co zbývá |
|---|---|---|
| 04 / `kaja-codex-r04` | Výchozí commit `3d3848f`, zachovaný beze změny. | Boule tváří, nekrytý krk, roztřepený lem, stejné podpůrné prsty a strmý profil bot. |
| 05 / `kaja-codex-r05` | Tváře hlouběji spojené s lebkou, jemnější čelist a nos, zapuštěný vnitřek uší. Užší vyšší stojací límec. Vodorovné průřezy bundy, souvislý lem bez redukce; plnější podešev a pozvolnější nárt. | Úchopové prsty a palce; lokny jsou hranaté, tkaničky kryjí nohavice, nad páskem zůstává malý modrý výběžek horní části nohy. |
| 06 / `kaja-codex-r06` | Zahnuté úchopové prsty a palec hladce spojené s dlaní, odstupňované podpůrné prsty s kratším malíčkem, obepínající podpůrný palec. Užší skryté vršky nohavic odstranily modrý výběžek; vyšší manžety a posunuté ploché pásky tkaniček odkryly šněrování. Jemná ústa promítnutá na obličej, více geometrie předních loken. | Kulatější vlasové siluety, silnější obočí a méně překvapený pohled; přesnější střih bundy, zakřivení prstů a tkaniček. |

r05: [porovnání celku](codex_kaja/round05/comparison.png),
[obličej](codex_kaja/round05/face_comparison.png),
[ruce](codex_kaja/round05/hands_comparison.png),
[boty](codex_kaja/round05/shoe_comparison.png),
[záda](codex_kaja/round05/back.png).
r06: [porovnání celku](codex_kaja/round06/comparison.png),
[obličej](codex_kaja/round06/face_comparison.png),
[ruce](codex_kaja/round06/hands_comparison.png),
[boty](codex_kaja/round06/shoe_comparison.png),
[záda](codex_kaja/round06/back.png).
Obě kola obsahují sedm renderů, generátor, vlastní model `hero_codex_rNN.glb`,
statistiky, kontrolu kontraktu a audit geometrie. Studiové světlo a původních šest
kamer jsou shodné s r04; detail bot je nová kamera. Srovnávací listy používají
výřezy předlohy, žádná generovaná náhrada reference.


Příčina vady lemu byla dvojí: redukce deformovala hranici materiálů a nakloněné
průřezy zvedaly přední spodní okraj. V r05 zůstává plná, úsporně vzorkovaná
geometrie bundy s vodorovnými průřezy. První kontrolní dávka r05 byla přerušena a po opravě nahrazena.
Detail r06 odhalil kolíčkový profil trubkových tkaniček; ty byly nahrazené
plochými pásky promítnutými na svršek. Detail úchopové ruky následně odhalil
ostré přechody prstů do dlaně; sjednocení povrchu je odstranilo. První dávka r06 skončila SIGTERM před
detailem rukou (příčina není v logu); finální export byl vyrenderován
v kratších dávkách. Také delší finální dávka byla ukončená SIGTERM;
zbývající pohledy byly dokončené po dvou. Tyto opravy nejsou další archivovaná kola.

r05: **38 998 trojúhelníků**, 5 sítí, 22 opaque materiálů, výška 1,6825 m,
Z chodidel přibližně 0, ústí 1,055 m od pivotu. `verify_kaja.py`: **PASS**.
Audit: žádné otevřené nebo vícenásobné hrany, nulové plochy ani neplatné souřadnice
po svaření dočasné auditní kopie. Godot náhled načetl GLB a ověřil pivoty,
toon materiály i míření po novém importu (běh bez chyb s logem v `/tmp`).
Editorový import skončil kódem 0, ale log hlásí omezení socketů a zápisu
nastavení mimo sandbox; nejde o chyby geometrie modelu.

r06: **39 034 trojúhelníků / limit 40 000**, 5 sítí, 22 opaque Principled
materiálů bez externích textur; výška **1,6830 m**, chodidla Z ≈ 0,
ústí +X **1,055 m** od `GunPivot`. Pivoty zůstávají přímo pod `HeroCodex`.
[Kontrola kontraktu r06](codex_kaja/round06/contract_check.json): **PASS**,
včetně kontaktu obou dlaní v poloze míření.
[Audit geometrie r06](codex_kaja/round06/geometry_audit.json): bez vad stejných
kategorií jako r05. Godot editor znovu importoval aktuální GLB (exit 0, socketové
chyby sandboxu); [runtime náhled](codex_kaja/round06/godot_runtime.txt) skončil
kódem 0 bez chyb a prověřil pivoty, toon materiály a tři úhly míření.

**QA: SHIP WITH NOTES.** Obě kola jsou zachovaná po vizuálním srovnání s předchozím
kolem a předlohou. Nebylo nutné vracet celé kolo. Přetrvávající odchylky níže jsou
umělecké; technický kontrakt prošel. Každý GLB snapshot má svůj generátor a
SHA-256 generátoru ve statistikách. Po sloučení úchopové ruky audit odhalil
jednu chybějící plošku vzniklou odstraněním degenerovaného trojúhelníku při
exportu. Změna voxelového vzorkování ruky z 3,0 na 3,2 mm ji odstranila;
finální zdrojový i exportovaný model mají shodně 39 034 trojúhelníků. Tento odstavec popisuje historický výsledek r06; aktuální model a snapshot odpovídají r07.

## Technický kontrakt a QA kola r04 (historický)

- **39 446 trojúhelníků / limit 40 000**, výška **1.6825 m**, chodidla na Z = 0 (odchylka pod 0,01 mm).
- GLB Y-up; ústí **1.055 m** od `GunPivot` v ose +X.
- **22 neprůhledných Principled materiálů**, bez textur, kamer, světel, kostry a externích bufferů.
- `verify_kaja.py`: **PASS**, včetně kontaktu obou dlaní se zbraní.
- Audit zpětně importované geometrie r04 (záznam v commitu `3d3848f`): všech pět sítí má po svaření duplicitních GLTF vrcholů v dočasné auditní kopii nula otevřených hran, nula hran s více než dvěma plochami, nula nulových ploch a žádné neplatné souřadnice. Export se auditem nemění.
- [Kontrola kontraktu r04](codex_kaja/round04/contract_check.json) · [statistiky generátoru r04](codex_kaja/round04/model_stats.json).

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
[nezávislý Workbench náhled r04](codex_kaja/workbench.png).

## Kolo r07 — pásek a podpůrná ruka

[Úplný report r07](codex_kaja/round07/README.md) ·
[GLB snapshot](codex_kaja/round07/hero_codex_r07.glb) ·
[3/4](codex_kaja/round07/three_quarter.png) · [bok](codex_kaja/round07/left_side.png) ·
[čelo](codex_kaja/round07/front.png) · [ruka](codex_kaja/round07/hands_detail.png) ·
[pas](codex_kaja/round07/waist_detail.png).

Původní pásek byl uzavřený plný loft zasahující do břicha a vršků nohavic.
R07 používá 13mm dutou skořepinu promítnutou raycastem nad pánev. Lem bundy
končí nad páskem; přezka a šest poutek mají čitelnou tloušťku vně těla.
Test 5 640 bodů na exportovaných trojúhelnících naměřil minimální odstup 2,28 mm.

Původní generátor a test používaly π/2 místo požadovaných 1,0 rad.
Geometrie ArmB se nyní peče do klidové polohy inverzí 1,0 rad a všechny náhledy
ji předpažují přesně o Godot Z=1,0 rad / Blender Y=−1,0 rad. Podpůrná dlaň
a čtyři prsty mají vlastní dutinu pro předpažbí a individuální test kontaktu
v toleranci 1 mm; naměřené odstupy jsou přibližně 0,51 mm, bez průniku.
Boční panel předpažbí je součást povrchu. Všechny pivoty a ústí zůstaly beze změny.

**39 946 trojúhelníků, 5 sítí, 28 opaque materiálů, výška 1,6830 m.**
[Kontrola kontraktu](codex_kaja/round07/contract_check.json): PASS.
[Topologický audit](codex_kaja/round07/geometry_audit.json): žádné vadné hrany,
nulové plochy ani neplatné souřadnice. **QA: SHIP WITH NOTES pro úhel 1,0 rad.**

V aktuálním `scripts/player.gd:410` je cílová rotace 1,0 rad, ale řádek 421
ji dále přepisuje na `GunPivot + π/2`. R07 podle zadání ověřuje 1,0 rad;
herní skript se nezměnil. Historické kontroly π/2 výše tuto vadu nedokazovaly.

## Co stále nesedí po r07

- Tváře jsou plynulejší, ale brada zůstává širší a výraz překvapenější než na
  předloze. Teprve detailní srovnání ukázalo příliš jemné obočí a velkou plochu
  očního bělma. Vnitřek ucha je stále zjednodušený.
- Lokny jsou na siluetě hranatější a ve více pravidelných řadách; r06 přidalo
  geometrii jen předním loknám, nikoli všem vlasům, kvůli limitu 40 000 tris.
- Zadní límec a lem už zakrývají původní mezery. Přední konce límce jsou stále
  plošší než na předloze, bunda má příliš hladký povrch, ramena a rukávy působí
  protáhle. Kapsy a žebrování jsou zjednodušené.
- Podpůrné prsty v r07 dosedají při 1,0 rad bez průniku do předpažbí.
  Úchopová ruka u pažby má nadále stylizované spojení pevných dílů. Podpůrná dlaň je méně objemná než na předloze; individuální
  animace prstů není součástí stávajícího herního kontraktu.
- Tkaničky jsou po zvednutí manžet konečně vidět. Zůstávají úzké, svršek a špička
  méně klenuté; reference má objemnější pásky a detailnější boční panely. Šev
  bližší ohnuté nohavice je stále příliš přímý a vystouplý.
- Vybraný model má dvojici hlavní, zatímco reference jednu; zůstává zachovaná
  dvojhlavňová varianta. Ramenní nášivka a detaily zámku se také liší. Barvy a
  odlesky jsou přiblížené, ale PBR studio neodpovídá přesně hernímu toon shaderu.

## Reprodukce

```bash
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/make_kaja.py
python tools/codex/verify_kaja.py
ALSOFT_DRIVERS=null blender -b --python tools/codex/audit_kaja.py
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_workbench.py
godot --headless --path . --editor --import
godot --headless --path . res://tools/codex/preview_kaja.tscn --quit-after 3
```

Export bez renderů: `-- --export-only`. Pro kratší renderovací dávky aktuálního GLB:

```bash
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_kaja.py -- --views=three_quarter,left_side,front
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_kaja.py -- --views=back,face_detail,hands_detail
```

Při archivování dalšího kola lze přidat `--round=round05` a před renderováním
uložit příslušný generátor do `docs/codex_kaja/round05/builder_snapshot.txt`.
Archivní renderovací režim od r05 načítá `roundNN/hero_codex_rNN.glb`
a `builder_snapshot.txt`. U starších kol bez snapshotu GLB používá aktuální model.
Náhledy r05 a dalších kol lze tedy obnovit bez přepsání aktuálního exportu.

## Odevzdání

Kola mají samostatné commity přímo na `chars-codex`, se zprávami `Kaja round NN:`.
Anotované tagy r05/r06 jsou vytvořené v odděleném repozitáři a přiložené v
`docs/codex_kaja/kaja-codex-r05-r06.bundle`. Zápis tagů do sdílených metadat
v tomto sandboxu skončil `Read-only file system`; existující r04 není přepsaný.
Starý uživatelský bundle nebyl použit ani aktualizován.
Import tagů z nového bundle mimo sandbox:

```bash
git fetch docs/codex_kaja/kaja-codex-r05-r06.bundle 'refs/tags/kaja-codex-r05:refs/tags/kaja-codex-r05' 'refs/tags/kaja-codex-r06:refs/tags/kaja-codex-r06'
```
 `assets/models/hero.glb` a herní zdroje se neměnily; model je dostupný
v oddělené náhledové scéně. Do hlavního worktree se nezapisovaly pracovní soubory,
jen Git aktualizoval společná metadata při commitu. Nic se nepushovalo a sdílený
Blender MCP nebyl použit.

Tag r07 je uložený v [samostatném bundle](codex_kaja/kaja-codex-r07.bundle):

```bash
git fetch docs/codex_kaja/kaja-codex-r07.bundle 'refs/tags/kaja-codex-r07:refs/tags/kaja-codex-r07'
```
