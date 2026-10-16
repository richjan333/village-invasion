# A — Náměstí

**Největší přínos má posílení hierarchie prostoru: čitelné kryty → rozeznatelné nástupy nepřátel → výrazný vstup ÚV.** Další rekvizity přidávat hlavně k okrajům a fasádám.

Analýza vychází ze čtení kódu a dokumentů. Nic jsem nezměnil ani nespouštěl Godot či testy. Paměťové stránky Hindsight obsahují pouze „Generating content…“, neposkytly tedy použitelné podklady. Prohlédnutý snímek `docs/ambient/07_namesti_siroce_vlak.jpg` zachycuje starší obecní náměstí, nikoli současnou finální arénu.

## Současný stav a jeho důsledky

### Kompozice a orientace

[Square](./scripts/square.gd) vytváří prostor přibližně **76 × 56 m**, uzavřený paneláky po stranách a třemi veřejnými budovami vzadu. ÚV stojí uprostřed, raketa leží na stejné ose, přibližně 19 m před fasádou.

To je dobrý základ monumentální kompozice, ale přináší dva problémy:

- Raketa soutěží se vstupem ÚV o pozornost a může jej zakrývat. Její zmenšení na `0.62` už výslovně řeší zakrývání hráče.
- Kamera náměstí sleduje hráče ze vzdálenosti 31 m pod úhlem −54°. Celé náměstí ani cílová budova proto nemusejí být stále v záběru. Samotný nápis nad fasádou nestačí.

Tři budovy nejsou přesně v jedné rovině: ÚV vystupuje o 2 m dopředu. Pravidelné boční paneláky, symetrické kryty a opakované lampy ale prostor sjednocují více, než je žádoucí.

Referenční vzhled staví na **teplých hranách, chladných stínech, několika vrstvách hloubky a detailech v soustředěných skupinách**. Pro náměstí bych převzal tuto hierarchii, nikoli hustotu detailu referenční ulice.

### Krytí

Existuje **17 zničitelných krytů**:

| Typ | Počet | HP | Kolizní rozměr |
|---|---:|---:|---|
| Pytle | 7 | 70 | 3,6 × 1,4 × 1,2 m |
| Truhlíky | 6 | 110 | 2,8 × 1,6 × 1,4 m |
| Vraky | 4 | 160 | 3,6 × 1,4 × 2 m, otočené |

Navíc blokují pohyb a střely raketa, trafika a budovy.

**Čitelnost pravidel je slabší než samotné rozmístění.** Truhlík vizuálně tvoří metr vysoký beton, zemina a keř, ale kolizní box sahá do 1,6 m. Střela tak může narazit do prostoru, který hráč vnímá jako měkkou vegetaci. Vraky zase využívají běžné modely aut, takže jejich stav není od začátku jednoznačný.

Technické riziko: `COVER` a `_cover()` definují polohy samostatně. `Destructible.setup()` páruje kolize a vizuály podle souřadnic s tolerancí 0,1 m. Posun jediné části může rozbít destrukci.

### Spawny, cesty a navigace

Komentář uvádí tři zadní uličky, ale `SPAWNS` obsahuje **čtyři zadní a dva uliční vstupy**. Aréna vybírá náhodně, přidává rozptyl ±1 m a dalšího nepřítele vytváří každých 0,55 s. Stejné body používá dav.

Konkrétní slabina je levá vnitřní ulička:

- Dům kultury končí na `X0 + 23,5`.
- Po přidání navigačního `MARGIN = 0,7` překážka končí na `X0 + 24,2`.
- Právě tam leží spawn; rozptyl směrem doleva zasahuje i skutečný kolizní box.
- Střed volného pásu je přibližně **`X0 + 25,25`**.

Navmesh vzniká z rovné plochy a obrysů objektů typu `Solid`. Dekorativní mesh navigaci neovlivní; nový obecný `StaticBody3D` se naopak automaticky nezapočítá.

Průchody mezi zadními budovami mají před rozšířením překážek asi 3,5 m, po něm přibližně 2,1 m. Jsou použitelné, ale další sloupky, bedny nebo květináče je snadno uzavřou.

