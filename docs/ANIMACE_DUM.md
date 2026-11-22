# Animace a Kájův dům (2026-11-22)

Větev `kaja-house-anim` z `testing-v3`. Před/po: [dum_pred_po.jpg](animace_dum/dum_pred_po.jpg) (vlevo před, vpravo po), pózy při hledání: [hledani_pozy.jpg](animace_dum/hledani_pozy.jpg).

## Kájův dům – pozice a logika
- **1. patro nad schodištěm mělo jen otvor**: Kája chodil ve vzduchu nad schody a věšák visel nad dírou. Horní rameno schodů je teď vpředu (z 1,1), otvor je jen nad ním, v hale je podlaha, zábradlí lemuje otvor z obou stran.
- **Půdní schody** vedly přes Kájovu cestu v dětském pokoji (procházel jimi). Jsou teď strmé skládací u zadní zdi (x −7,1 … −5,0), Kája k nim odbočí, vyleze a nahoře se vrátí do uličky. Na půdě je podlaha i před nimi (dřív chodil nad otvorem), krabice už nestojí na jejich konci.
- Obývák v patře: lampa rostla ze sektorovky, kytka stála v zárubni a druhá ve zdi, konferenční stolek v uličce. Přestavěno (stolek je před uličkou, Kája chodí mezi gaučem a stolkem).
- Dětský pokoj: psací stůl mezi palandou a schody, židle zasunutá, polička a plakát mimo schody.
- Přízemí: skříň trčela 20 cm do obvodové zdi, krabice od pizzy ležela tam, kam dopadne peřina, neviditelná kolize postele byla o 0,8 m delší než postel, věšák u prvního schodu posunut ke dveřím, židle zasunutá.
- Kontrola: `godot --path . -- --skipcard --audit-house[=out.tsv]` (`scripts/dev/audit_house.gd`) vypíše prolínání nábytku, nábytek ve schodech, v uličce, ve zdi. Zbylá hlášení jsou záměr (rádio na nábytku, postel v uličce jako překážka).

## Kájův dům – návaznosti a animace
- Hledání (E): Kája dojde k věci, otočí se k ní, podle druhu přidřepne (postel, kombo, palanda), nahne se (linka, gauč), hrabe rukama (skříň, stůl, lednice) nebo se natáhne nahoru (sektor, věšák); pak se narovná a vrátí do uličky. Dřív stál na místě 0,9 s.
- Okno: dojde k dřezu, otočí se k oknu a opře se, teprve pak pohled ven.
- Rádio, televize, kalendář: stejně dojde a podívá se.
- Flinta: přidřepne u svazku, svazek se překlopí, flinta leží na dece, Kája ji vezme do rukou a vstane s ní, pak ji hodí na rameno (dřív visela ve vzduchu a zmizela).
- Sluchátko jde do ruky a zpět na vidlici plynule (dřív skočilo).
- Dev: `--shot-house --shot-search=<id>` vyfotí Káju při hledání.

## Animace celé hry (rozbor Codexu, opraveno nejviditelnější)
- Nohy ve všech scénách (dům, Výbor, 2.–4. část) kmitají podle skutečné rychlosti, kterou scéna Káju posouvá: žádné klouzání ani šlapání na místě při otočce. (`Player._cine_walk_speed`; `--cycle` má výjimku `script_in_place`.)
- Schody: tělo vystoupá na každý schod plynule místo skoku, noha už necukne jednou za krok.
- Otočka Káji ve scénách: nejdřív se natočí ke kameře, pak do nového směru (dřív okamžitý skok o 90°).
- Vetřelci pěšky se otáčejí přes pohled do kamery (~0,25 s) místo překlopení v jednom snímku.
- Postavy 2. části (StageActor) se před chůzí opačným směrem otočí.
- Ozbrojený Kája ve scénách drží zadní rukou předpažbí.
- Dav: ruce mávají méně, když člověk stojí. Babička v odpočinku se nahne, nesklouzne o 0,8 m.

## Zbývá (nízká priorita)
Plynulý přechod nohou ze vzduchu na zem (locomotion), ruka NPC při přebíjení nesleduje předpažbí, předání zbraní ve scéně Výboru, Milanova scéna (vypnutá).

Testy: `--introtest`, `--exittest`, `--selftest` PASS.
