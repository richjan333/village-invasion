# Grafická verze 2 — předání stylu pro náměstí

Stav k 18. 10. 2026. Větev kompletního prototypu: `testing-grafika-v2` (vychází z `testing-f2`). Samotné původní předání bylo publikováno v `testing-f2` jako `ad9b25b`.

## Účel a schválený směr

Uživatel vybral stylizované PBR pro obec a noční atmosféru pro les. Nejdřív požadoval izolovaný úsek bez mechanik, renderovaný skutečně v Godotu s použitím stávajících assetů a úprav v Blenderu. Po prvních renderech požádal ještě o lepší trávu. Tento dokument předává skutečně vytvořený prototyp jiné session, aby mohla obdobně zpracovat náměstí.

Zachovat kulaté stylizované postavy, českou obec a ČSSR 1984. Rozlišit omítku, dřevo, kov, lak, sklo, látku a vegetaci pomocí materiálů, ne plošným leskem. Prioritou je čitelnost postav a prostorová hloubka. Původní AI koncepty byly výtvarný cíl; skutečný prototyp s našimi modely jim není roven 1:1.

**Pro náměstí použít denní profil obce.** Noční les je samostatný světelný profil; nepřenášet jeho mokrý asfalt, fialové světlo a mlhu plošně na denní náměstí.

## Kde je skutečný prototyp

- Server: `rich@192.168.1.46`.
- Hra: `/mnt/disk3/ai/projekty/richard`.
- Samostatný Godot projekt: `/mnt/disk3/ai/projekty/richard/experiments/visual_lab`.
- Zdroj sestavení: `experiments/visual_lab/lab.gd`.
- Stavitelé: `village.tscn` a `forest.tscn`; jde o statické sestavení, žádná herní AI ani pohyb hráče.
- Uložené scény pro editor: `village_baked.tscn` a `forest_baked.tscn`. Mají celou hierarchii, materiály a kameru, bez stavěcího skriptu.
- Shadery: `surface.gdshader`, `foliage.gdshader`, `grass.gdshader`, `verge.gdshader`, `sky.gdshader`.
- Odvozené modely: `assets/` uvnitř laboratoře. Původní `assets/models/` hry se při této práci neměnily.
- Blender zdroje: `blender/pine_refined.blend`, `pine2_refined.blend`, `house_bungalow_beveled.blend`, `car_teal_beveled.blend`.
- `experiments/.gdignore` izoluje laboratorní projekt od importu hlavní hry; **není to Git ignore**.

**Dostupnost:** ve větvi `testing-grafika-v2` je verzovaný celý samostatný projekt `experiments/visual_lab`, jeho odvozené GLB, textury, editovatelné Blender soubory, uložené scény a skutečné rendery v `renders/`. Po klonování spusť import uvedeného samostatného projektu. Složka `.godot`, automatické `.import` a zálohy `.blend1` nejsou verzované; Godot si importní cache vytvoří. Původní commit `ad9b25b` ve větvi `testing-f2` obsahoval pouze dokument. Při přenosu stylu použij tuto novější větev.

Nejnovější renderovací výstupy nové trávy na serveru:

- `/tmp/lab-grass-village-v2.png` a odpovídající `.json`.
- `/tmp/lab-grass-forest-v2.png` a odpovídající `.json`.
- `/tmp/lab-grass-detail-v2.png` a odpovídající `.json`.

Trvalé kopie jsou v `experiments/visual_lab/renders/`: `Obec-trava-v2.png`, `Les-trava-v2.png`, `Trava-detail-v2.png`, společně s JSON měření a logy.

Tyto PNG pocházejí přímo z viewportu Godotu, 1920 × 1080. `/tmp` není trvalé úložiště; při navazování případně znovu vyrenderovat. Číslování `v2` zde označuje druhou iteraci trávy, nikoli revizi Git.

## Co bylo opravdu provedeno

1. Kopie modelů domů, plotu, auta a lampy dostaly v Blenderu zaoblení hran: Bevel 0,012 m, dva segmenty, omezení úhlem 35°; u auta 0,008 m. Vynechávaly se velmi složité objekty a objekty označené jako sklo/listí/tašky/dráty. Zachovány původní tvary a materiálové názvy.
2. Statické kopie `house_a`, `house_c`, `house_bungalow`, `car_teal`, `fence`, `lamp` byly následně sloučeny na jeden mesh na asset s více materiálovými povrchy. Nesmí se tak slučovat pohyblivé části postav nebo rozbitelný kryt s okolím.
3. Místo původních kuželových korun smrků vznikly koruny z větví s vlastním jehličnatým atlasem a alpha scissor. Původní kmeny zůstaly. V této verzi přibližně 756 trojúhelníků koruny na model, texture atlas 512 × 512, oboustranné vykreslování. Je to úspornější než první pokus s mnoha objemovými chomáči jehličí.
4. Godot laboratoř nepoužívá automatický toon převod z hlavního `Art.model()`. Importuje GLB přímo a aplikuje vlastní PBR shadery. Jde o zásadní rozdíl proti původnímu projektu.
5. Nová tráva je skutečná geometrie: šest prohnutých stébel na trs, čtyři úseky podél stébla, čtyři varianty trsu. Čtvrtá varianta je nižší se širšími lístky. Má tmavší kořeny a světlejší konce, náhodnou orientaci, velikost a drobnou barevnou odchylku.
6. Trsy se rozmisťují podle šumové hustoty, ne pravidelně. U krajnice jsou kratší a řidší. MultiMesh je rozdělen na prostorové dávky po 4 m v X a po variantách kvůli cullingu. Tráva přijímá světlo, ale sama nevrhá stíny do kaskád; tím se omezuje cena jemné geometrie.
7. Pod trávou je mírně zvlněný pás povrchu s promíchanou barvou hlíny a zeleně. Tráva tedy nekončí čistou přímou hranicí na jednobarevné desce.