Další relevantní nálezy:

- `Enemy._steer()` při prázdné cestě obchází zamýšlený interval 0,35 s a hledá znovu každý snímek. Přidání překážek může problém zvýraznit.
- Asynchronní rebake nemá kontrolu platnosti regionu v callbacku.
- Starší revize hlásí únik čítače bublin a problém odchodu davu. **Aktuální `crowd_person.gd` už obsahuje příslušné opravy**; neopakovat je jako nové úkoly.
- Dav nemá kolize a používá stejné nástupy jako vetřelci. Může vizuálně splývat s přicházející vlnou.

### Světlo a výkon

[Env](./scripts/env.gd) nastavuje nízké oranžové slunce, chladný ambient a protilehlé výplňové světlo. Slunce používá dvě stínové kaskády s dosahem 45 m. To odpovídá dusk atmosféře; globální přestavba osvětlení není první krok.

Šest lamp má `OmniLight3D`, energii 1,6 a dosah 13 m. Stíny explicitně nezapínají. Překrývající se světla proto znamenají hlavně cenu výpočtu osvětlení, nikoli šest dalších stínových renderů. Plošné osvětlení však oslabuje rozdíl mezi ostrůvky bezpečí a chladnými průchody.

Dokumentovaný problém projektu jsou draw calls. Náklady navíc vytvářejí obrysy, počet materiálových ploch a trosky po zničení krytů. Jeden `ArrayMesh` s mnoha surfaces nemusí znamenat jedno vykreslení.

Pozor také na **`scenes/scenery.tscn`**: `Level._load_scenery()` nahrazuje generované rekvizity a statickou geometrii uloženou scénou. Úprava samotného builderu nemusí změnit běžný režim hry.

## Vylepšení podle poměru dopad/cena

Souřadnice X v tabulce jsou relativní k `Square.X0`. Odhady jsou nové či upravené řádky, bez testů a generovaných dat.

| Priorita | Co přesně, kde a jak | Dopad / cena | Odhad |
|---|---|---|---:|
| **P0** | Sjednotit specifikaci krytů: typ, pozice, natočení, rozměr kolize, HP; explicitně registrovat jejich vizuální kořeny. | Zabrání rozbití destrukce při výtvarných změnách. | 70–120 |
| **P0** | Posunout levý vnitřní spawn k `x = 25,25`; u zadních uliček omezit příčný jitter přibližně na ±0,3 m. Ověřovat bod proti kolizi i navmeshi. | Odstraní vznik nepřítele v překážce. | 25–50 |
| **P1** | Zvýraznit vstup ÚV: tmavší zapuštěný portál, dvě teplé svítící plochy vedle dveří, krátká římsa z boxu. Při `OPEN` rozsvítit vstup a ukázat směr k cíli na hraně obrazovky. | Silnější orientace během boje i po něm. | 45–80 |
| **P1** | Od přední části k raketě a dále kolem ní ke schodům vést pás odlišné dlažby široký 3–4 m; za raketou jej rozdělit na dvě větve. Použít shader nebo několik sloučených pásů. | Rozbije prázdnou plochu a naznačí cestu bez překážek. | 30–60 |
| **P1** | Krytům dát jednotný jazyk: světlejší horní hrana betonu, čitelný pevný objem pytlů, vrakům tmavá skla a poškozenou kapotu. Keř nesmí naznačovat větší kryt než pevná část. | Hráč rychleji pozná, co jej ochrání. | 40–80 |
| **P1** | Každému nástupu dát identitu: levá ulice trafika/teplé světlo, pravá studená značka, zadní uličky různě barevné průčelí a krátká světelná výstraha před příchodem. | Čitelnější tlak vln a méně překvapivých zásahů. | 60–100 |
| **P2** | Lampám zúžit dosah podle záběru, případně nahradit omni světla dolů mířícími spoty. Zachovat šest svítidel, začít se 3–4 účinnými světelnými ostrůvky. | Větší kontrast a menší překryv světel. | 25–45 |
| **P2** | Rozčlenit fasády: sokl, římsa, zapuštěné vstupy, několik parapetů; vlevo kulturní plakát, vpravo roleta/výloha. Boxy sloučit po budově, plakáty do atlasu. | Dodá měřítko a charakter třem institucím. | 80–140 |
| **P2** | U trafiky, stěn a obrub přidat 3–5 skupin detailů: koš, noviny, kanál, opravená dlažba, papíry. Střed a ústí uliček ponechat volné. | Méně monotónnosti bez zahlcení bojiště. | 60–110 |
| **P3** | Jemná asymetrie: obměnit barvu dlažby, natočení vraků a vegetaci; teprve po hraní přesouvat kryty. | Přirozenější prostor, ale vyšší riziko změny obtížnosti. | 40–80 |

