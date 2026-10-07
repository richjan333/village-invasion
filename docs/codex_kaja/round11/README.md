# Kája round 11 — nové paže a rukavicové ruce

**QA: SHIP WITH NOTES.** Baseline r10 `1c1320c`.

Původní konstrukce paží a rukou je odstraněná. Builder načte r10, odstraní
všechny jeho rukávy, manžety, ruce a nášivky a postaví dvě nové paže.
Odpadl i duplicitní ozbrojený podpůrný rukáv. Každá paže má jeden hladký
sweep s jedním kruhovým profilem, plynulým zúžením a navazující manžetou.
Žebrování manžety je mělké vychýlení téhož povrchu, bez přidaných prstenců.
Žádné ramenní koule, loketní polštáře ani překrývající se segmenty rukávu.

Střelecký rukáv: rameno–loket 18,09 cm, loket–zápěstí 17,47 cm.
Podpůrný: 23,92 / 24,21 cm. R10 měl 17,40 / 14,45 a 23,65 / 23,61 cm.
Malá změna střeleckého předloktí umožňuje čisté napojení nové dlaně.
Oba segmenty zůstávají krátké a přibližně stejně dlouhé.
Viz [měření křivek](arm_proportions.json).

Každá ruka má jednu kompaktní dlaň, čtyři větší zaoblené kapsle prstů a
samostatný jednoduchý palec. Širší střelecká dlaň drží čtyři prsty v jednom kompaktním tvaru
a její hřbety jsou na vnější straně držadla, čitelné také s puškou.
Mělké svaření pouze sjednotí základ dlaně;
mezi prsty zůstávají jasné kanálky. Všechna nová kůže používá jediný
`skin_peach`, shodný s obličejem. Žádné čtyři duplicitní materiály prstů.
Kontaktní dutiny podle uzavřených dílů skutečné pušky odstraňují skryté
průniky kůže do dřeva a kovu. Viditelné siluety zůstávají velké a jednoduché.

Celé statické tělo, hlava, vlasy, brýle, límec, bunda, pásek, pouzdro,
obě nohy a boty a všechny povrchy pušky pocházejí z finálního r10.
[Porovnání](preserved_geometry.json) ověřuje všechny jejich materiálové
povrchy ve světových souřadnicích do 1 µm a shodné transformace pivotů.
Builder tudíž potřebuje verzovaný `round10/hero_codex_r10.glb`.

`verify_kaja.py` testuje původní herní kontrakt, souměrnost nohou a pás,
pažbu v rameni a úchop při −0,6 / 0 / +0,6 rad. Nově kontroluje čtyři
oddělené průřezy prstů každé ruky, střeleckou kůži proti dřevu a kovu a
povrchový kontakt s držadlem. Původní test vyžadující společný bod uvnitř
dřeva i kůže byl nahrazen kontrolou kontaktu bez objemového průniku.
Podpůrná ruka používá jeden materiál; její kontakt se testuje jako jeden
celistvý úchop. Jednotlivé prsty jsou dále ověřené detailními pohledy.

Podpůrná paže je v GLB zapečená do klidu `ArmB = 0`. Skryté vnitřní
povrchy jsou zbavené průniku do těla ve všech čtyřech testovaných pózách;
zůstává pouze povolený ramenní spoj. Polohy, názvy a hierarchie
`ArmB`, `GunPivot`, `LegL`, `LegR` se nemění. Ústí zůstává 1,050 m.

[Kontrakt](contract_check.json): PASS. [Topologie](geometry_audit.json):
bez otevřených hran po svaření exportních švů, bez vícenásobných hran,
bez nulových ploch. Pět sítí, neprůhledné Principled materiály, žádné
externí textury. 39 344 / 40 000 trojúhelníků, výška 1,683 m. Střelecký úchop má vůli
0,289 mm, podpůrný 0,295 mm ve všech třech polohách míření.
Botka pažby má 243 kontaktních vzorků na rameni.

`details/` obsahuje každou ruku z boku, shora a zepředu, vždy tvarový
pohled v Cycles a drátový překryv ve Workbench ze skutečných exportovaných trojúhelníků. Druhá
paže a tělo jsou v těchto diagnostických renderech schované a dřevo je
zobrazené obrysem, aby nezakrývalo prsty. Export se tím nijak nemění.
Celkové pohledy a detaily úchopu v `aim_±0.6/`, `aim_+0.0/` a `rest/`
zobrazují normální neprůhlednou postavu. Srovnávací montáže zahrnují
předlohu, r10 a finální r11.

Kritická vizuální kontrola: odstraněné uzly u palce, přidané koule ramen
a překrývající se rukávy. Zepředu jsou čitelné všechny čtyři střelecké
prsty, z boku čtyři podpůrné prsty; shora je čitelná dlaň a samostatný
palec. Zachovaný rigidní herní rig omezuje anatomickou polohu ramen při
krajním míření. R11 přibližuje jednoduchost tvarů předloze, není její
identickou rekonstrukcí. Samostatný Godot runtime nebyl spuštěn;
kontroly pracují se skutečnými exportovanými trojúhelníky a herními rotacemi.

Commit `Kaja round 11: rebuild swept sleeves and clean glove hands`,
tag `kaja-codex-r11`, bundle `../kaja-codex-r11.bundle`.
Git metadata sdíleného worktree jsou jen pro čtení, proto commit a tag
vznikají v samostatném dočasném repozitáři a jsou předané bundlem.
Hlavní worktree ani `player.gd` nebyly změněné.

```bash
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/make_kaja.py -- --round=round11 --export-only
python tools/codex/verify_kaja.py --report=docs/codex_kaja/round11/contract_check.json
python docs/codex_kaja/round11/preserved_checks.py
python docs/codex_kaja/round11/proportion_checks.py
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/audit_kaja.py
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/render_r11_details.py -- --details=firing_side,firing_top,firing_front --mode=shape
ALSOFT_DRIVERS=null blender -b -t 8 --python-exit-code 1 --python tools/codex/render_r11_details.py -- --details=support_side,support_top,support_front --mode=wire
git fetch docs/codex_kaja/kaja-codex-r11.bundle 'refs/tags/kaja-codex-r11:refs/tags/kaja-codex-r11'
```
