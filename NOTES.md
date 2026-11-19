# Poznámky k vývoji (nápady / TODO)

Stav: hotovo – úvod v domě, fázový systém, sousedé viditelní + bubliny + přebíjení, krytí s troskami, nové rozložení mapy, vstup do rodinných domů (větve intro-house → phases → neighbours). Zbývá doladit podle hraní.

## Chyby
- Za barikádami nejsou sousedé vidět; v oknech se objevují a mizí. Mají tam být vidět pořád.
- Při startu v logu: `Cannot get path of node as it is not in a scene tree` (`art.gd:114`, volá `level.gd:198` v `_dress_windows`).

## Sousedé
- Animace přebíjení lámací kulovnice.
- Pozice: okna, za barikádami, na střechách (podle fáze, viz níž).
- Nad hlavou textová bublina, kde volají na hrdinu, ať se jde schovat. Věty se losují náhodně (seznam níž).

### Věty pro bubliny
1. „Schovej se, ty blázne, zastřelí tě!"
2. „Běž do krytu, Franto, rychle!"
3. „Dolů! Dolů, říkám, ať tě nezasáhnou!"
4. „Do baráku, než tě sundají!"
5. „Lehni si za ty pytle, ty troubo!"
6. „Neblbni, nestůj tam jak tvrdej Y!"
7. „Pozor, nahoře je ten dron!"
8. „Zalez, já to tady jistím!"
9. „Za barikádu, honem, ať tě nemusím zachraňovat!"
10. „Sbal se do bezpečí, manželka ti už chystá oběd!"

## Časový průběh (fáze)
**První minuta**
- Sousedé jen v oknech.
- Žádné barikády v ulicích.
- V ulicích jen lampy, auta, lavičky (žádné bedny).
- Rozhlas hlásí občanům, ať stavějí barikády.

**Po 1. minutě**
- Sousedé i na střechách.
- Vyrostou barikády.
- Ulice se zaplní bednami a sutinami.

## Rodinné domy
- Hrdina může vejít do dveří; po 5 s se uzdraví.
- Do budoucna sem může patřit savepoint.

## Rozložení mapy (zleva doprava)
1. Rodinné domy vedle sebe (cca 10–15)
2. Paneláky
3. Samoobsluha
4. Kino
5. „Náměstí"
6. Tuzex
7. Hasičárna
8. Paneláky
9. Rodinné domy

## Krytí
- Střely dopadají do barikády, lítají trosky a prach.
- Hrdina ani sousedé v krytu nejsou zasaženi.

## Bubliny sousedů (upřesnění)
- Bublina se spawnuje přiblížením hráče a jen jednou na souseda.

## Úvod v domě (prodloužit)
- Hrdina se jmenuje Kája (Karel).
- Vypnout blikání v okně (nedává smysl).
- Kája vstane, slyší sirény. Popisek: jdi se podívat z okna.
- E u okna: pohled z okna (animace ulice s vetřelci).
- Hláška: takhle teda ne, žádní imperialističtí zřízenci nebudou útočit na nás.
- Popisek: najdi flintu.
- Přidat půdu jako 3. patro domu.
- Kája musí projít dům a zkoušet předměty. U každého humorná hláška, proč tam flinta být nemůže.
- Flinta je na půdě. Hláška: snad ji děda dobře vyčistil.
- Pak hra pokračuje jako dosud.

## Výstup z domu
- Animace otevření dveří.
- První soused: strejda Milan. Pohyb se pozastaví, kamera se přiblíží.
- Milan: „Kájo, schovej se, jsou tu Američani!!!"
- Kája: nikdo ho tu imperializovat nebude, jde na ÚV, ať mu řeknou, co dál.
- Hra pokračuje.