## Materiály a barevnost

Použít fyzikálně založený diffuse/specular a samostatnou drsnost pro jednotlivé povrchy. Výchozí shader pracuje v metrech se světovými souřadnicemi a procedurálním šumem, takže nevyžaduje dodatečné UV pro omítku a základní dřevo. Jemné nerovnosti normál počítá z derivací výšky. Nejde o fototextury ani kompletní Substance pipeline.

| Povrch | Referenční barva sRGB | Roughness | Metallic | Poznámka |
|---|---|---:|---:|---|
| Omítka | `#d8c7a3` | 0,78 | 0 | jemný šum, nenápadné znečištění u paty |
| Lemování | `#e7dcc5` | 0,78 | 0 | méně výrazné než bílá |
| Střecha | `#9c4d36` | 0,78 | 0 | zachovat varianty hi/dark |
| Dřevo | `#73513b` | 0,82 | 0 | směrová struktura, ne lesklý plast |
| Kámen/beton | `#88867c` | 0,78–0,95 | 0 | pro dlažbu upravit teplotu podle scény |
| Cihla | `#865642` | 0,78 | 0 | spáry `#a29b89` |
| Ocel/mosaz/chrom | původní barva | 0,27 | 0,8 | nepřevádět všechny kovy na stejnou barvu |
| Sklo | `#263d45` | 0,12 | 0,25 | stylizovaná neprůhledná aproximace, není to fyzikálně přesné sklo |
| Lak Škodovky | `#39736e` | 0,29 | 0,4 | stylizovaná aproximace laku, ne univerzální předpis pro PBR |
| Látka | původní | 0,9 | 0 | jemná struktura, žádné velké lesklé plochy |
| Kůže postavy | původní | 0,63 | 0 | zachovat obličej a vertex barvy |
| Vlasy | původní | 0,52 | 0 | bez obrysového druhého průchodu v laboratoři |
| Listí | `#386039` | 0,93 | 0 | zachovat oboustrannost listových ploch |

V továrně shaderů nastavovat shader **před** parametry. Cache materiálů rozlišuje také oboustrannou vegetaci. Vlastní albedo textura vyžaduje vlastní sampler; nevystačí samotná barva materiálu.

**Pozor na Godot import:** při načtení našeho materiálu `lab_needles_alpha` se `resource_name` změnil na `lab_needles` (importní přípona). Větve pro texturu jehličí proto hledají `needles` a ověřují `albedo_texture != null`; nevyžadují doslovné `needles_alpha`. Jinak dostanete bílé plné karty místo jehličí.

**Pozor na barvy trávy:** instance MultiMesh používají `.srgb_to_linear()`. Uniformy s deklarací `source_color` nechávají převod na Godotu. Nedělat obojí dvakrát. První pokusy s chybným zacházením s barvou byly příliš světlé nebo zelené.

## Denní osvětlení — výchozí pro náměstí

- Forward+ / Vulkan; ověřeno v Godotu 4.7.2 na serveru.
- Vlastní shader nebe, teplý horizont a chladnější vršek, decentní procedurální oblačnost.
- Ambient `AMBIENT_SOURCE_COLOR`, `#7c94ab`, energie 0,32. Odrazy pocházejí ze Sky a lokální ReflectionProbe.
- Tonemapping Filmic, exposure 1,0. Bez globálního zvýšení sytosti na 1,4 a bez CRT filtru přes celý obraz.
- Slunce: rotace stupně `(-21, -55, 0)`, barva `#ffe0ad`, energie 1,6, stíny zapnuté, `light_angular_distance = 0.8`, `shadow_blur = 1.5`.
- Směrové stíny: 4 kaskády, maximální vzdálenost 85 m v laboratorním profilu. Nejde o doporučení tuto vzdálenost slepě zvýšit v celé hře.
- Chladná výplň: rotace `(-40, 130, 0)`, barva `#9cc4d8`, energie 0,12, bez stínů.
- SSAO radius 0,65, intensity 1,15; SSIL intensity 0,65.
- Glow intensity 0,28, HDR threshold 1,3. Drobné lampy nejsou důvod k přepálení celé scény.
- Denní fog: barva `#adbac0`, density 0,0015, sky affect 0,2. Volumetrická mlha i SSR jsou v denním profilu vypnuté.
- ReflectionProbe: `UPDATE_ONCE`, box projection, stíny v zachycení, `max_distance = 65`. Obec má oblast `Vector3(30, 12, 24)` u `Vector3(1, 2, 0)`; náměstí potřebuje **vlastní** rozumně velké oblasti.

