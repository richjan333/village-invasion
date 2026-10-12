# Side-cast: pět iterací pro deset postav (RDJ-18, RDJ-23)

Každá postava prošla přesně pěti iteracemi (audit, proporce, kostým a barvy, obličej a čitelnost, polish). Po každé iteraci proběhl render (front, profile, game) do scratch adresáře. Každý modul definuje `ITERATIONS = [it1..it5]` s reálnými úpravami sceny. Pro každou postavu je jeden commit obsahující `tools/side_cast/<name>.py` a `assets/models/<name>.glb` (Milan: `tools/side_cast/milan.py`).

Před/po renders jsou v `docs/side_cast_renders/<name>/`:
- `00_base_front.png`, `00_base_game.png` = stav před úpravou (baseline d6e0850)
- `05_front.png`, `05_game.png` = stav po pěti iteracích

## Přehled commitů

| Postava | Commit | Trojúhelníky (před → po) |
|---|---|---|
| milan | 580e40f | 35404 → 35202 |
| villager_cap | ceef832 | 32598 → 32358 |
| villager_scarf | 1074333 | 34610 → 34530 |
| villager_old | 085d84d | 36950 → 36916 |
| villager_m3 | f51a510 | 39508 → 35472 |
| villager_f2 | b59f6da | 36950 → 32566 |
| villager_f3 | e075987 | 36974 → 32720 |
| runner | cf018eb | 38804 → 39044 |
| heavy | b80aaa3 | 39640 → 39664 |
| drone | 103edfc | 32596 → 32820 |

## Iterace po postavách

