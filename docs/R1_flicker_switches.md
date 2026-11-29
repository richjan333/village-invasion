# R1: diagnostika blikajících bodů

## VYŘEŠENO 2026-11-29 večer
Příčina: `shaders/ground_organic.gdshader` – `pow(COLOR.rgb, vec3(2.2))` s barvou vrcholu lehce pod 0 dával NaN; bloom ho rozmazal.
Oprava: `pow(max(COLOR.rgb, 0.0), 2.2)` a `ALBEDO = clamp(...)`. Měření `tools/blink_ab.sh ""`: pole 23 → 0 / 160 snímků, les 1 → 0, pole3 0.
Bisekce: `--hide-vis=Part2World` 0, `--hide-vis=FieldsTerrain` 12 (zbytek dělal ostatní terén se stejným shaderem).

## Nález 2026-11-29 (Claude): zdroj je bloom
Měření: `--write-movie` 300 snímků (30 fps), chůze po poli (`--start=fields --nospawn --god --perfprobe=walk --perf-walk=1`),
detektor „tyrkysová/černá tečka v bílé záři“ na snímcích 140–300 (`tools/blink_detect.py`, A/B běh `tools/blink_ab.sh <přepínač>`).
- Výchozí stav: **23 ze 160 snímků** má záblesk (na náhodném místě, jen 1 snímek).
- Beze změny (23): `--no-fx-beams`, `--no-fx-plasma-impact`, `--no-fx-bolts` (22), `--noambient`, `--nobirds`, `--noanimals`,
  `--hero-light=0`, `--nodust`, `--no-fx-ground-eye`, `--no-fx-ssr`.
- **`--no-fx-bloom`: 0 ze 160.** Záblesky vyrábí glow prostředí: jednotlivé pixely s extrémní nebo neplatnou (NaN/Inf) hodnotou v HDR,
  které glow rozmaže do bílého kruhu s ostře ohraničeným tyrkysovým/černým oválkem uprostřed (typický projev NaN).
- Další krok: najít materiál, který dává NaN/Inf (kandidáti: shader trávy/terénu polí – normalizace nulového vektoru, dělení nulou,
  `pow` záporného čísla; aditivní motes). Rychlá záplata: v `part2_env.gd` nastavit `glow_hdr_luminance_cap` / `glow_hdr_threshold`
  (NaN tím ale nezmizí) nebo glow pro pole vypnout – změní vzhled, chce kontrolní snímky.
- Sonda: `--blink-probe=<snímek>:<x>:<y>` (s `--write-movie`, obraz 1920×1080) vypíše objekty promítnuté do místa záblesku
  (`scripts/dev/blink_probe.gd`); v místech záblesků byla tráva polí a chmýří, ale vypnutí chmýří nepomohlo → jde o pixelový artefakt, ne objekt.

Příčina není prokázaná. Při porovnávání držet stejné místo, kameru a nastavení a měnit vždy jeden přepínač. Přidává se za `--`, například `godot --path . -- --skipintro --part2=forest --no-fx-static-fireflies`. Vypínače jsou diagnostické a neovlivňují zásahy ani chování střel; mohou dočasně skrýt jejich vizuální upozornění.

| Flag | Vypíná | Kde a omezení |
|---|---|---|
| `--no-fx-static-fireflies` | Dvě vrstvy pevných emisivních lesních krychliček. Generátor náhodných pozic zůstává zachován. | Les 2: route 1550–1726; les 3 opakovaně používá `forest_fill` od fyzického x 2244. Nejde o SparseFireflies. |
| `--no-fx-ssr` | Odrazy v obrazovém prostoru (SSR) v prostředí hry. | Zkusit u jezírka: hladina odráží les a blikání může vznikat v odrazech. |
| `--no-fx-bloom` | Postprocesní glow prostředí části 2/3. | Pole i les; testuje vznik bílého halo kolem jiného zdroje, nevypíná samotné zdroje. |
| `--no-fx-fires` | Požáry, jiskry, halo, kouř a jejich světla. Totéž co existující `--nofires`. | Pole x 1372 a 1500, les x 1660, les 3 x 2326; okolí každého ohně. Vypne také dekorativní ohořelý objekt. |
| `--no-fx-beams` | Hlídkující talíře, kužely, čočky a světelné události oblohy; totéž co `--nobeams`. | Pole, okraje lesa a další oblasti; letouny se v lese samotném neumisťují. |
| `--no-fx-ground-eye` | Pouze vizuální mesh oka pozemního nepřítele. | Kde se tento nepřítel objeví; oko není vidět bez příslušného nepřítele. |
| `--no-fx-bolts` | Billboardy plazmových střel. | Všude při střelbě; střela stále letí a zraňuje. Samostatné světlo vypíná další flag. |
| `--no-fx-bolt-light` | Pohyblivé OmniLight plazmových střel. | Všude při střelbě; samotná střela i billboard zůstávají. |
| `--no-fx-plasma-impact` | Billboard a částice dopadu plazmy. | Všude při zásahu; fyzika a poškození zůstávají, světlo dopadu je zvlášť. |
| `--no-fx-flash-lights` | Krátká světla z `LightFx` a `Fx.flash`, včetně záblesků výstřelů, dopadů a žhnutí výbuchů. | Všude při příslušné události; netlumí jejich ostatní vizuály ani poškození. |
| `--no-fx-burst` | Jednorázové částicové výbuchy `Fx.burst`. | Všude při příslušné události; ostatní části výbuchu zůstávají. |