Statický prostor lze později připravit pro LightmapGI. Prototyp nemá zapečené GI a nepoužívá SDFGI. Nenazývat tento profil path tracingem nebo plně zapečeným osvětlením.

## Noční profil lesa — jen pro referenci

Ambient `#40516a`, energie 0,20. Měsíc rotace `(-40, -125, 0)`, barva `#8aafef`, energie 0,42; slabá chladná výplň 0,06. Fog density 0,004; volumetric fog density 0,006, albedo `#8aa5b6`, length 80. SSR je zapnuté a kombinuje se s lokální reflection probe. Mokrost silnice 0,97 v šumové masce; drsnost kaluží směřuje k 0,095, suché části zůstávají drsnější. Lokální teplé světlo lampy a fialové světlo dronu jsou skutečné OmniLight3D.

## Jak přenést styl na náměstí

1. Pro grafický prototyp pracovat z `testing-grafika-v2`; při integraci do hry zohlednit také novější změny v `testing-f2`, ne starou verzi `testing-testing`. Při psaní tohoto předání byla ověřena `origin/testing-f2` na `1968d92` s opravou klikání na objekty v editoru. Před navazující prací znovu zkontrolovat aktuální HEAD a rozpracované změny.
2. Zachovat skutečnou dispozici z `scripts/square.gd` a konstanty z `scripts/level.gd`. Náměstí mění pohyb na X/Z arénu; samotný boční krásný render neověří čitelnost při hře.
3. Použít existující `kulturni_dum.glb`, `uv.glb`, `obchodni_dum.glb`, paneláky, pytle a další již používané assety. Přesné názvy zkontrolovat proti `Square._buildings`, `_cover` a `_rocket`; nevymýšlet náhrady pro hlavní dominanty.
4. Zaoblit jen viditelné statické hrany a sjednotit materiály. Materiály dlažby a betonu mají být tlumenější než postavy. Jemné barevné variace dlaždic; ne pravidelná křiklavá šachovnice. Oděr a špína hlavně ve spárách, u obrub a pod sokly, ne šum přes vše.
5. Trávu sázet do zelených pásů, ostrůvků, květináčů a několika spár. Není to louka přes celou bojovou plochu. Vynechat vstupy, spawny, průchody kolem krytů a hlavní trasu ke dveřím.
6. Pro náměstí přepsat rozmisťování na polygonovou/2D masku. Laboratorní `grass()` přijímá obdélníkový rozsah a jeho poslední verze krátí porost u spodní hranice Z; to je příklad pro krajnici. **Nekopírovat doslova laboratorní světové Z ani masku krajnice na náměstí.**
7. Stejně upravit `verge.gdshader`: hranice 6,64–7,25 m je pevná pouze pro laboratorní ulici. Na náměstí ji nahradit lokální vzdáleností k okraji záhonu/obrubě nebo maskou. Výška kořenů musí odpovídat povrchu; tráva nesmí viset nad květináčem ani prorůstat obrubník.
8. Lokální odrazy přidat především pro kov pomníku, lak vozidel a sklo. Suché náměstí není zrcadlo. Nepouštět `UPDATE_ALWAYS` na více rozsáhlých probes bez měření.
9. Sloučit a instancovat statickou dekoraci podle materiálů, ale oddělit rozbitelné kryty, hlavy/končetiny, dveře a jiné pohyblivé nebo interaktivní části. Vegetaci nedávat dodatečné kolize, které změní navigaci.
10. Při integraci změnit `Art._restyle` nebo přidat explicitní materiálový profil; jen nasadit textury do GLB nestačí. Původní `Art.model()` může nové materiály opět přepsat toon shadery a odstranit požadovanou odezvu.

### Důležité kotvy stávajícího náměstí

`X0 = Level.SQ_X0`, `X1 = X0 + 76`; přední Z hranice 10, zadní -46. Čelní stěny kulturního/obchodního domu jsou přibližně na Z=-42; ÚV Z=-40. Kulturní dům má X=X0+13,5, ÚV X=X0+38, obchodní dům X=X0+62,5; pomník X=X0+38, Z=-21. Hodnoty ověřit v aktuálním zdroji, nebrat je jako povolení přepsat mezitím změněnou mapu.

Nehýbat `Square.COVER`, `SPAWNS`, dveřmi, ani pozicemi jejich colliderů pouze kvůli kompozici screenshotu. `Destructible` páruje vizuály a collidery; sloučení přes jejich hranice by rozbíjelo hratelnost. Po integraci znovu prověřit průchody a rebake navigace.

## Tráva — přesné parametry poslední iterace

