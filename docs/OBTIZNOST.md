# Obtížnost a rozložení protivníků (rozbor 2026-11-30)

Rich: „zvaž úrovně obtížnosti a rozprostření protivníků při průchodu hrou“.

## Jak hra protivníky posílá
| Část | Mechanismus | Tlak |
|---|---|---|
| 1. vesnice | `Spawner`: průběžně drží 5–8 živých vetřelců (podle zóny), nový každé ~2–2,8 s, a každých ~35 m přepadení z obou stran (2–7 kusů) | **souvislý** – nikdy úplný klid |
| Náměstí | `Arena`: 3 vlny (3 / 3+1 těžký / 3+1+1 dron) a údery z talíře | vrchol 1. části |
| 2.–4. část | `Part2Director`: setkání podle trasy (x), vlny jdou po sobě, mezi setkáními klid | **po kouscích** – souboj, klid, souboj |

## Setkání 2.–4. části podle trasy
Hrozba = běžec/dron 1, vrták 1,2, jezdec 1,5, těžký 3 (součet za setkání). Obnoveno skriptem (viz konec).

| Úsek | Setkání (x: počet / hrozba) | Poznámka |
|---|---|---|
| Sídliště za ÚV | 1040: 3/3 · 1080: 3/3 · 1120: 3/3 | úvod do dronů („miř výš“) – po náměstí záměrně lehké |
| Průmyslová zóna | 1194: 3/3 · 1209: 5/5,5 · 1242: **8/10** · 1268: 6/8 | lávka 1242 je nejtěžší místo celé 2. části |
| Pole | 1378 · 1492 · ~1513 (2 vlny) · ~1530: 4–8 / 4,5–9 | |
| Les | 1578: 5/5,4 · 1610: 4/4,4 · **1645: 7/7,4 (Vraní paseka)** · 1688: 6/8,4 | 4 souboje na 110 m; prostřední zmenšen kvůli pasece |
| JZD | 1770: 6/6,9 · 1792: 5/5,4 · finále JZD | |
| 3. část: dvůr, polní cesta (Zetor) | 1855–1930: 2–3 · 2034–2180: 3–5 (ze sedla) | oddech po finále JZD |
| Les za družstvem | 6 setkání 2251–2383: 3–5 / 4–5,4 | časté, ale malé |
| Pole u letiště, letiště | 2452: 3 · 2528: 6/7 · 2600: 4/6 · 2640: 3 · 2712: 4/6 | |
| 4. část: loď | 5026: 4 · 5088: 4/6 · 5122: 6 · 5192: 7/9 · 5256: 6/**10** · 5400: 7/9 · 5470: 4 · 5530: 7/9 · 5578: 5/7 · 5624: 7/**11** → velitel | stoupá až k bossovi |

Celkem 45 setkání, ~200 vetřelců (bez 1. části a náměstí).

## Křivka – co z toho plyne
- **1. část je nejsouvislejší tlak hry**, 2. část začíná výrazně lehčeji (záměr: nová mechanika dronů, ale hráč to může cítit jako propad).
- Ve 2. části je vrchol brzy (lávka v průmyslu, 1242), pak les a JZD drží střední úroveň a vrcholí finále JZD.
- 3. část je nejlehčí (jízda Zetorem, malé skupiny v lese) – funguje jako oddech po finále.
- 4. část má nejčistší stoupání (4 → 11) až k veliteli.
- Mezery: nejdelší klid je pole před lesem a polní cesta (60–100 m); nejhustší je les 2. části (souboj každých ~35 m) a les za družstvem (každých 17–37 m).

## Co jsem změnil (2026-11-30)
1. **Obtížnost mění i počet protivníků** (dřív jen sílu zásahů a hranici samoléčení):
   - **Snadná**: v každé skupině setkání o jednoho vetřelce méně (vždy aspoň jeden); v 1. části o 2 živé vetřelce méně, přísun ×1,3 pomalejší,
     přepadení o 1 menší; na náměstí o běžce méně ve vlně. Zásahy dál 55 %, léčení do 60 HP.
   - **Normální**: beze změny.
   - **Těžká**: v každé skupině běžců, dronů a vrtáků o jednoho víc (těžcí a jezdci zůstávají); v 1. části o 1 živého víc, přísun ×0,85,
     přepadení o 1 větší; na náměstí o běžce víc. Zásahy 140 %, léčení do 25 HP.
   - Kód: `Settings.enemy_group()`, `Settings.PRESSURE_*`; používá `Part2Director._load_wave`, `Spawner`, `Arena._start_wave`.
     Nápověda v Nastavení → Hra to popisuje.
2. **Les 2. části**: setkání na x 1610 zmenšeno (3 → 2 vrtáci), aby les s novou Vraní pasekou nebyl přeplněný.

## Co nechávám k rozhodnutí
- Lávka v průmyslu (1242, 8 vetřelců) je těžší než cokoli v lese a JZD – buď ji zmenšit na 3+4, nebo nechat jako „set piece“.
- 3. část by snesla jedno větší setkání (třeba u hájovny v lese za družstvem), aby měla vlastní vrchol před letištěm.
- Na Těžkou by šlo přidat i rychlejší střelbu vetřelců; zatím ne (testeři nejdřív řeknou, jestli Normální sedí).

## Jak tabulku obnovit
`python3 <skript>`: setkání jsou v `scripts/part2/zones/zone_*.gd`, `scripts/part3/zones/zone_*.gd`, `scripts/part3/part3_story.gd` (výjezd z JZD)
a `scripts/part4/part4_story.gd` (`ENCS`). Pozor na `Part2.route_of` / `route_of_field_b` u lesa za družstvem a druhé půlky polí.