### Pravidla pro realizaci

- **Průchody:** cílit na 3–4 m skutečné šířky hlavních cest. Pro běžné překážky počítat nejméně s přídavkem `2 × 0,7 m` při vyhodnocení zbylého prostoru.
- **Kamera versus kryt:** nové vysoké objekty umisťovat k bočním a zadním okrajům. U rakety prověřit siluetu hráče ve všech směrech; případný průhled hráče řešit samostatně, nikoli vypnutím depth testu celé scenérie.
- **Drobné rekvizity:** bez kolize, pokud nemají působit jako překážka. Velký vizuální objekt bez kolize by porušoval očekávání hráče.
- **Destrukce:** statické dekorace lze slučovat, jednotlivé zničitelné kryty musejí zůstat samostatně ovladatelné.
- **Dlažba:** preferovat neprůhledné shaderové masky před množstvím průhledných decalů. Vyhnout se téměř koplanárním plochám.
- **Výkon:** měřit prázdné náměstí, poslední vlnu a stav po zničení všech krytů. Limit `+400` z původního plánu byl pro celé ambientní rozšíření; není vhodným automatickým rozpočtem této úpravy.

# B — Kancelář ÚV

## Nejdříve kamera a oddělení interiéru

V [UvScene._build_room()](./scripts/uv_scene.gd:105) je místnost opravdu 15 × 5 × 9 m. Je však vytvořena uvnitř objemu venkovní budovy, bez jejího skrytí.

Současně [camera_rig.gd](./scripts/camera_rig.gd) odvozuje arénový režim z hráčova **X**, nikoli z `player.arena`. `set_arena(false)` proto kameru u ÚV nepřepne do zamýšleného čelního pohledu. Focus navíc obsahuje pouze X/Y a vzdálenost jako absolutní Z.

**Doporučení:** pro briefing použít samostatnou `Camera3D` a izolovaný interiér. Praktická varianta je místnost ve vzdálené servisní pozici, například pod mapou, s vizuální kopií Káji. Původní hráč zůstane zamčený na bezpečném místě. Alternativou je samostatný `World3D` v `SubViewport`, ale pro tuto scénu je to větší zásah.

Kamera relativně k místnosti přibližně `(0, 2.8, 18)`, pohled na `(0, 2.6, -0.6)`, FOV 38–42°. Ověřit celý stůl, oba okenní rámy a titulky. Použít vlastní prostředí a vypnuté či slabé DOF, aby byly slidy ostré.

## Umístění a vzhled oken

**Doporučuji jedno větší okno v každé boční stěně. Zadní stěnu ponechat pro plátno, vlajky a portrét.**

| Prvek | Návrh v lokálních souřadnicích místnosti |
|---|---|
| Okna | `x = ±7,5`, střed `y = 2,65`, `z = −0,6` |
| Otvor | 2,4 m podél Z × 2,4 m na výšku; parapet ve výšce 1,45 m |
| Rám | Krémově šedý, profil 0,10–0,14 m, jeden svislý a jeden vodorovný příčník |
| Parapet | Mělký box vystupující asi 0,25 m dovnitř |
| Sklo | Neprůhledná stylizovaná plocha: vlevo tlumená meruňková, vpravo šedomodrá |
| Závěsy | Po stranách úzké olivové nebo vínové pásy, 2–3 zalomené plochy na každý |
| Mříže | Vynechat; pro kancelář přidávají příliš tvrdý vězeňský motiv |

