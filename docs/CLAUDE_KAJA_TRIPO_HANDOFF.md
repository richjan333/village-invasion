# Předání Claudovi: Kája z Tripo integrovaný do hry

Datum: 2026-10-19. Projekt: `/mnt/disk3/ai/projekty/richard`, host `server`.
Větev při předání: `testing-testing`, výchozí HEAD `7e6a54f`.

## Zadání a výsledek

Uživatel chtěl nahradit nedostatečný model hrdiny podle obrázkového listu
`docs/reference/kaja_target_rifle.webp`. Schválil vzhled nového Káji a poté opravu rukou.
Následně požádal o integraci do skutečné hry a toto předání.

Nový Kája je výchozí model skutečného `Player` přes `Art.model("hero")`.
Nejde jen o galerii nebo ukázkovou scénu. Hlavní hra, úvodní příběh a druhá část
používají stejného hráče a stejnou cestu načtení. Původní `assets/models/hero.glb`
se nepřepisoval: stále dodává původní zbraně a umožňuje vývojové porovnání.

## Soubory

| Soubor | Úloha |
|---|---|
| `scripts/art.gd` | Výchozí načtení nového Káji, zachování jeho PBR materiálu |
| `scripts/visual/kaja_tripo.gd` | Adaptér starých ovládacích uzlů na novou kostru, IK paží a úchop prstů |
| `assets/tripo/kaja_rig.glb` | Normalizovaný texturovaný model s kostrou |
| `assets/tripo/kaja_rig_Color_*.jpg` | Albedo extrahované importem Godotu |
| `assets/tripo/kaja_rig_NormalGL_*.png` | Normálová mapa |
| `assets/tripo/kaja_rig_ORM_*.jpg` | PBR kanály |
| `assets/tripo/provenance.json` | ID úloh, spotřeba kreditů a hash GLB |
| `shaders/visual/tripo_character.gdshader` | PBR textury a kompatibilní zásahové bliknutí |
| `tools/prepare_kaja_tripo.py` | Reprodukovatelná normalizace a export přes Blender |
| `scripts/tests/kaja_tripo_test.gd`, `scenes/tests/kaja_tripo_test.tscn` | Test kostry, úchopů a zbraní; statické náhledy |
| `scripts/tests/kaja_animation_preview.gd`, `scenes/tests/kaja_animation_preview.tscn` | Deterministický pohyblivý náhled přes skutečný Player a fyziku |
| `docs/TRIPO_KAJA.md` | Podrobnosti generování, integrace a příkazy |
| `README.md` | Informace o nové výchozí postavě |

Model má 17 116 trojúhelníků, jeden skinned mesh, 37 kostí a výšku 1,80 m.
`preload` propojuje `Art` → adaptér → PackedScene a shader, takže závislosti nejsou
odkázané jen na náhodné načtení přes textový řetězec při běhu. Skutečný export
spustitelné hry nebyl prováděn; projekt nemá `export_presets.cfg`.

## Jak zapojení funguje

1. `Player._build_body()` zavolá `Art.model("hero")` jako dosud.
2. Adaptér odstraní původní geometrii těla a rukou pouze z načtené runtime instance.
3. Zachová `LegL`, `LegR`, `ArmB`, `GunPivot/WeaponSocket`, flintu a ovládání karabiny.
4. Přidá `TripoBody` a uzel `TripoPose`; metadata `tripo_character` identifikují náhradu.
5. Nohy a kolena nadále řídí původní `Locomotion` a `Rig`. Pomocné KneeControl
   kostry převádějí existující řízení kolen na novou kostru, bez změny fyziky hráče.
6. Paže řeší dvoučlánkové IK; dlaně mají samostatné úplné orientace pro spoušťový
   a podpůrný úchop. Prsty a palce se sevřou a v civilním režimu se vrátí do bind pózy.
7. Shader zachovává albedo, normály a správné G/B kanály roughness/metallic map.
   Podporuje `flash`, takže funguje stávající zásahová odezva.

`--legacy-hero` je pouze vývojové porovnání se starým tělem. Bez tohoto přepínače
se nový model načítá automaticky, není nutná speciální testovací scéna ani CLI příznak.

## Co neopakovat: opravené chyby

- Godot `get/set_bone_pose_rotation` pracuje s lokální rotací včetně bind pózy.
  Nastavit všechny rotace na `Quaternion.IDENTITY` deformuje model (např. posed místo stání).
  Pózy se obnovují z lokálního rest transformu a teprve pak násobí animací.
- Tripo i přes požadavek `spec=mixamo` vrátilo názvy `tripo::…`. Godot je importuje
  jako `tripo__…`. Adaptér rozpoznává oba způsoby a běžné humanoidní názvy.
- Obě dlaně nesmějí používat jednu orientaci; pouhé namíření prstů neurčuje roll zápěstí.
  Lokty potřebují stranově odlišná pole, jinak se paže zanoří do trupu.
- Úchopy a poloha zbraně respektují délku paží. Test kontroluje vzdálenost zápěstí
  od cíle do 15 mm pro flintu, míření i karabinu.
- Tripo nastavuje metallic faktor společně s texturou. Ignorování jejího B kanálu
  dělá kovovou i kůži a bundu. Zachovat násobení faktoru mapou.
- Neaplikovat původní silný obrys na celý nový mesh: poškozuje čitelnost vlasů a obličeje.
- Nepřegenerovávat bez rozmyslu `hero.glb` starými nástroji: stále obsahuje zbraně,
  pojmenované ovládací uzly a rozhraní, na kterém adaptér stojí.

## Skutečný stav animací