### milan (580e40f)
1. Audit: duplicitní most nosu (`Nose_bridge.001`) se stejnými hranicemi; hlava 0,45 m z 1,75 m (asi 1:3,9), ramenní sedla přečnívají, obočí jako dvě pásky.
2. Proporce: hlava zmenšena na 0,84× kolem krku; hem kabátu zvednut o ~0,12 m, aby byly nohy čitelnější.
3. Kostým: tvíd tmavší hnědý (#5e4229), kalhoty uhelné, košile smetanová, baret tmavě zelený s odznakem, řetízek hodinek.
4. Obličej: vnitřní konce obočí zvednuty (laskavější, méně zamračený výraz), ústa růžová s mírným úsměvem.
5. Polish: sloučeno 871 zdvojených vrcholů, přepočet normál.

Pozn.: v průběhu kontroly se po iteraci 2 rozpadly rukávy od ramen a obočí z iterace 4 působilo zamračeně; obě chyby jsou v commitované verzi opravené. Render `milan/05_front.png` je vygenerován z přesně toho GLB, který je v repozitáři (bajtově shodné).

### villager_cap (ceef832)
1. Audit: tři značkové pruhy na rukávech, podpůrná ruka visí mimo tělo na y −0,42.
2. Proporce: podpůrná ruka přestavěna jako svěšená paže u vnější strany stehna, boule a plovoucí ruka odstraněny.
3. Kostým: tři pruhy nahrazeny jednou ochrovou lemovkou (kroužek kolem rukávu a pás na předloktí), tracksuit světlejší modř.
4. Obličej: ústa růžová s mírným úsměvem, vlasy a obočí světleji hnědé.
5. Polish: sloučení zdvojených vrcholů a přepočet normál.

### villager_scarf (1074333)
1. Audit: rameno vyčnívá do y 0,47, ruka přechází přes tělo na y −0,41, šaty jen na levé noze.
2. Proporce: podpůrná paže přestavěna podél boku, přechod přes tělo a plovoucí ruka odstraněny.
3. Kostým: šaty z výrazné růže na tlumenou stará růži (#a4606b), zástěra a lemy krémové (#e0d0ae).
4. Obličej: vnitřní konce obočí zvednuty (méně přísný výraz).
5. Polish: sloučení a přepočet normál.

### villager_old (085d84d)
1. Audit: paže vyčnívají na y ±0,49, ramena jako polštáře; hůl, dýmka a brýle v pořádku.
2. Proporce: paže zúženy na 0,85 a ramena přitažena o 0,05 m dovnitř (váha podle výšky).
3. Kostým: kardigán tabákově hnědý (#7d5a32), košile šalvějově zelená světlejší (#8a9a7e).
4. Obličej: zornice o čtvrtinu větší (škálování od středu vertexů, ne od počátku objektu).
5. Polish: sloučení a přepočet normál.

### villager_m3 (f51a510)
1. Audit: rameno vyčnívá do y 0,43, ruka na −Y straně přes stehno; tři pruhy na rukávech (800 polygonů) odstraněny.
2. Proporce: podpůrná paže svěšená podél boku, rameno v obrysu trupu, ruka navazuje na rukáv (zápěstí 0,64 m); přechod přes stehno a plovoucí ruka odstraněny.
3. Kostým: místo pruhů jedna červená lemovka (#9c2a22) na obou rukávech.
4. Obličej: ústa tmavě růžová (#7a3b3a) místo ořechové, obočí zploštěno na 70 % výšky.
5. Polish: sloučení 1100 zdvojených vrcholů.

Pozn.: v první verzi iterace 2 byla ruka 0,06 m pod rukávem (viditelná mezera). Po opravě je ruka na z 0,58 a navazuje na rukáv; render po iteraci 5 je v `villager_m3/05_front.png`.

### villager_f2 (b59f6da)
1. Audit: podpůrná paže zvednutá do z 1,20 a vyboulená na +Y (0,45), ruka s manžetou přechází přes stehno na y −0,39.
2. Proporce: podpůrná paže svěšená podél boku na y 0,38 (u okraje sukně), boule a přechod přes stehno odstraněny.
3. Kostým: šerpa a mašle z tmavě růžové na tyrkysovou (#4a7a78), manžety a límec krémové (#efe4cc).
4. Obličej: rty teplejší (#a84f56) s mírným úsměvem, vnitřní konce obočí mírně zvednuty.
5. Polish: sloučení 807 zdvojených vrcholů.

Pozn.: manžeta a ruka jsou na renderu malé a světlá manžeta působí na pozadí trochu odděleně. Je to kandidát na další úpravu.

### villager_f3 (e075987)
1. Audit: podpůrný rukáv vyboulený na y 0,39 v úrovni ramene, ruka s navy manžetou přes boky na y −0,34; pruhy svetru jsou geometrie trupu.
2. Proporce: podpůrná paže svěšená podél boku na y 0,33, boule a přechod přes boky odstraněny.
3. Kostým: svetrové pruhy přeneseny na nový rukáv jako navy kroužky (2 nahoře, 2 na předloktí); doplňky a sponky malinové (#c23b5a).
4. Obličej: rty teplejší (#b35a5a) s mírným úsměvem, zornice o 20 % větší.
5. Polish: sloučení 1295 zdvojených vrcholů.

### runner (cf018eb)
1. Audit: tělo široké (y ±0,33), ocas 1,06 m; "cyan" materiál žláz a úst je ve skutečnosti jantarový (1,0/0,6/0,02); oči nečitelné.
2. Proporce: tělo zúženo o 12 % na šířku, ocas zkrácen o čtvrtinu.
3. Kostým: žlázy a záře skutečně azurová (#34d8e6), chitin tmavší (#3d0a10).
4. Obličej: dvě azurové oční žlázy na čele hlavy (původně výš, upraveno níž, na x 0,62, z 1,45).
5. Polish: sloučení 84 zdvojených vrcholů; počet trojúhelníků se nezměnil (39044).

### heavy (b80aaa3)
1. Audit: kanón na levé paži přes 1,07 m; pancíř "alien_plate_edge" stejný jako tělo; hlava bez výrazu.
2. Proporce: kanón zkrácen o 20 % (hlaveň 1,07 → 0,86 m).
3. Kostým: pancíř ocelově šedofialový (#5b5862). Pozn.: v rendru je změna jen částečně patrná, protože plátky jsou malé a osvětlení maskuje barvu.
4. Obličej: dva ocelové obočí nad vizorem, ústa užší (bojovější výraz).
5. Polish: sloučení 250 zdvojených vrcholů.

### drone (103edfc)
1. Audit: tělo kulovité (0,98 m široké, 0,80 m vysoké), oko a ústa jantarové, bez čočky nebo odlišení odstřelovací role.
2. Proporce: tělo zploštěno o 10 % na výšku.
3. Kostým: zornice a záře oka červená (#ff3b2e), odlišná od azurových žláz běžce a od jantarové záře těžkooděnce.
4. Obličej: tmavá čočka před okem (nová koule, 0,06 × 0,20 × 0,20 m) a užší štěrbina zornice.
5. Polish: sloučení 152 zdvojených vrcholů.

## Ověření v Godot

- Binárka: `/usr/bin/godot`, projekt v kořeni repozitáře.
- `godot --headless --path . --import` skončil s kódem 0 bez chyb v logu.
- Načtení každého GLB přes `GLTFDocument.append_from_file` + `generate_scene` (skript mimo projekt, `$PAPERCLIP_RUN_SCRATCH_DIR/check_glb.gd`): všech devět souborů vrací `err=0` a vytvoří scénu:
  - villager_cap 55, villager_scarf 130, villager_old 61, villager_m3 82, villager_f2 92, villager_f3 74, runner 10, heavy 13, drone 7 MeshInstance3D.
- Milan (`assets/models/milan.glb`): `err=0`, 65 MeshInstance3D.
- Hlášení "RID allocations leaked at exit" z dummy rendereru při ukončení headless procesu je známý šum, ne chyba importu.

## Známé limity

- Render kontroly jsou statické (front/profile/game z Blenderu). Hra samotná nebyla spuštěna s novými modely; ověřeno je načtení v Godotu a barvy z GLB.
- Runtime hue shift v `scripts/art.gd` (`ALIEN_HUES`) pravděpodobně přebarvuje alien materiály při běhu. Barvy v GLB slouží pro siluetu a akcenty, ne pro konečný odstín nepřátel.
- Hanging ruky u f2 a m3 jsou malé a jejich manžety působí odděleně; kandidát na další iteraci.
- Dvě polish iterace (runner, drone) nezměnily počet trojúhelníků, protože neměly zdvojené vrcholy k sloučení; text iterace to přiznává.
- Blender při každém běhu hlásí nekritické tracebacky z add-onů (chybějící cattrs, EXTENSIONS_OT); ignorováno.