- Šest stébel na trs; čtyři zakřivené segmenty; čtyři varianty. Základní výška v obci 0,23 m, v lese 0,29–0,31 m, dále náhodně škálovaná. Ne všechna místa mají tuto výšku.
- Poloviční šířka stébla 0,006–0,014 m; k tipu se zužuje. Varianta 3 má 42 % výšky a 2,4× šířku.
- Kořenový odstín 0,62 až tip 1,18 jako multiplikátor barvy. Instance mají malou příměs suché barvy `#8b824e` a odchylku jasu -0,025 až +0,06.
- FastNoiseLite seed 29418, frequency 0,65; hustota `clamp(0.76 + n*1.3, 0.18, 1.0)`.
- Provedená geometrie je statická. Nemá zatím animaci větru ani reakci na průchod; netvrdit opak. Případný vítr lze přidat jako volitelný vertex efekt s pevnou fází pro porovnávací rendery.
- Shader oboustranný, Lambert wrap, roughness 0,94, backlight 0,5× barva. Bez alpha blendu a bez listové textury: stébla jsou geometrie.
- MultiMesh rozdělit po 4m dlaždicích a variantách. Aktuální kód dělí pouze X, což ulici stačí; pro rozlehlou arénu rozdělit **X i Z**, např. klíčem `(floor(x/4), floor(z/4), varianta)`.
- Nepřidávat všem stéblům kaskádové stíny. Při vhodné vzdálenosti může pomoci levné ztmavení v půdním podkladu; při přiblížení nesmí vznikat výrazná černá skvrna pod každým trsem.

## Kamery, ověření a měření

Referenční boční kamera laboratoře: FOV 38°, pozice `(0, 3.2, 15.8)`, look-at `(0, 1.7, -3)`. Poslední posun cíle kamery z Y=2,6 na 1,7 odkryl více krajnice. Detail trávy: pozice `(-1.6,1.0,11.2)`, FOV 42°, look-at `(0,0.12,7.8)`. Širší varianta používá FOV 52° a pozici `(0,4.6,22)`.

Na náměstí dodat alespoň: boční vstupní záběr, skutečný arénový pohled (ve hře přibližně -54°), detail povrchů a záběr s více postavami a VFX. Držet stejnou kameru a rozlišení při skutečném A/B porovnání; nezaměňovat přiblížení kamery za kvalitnější model.

Laboratoř renderuje na interní viewport 1920 × 1080 přes `Window.CONTENT_SCALE_MODE_VIEWPORT`; velikost okna se může lišit. Bez tohoto nastavení desktop omezil výšku okna na 1011 px. Screenshot uložit přímo přes `get_viewport().get_texture().get_image().save_png()` po `RenderingServer.frame_post_draw`.

Změřeno na AMD Radeon RX 9060 XT, Godot 4.7.2 Forward+, 240 snímků, druhá polovina jako vzorek, vsync vypnuté:

| Poslední render | Draw calls | Primitives | Průměr delta process |
|---|---:|---:|---:|
| Obec, nová tráva v2 | 1041 | 1 096 915 | 3,60 ms |
| Les, nová tráva v2 | 400 | 775 980 | 5,46 ms |
| Detail trávy v2 | 1490 | 1 343 603 | 3,91 ms |

Tohle **není** GPU timestamp ani benchmark celé hry. Scéna nemá AI, fyziku hráče, herní vlny ani hudbu. Odvozená hodnota FPS by byla zavádějící. Budoucí session má měřit i reálnou hru s bojem a porovnat stejné podmínky.

Logy renderů končí upozorněním ovladače RADV a 7 uniklými Texture RID při ukončení. Základní headless kontrola uložených scén hlásila PASS, ale dummy renderer poté hlásil úniky při shutdownu. Není to důkaz běhu bez všech varování; neprezentovat výstup jako dokonale čistou sadu testů. Při další práci rozlišit skutečné runtime chyby od těchto ukončovacích hlášení.

## Reprodukce na serveru

```bash
cd /mnt/disk3/ai/projekty/richard/experiments/visual_lab
godot --headless --editor --import --path .
godot --path . res://village.tscn -- --out=/tmp/square-style-village.png
godot --path . res://forest.tscn -- --out=/tmp/square-style-forest.png
godot --path . res://village.tscn -- --grass-detail --out=/tmp/square-style-grass.png
```

Přes SSH byl nutný funkční DISPLAY a aktuální XAUTHORITY místního desktopu, `--display-driver x11 --disable-vsync`. Autentizační soubor má proměnlivý název; neopisovat jej jako stabilní cestu ani nepřidávat jeho obsah do Git. `--headless` používá dummy renderer a není náhradou za skutečné obrazové ověření.

Generátor přijímá `--save-scene` pro uložení kompletní editovatelné scény. `--out` ukládá vedle PNG také JSON s nastavením a měřením. Původní spuštění mechanik hry není pro tento test potřeba.

## Přejímka pro navazující session

- Ověřit skutečné renderované materiály po importu, nikoli jen Blender náhled.
- Zkontrolovat zachování vertex barev obličeje a původních rig pivotů.
- Kontrolovat směry normál, alpha scissor vegetace a nepřehánět lesk betonu.
- Výběr v editoru zachovat funkční; `testing-f2` již obsahuje pick-gizmo opravu. Nepřepsat ji starou verzí `Prop`/`NeighbourSpot`.
- Zachovat navigaci, zničitelnost krytů a spawny. Při čistě vizuálním prototypu je ani nemusíme spouštět, ale při integraci se musí prověřit.
- Nejprve jedna kvalitní část náměstí se skutečnými assety a arénovým pohledem, až potom celý prostor.
- Prototypové zdroje a původní assety jsou oddělené; nevracet změny jiných session. Při commitu vybírat konkrétní soubory.