| Pohyb | Stav |
|---|---|
| Klid, chůze/běh, kolena, pružení těla | Fungují přes původní Locomotion na nové kostře |
| Skok | Funguje fyzický odraz, póza ve vzduchu a dopad; ověřeno v testu |
| Civilní postoj/chůze | Obě paže zachované, prsty uvolněné, paže se pohybují |
| Míření, zpětný ráz, přepínání zbraní | Napojené přes stávající Player a GunPivot |
| Otočka | Dosavadní zúžení a zrcadlení přes `_turn_facing`; nikoli nový prostorový obrat |
| Přebití flinty | Dosavadní sklopení zbraně; žádné nové ruční vložení nábojů |
| Přebití karabiny | Sklopení a pohyb zásobníku; žádná úplná manipulace rukou |

Plná prostorová otočka a skutečné ruční přebíjení jsou další práce, nikoli hotové
funkce. Uživatel je zatím pouze viděl v ukázce současného stavu. Při dopracování
zachovat správný úchop při přechodu zpět do míření a nepřepisovat herní časování
zbraní jen kvůli vizuální animaci.

## Spuštění a cílené ověření

```bash
cd /mnt/disk3/ai/projekty/richard
# Normální hra včetně úvodu:
godot --path .
# Přímo na ulici:
godot --path . -- --skipintro
# Kontrola modelu a úchopů:
godot --headless --path . scenes/tests/kaja_tripo_test.tscn -- --nohighlight
# Krátký test skutečné chůze, skoku, dopadu a přebíjení:
godot --headless --fixed-fps 30 --path . scenes/tests/kaja_animation_preview.tscn -- --nohighlight
# Obrazové náhledy ze tří stran a další pózy:
godot --path . --disable-vsync scenes/tests/kaja_tripo_test.tscn -- \
  --shotdir=/mnt/disk3/ai/projekty/richard/work/tripo-kaja/hands-fix
# Video:
godot --path . --disable-vsync --fixed-fps 30 \
  --write-movie work/tripo-kaja/animations.avi scenes/tests/kaja_animation_preview.tscn
# Porovnání:
godot --path . -- --skipintro --legacy-hero
```

`--disable-vsync` je na této remote session důležité pro rychlost záznamu videa:
bez něj renderování okna běželo přibližně 1 snímek/s, s ním se klip dokončil běžně.
Headless testy používají `--nohighlight`: dummy renderer nevrací výchozí hodnotu
šířky původního outline shaderu, kterou očekává nezměněný `HeroHighlight`.

## Ověření a logy

- `work/tripo-kaja/integrated-model-test.log`: PASS včetně dosahu úchopů, sevření a uvolnění prstů.
- `work/tripo-kaja/animation-test.log`: PASS, skutečný skok cca 0,795 m a dopad na podlahu.
- `work/tripo-kaja/animation-smooth.log`: PASS; 361 snímků, 30 FPS, cca 12 s.
- `work/tripo-kaja/integrated-part2.log`: PART2TEST OK.
- `work/tripo-kaja/integrated-intro.log`: INTROTEST PASS (probuzení, telefon, hledání, půda, zbraň a odchod z domu).
- `work/tripo-kaja/integrated-game.png`: skutečná hlavní hra s HUDem a novým Kájou na 120 m.
- `git diff --check`: bez chyb při kontrole.

Dřívější `--selftest --nohighlight` hlásí PASS, ale obsahuje i chyby
`Enemy._start_ragdoll` (`rp_node`, `linear_velocity`) a cleanup warnings dummy rendereru.
Kontrolní běh `work/tripo-kaja/selftest-legacy.log` je reprodukuje i se starým modelem.
Nepovažovat je za čistý log ani je automaticky připisovat tomuto modelu.

## Generování, náklady a podklady

Tripo: T-póza Seedream v5 (5 kreditů), model P1 detailed PBR (60), kontrola (0),
humanoidní rig v2 (25). Celkem 90 kreditů; poslední ověřený zůstatek 910.
Oprava rukou, animované náhledy a integrace byly lokální, bez dalších placených úloh.
ID úloh a přesné soubory jsou v `docs/TRIPO_KAJA.md` a `assets/tripo/provenance.json`.
Stažené originály: `work/tripo-kaja/tpose/`, `model/`, `rig/`.
Příprava normalizovaného GLB: `tools/prepare_kaja_tripo.py` (Blender background).
Neposílat generování znovu jen kvůli ověření; hotové artefakty už jsou stažené.
Do verzování ani předání nepatří obsah API klíče nebo jiné tokeny.

## Stav repozitáře a prostředí

Po dokončení integrace uživatel výslovně vyžádal commit a push na stávající
větev `testing-testing`. Toto předání je součástí samostatného commitu s Tripo
modely, adaptérem, shaderem, testy, referenčním obrázkem a dokumentací.
Přesný hash ověřit přes `git log`; nepatří sem tokeny, lokální konfigurace `.tripo/`,
pracovní adresář `work/` ani ostatní nesouvisející untracked soubory.

Větev před tímto commitem obsahovala 97 starších lokálních commitů nad vzdálenou
větví; běžný push publikuje také tuto existující historii. Původně rozpracované
cizí změny již mezitím zachytil starší commit `939eb04`. Zbývající cizí soubory
neodstraňovat, neprovádět reset/clean a nepřidávat je automaticky do dalších commitů.

Uživatel během práce přešel z herního PC na remote SSH. Přiložená původní cesta
`/home/deck/Downloads/…` na serveru neexistovala; totožný obrázek je v projektu.
Uživatel odkazoval na LLM wiki ve hře, v této pracovní kopii nebyla nalezena.
Pro pokračování vycházet z tohoto předání a skutečných souborů; dostupnost externí
paměti mezi sezeními nepředpokládat.
