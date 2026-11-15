# Pole + stodoly: výsledek (větev `fields-barns`, 2026-11-15)

Větev `fields-barns` z `testing-v2` (9dd8488), worktree `/mnt/disk3/ai/projekty/richard-fields`. Nic není pushnuté ani sloučené (CLAUDE.md: bez Richova souhlasu). Plán a posudky: `PLAN.md`, `codex_review2.md`, `hermes_reserse_stodol.md`.

## Co je hotové
- **Polní úsek delší o 200 m** za křižovatkou (frame B). Route čísla (zóny, rests, checkpointy, encounters) zůstávají, svět je delší: `Part2.FIELD_EXTRA`, `field_shift`, `world_x`/`route_x`/`route_of_field_b`. Frame B se posunul o `FIELD_EXTRA`, takže všechno pod ním (les, JZD, finále, psi, jízda na Zetoru, část 3 a 4) drží „místní x = route x“; pole B má holder posunutý zpátky a je ve fyzických souřadnicích. Upraveno: `part2.gd`, `main.gd:2293`, `part4_story.gd:166`, `part3_tests.gd:211`, `dev/pond_probe.gd`, `nature.gd` (CALM u švu s lesem).
- **Nové stavby** (`fields_barns.gd`, Batch: jedna stavba = jeden mesh, otexturované podle barvy): seník (otevřený přístřešek se stohem), dřevěná stodola (vrata, štít, kladka, studna, vozík), dřevěné stavení (okna s okenicemi, komín, kolna na dřevo), hala na kombajn se kombajnem uvnitř a nápisem, kolna, dobytčí ohrada se dvěma kravami (Tripo modely), pyramidy balíků, stohy a vůz na seno, zaparkovaný Zetor, lehké plaňkové ploty, sloupy elektrického vedení, kryty (pytle, balíky, vozík, palety), drobný hospodářský nepořádek na krajnici.
- **Zetorova cesta**: seník a stodola místo kvádrové kolny (`zone_zetor.gd`).
- Dva nové encounters v prodloužení (route čísla přes `route_of_field_b`).

## Ověření
- `--walktest` OK (16 střetů místo 14, 4/5 stop, 5/5 checkpointů), `--part2test`, `--covertest`, `--part3test`, `--part4test` OK. `--turntest` padá stejně na čistém `testing-v2` (forest encounter/D4, route_x 1667), není z této změny.
- `--audit-overlap`: v nových 200 m žádný nález. `--audit-look` nový úsek: 31 % dlaždicové, 37 % Tripo, 28 % ploché (původně hlavně těžké plotové modely, nahrazeno).
- Draw cally v úseku 239–370, primitiva 0,53–1,3 M (před 0,7–2,2 M). Zbylé 4–10 draw callů navíc z dřívější měřené řady neměřeno.
- FPS na Steam Decku neověřeno.

## Hodnocení (snímky před/po, `pole_PRED.jpg`, `pole_PO.jpg`)
| Hodnotitel | Před | Po | 8/10? |
|---|---:|---:|---|
| Codex (3 nezávislé průchody) | 5,4–5,8 | 6,9–7,2 | ne |
| Haiku (popis snímků) | 3–4 | 5,5–6 | ne |
| Claude (vlastní pohled na snímky) | ~5 | ~7 | ne |
| Hermes | jen rešerše stodol (gpt-6-luna), lokální gpt bylo nepoužitelné; obrázky nevidí | | |

Shodný zbytek: řídké popředí (země v pásu před cestou, společné pro celou hru, `GroundScatter` + trsy), ploché stěny haly z dálky, kryty jako řada podobných objektů. 8/10 tedy není splněno.

## Rozhodnuto bez Tripa
Zůstatek Tripo je 75 kreditů (kvalitní model ~65), takže stodola je procedurální.

## Pozor pro další práci
V route úseku 1485–1548 není `world_x` x staré geometrie (ta stojí ve fyzickém x). Cokoli tam umístit podle route čísla musí přes `Part2.route_of_field_b` / `field_b_phys`. Odpočívadlo „Polní bouda“ (route) tak leží ve fyzickém x ≈ 1673 vedle ohrady.