## Kandidáti a limity statického rozboru

| Shoda / kandidát | Důkaz, čas a rozsah | Bez zásahu hráče / proti shodě |
|---|---|---|
| Vysoká pro les: pevné emisivní krychličky | `scripts/part2/zones/detail_pass.gd:500`, `:753`; pevné krychle 0,03–0,035 m v 0,4–2,6 m nad terénem; les 2 a les 3 (`scripts/part3/zones/p3_details.gd:77`). | Ano; vlastní pulz nemají. Bílé halo a blikání z rasterizace/bloome je **hypotéza**; pole kolem 1450 nevysvětlují. |
| Vysoká jako mechanismus, ne zdroj: bloom | `scripts/part2/part2_env.gd:214`; HDR glow v poli a lese. | Ano; nemá vlastní barevný střed ani časovou animaci. Třpyt podpixelové geometrie je hypotéza. |
| Střední: oheň/žhavé částice | `scripts/fires.gd:66`, `:73`, `:74`, `:78`, `:564`; `shaders/fire_flame.gdshader:50`, `:64`, `:68`: plamen, halo a jiskry, sin 17 rad/s; aktivace 40 m. | Ano. Jsou poblíž uvedených x, částice se pohybují a barvy jsou teplé; nesedí všechny body. |
| Střední: hlídkové čočky a světlice | `scripts/beams.gd:19`, `:105`, `:369`, `:442`, `:491`; `shaders/beam_glow.gdshader:30`: billboard s halo, 9/17 rad/s u světlice. | Ano; čočky a světlice se pohybují, v lesní zóně nejsou patrolní sloty (`beams.gd:372`), takže nevysvětlují celé pozorování. |
| Slabší: oko pozemního nepřítele | `scripts/part2/enemies/ground_enemy.gd:32`, `:159`, `:170`; původně 24 rad/s (~3,82 Hz) ve stavu tell, nyní 8 rad/s (~1,27 Hz). Podle místa výskytu nepřítele. | Jen při přítomnosti nepřítele; naměřená prázdná skupina enemy je proti této hypotéze. |
| Slabší: plazmová střela | `scripts/projectile.gd:43`, `:65`, `:85`; `shaders/plasma_bolt.gdshader:46`: barevný billboard, halo, 17/31 rad/s; každé místo při střelbě. | Může střílet NPC bez hráče; střela se pohybuje a žije max. 4 s. Pool je po uvolnění skryt a odpojen, není důkaz zapomenuté střely. |
| Slabší: plazmové dopady | `scripts/plasma_fx.gd:90`, `:125`, `:145`, `:161`; `shaders/plasma_impact.gdshader:35`: barevný billboard a částice, život 0,4 s × velikost. | Při zásahu i bez hráče; pool začíná skrytý a po vypršení se skrývá. Opakovaný pevný bod bez střelby nevysvětluje. |
| Slabší: světla střel a výbuchů | `scripts/light_fx.gd:22`, `:32`, `:49`, `:63`; `scripts/projectile.gd:92`: světlo střely 22/37 rad/s, ember kroky cca 0,07 s, omezená životnost. | Mohou vzniknout při autonomním boji; OmniLight samo nekreslí bod ve vzduchu, pouze osvětluje geometrii. |
| Slabší: částice Fx | `scripts/fx.gd:16`, `:27`, `:41`: šestiboké částice, život obvykle pod sekundou a pohyb. | Autonomní boj je může vyvolat; neodpovídají dlouhodobě pevnému místu. |
| Lokální průmysl: majáky | `scripts/part2/zones/mech_life.gd:269`, `:294`, `:299`; `shaders/mech_glow.gdshader:28`: pevný billboard a halo, oranžový maják a červená světla komínů 0,7 Hz. | Ano; průmyslová oblast x 1171–1322 a komíny, nikoli les; barvy nesedí. |
| Lokální JZD: lampy a finále | `scripts/part2/zones/jzd_life.gd:294`, `:307`, `:313`, `:316`; `scripts/part2/jzd_finale_fx.gd:98`, `:191`, `:251`: žárovka až 17 Hz, částice zdvihu 2,6 s, světla lodi. | Žárovka ano; finále jen během děje, částice letí. Nevysvětluje pole a les. |
| Slabá: Ambient | `scripts/ambient.gd:954`, `:1051`, `:1140`; `shaders/ambient_glow.gdshader:44`, `:88`: pevné ohně 7,3/11/13 rad/s a krátké náhodné exploze na pozadí. | Ano, ale pozadí první části, teplé ohně nebo pohyblivé kužely; nemají požadovaný vícebarevný střed. Existuje `--noambient`. |
| Slabá: stopa a značka cíle | `scripts/part2/part2_evidence.gd:48`, `:61`, `:100`: světlo 2,2 rad/s a zlatý otazník 2,6/4 rad/s; polohy stop podle zóny. | Ano, než je stopa sebraná; světlo samo není bod a značka má tvar otazníku. |
| Slabá: zvířata a hrdinovo světlo | `scripts/animals.gd:325`, `:379`; `shaders/animals.gdshader:22`: svítící oči sovy bez pulzu; `scripts/hero_light.gd:98`, `:133`: plamen 23/41 rad/s. | Sova ano v lese, ale oči patří modelu; hrdinovo světlo sleduje hráče. |
| Slabá: únosový uzel / finále | `scripts/part2/abduction_beam.gd:199`, `:236`, `:251`: štít 5/23 rad/s a jádro; `scripts/part2/jzd_finale_fx.gd:98`, `:120`, `:191`: částice jen při únosu. | Vázáno na konkrétní scénu a fázi; paprsek/štít nejsou malé volné pevné body napříč zónami. |
| Slabá: scénický střelec, gag, nebe | `scripts/part2/actors/stage_shooter.gd:127`, `:147`: prstenec sleduje cíl; `scripts/part2/actors/stage_actor.gd:154`, `scripts/chase_gag.gd:245`: billboardové texty; `scripts/sky_life.gd:81`: krátké osvětlení nebe. | Vázáno na cíl/děj nebo jde o plošné osvětlení, nikoli trvale pevný barevný bod. |
| Vyloučeno již konfigurací | `scripts/part2/part2_env.gd:28`, `:364`: SparseFireflies jsou vypnuté konstantou. `scripts/part2/zones/fields_details.gd:69`: světlo paprsku má konstantní emisi; `scripts/part2/zones/fields_motion.gd:31` pomalu pohybuje traktorem. | První efekt nevzniká; ostatní nesedí rychlým pulzem. Prach, enemy, FieldsDepthB, scatter, objemovou mlhu a trávu již vyloučil playtest. |

Pro les začít `--no-fx-static-fireflies`, pro pole i les zopakovat s `--no-fx-bloom`, potom `--no-fx-fires` a `--no-fx-beams`. Zmizí-li jen halo po vypnutí bloomu, je nutné dále hledat jeho zdroj. Vypnutí jednotlivých efektů samo o sobě nedokazuje, že jde o jedinou příčinu.

## Vlnitý terén

`--no-fix-scatter-flats` vrátí původní ploché skvrny, kaluže a koleje GroundScatter na přírodním terénu. Standardně jsou odstraněny: jejich pevná výška nebo výška jen ve středu protíná vlnitý povrch; cestu dále vykresluje shader terénu. Rovné plochy se nemění. Jde o prokázaný geometrický průnik, nikoli dosud potvrzenou jedinou příčinu pozorovaného blikání; porovnejte stejné místo za běhu.