Boční okna mohou být z čelní kamery úzká. Jejich hlavním přínosem budou **nasvícené špalety, parapety a šikmé světelné stopy**. Zadní okno by bylo čitelnější, ale vpravo by konkurovalo plátnu a vlevo portrétu.

Otvor musí vzniknout rozdělením stěny na části. Přiložené „sklo“ na původní plnou stěnu skutečný otvor nevytvoří.

## Světlo, projekce a exploze

Základní varianta:

- Levé okno: teplý spot, dosah 6–7 m, směr šikmo dolů a dovnitř.
- Pravé: slabší chladná výplň. Dva protilehlé stejně silné oranžové paprsky by působily jako dvě slunce.
- Jeden additivní shaft na okno, tvořený dvěma trojúhelníky s vytrácením alfa. Zachovat depth test; vypnout zápis hloubky a vrhání stínů.
- Drobné částice pouze poblíž paprsků: celkem přibližně 24–48, malé billboardy, pomalý pohyb, bez stínů. Vypnout po skončení scény.
- Stávající omni světlo použít jako pokojovou výplň, s menším dosahem a nižší energií.

`Level._shaft()` lze využít jako princip. Jeho souřadnice jsou ale pevně spojené s původním domem a rovinou XY; nekopírovat jej do ÚV beze změn.