## Referenční kód

Následující výpisy pocházejí ze skutečného prototypu po druhé iteraci trávy. Jsou vloženy kvůli předání přes samotný dokument. `lab.gd` je skript `extends Node3D`, používá `night: bool`, `rng: RandomNumberGenerator` se seedem 1984, `material_cache: Dictionary`, `environment: Environment`, `surface_shader = preload("res://surface.gdshader")`. Cesty při integraci změnit na nové skutečné umístění. Modely načítá přímo přes `PackedScene.instantiate()` a `restyle()`; obejití starého toon převodu je záměrné.

Kód rozmístění krajnice je referenční vzorek. Jeho absolutní souřadnice a obdélníkové masky nejsou připravenou implementací náměstí.

### surface.gdshader

```glsl
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.5,0.5,0.5,1.0);
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform int kind = 0; // 0 plaster, 1 wood, 2 roof, 3 road, 4 soil, 5 cloth, 6 smooth
uniform bool vertex_color = false;
uniform bool vertex_linearize = false;
uniform float variation = 0.06;
uniform float bump_strength = 0.12;
uniform float wetness = 0.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_power = 0.0;
varying vec3 world_pos;

float hash(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise3(vec3 p) {
    vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
    vec3 p=world_pos;
    float broad=noise3(p*1.3);
    float grain=noise3(p*65.0);
    float detail=grain;
    if(kind==1) detail=0.6*noise3(p*vec3(28.0,1.6,28.0))+0.4*sin(p.y*8.0+noise3(p*3.0)*7.0);
    if(kind==2) detail=0.6*noise3(p*15.0)+0.4*grain;
    if(kind==3) detail=0.55*noise3(p*30.0)+0.45*grain;
    if(kind==4) detail=0.65*noise3(p*10.0)+0.35*grain;
    if(kind==5) detail=0.5+0.18*sin(p.y*430.0)*sin(p.x*420.0)+0.25*grain;
    if(kind==6) detail=0.5;
    vec3 vc=vertex_color ? COLOR.rgb : vec3(1.0);
    if(vertex_linearize) vc=pow(vc,vec3(2.2));
    vec3 col=base_color.rgb*vc*(1.0+variation*(broad-0.5)*2.0+variation*(detail-0.5));
    // Subtle rain staining near the foot of masonry, at world scale.
    if(kind==0) col*=1.0-0.12*(1.0-smoothstep(0.2,0.65,p.y))*broad;
    float puddle=wetness*smoothstep(0.50,0.66,noise3(p*vec3(0.43,0.0,0.8)));
    ALBEDO=col*mix(1.0,0.65,puddle);
    ROUGHNESS=clamp(mix(rough+(grain-0.5)*0.10,0.095,puddle),0.06,1.0);
    METALLIC=metal;
    SPECULAR=0.5;
    EMISSION=emission_color*emission_power;
    float height=detail*0.006;
    vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
    vec3 r1=cross(dy,NORMAL), r2=cross(NORMAL,dx);
    float determinant=dot(dx,r1);
    vec3 gradient=(dFdx(height)*r1+dFdy(height)*r2)*sign(determinant)/max(abs(determinant),0.00001);
    NORMAL=normalize(NORMAL-gradient*bump_strength*(1.0-puddle));
}
```

### foliage.gdshader

```glsl
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform vec4 base_color : source_color = vec4(0.5,0.5,0.5,1.0);
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform int kind = 0; // 0 plaster, 1 wood, 2 roof, 3 road, 4 soil, 5 cloth, 6 smooth
uniform bool vertex_color = false;
uniform bool vertex_linearize = false;
uniform float variation = 0.06;
uniform float bump_strength = 0.12;
uniform float wetness = 0.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_power = 0.0;
uniform sampler2D foliage_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool alpha_leaves = false;
varying vec3 world_pos;

float hash(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise3(vec3 p) {
    vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
    vec3 p=world_pos;
    float broad=noise3(p*1.3);
    float grain=noise3(p*65.0);
    float detail=grain;
    if(kind==1) detail=0.6*noise3(p*vec3(28.0,1.6,28.0))+0.4*sin(p.y*8.0+noise3(p*3.0)*7.0);
    if(kind==2) detail=0.6*noise3(p*15.0)+0.4*grain;
    if(kind==3) detail=0.55*noise3(p*30.0)+0.45*grain;
    if(kind==4) detail=0.65*noise3(p*10.0)+0.35*grain;
    if(kind==5) detail=0.5+0.18*sin(p.y*430.0)*sin(p.x*420.0)+0.25*grain;
    if(kind==6) detail=0.5;
    vec3 vc=vertex_color ? COLOR.rgb : vec3(1.0);
    if(vertex_linearize) vc=pow(vc,vec3(2.2));
    vec3 col=base_color.rgb*vc*(1.0+variation*(broad-0.5)*2.0+variation*(detail-0.5));
    // Subtle rain staining near the foot of masonry, at world scale.
    if(kind==0) col*=1.0-0.12*(1.0-smoothstep(0.2,0.65,p.y))*broad;
    float puddle=wetness*smoothstep(0.50,0.66,noise3(p*vec3(0.43,0.0,0.8)));
    vec4 leaf = texture(foliage_tex,UV);
    ALBEDO=col*mix(1.0,0.65,puddle)*(alpha_leaves?leaf.rgb:vec3(1.0));
    ALPHA=alpha_leaves?leaf.a:1.0;
    ALPHA_SCISSOR_THRESHOLD=0.35;
    BACKLIGHT=ALBEDO*0.08;
    ROUGHNESS=clamp(mix(rough+(grain-0.5)*0.10,0.095,puddle),0.06,1.0);
    METALLIC=metal;
    SPECULAR=0.5;
    EMISSION=emission_color*emission_power;
    float height=detail*0.006;
    vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
    vec3 r1=cross(dy,NORMAL), r2=cross(NORMAL,dx);
    float determinant=dot(dx,r1);
    vec3 gradient=(dFdx(height)*r1+dFdy(height)*r2)*sign(determinant)/max(abs(determinant),0.00001);
    NORMAL=normalize(NORMAL-gradient*bump_strength*(1.0-puddle));
}
```