## Připomínky z hraní (kolo 2)
Hotovo ve větvi `polish` (všech 10 bodů). Modely: `tools/make_assets.py` jde pustit i jen pro vybrané: `flatpak run --filesystem=/home/deck/projekty org.blender.Blender -b --python /home/deck/projekty/village-invasion/tools/make_assets.py -- hero house_a`.
1. Ne všichni sousedé „mluví" – bublinu dostane jen část (cca 40 %).
2. Domy sousedů 2–3 patra vysoké (ne jednopatrové).
3. Část rodinných domů má na pozadí stromy/les, zbytek zůstane jako dosud (paneláky).
4. Náhodné chování sousedů: zbraň pistole / puška; míření pořád nahoru / pořád rovně / reaktivní (míří až při přiblížení nepřátel).
5. Sousedé se z oken vyklánějí (ne stojí v okně).
6. Kamera je moc „dole" – zvednout.
7. Větší mezery mezi rodinnými domy, doplnit živé ploty a zahrady.
8. Po vstupu do domu (uzdravení) zobrazit jednu z 10 hlášek („Tak pojď Kájo, nalijeme na to peroxid a bude to dobrý").
9. Barikády nevyskočí z ničeho: sousedé nosí „bordel" (kola, trámy, prkna, pletivo a dalších ~7 zahradních/kůlnových věcí) na místa barikád a vrší ho na sebe (animace).
10. Lepší modely hráče a sousedů: méně karikaturní, víc detailů.

## Postavy – pracovní poznámky (Kája a spol.)
Styl: „01 polorealistická 80s karikatura" (vymodelované, ne skládané z primitiv). Pracujeme na větvi `chars-01`.

**Pipeline**
- Generátory: `tools/charlib.py` (knihovna: loft, hlava `head2`, textura obličeje `face_texture`, sjednocení `union_remesh`, `Surface` pro usazení doplňků),
  `tools/kaja.py` (Kája v2 – hotový základ), `tools/make_characters.py` (ostatní postavy – STARÉ skládané řešení, ještě nepřepsané), `tools/make_cars.py` (auta – zatím špatná).
- Interaktivně přes běžící Blender s MCP addonem na tomto stroji (port 9876): `python3 tools/bsend.py skript.py`, náhledy přes `tools/bview.py` (workbench render).
  POZOR: v tom Blenderu je otevřená cizí scéna (video_maker) – pracovat jen ve scéně `KajaWork`, materiály s prefixem `kj_`, nikdy nemazat cizí data.
- Export do hry: `EXPORT=True` ve skriptu (viz /tmp/kexport3.py ve scratchpadu – složit znovu: `build_kaja()` + `mc.ONLY=set()` + `mc.finish(root, "hero")`).
- Textury látek jsou procedurální (`shaders/fabric.gdshader`, vzor se čte z názvu materiálu `pat|druh|barvy…`); obličej je malovaná textura `assets/textures/kaja_face.png`.

**Zásady, které fungují**
- Plochy se NEprolínají, když se překrývající kusy sjednotí (voxel remesh) do jedné sítě; pohyblivé části (LegL/LegR/ArmB/GunPivot) začínají uvnitř těla.
- Hrany materiálů řezat přesně v rovině (`cuts_z`) a vést po svislých stěnách – na vodorovných plochách se třepí.
- Doplňky (brýle, walkman, pásek, tkaničky) usazovat paprskem na skutečný povrch (`Surface.hit`), ne od oka.
- Obrys ve hře: tenký (`CHAR_OUTLINE`), drobné obličejové části bez obrysu.

**Kája – hotovo:** sjednocený svetr/krk, vymodelovaná hlava s malovaným obličejem, kudrnaté vlasy, brýle, sluchátka, walkman, pásek s přezkou, džíny sjednocené s teniskami, kratší dvouhlavňová flinta držená jako puška (podpůrná ruka = ArmB, viz `player.gd`).
**Kája – TODO:** prsty a pěsti, výraz obličeje (úsměv/mračení při střelbě), animace přebíjení, hlava zblízka trochu špičatá, odstín kůže `SKIN` v `tools/kaja.py`.
**Další na řadě:** Milan, tři sousedé, tři sousedky, vetřelci (stejný postup jako Kája); pak auta (zatím „hrozná" podle zadavatele).

## Úvod: telefon od Milana, dům v černotě, plynulý odchod na ulici (hotovo)
- Hra začíná titulní kartou „Lhota, 11. května 1984, 6:47“ (`story.begin()`), za ní `level.set_void(true)`: skryje se všechno kromě Kájova domu, nebe je černé,
  slunce vypnuté, světlo padá do domu šikmo přes okna (`Level._window_shafts()`). Siréna zatím mlčí.
- Probuzení je krátký film (`story._wake_up`, `_walk_to_phone`, vše bez hráče): kamera zblízka na postel, Kája spí v pyžamu (`Player.set_pajamas`, denní oblečení se vrací pod černou při odchodu), nad ním „Z z z“ a dýchající peřina. Zvoní telefon, Kája zabručí, odhodí peřinu, posadí se (tělo se otáčí kolem kyčle, `_bed_pose`), sklouzne z postele, jde přes kuchyň, po schodech nahoru a k telefonu a zvedne ho sám (`_answer_phone`). Enter/mezerník film přeskočí (`skip_cine`); `--skipcard` přeskočí titulní kartu při ladění. Video: `tools/record.sh out.mp4 50`.
- V domě zvoní telefon (`assets/audio/phone.wav`, `tools/make_audio.py phone`, pulzující světlo u telefonního stolku v chodbě nahoře). Kája se probudí a k telefonu dojde sám
  (`story.stage == "ring"` trvá celý film). Hovor (`story._answer_phone`): strýc Milan ho posílá k oknu v kuchyni, paní Nováková drží linku,
  během hovoru nabíhá siréna. Pak teprve funguje okno (`stage "wake"` → `"search"`), hledání flinty beze změny.
- Odchod (`story._exit_house`): dveře, Kája vykročí do tmy, v půlce kroku se obraz zešeří (`hud.fade_black`), `set_void(false)` + `swap_to_exterior(false)` pod černou a rozední se na ulici (vnitřek domu na ulici nikdy není vidět);
  na ulici proběhne krátká scéna s Milanem (`scripts/milan_scene.gd`, už jen „zamknu se doma, ať ti flinta pálí“; Enter/mezerník přeskočí). Žádný střih ani teleport: Kája
  jde rovnou dál po ulici (x ≈ 7 m).
- `--skipintro` void nepoužívá (svět zůstává). Testy: `godot --headless --path . -- --introtest` (celý úvod včetně telefonu) a `-- --exittest`.

## Dev
- `--skipintro --part3=les3 --pondshot[=pond|brook] --shot=out.png` vyfotí klády nad jezírkem nebo potokem.

## JZD – detaily a animace 
- Země: `shaders/farm_ground.gdshader` (bláto, sláma, koleje, kaluže). Oživení: `scripts/part2/zones/jzd_life.gd` (můry u lamp, blikající lampa, vlající vlajka `shaders/flag.gdshader`, kouř z komínu, maják na siláži, vrány co uletí, traktory na volnoběh, majáky mimozemšťanů se rozsvěcí v řetězci, sláma ve větru, mlha, pátrací světla na obzoru).
- Zařízení dvora: `jzd_props.gd` (dřevo, palety, konve na mléko, nástěnka, vodárna, sloupy elektrického vedení, sudy, hadice, kaluže/skvrny, plevel).
- Finále: `scripts/part2/jzd_finale_fx.gd` (příletová animace talíře, kolo světel, zvedací paprsek s jiskrami a kruhem na zemi, krávy se otáčejí, dopad s prachem, odlet s třesením kamery); štít a pulzování uzlů v `abduction_beam.gd`.
- Dev: `godot --path . -- --skipintro --part2=jzd --shot-x=1816 --shot-delay=3 --shot=out.png`.

## Rozlišení a texty na obrazovce (1920×1080)
- Projekt běží na 1920×1080, `window/stretch/mode=canvas_items`, `aspect=expand`; UI se kreslí v souřadnicích 1080p (panely HUD přes `Hud.K`, celoobrazovkové karty přes `Hud.K_FULL`).
- Každý řádek z `Game.say(text, s)` se v `Hud.show_caption` třídí: `Jméno: text` = dialog (bílá bublina se jménem mluvčího, dole uprostřed, max. 760 px), rozhlas / telefon / vysílačka / ÚV = tmavá bublina na stejném místě, vše ostatní (název zóny, vlna, uložení…) = malý tmavý pruh pod cílem nahoře. Nápověda (`show_hint`) je tyrkysový pruh pod dialogem (oba v jednom `VBoxContainer`, takže se nikdy nepřekrývají), cíl (`set_objective`) jantarový pruh nahoře, „C – krýt se“ malý čip vlevo dole.
- 3D bubliny nad hlavami (`npc.gd`, `crowd_person.gd`) jsou ambientní hlášky: menší a mírně průhledné.
- Dev: `--shot-ui` ukáže všechny druhy najednou (`--shot-ui-radio` místo dialogu rozhlas).

## Světlo u Káji (tma v poli, lese a JZD)
- `scripts/hero_light.gd` (`HeroLight`, dítě `Player`): baterka přidělaná na zbrani (SpotLight3D, míří podle zaměřovače, paprsek se ukáže v nočním oparu) a zapalovač jako alternativa (plamínek, mihotavé oranžové světlo). Světlo se plynule zapíná podle zóny (`DARKNESS`: pole 0.65, les 1.0, JZD 0.5) a ve dne/ve městě je vypnuté; stíny a tmu světa to nemění.
- Ovládání: L přepíná baterka/zapalovač, H zhasne/rozsvítí. Dev: `--hero-light=<0..1>` vynutí tmu v libovolné zóně, `--hero-lighter` začne se zapalovačem.
- První start Godotu po změně shaderů trvá kolem 100 s, screenshoty tomu dej čas (`timeout 400`).

## Dynamická světla (střely, zásahy, výbuchy)
- `scripts/light_fx.gd` (`LightFx`): vše bez stínů a s limitem počtu. Střela vetřelce nese vlastní pulzující `OmniLight3D` (max 3 střely se světlem najednou), zásah dá bílý záblesk v barvě střely + doznívající záři na stěně / zemi (`impact`), výstřel dá záblesk u hlavně (`muzzle` v `enemy.gd`), `Fx.explosion` nechá po sobě mihotavý oranžový žár (`ember`, ~1–1,5 s). Souběžně žije nejvýš 8 záblesků/žárů.
- JZD: bouřková lucerna u stodoly má skutečné světlo, které se s ní houpe a mihotá (`jzd_life.gd`). Les: tři slabě pulzující zelená světla jako světlušky kolem Káji (`part2_env.gd`, `_fireflies_step`).
- Tma světa, slunce ani stíny se nemění. Dev: `--shot-bolts-lane` (proud střel přes uličku, výbuchy; `--shot-boom` jen výbuchy; použij s `--god --hero-light=1 --shot-delay=6..8`).
- Střely vetřelců jako plazmový oheň (`scripts/plasma_fx.gd`, `shaders/plasma_bolt.gdshader`, `shaders/plasma_impact.gdshader`): střela je jediný billboard natažený po směru letu (žhavé bílé jádro, barevné tělo, záře, plamenná stopa s jiskrami, vše v shaderu, žádné částice). Mesh a materiál jsou sdílené, barva a směr jdou přes instance uniformy. Střely se recyklují (`Projectile.make()` bere z poolu, `_release()` místo `queue_free`; pool max 24), zásah bere z poolu 8 „splashů“ (záblesk + prstenec + 7 jisker) místo nového `CPUParticles3D` při každém zásahu. Světlo ponese max 3 střely najednou (dřív 5). Dev: `res://scenes/dev/plasma_lab.tscn -- --shot=out.png [--front] [--camx=2.4] [--delay=s]`, `-- --churn` zkouší pooling.

## Playtest 2026-11-09 (Rich)
- Hotovo (větev testing): plazmové střely se zabodávají do země/zdí/domů a nechávají ožehnutí (Projectile._scorch, HouseDamage); heavy max 2 živí a ne řada na jedné straně vlny; vetřelci vybíhají z bočních uliček (Enemy.emerge_from, Spawner._spawn_from_side_street, `--emergetest`); všichni holubi vzlétnou při výstřelu/zapu (Birds._on_noise).
- Poznamenáno na později: počet vetřelců je nevyvážený (rozladit TUNING ve Spawner / vlny v Arena).
- Otevřené: smrt vetřelců jako ragdoll už v kódu je (`--deathtest` OK, styl D); Rich ji v playtestu nezaznamenal – ověřit, v jaké situaci vetřelec padá bez ragdollu.