**Projekt deklaruje `Forward Plus` a nemá explicitní přepnutí rendereru. Volumetrická mlha je pro tuto konfiguraci podporovaná.** Aktuální `Env.build()` však zapíná pouze klasickou hloubkovou mlhu. Podporu při běhu může změnit případný přepínač rendereru. [Dokumentace Godotu](https://docs.godotengine.org/en/stable/tutorials/3d/volumetric_fog.html)

Volumetriku bych přidal až jako vyšší kvalitu: vlastní prostředí kamery, globální hustota nula a jeden slabý `FogVolume` omezený na místnost. Shaft mesh potom zeslabit, aby se oba efekty nesčítaly příliš výrazně. Lokální objemy fungují i při nulové globální hustotě. [FogVolume a lokální mlha](https://docs.godotengine.org/en/stable/tutorials/3d/volumetric_fog.html#using-fog-volumes-for-local-volumetric-fog)

Při projekci během 0,6–0,8 s stáhnout:

- pokojovou výplň přibližně na 20–30 %;
- okenní světla a shafty na 25–35 %;
- případnou emisivitu skla méně výrazně.

**Pozor na současný průběh:** `_build_room()` už volá `_set_slide(0)`. Samotné volání `_set_slide()` proto není vhodný spouštěč zhasnutí; použít explicitní stav projekce až při dialogu `i == 5`.

Explozi řídit scénářem po větě zapisovatelky: krátký modrý náběh, doznívání asi 0,3 s, zpožděný zvuk a zhoupnutí lustru. `ambient.gd` nyní neposkytuje hotový signál exploze; pro náhodné pozdější záblesky by bylo potřeba doplnit událost s pozicí a intenzitou.

Lustr v aktuální místnosti chybí. Doplnit pivot u stropu, závěs a jednoduché stínidlo; po impulsu tlumené kývání přibližně ±3°. Strop se nehýbe.

U krátkého záblesku nastavit `light_volumetric_fog_energy = 0.0`, aby temporal reprojection nezanechávala světelnou stopu. Ve variantě s volumetrikou oddělit stabilní světlo a zábleskové světlo. [Doporučení Godotu pro krátká světla](https://docs.godotengine.org/en/stable/tutorials/3d/volumetric_fog.html#volumetric-fog-properties)

## GDScript kostra

Následuje návrh základní varianty bez volumetriky. **Není zapsaný ani ověřený parserem.** Řeší otvory, rámy, sklo, skutečné světlo, shafty a jejich řízení. Kameru a izolaci interiéru je potřeba realizovat jako předchozí krok.

V `_build_room()` nahradit dva původní boční wall boxy voláním `_build_uv_windows()`. Původní pokojové světlo uložit do `_room_light`.

```gdscript
# Členy UvScene:
var _window_fx: Array[Dictionary] = []
var _room_light: OmniLight3D
var _window_gain := 1.0
var _window_flash := 0.0
var _projection_tween: Tween

# V _build_room(), místo dvou plných bočních stěn:
# _build_uv_windows()
#
# Původní `var light := OmniLight3D.new()` nahradit:
# _room_light = OmniLight3D.new()
# ... nastavení pozice/barvy ...
# _room_light.omni_range = 8.0
# _room.add_child(_room_light)

func _build_uv_windows() -> void:
    for side in [-1.0, 1.0]:
        var wall_x := side * 7.5
        var wall_color := Color("837b62")

        # Otvor: Z = -1.8 .. 0.6, Y = 1.45 .. 3.85.
        _box(_room, Vector3(0.22, 5.0, 2.7),
            Vector3(wall_x, 2.5, -3.15), wall_color)
        _box(_room, Vector3(0.22, 5.0, 3.9),
            Vector3(wall_x, 2.5, 2.55), wall_color)
        _box(_room, Vector3(0.22, 1.45, 2.4),
            Vector3(wall_x, 0.725, -0.6), wall_color)
        _box(_room, Vector3(0.22, 1.15, 2.4),
            Vector3(wall_x, 4.425, -0.6), wall_color)

        var window := Node3D.new()
        window.position = Vector3(wall_x, 0.0, -0.6)
        # Lokální +Z míří z okna dovnitř místnosti.
        window.rotation.y = -side * PI * 0.5
        _room.add_child(window)

        var frame_color := Color("c0b69d")
        for x in [-1.2, 1.2]:
            _box(window, Vector3(0.12, 2.52, 0.18),
                Vector3(x, 2.65, 0.14), frame_color)
        for y in [1.45, 3.85]:
            _box(window, Vector3(2.52, 0.12, 0.18),
                Vector3(0, y, 0.14), frame_color)

        _box(window, Vector3(0.08, 2.4, 0.12),
            Vector3(0, 2.65, 0.19), frame_color)
        _box(window, Vector3(2.4, 0.08, 0.12),
            Vector3(0, 2.65, 0.19), frame_color)
        _box(window, Vector3(2.7, 0.12, 0.45),
            Vector3(0, 1.4, 0.2), frame_color)

        var color := Color("efae78") if side < 0 else Color("7892b5")
        var pane := _box(window, Vector3(2.28, 2.28, 0.03),
            Vector3(0, 2.65, 0.04), color)
        var pane_mat := pane.material_override as StandardMaterial3D
        pane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

        var spot := SpotLight3D.new()
        spot.position = Vector3(0, 3.0, 0.28)
        spot.basis = Basis.looking_at(
            Vector3(0, -0.55, 1).normalized(), Vector3.UP)
        spot.spot_range = 7.0
        spot.spot_angle = 28.0
        spot.shadow_enabled = false
        spot.light_volumetric_fog_energy = 0.0
        window.add_child(spot)

        var beam_mat := _add_uv_shaft(window)
        _window_fx.append({
            "light": spot,
            "beam": beam_mat,
            "pane": pane_mat,
            "color": color,
            "energy": 1.1 if side < 0 else 0.35,
        })

func _add_uv_shaft(parent: Node3D) -> StandardMaterial3D:
    # Stylizovaný šikmý světelný list, dva trojúhelníky.
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
        Vector3(-1.0, 3.65, 0.28),
        Vector3(1.0, 3.65, 0.28),
        Vector3(1.5, 0.18, 5.4),
        Vector3(-1.5, 0.18, 5.4),
    ])
    arrays[Mesh.ARRAY_COLOR] = PackedColorArray([
        Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.12),
        Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0),
    ])
    arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])

    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.vertex_color_use_as_albedo = true
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = mat
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(instance)
    return mat

func _set_window_projection(active: bool) -> void:
    if _projection_tween:
        _projection_tween.kill()
    _projection_tween = create_tween()
    _projection_tween.tween_property(
        self, "_window_gain", 0.3 if active else 1.0, 0.7)

func _outside_flash(strength := 1.0) -> void:
    _window_flash = maxf(_window_flash, clampf(strength, 0.0, 1.0))
    # Zde spustit také zvuk a impuls pivotu lustru.

func _process(delta: float) -> void:
    _window_flash = move_toward(_window_flash, 0.0, delta * 3.5)
    var blue := Color("9ecaff")

    for fx in _window_fx:
        var base: Color = fx["color"]
        var color := base.lerp(blue, _window_flash)
        var light := fx["light"] as SpotLight3D
        light.light_color = color
        light.light_energy = (
            float(fx["energy"]) * _window_gain + 2.0 * _window_flash)

        var beam := fx["beam"] as StandardMaterial3D
        beam.albedo_color = Color(
            color.r, color.g, color.b,
            _window_gain * 0.65 + _window_flash * 0.35)

        var pane := fx["pane"] as StandardMaterial3D
        pane.albedo_color = base.lerp(blue, _window_flash)

    if is_instance_valid(_room_light):
        _room_light.light_energy = lerpf(0.15, 0.7, _window_gain)
```

Výrobní verze by sloučila rámy a stěnové segmenty do několika materiálových ploch. Kostra záměrně používá existující `_box()`, aby byly rozměry a integrace snadno kontrolovatelné. Spoty bez stínů mohou prosakovat do sousedních ploch; řešit omezeným dosahem a světelnými maskami. Stíny zapnout nejvýše jednomu hlavnímu spotu, pokud rozdíl v obraze ospravedlní cenu.

# Prioritizovaný plán implementace

| Krok | Soubory | Ověření |
|---|---|---|
| **1. Stabilizovat kryty a spawny** | `square.gd`, `destructible.gd`, `arena.gd`, `enemy.gd` | Všech 17 krytů má HP a vizuály; žádný spawn v kolizi; cesty ze všech šesti vstupů před destrukcí i po ní. |
| **2. Posílit orientaci a dlažbu** | `square.gd`, `arena.gd`, případně `hud.gd`; sladit `scenery.tscn` | ÚV je rozpoznatelné při vstupu; otevřené dveře lze najít i mimo záběr; hráč nezaniká za raketou. |
| **3. Upravit světelné ostrůvky a fasády** | `square.gd`, materiály, `scenery.tscn` | Stejné záběry před/po, kontrola v odstínech šedi, GPU čas a draw calls. Globální `env.gd` měnit jen při doložené potřebě. |
| **4. Opravit staging ÚV** | `uv_scene.gd`, případně `camera_rig.gd` | Čelní kamera, žádná venkovní fasáda přes interiér, viditelný Kája, ostré slidy; korektní návrat kamery při dokončení i skipu. |
| **5. Přidat okna a základní světlo** | `uv_scene.gd` | Skutečné otvory, neprostupující shafty, čitelné tváře a plátno; porovnání světel zapnuto/vypnuto. |
| **6. Přidat projekční útlum, explozi a lustr** | `uv_scene.gd`; volitelně událost v `ambient.gd` | Záblesk funguje i během projekce, tweeny se nepřetahují; skip uklidí efekty a obnoví prostředí. |
| **7. Volitelná volumetrika a prach** | `uv_scene.gd`, prostředí kamery | Porovnání GPU času, ghostingu a čitelnosti; základní varianta funguje samostatně. |

Existující regresní testy pro následnou implementaci:

```bash
for test in navtest covertest crowdtest barricadetest selftest phasetest exittest hometest; do
    godot --headless --path . -- "--$test" || break
done
```

`--arenatest` **nejprve aktualizovat**: dnes stále očekává `Game.State.WIN` do 0,5 s od dosažení dveří, zatímco aktuální návaznost spouští briefing. Doplnit ověření začátku cutscény, dokončení, skipu a nového objective.

Pro reprodukovatelný vizuální základ náměstí, až při implementaci:

```bash
godot --disable-vsync --path . -- \
  --skipintro --shot-arena --shot-ax=22 --shot-z=-18 \
  --shot=/tmp/square-baseline.png --shot-delay=2 --drawcalls
```

Stejné ověření provést v běžném režimu i s `--codeworld`, aby se zachytil rozdíl mezi builderem a uloženou scenérií. Headless testy ověří logiku; vzhled, světla a skutečný výkon vyžadují vykreslované snímky.