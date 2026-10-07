# Kája round 09

Baseline: round08 / `83162b9`. **QA: SHIP WITH NOTES.**

- Puška je zasazená do pravého, blízkého ramene. Odstraněno odsazení r08:
  společný boční offset zbraně a úchopů je nyní −0,260 m místo +0,480 m.
  Botka pažby je posunutá dopředu na klíční kost; pažba má vyšší a širší
  lícnici pod tváří. Střed botky v Blenderu je `(0.089, −0.231, 1.199)`.
  Test skutečných exportovaných povrchů našel **255 vzorků kontaktu botky
  s ramenním rukávem**. GunPivot zůstal `(0.035, −0.261, 1.184)`.
  Puška míří +X, ústí je nyní přesně **1,050 m** od GunPivotu.
- Podpůrná paže má volnou klidovou dráhu na blízké straně: ArmB má novou
  boční souřadnici Blender **Y=−0,350** (r08: +0,252). X/Z osa zůstává
  společná s GunPivotem. Nový kompaktní rukáv nemá velkou smyčku ani
  viditelné výřezy při +0,6. Skryté vnitřní průniky se odřezávají po
  jednotlivých uzavřených částech, dočasným konvexním obalem těla;
  spoj ramene je zachován. Jde o vědomou změnu boční polohy podpůrné paže,
  vyžádanou omezením rigidní animace kolem jediné osy. Vzdálený rukáv
  pro ozbrojenou pózu je pod GunPivotem a v klidu se skrývá se zbraní;
  ArmB nese úchop i klidový rukáv. Tím se při míření zachovají oba
  ramenní obrysy bez přesunu pažby mimo rameno. Pivoty jsou stále
  přímí potomci kořene, s nulovou exportovanou rotací.
- Nohy mají společný lehce pokrčený široký postoj. Pravá noha je přesnou
  zrcadlenou kopií **finální zjednodušené** levé sítě, včetně kolena,
  manžety, švů a boty. Tím se vyloučí odlišný výsledek decimátoru.
  Rozměry každé nohy jsou `0.384220 × 0.720003 × 0.263494 m`.
  Rozdíl rozměrů a zrcadlených hranic: **0 %**; rozdíl orientovaného
  objemu exportovaných triangulovaných skořepin: **0,0052 %**.
  Obě chodidla jsou ve stejné výšce, přibližně −0,003 mm od Z=0.
- Parametry obličeje, vlasů, brýlí, límce a pásku nebyly měněny.
  [Porovnání statické geometrie](preserved_body.json) potvrzuje shodné
  exportované souřadnice pásku, pleti, brýlí, bundy a límce
  v toleranci 1 µm. U očí a vlasů může decimátor vybrat jiné vrcholy;
  tvarové parametry a materiály zůstávají stejné.

[verify_kaja.py](../../../tools/codex/verify_kaja.py): **PASS**,
**38 744 / 40 000 trojúhelníků**, pět sítí, 28 neprůhledných Principled
materiálů, výška **1,683 m**, Y-up GLB, bez externích textur.
[Topologický audit](geometry_audit.json): nula otevřených či vícenásobných
hran, nulových ploch a neplatných souřadnic.

| GunPivot Z (Godot) | ArmB Z (Godot) | Dlaň a čtyři prsty / předpažbí |
| --- | --- | --- |
| −0,6 | 0,970796 | 0,507–0,510 mm |
| 0 | π/2 | 0,507–0,510 mm |
| +0,6 | 2,170796 | 0,507–0,510 mm |

Kontakt i průnik se ověřují z GLB při současné rotaci obou pivotů.
Pro klid i tři polohy míření prošlo 7 655 vzorků paže proti tělu,
obličeji a nohám; při míření dalších 5 590 kožních vzorků proti kovu
zbraně. Průniky: **0**, se zachovanou výjimkou spoje ramene do 145 mm.
Klid nekontroluje kolizi se zbraní, kterou hra skrývá.
Pásek má minimální odstup od pasu **2,602 mm**, při 5 640 vzorcích.
[Negativní regresní testy](regression_checks.txt) odmítají změnu rozměrů
nohy i změnu jejího objemu při zachovaných bounding boxech.

Náhledy jsou renderované z finálního přiloženého GLB, **600×600,
Cycles 12 vzorků**: `aim_-0.6/`, `aim_+0.0/`, `aim_+0.6/`, `rest/`.
Přední a zadní klidový pohled ukazují symetrii nohou; zadní kamera je
přesně v rovině Y=0. Klidový náhled skrývá GunPivot stejně jako hra.
[Porovnání s referencí a r08](comparison.png),
[všechny úhly a úchopy](combined_aim_positions.png),
[symetrie zepředu a zezadu](leg_symmetry.png).

Poznámka QA: tato iterace zachovává herní rigidní pivoty, nikoliv
anatomický kosterní rig. Test průniků se vztahuje na podpůrnou paži;
rukávy pod GunPivotem nebyly samostatně testované proti tělu. Model byl kontrolován v Blenderu a
standardním GLB verifieru; v tomto kole nebyl spuštěn nový Godot runtime.

Snapshot: `hero_codex_r09.glb`, `builder_snapshot.txt`, statistiky,
kontrola kontraktu, audit, regresní výsledky, rendery a manifest.
Commit **`Kaja round 09: seat rifle in shoulder and mirror neutral legs`**,
tag **`kaja-codex-r09`**, bundle **`../kaja-codex-r09.bundle`**.
Git metadata sdíleného worktree jsou pouze pro čtení, proto commit a tag
vznikají v samostatném dočasném lokálním repozitáři a jsou předané bundlem.
HEAD tohoto worktree se neposouvá. Hlavní worktree ani `player.gd` nebyly měněny.

```bash
python tools/codex/verify_kaja.py --report=docs/codex_kaja/round09/contract_check.json
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/make_kaja.py -- --round=round09 --export-only
ALSOFT_DRIVERS=null blender -b -t 6 --python tools/codex/render_kaja.py -- --round=round09 --aim=0 --samples=12 --resolution=600 --views=three_quarter,left_side,front,hands_detail
python docs/codex_kaja/round09/regression_symmetry.py
python tools/codex/compare_kaja.py 09
git fetch docs/codex_kaja/kaja-codex-r09.bundle 'refs/tags/kaja-codex-r09:refs/tags/kaja-codex-r09'
```