### grass.gdshader

```glsl
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
void fragment() {
    // Instance tint is linear; mesh color darkens the roots and warms the tips.
    ALBEDO=COLOR.rgb;
    ROUGHNESS=0.94;
    if (!FRONT_FACING) NORMAL=-NORMAL;
    BACKLIGHT=COLOR.rgb*0.5;
}
```

### verge.gdshader

```glsl
shader_type spatial;
uniform vec4 grass_color : source_color = vec4(.28,.34,.15,1.0);
uniform vec4 soil_color : source_color = vec4(.25,.22,.16,1.0);
varying vec3 pos;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;}
void fragment(){
    float n=noise2(pos.xz*1.3)*.7+noise2(pos.xz*3.9)*.3;
    float near_road=1.-smoothstep(6.64,7.25+noise2(vec2(pos.x*.8,0))*.3,pos.z);
    vec3 c=mix(grass_color.rgb,soil_color.rgb,clamp(near_road*.85+smoothstep(.48,.7,n)*.35,0.,1.));
    ALBEDO=c*(.88+noise2(pos.xz*50.)*.24);
    ROUGHNESS=.97;
}
```

### sky.gdshader

```glsl
shader_type sky;
uniform bool night = false;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void sky(){
    vec3 d=normalize(EYEDIR);
    float h=max(d.y,0.0);
    vec3 horizon=night?vec3(.075,.12,.20):vec3(.66,.37,.19);
    vec3 top=night?vec3(.006,.014,.035):vec3(.10,.23,.40);
    vec3 col=mix(horizon,top,smoothstep(0.0,.48,h));
    vec2 uv=d.xz/max(h+.13,.06);
    float n=noise2(uv*vec2(.65,2.4))*.65+noise2(uv*vec2(1.4,5.2))*.35;
    float cloud=smoothstep(.53,.75,n)*smoothstep(.005,.05,h);
    col=mix(col,night?vec3(.035,.06,.10):vec3(.73,.63,.49),cloud*.65);
    vec3 sd=normalize(vec3(-.5,.12,-1));
    float s=max(dot(d,sd),0.0);
    if(!night)col+=vec3(.85,.45,.16)*pow(s,24.0)*.3;
    else {
        float stars=step(.9988,hash(floor(d.xz*650.0/max(h+.6,.1))));
        col+=vec3(stars*.35)*smoothstep(.12,.55,h);
    }
    if(d.y<0.0)col=mix(col,night?vec3(.012,.018,.02):vec3(.12,.13,.10),smoothstep(0.0,.3,-d.y));
    COLOR=col;
}
```

### Továrna materiálů, načtení a přestylování modelu

