# Audit průchodu hrou (2026-11-07)

Branch `testing` (výchozí stav 77b6ab8). Prošly se všechny části od ulice po přistání lodi: **22 snímků části 1** (každých 45 m, 15–960 m),
**24 snímků části 2** (každých 40 m, 1020–1940), **21 snímků části 3** (každých 40 m, 1960–2760) + 4 podlaží řídicí věže, **7 snímků lodi**
(přistávací paluba, chodba A, laboratoř, reaktorová věž, hala dobytka, chodba k můstku, přistání na farmě), **3 snímky letu**, úvodní domek,
scéna ÚV a rozhovor s tetou Boženkou. Každý snímek se prohlédl a z toho vzešel seznam níž. Snímky se dělaly příkazem
`godot --path . -- --start=<část> --god --fireshots=x1,x2,… --fireshot=out_%x.png --shot-delay=4`
(u lodi `--start=<spot> --shot=… --shot-delay=8`, u věže `--fireshots=2662@0,2662@4,…` = x@výška podlaží).

Snímky „před“ a „po“ u oprav jsou v `docs/audit_pruchodu/` (horní půlka = před, dolní = po).

## Nálezy a stav

### Opraveno

| # | Kde | Nález | Oprava |
|---|-----|-------|--------|
| 1 | Les v části 2 (x 1550–1730) a les za družstvem (2240–2420) | **Holé kmeny bez korun trčící do koruny lesa, vypadají jako sloupy podpírající stromy.** Tři zdroje: (a) bílé břízy po 24 m (`detail_pass.birch`, 10 m kmen bez koruny), (b) „turistická značka“ a „budka na tyči“ (tenké kůly v zadní řadě), (c) kmeny pro veverku a sovu v `animals.gd` (`_trunk_prop`, 14 m bez koruny, tj. přesně ten šedý sloup u x≈2336 a 1618/1640) | (a) břízy zrušeny, (b) kůly se v žádném lese nevytvářejí (dřív jen v ranním lese), (c) kmeny dostaly korunu z hrbolatých koulí v barvě lesa. Snímky `birch_1660.jpg`, `pole_2320.jpg`, `trunk_night_1618.jpg` |
| 2 | Okraj lesa za družstvem (x≈2210–2450) | Telegrafní sloup stál mezi kmeny na okraji lesa a procházel korunou (`pole_2440.jpg`) | Sloupy zastaveny před lesem (do 2210) a znovu začínají až 32 m za okrajem lesa (od 2452) |
| 3 | Přechod pole → les (část 2, x 1548) a pole → les za družstvem (2240) | **Tvrdý švík barvy terénu**: přes celou cestu šla ostrá diagonální hrana mezi zelenou loukou a tmavou lesní půdou (`seam_2240.jpg`) | Lesní půda se prvních 16 m (u lesa v části 3 i posledních 16 m) plynule prolíná do barvy polí (`Dressing.forest(..., blend_end)`) |
| 4 | Letiště, řídicí věž | Nápis „ŘÍZENÍ LETOVÉHO PROVOZU“ **visel ve vzduchu** nad okrajem střechy (`sign_tower.jpg`) | Dostal tabuli stojící na střeše |
| 5 | Pole v části 3 (2000–2560), `fields_fill` | **Dva osamocené sloupky s drátem** (působí jako branka bez smyslu), několik v každé zóně (`fence_2480.jpg`) | Stejný prvek je teď 9 m dlouhý plot o sedmi sloupcích |
| 6 | Hájovna / kůlna / dílna (část 3) | Holá tmavá kostka s plochou deskou místo střechy (`hut_2400.jpg`) | Sedlová střecha s okapy, komín, osvětlené okno |
| 7 | Všechny modely z Tripa | **Lesk.** Měření v běžící hře: 1054 materiálů se spodní drsností 0.35, 441 s kovovostí 1.0 (auta, rekvizity, sousedé, mimozemšťané, sám hrdina). Matné byl jen seznam `MATTE_TRIPO` | Každý Tripo skin (`villager_tripo.apply_skin`, `kaja_tripo`) má kovovost 0, spodní drsnost 0.75–0.8 a matný odlesk. Po opravě měření (`--audit-mats`) ukazuje 0 lesklých Tripo materiálů (zbývá jen kovová pochodeň a plamen zapalovače hrdiny, což nejsou Tripo modely, a dvě terénní záplaty křižovatky) |

### Nízká priorita (opraveno 2026-11-08)

| # | Kde | Nález | Oprava |
|---|-----|-------|--------|
| 8 | Průmyslová zóna, vzdálené komíny | Kouř vypadal jako hromady šedých faset (neprůhledné osmiúhelníkové koule v `CivilDefense.smoke`) | Sloupec měkkých průsvitných obláčků (billboardy s texturou kouře z `RouteLife`) |
| 9 | Přechod průmysl → pole (1340) | Velké šikmé betonové desky přes koleje a trávu | Desky menší, tenčí a téměř ploché (`zone_border.gd`) |
| 10 | Hangár 1 | Čelo byla holá stěna | Rohové pilastry, sokl, klecové lampy nad vraty, hadicová skříňka, boční dveře, výstražný pruh |
| 11 | Letiště, popředí | Osamělé žluté kvádry bez kontextu, červená deska volně v trávě | Žluté kvádry nahrazeny hromadou pneumatik, deska hasičáku má betonovou patku |
| 12 | Obchodní dům Lhota | Názvy oddělení plavaly na holé stěně | Mají krémový nápisový pás |
| 13 | Scéna ÚV, písařka | Psací stroj zakrýval obličej při nízké kameře | Stroj je nižší a blíž k ní (nezkoušeno ve snímku, záběr s ní se v dev startu nezachytil) |
| 15 | Reaktorová věž, přízemí | Prázdná stěna a deska | Tři transformátory s kontrolkami, potrubí, bedny u paty schodů |

### Neopraveno

| # | Kde | Nález |
|---|-----|-------|
| 14 | HUD | Při přímém startu `--start=<část>` zůstává nápis „Sousedé staví barikády – hotovo za 60 s“, protože se přeskočí spouštěče. V běžné hře se přepíše; jen vývojová nesrovnalost. |

### Co sedí

Ulice a sídliště (části 1), náměstí, odstupňovaná zástavba, kryty a sousedé v oknech, noční JZD s věžemi a svozem, pole a ranní les za družstvem, letiště s letadlem Z-37A,
čtyřpatrová věž (podlaží, schody, operátor), loď (paluba, chodby, laboratoř, hala dobytka, okno na Zemi), let nad vesnicí a přistání. Žádný člověk nestojí na střeše bez důvodu,
žádný předmět nevisí ve vzduchu kromě opraveného nápisu na věži, měřítka vozidel, domů a postav jsou v pořádku (Z-37A je proti věži odpovídající velikosti).

## Nástroje přidané při auditu

* `scripts/dev/audit_scene.gd` (`AuditScene`): `-- --audit=x0,x1 [--audit-mats]` vypíše vysoké úzké sloupy v daném rozsahu x a lesklé materiály;
  `-- --audit-ray=x,px,py` postaví hrdinu na x a vypíše všechny uzly, jejichž obálku protíná paprsek kamery přes pixel snímku (takto se dohledal šedý sloup v lese).
