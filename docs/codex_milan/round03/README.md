# Milan round 03 — finální pilot

QA: SHIP WITH NOTES. Herní kontrakt, symetrie a klidové kolize PASS,
topologický audit PASS, izolovaný Godot import a runtime pivotů PASS.
Přesná čísla jsou v contract_check.json a model_stats.json.

Pas a košile mají analytické ploché zakončení nad nohavicemi; úzký středový
objem kalhot vyplňuje rozkrok bez průniků do zrcadlených nohou.
Původní výjimky kyčlí/ramen jsou beze změny. Knír je plnější a má delší
koutky dolů. Baret má tmavší zelenou a jemnější obrys, boty světlejší
šněrování a zaoblené gumové bloky dezénu. Otevřený kabát a bílá košile
zachovávají teplou matnou vinylovou paletu a měkké objemy.

Šest finálních renderů pochází z hero_milan_codex_r03.glb. comparison.png
porovnává všech šest úhlů/detailů s generovanou předlohou. Předloha má
konkrétnější klopy, huňatější knír a více vlasů zezadu; model má šedivé
vlasy po stranách podle zadání a simplifikované hladké tvary.
Tvíd zůstává bez mikrotextury podle herního kontraktu. Další sculpt baretu,
kníru a klop je možný; animované extrémy nebyly testované, pouze klidová
geometrie a funkce rigidních pivotů. Nejde o deformující armaturu.

Pro další postavy jsou nyní společné materiály, sweepy, kapsle a ruce,
obličejové helpery, nohavice/boty, zrcadlení, exportní čtení a geometrická QA.
Kája po finální úpravě knihovny zůstává binárně totožný s r12.
Původní FAIL verify_kaja.py na klidové podpůrné paži je explicitně zachovaný.