```gdscript
func material(col: Color, r := 0.85, m := 0.0, kind := 0, vcol := false, linearize := false, emit := Color.BLACK, power := 0.0, foliage := false) -> ShaderMaterial:
	var key := str([col,r,m,kind,vcol,linearize,emit,power,foliage])
	if material_cache.has(key): return material_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://foliage.gdshader") if foliage else surface_shader
	mat.set_shader_parameter("base_color", col)
	mat.set_shader_parameter("rough", r)
	mat.set_shader_parameter("metal", m)
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("vertex_color", vcol)
	mat.set_shader_parameter("vertex_linearize", linearize)
	mat.set_shader_parameter("emission_color", Vector3(emit.r,emit.g,emit.b))
	mat.set_shader_parameter("emission_power", power)
	mat.set_shader_parameter("variation", 0.13 if kind in [1,3,4] else 0.055)
	mat.set_shader_parameter("bump_strength", 0.25 if kind in [0,2,3,4] else 0.07)
	material_cache[key] = mat
	return mat

func model(asset: String, pos: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
	var inst := (load("res://assets/"+asset+".glb") as PackedScene).instantiate() as Node3D
	inst.name = asset + "_" + str(get_child_count())
	add_child(inst)
	inst.position = pos
	inst.scale = Vector3.ONE*size
	inst.rotation.y = yaw
	restyle(inst, asset)
	if asset == "hero":
		var rest := inst.find_child("RestArm",true,false) as Node3D
		if rest: rest.hide()
	return inst

func restyle(node: Node, asset: String) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for surface in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(surface) as StandardMaterial3D
			if src == null: continue
			var label := src.resource_name.to_lower()
			var col := src.albedo_color
			var rough := 0.78
			var metal := 0.0
			var kind := 0
			var vcol := src.vertex_color_use_as_albedo or "vertex" in label
			var em := Color.BLACK
			var power := 0.0
			if src.emission_enabled:
				em = src.emission
				power = minf(src.emission_energy_multiplier, 2.0)
			if "wall" in label: col = Color("d8c7a3")
			elif "roof" in label:
				col = Color("9c4d36").lightened(0.10 if "hi" in label else 0.0).darkened(0.12 if "dark" in label else 0.0)
				kind = 2
			elif "wood" in label or "walnut" in label or "bark" in label:
				kind = 1
				rough = 0.82
				if "world" in label: col = Color("73513b").lightened(0.08 if "hi" in label else 0.0)
			elif "trim" in label: col = Color("e7dcc5")
			elif "stone" in label: col = Color("88867c")
			elif label == "hill": col = Color("6c817b")
			elif "brick" in label: col = Color("865642") if not "mortar" in label else Color("a29b89")
			elif "steel" in label or "brass" in label or "chrome" in label:
				rough = 0.27
				metal = 0.8
				kind = 6
			elif "glass" in label:
				col = Color("263d45")
				rough = 0.12
				metal = 0.25
				kind = 6
			elif "body_car" in label:
				col = Color("39736e")
				rough = 0.29
				metal = 0.4
				kind = 6
			elif "rubber" in label: rough = 0.95
			elif "leaf" in label or "foliage" in label or "needles" in label:
				rough = 0.93
				if "needles" not in label:
					col = Color("386039")
					vcol = false
			elif "jacket" in label or "denim" in label or "jeans" in label or "shirt" in label:
				kind = 5
				rough = 0.9
			elif "skin" in label or "ear_" in label:
				kind = 6
				rough = 0.63
			elif "hair" in label:
				kind = 6
				rough = 0.52
			if "signal" in label or "lens" in label:
				em = Color("c94aff")
				power = 2.5
			if "light" in label and asset in ["lamp","house_a","house_c","house_bungalow","panelak3"]:
				em = Color("ffc17d")
				power = 2.5 if night else 0.35
			var mat := material(col,rough,metal,kind,vcol,src.vertex_color_is_srgb,em,power,"leaf" in label or "foliage" in label or "needles" in label)
			if "needles" in label and src.albedo_texture != null:
				mat.set_shader_parameter("base_color",Color.WHITE)
				mat.set_shader_parameter("alpha_leaves",true)
				mat.set_shader_parameter("foliage_tex",src.albedo_texture)
			mi.set_surface_override_material(surface,mat)
	for child in node.get_children(): restyle(child,asset)
```

### Osvětlení a reflection probe

```gdscript
func build_lighting() -> void:
	environment = Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://sky.gdshader")
	sm.set_shader_parameter("night",night)
	sky.sky_material = sm
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("40516a") if night else Color("7c94ab")
	environment.ambient_light_energy = 0.20 if night else 0.32
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.65
	environment.ssao_intensity = 1.15
	environment.ssil_enabled = true
	environment.ssil_intensity = 0.65
	environment.glow_enabled = true
	environment.glow_intensity = 0.28
	environment.glow_hdr_threshold = 1.3
	environment.fog_enabled = true
	environment.fog_light_color = Color("41627b") if night else Color("adbac0")
	environment.fog_density = 0.004 if night else 0.0015
	environment.fog_sky_affect = 0.2
	environment.volumetric_fog_enabled = night
	environment.volumetric_fog_density = 0.006
	environment.volumetric_fog_albedo = Color("8aa5b6")
	environment.volumetric_fog_length = 80.0
	environment.ssr_enabled = night
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Moon" if night else "LateSun"
	sun.rotation_degrees = Vector3(-40,-125,0) if night else Vector3(-21,-55,0)
	sun.light_color = Color("8aafef") if night else Color("ffe0ad")
	sun.light_energy = 0.42 if night else 1.6
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.light_angular_distance = 0.8
	sun.directional_shadow_max_distance = 85
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.name = "CoolFill"
	fill.rotation_degrees = Vector3(-40,130,0)
	fill.light_color = Color("9cc4d8")
	fill.light_energy = 0.06 if night else 0.12
	add_child(fill)

func point_light(pos: Vector3, col: Color, energy: float, radius: float, shadows := false) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = col
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.4
	lamp.shadow_enabled = shadows
	lamp.light_size = 0.3
	add_child(lamp)

func probe(pos: Vector3, size: Vector3) -> void:
	var rp := ReflectionProbe.new()
	rp.position = pos
	rp.size = size
	rp.max_distance = 65.0
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.box_projection = true
	rp.enable_shadows = true
	add_child(rp)
```

