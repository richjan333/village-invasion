# Kája round 07

Baseline: round06 / `2684987`. **QA: SHIP WITH NOTES pro požadovanou rotaci ArmB = 1,0 rad.**

- Pásek je uzavřená dutá skořepina s tloušťkou 13 mm. Vnitřní a vnější
  povrch se odvozují raycastem od skutečné pánve. Lem bundy končí nad páskem;
  horní zakryté části nohavic jsou užší. Přezka, šest poutek a klip walkmanu
  leží vně těla.
- ArmB má při exportu nulovou rotaci. Inverzní převod geometrie a náhled nyní
  používají Blender Y = −1,0 rad / Godot Z = +1,0 rad, místo původních π/2.
  Souřadnice pivotů, GunPivot a ústí zůstávají stejné jako v r06.
- Podpůrné prsty mají čisté samostatné objemy. V dlani a prstech je vyříznutý
  prostor pro mírně rozšířené předpažbí. Jeho boční tmavý panel je barevná
  oblast přímo na povrchu, takže nevystupuje do prstů. Konvexní předpažbí
  umožňuje kontrolu průniku vůči všem jeho rovinám.
- Dlaň i každý ze čtyř prstů mají samostatně ověřený kontakt s tolerancí 1 mm.
  Stejné barvy kůže mají pro testování vlastní materiálové názvy. Nejde o rig prstů.

`verify_kaja.py`: PASS; 39 946 trojúhelníků / 40 000, pět sítí,
28 neprůhledných Principled materiálů, výška 1,6830 m,
chodidla na Z=0 v toleranci 0,004 mm, ústí +X 1,055 m od GunPivot (beze změny).
Raycast 5640 vrcholů, středů hran a trojúhelníků celého pásku,
poutek, přezky a klipu: minimální odstup 2.28 mm.
Kontaktní odstupy podpůrné dlaně a čtyř prstů: přibližně 0,51 mm, tedy v toleranci
vizuálního kontaktu; nejmenší oddělení od předpažbí 0.507 mm.
Test vzorkuje všechny kožní vrcholy a středy trojúhelníků při Z=1,0 rad;
konvexitu předpažbí ověřuje z exportovaných vrcholů a trojúhelníků.

[Negativní regresní testy](regression_checks.txt): PASS — r06 je odmítnuto kvůli
zapuštěnému pásku, r07 při chybné rotaci π/2 kvůli nedosažení podpůrné dlaně.

Godot editor import: exit 0, log obsahuje omezení TCP socketů sandboxu.
Runtime samostatného náhledu po novém importu: exit 0, bez chyb; pivoty a toon
materiály ověřeny. Geometrický kontakt ověřuje samostatný GLB test výše.

Topologický audit importovaného GLB: žádné otevřené ani vícenásobné hrany,
nulové plochy nebo neplatné souřadnice. Svařuje pouze dočasnou auditní kopii.
Při přípravě přesného úchopu audit zachytil T-spoje a drobné degenerované plochy;
vyčištěné objemy prstů, konvexní předpažbí a Manifold Boolean je odstranily.
Pro zachování limitu je mírně nižší hustota zadních loken a podpůrných prstů.

[Celkové porovnání s předlohou a r06](comparison.png),
[detail ruky](hands_detail.png), [detail pasu](waist_detail.png).
Tři celkové pohledy: [3/4](three_quarter.png), [bok](left_side.png), [čelo](front.png).
Všechny rendery pocházejí z přiloženého finálního GLB, 800×800, Cycles 24 vzorků.

Při porovnání zůstává zachovaná silueta, obličej, brýle, barevnost a boty r06;
pásek je souvislý a vystouplý, úchop čitelně obepíná předpažbí. Reference má
stále plnější podpůrnou dlaň, zaoblenější lokny, mohutnější tkaničky a jinou
jednohlavňovou zbraň. Tyto umělecké odchylky nejsou předmětem r07.

**Rozpor v runtime:** `scripts/player.gd:410` nastavuje ArmB na 1,0 rad,
ale `scripts/player.gd:421` ji následně přepisuje na `GunPivot + π/2`.
Toto kolo podle výslovného zadání testuje +1,0 rad; herní skript se neměnil.
Samostatná náhledová scéna nyní používá offset 1,0 rad. Její test importu
ověřuje pivoty a toon materiály; neprokazuje kontakt při jiném úhlu.

Snapshot: `hero_codex_r07.glb`, `builder_snapshot.txt`, `model_stats.json`,
`contract_check.json`, `geometry_audit.json`, logy a porovnávací listy.
Anotovaný tag `kaja-codex-r07` je vytvořen v dočasném samostatném Git repozitáři
na commitu tohoto kola a uložen do `../kaja-codex-r07.bundle`.

```bash
python tools/codex/verify_kaja.py
ALSOFT_DRIVERS=null blender -b -t 8 --python tools/codex/render_kaja.py -- --round=round07 --views=three_quarter,left_side,front,hands_detail,waist_detail
python tools/codex/compare_kaja.py 07
git fetch docs/codex_kaja/kaja-codex-r07.bundle 'refs/tags/kaja-codex-r07:refs/tags/kaja-codex-r07'
```