### Podklad krajnice a geometrie trávy

```gdscript
func verge_height(x: float, z: float) -> float:
	return 0.008+0.017*sin(x*1.1+z*2.5)+0.009*sin(x*3.7-z*1.8)

func verge_ground(xrange: Vector2, zrange: Vector2, tint: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := int(ceil((xrange.y-xrange.x)/0.35))
	var nz := int(ceil((zrange.y-zrange.x)/0.3))
	for x in nx:
		for z in nz:
			var corners: Array[Vector3] = []
			for delta in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var px := lerpf(xrange.x,xrange.y,(x+delta.x)/nx)
				var pz := lerpf(zrange.x,zrange.y,(z+delta.y)/nz)
				corners.append(Vector3(px,verge_height(px,pz),pz))
			for i in [0,2,1,0,3,2]: st.add_vertex(corners[i])
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://verge.gdshader")
	mat.set_shader_parameter("grass_color",tint)
	mat.set_shader_parameter("soil_color",Color("514535") if not night else Color("30342d"))
	var mi := MeshInstance3D.new()
	mi.name = "IrregularSoilVerge"
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)

func grass_mesh(height: float, variant: int) -> ArrayMesh:
	var local := RandomNumberGenerator.new()
	local.seed = 8931+variant*713
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each tuft has six individual curved ribbons, not three upright triangles.
	for blade in 6:
		var angle := local.randf()*TAU
		var along := Vector3(cos(angle),0,sin(angle))
		var across := Vector3(-sin(angle),0,cos(angle))
		var base := along*local.randf_range(0.0,0.065)
		var tall := height*local.randf_range(0.62,1.3)
		var lean := along*tall*local.randf_range(0.25,0.9)
		var width := local.randf_range(0.006,0.014)
		if variant == 3:
			tall *= 0.42
			lean = along*height*local.randf_range(0.32,0.65)
			width *= 2.4
		for segment in 4:
			var points: Array[Vector3] = []
			var colors: Array[Color] = []
			for step in [segment,segment+1]:
				var t := float(step)/4.0
				var center := base+Vector3(0,tall*t,0)+lean*t*t
				var w := width*(1.0-t)*(0.75+sin(t*PI)*0.55)
				var shade := lerpf(0.62,1.18,smoothstep(0.0,1.0,t))
				var color := Color(shade*1.02,shade,shade*0.87)
				points.append(center-across*w)
				points.append(center+across*w)
				colors.append(color)
				colors.append(color)
			for i in [0,1,3,0,3,2]:
				st.set_color(colors[i])
				st.add_vertex(points[i])
	st.generate_normals()
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://grass.gdshader")
	mesh.surface_set_material(0,mat)
	return mesh

func grass(count: int, xrange: Vector2, zrange: Vector2, height: float, color: Color) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 29418
	noise.frequency = 0.65
	var buckets := {}
	var meshes: Array[ArrayMesh] = []
	for variant in 4: meshes.append(grass_mesh(height,variant))
	# Scatter by organic density patches and leave a ragged, shorter road edge.
	for i in count:
		var x := rng.randf_range(xrange.x,xrange.y)
		var z := rng.randf_range(zrange.x,zrange.y)
		var n := noise.get_noise_2d(x,z)
		var density := clampf(0.76+n*1.3,0.18,1.0)
		if rng.randf() > density: continue
		var edge := smoothstep(zrange.x,zrange.x+0.55+rng.randf()*0.28,z)
		var size := rng.randf_range(0.65,1.25)*(0.35+edge*0.65)*(0.8+n*0.45)
		var variant := rng.randi_range(0,3)
		var tile := int(floor(x/4.0))
		var key := Vector2i(tile,variant)
		if not buckets.has(key): buckets[key] = []
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*rng.randf_range(0.8,1.2),size,size))
		var y := verge_height(x,z) if z > 5.75 else 0.01
		var transform := Transform3D(basis,Vector3(x,y,z))
		var tint := color.lerp(Color("8b824e"),rng.randf()*0.22).lightened(rng.randf_range(-0.025,0.06)).srgb_to_linear()
		buckets[key].append([transform,tint])
	var cluster_count := 0
	for key in buckets:
		var items: Array = buckets[key]
		var mult := MultiMesh.new()
		mult.transform_format = MultiMesh.TRANSFORM_3D
		mult.use_colors = true
		mult.mesh = meshes[key.y]
		mult.instance_count = items.size()
		for i in items.size():
			mult.set_instance_transform(i,items[i][0])
			mult.set_instance_color(i,items[i][1])
		var mi := MultiMeshInstance3D.new()
		mi.name = "GrassTufts_%d_%d" % [key.x,key.y]
		mi.multimesh = mult
		# Fine blades receive light / shadows; avoid another cascade pass per blade.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		cluster_count += items.size()
	print("LAB_GRASS tufts=",cluster_count," blades=",cluster_count*6," culling_batches=",buckets.size())
```
