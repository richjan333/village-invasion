# Průběh práce – přehled úloh (Claude, lokálně na Decku, větev `odbocky`)

Aktualizuji průběžně. „Běží“ = proces na pozadí, „Čeká“ = fronta, „Hotovo“ = commitnuto.

## Běží (pozadí)
- Codex letiště: klasifikace existujících textur pro lokální route x 2590–2800, Godot a GLSL testy prošly; vrata mají vlastní lokální souřadnice a střecha buňky 5f655f je kind 4, takže jejich texturování vyžaduje úpravu Part2Kit mimo povolené soubory. Claude ověří snímky ve hře.
- [x] Letiště 6d18d64: Haiku fotil se špatným přepínačem (všech 13 snímků z 2594 m, popis z velké části vymyšlený) → Claude přefotil s `--p3x=`; uklizené popředí, kužely, hangár, cedule ZAMČENO; Codex: klasifikace barev letiště na existující textury
- [x] 4ff4947 Milanův plácek ve 3 kolech podle snímků (keře scenérie z prolézačky pryč, Tripo lavička, míč, lampa, rozmazaný okraj, prolézačka opravena, cedulka, květiny)
- [x] b91c2de Milanův plácek: auta/vlaky v mezeře silnice mizí (shader hide_box), měkká hlína s nepravidelným okrajem, trsy, lampa, míč – ověřeno nahrávkou mise
- Codex průmysl: Hotovo částečně: 4 textury (ocel 1,08/1,25; okno 0,97/1,64; cihla 1,07/1,50; podlaha 1,18/0,89); presety a klasifikace pěti barev pro x 1168–1348, Godot test prošel. Podlaha ve hře zatím texturu nedostane: Part2Kit ji jako kind 3 nepředává klasifikátoru; oprava vyžaduje změnu mimo povolené soubory.
- Codex: Hotovo částečně: 5 textur (bednění 1,21/0,77; vápno 1,24/0,90; vlnitý plech 0,64/1,16; nádrž 0,94/0,70; dvůr 0,94/0,87); presety a klasifikace pro x 1728–1948, zapojeny kvádry žlabů a pás dvora; dávky kravína/kůlny, válec nádrže a vlastní shader podlahy klasifikátor obcházejí. Godot test a noční vzhled ověří Claude; sdílený plech mění i dávky mimo JZD.
- [x] Snímky průmyslu po přestavbě geometrie (hotovo, commit 8a41be7)
- [x] Testy misí: PANTRYTEST/BOXTEST/CATTEST OK (commit 469299c). Hláška `Parameter "material" is null` = jen headless dummy renderer při ukončení (neškodné).
- [x] Lávka v průmyslu → potrubní most (commit; 1. pokus měl trubky svisle – `Block.cyl` leží podél x rotací z +90°, sklon se musí přičíst)
- [x] Jízda Zetorem do x 2112: stromy v záběru NEnalezeny (všechny za cestou) → zeptat se Richa na přesné místo (asi konec u lesa x 2180–2260 nebo Polní cesta pěšky)
- [x] Snímky JZD x 1800 / 1880 / 1950 (hotovo, rozbor v `docs/JZD_STREDNI_MODELY.md`)
- [x] Codex (terra): textury JZD hotové (5 textur, napojeny žlaby a dvůr; dávky v hloubce berou plech/omítku přes barvu v `batch_detail`)

## Rozpracováno (já)
- Průmysl (zadání Rich): přebarveno na natřenou ocel, cihlový sokl, plechová stěna, ocelová okna s rozsvícenými tabulkami, nápisy ZÁVOD 1, jednodušší vazníky, štíhlejší přední sloupy, méně kamenů, vrátnice z omítky se závorou. Čeká: snímky, textury od Codexu, pak popředí (kolej) a stroje.
- (hotovo 8db83a8) Soused `villager_cap` s kostrou: rig hotový (`tools/rig_villager.py`, `assets/tripo/neighbours/villager_cap_rig.glb`), `HumanRig` napojen jen v režimu „stání“ (`--rig-villager`). Čeká na kontrolu videa: paže dolů (ARM_DOWN/ELBOW_DOWN), chůze, mávání.
- JZD: plán `docs/JZD_STREDNI_MODELY.md`; geometrie hotová (siláž pod plachtou s pneumatikami, spáry žlabů, sokl/pilastry/okap/komínky kravína, patky a nářadí v kůlně) – čeká snímek před/po.

## Čeká (fronta, v pořadí)
0. J8 vetřelci při odchodu z JZD: UŽ HOTOVO dřív (`part3_story._talk_bozenka` vkládá p3_exit_1..3 – dvůr, cesta, brána); plán z playtestu byl zastaralý.
1. Sousedé: VŠECH 6 má rig (588a7e1, opt-in `--rig-villager`, přenos kloubů z cap podle rozměrů; vlasy jen na hlavu – běží přerig). Okno / kryt / útěk HOTOVO 5d1e425 (puška v GunPivot, ruce přes TwoBoneIK3D, v okně nohy složené do boků, při útěku běh). Zbývá: Milan, f2 sukně, ověřit vše ve hře a pak zapnout jako výchozí.
2. JZD: hotovo 2b7cf40 + noc zesvětlena b637c0e (měsíc 0,6, ambient 0,34).
3. Průmyslová zóna: hotovo 8a41be7 + 469299c (textury) + 9691a7c (potrubní most).
4. Vedlejší mise: komora HOTOVO (PANTRYTEST OK); bedna HOTOVO (BOXTEST OK: ruce plné, bez střelby, 70 % rychlosti, přepad v půlce, E položit/zvednout, barikáda +90 hp a prkna); komora NAPSÁNA (kůlna, runner, 3 vajíčka za 10 s, `--pantrytest`) – čeká test.
5. Body z playtestu: C4 obchoďák HOTOVO (vedoucí Pospíšil volá o pomoc); J8 už bylo. Už hotové dřív: L4 obrázek přístřešku (noc, 2 ruce), R6 věž (9644cd9), R5 loď (60bb94c, #22), B7 Milan na pěšině. Zbývá R1 blikání, stromy v záběru (čeká na místo od Richa), N1 lokty ÚV, N2 hospoda (Rich napíše metr), R8 nápisy v obchoďáku.
6. Runner a heavy s kostrou: Rich ověří ve hře (`--rig-runner --rig-heavy`) → zapnout jako výchozí.
7. Na úplný konec: analýza práce v této session a její výhody (aby šla aplikovat jinde, v pracovním Claude).

## Hotovo dnes večer (Claude samostatně, Rich: „pokračuj dle uvážení“)
- bb76b10 Milan s kostrou; kabáty/sukně visí od boků
- 7b49df9 Obchoďák R8: dobové nápisy, cenovky v Kčs, POKLADNY, košíky
- 9fcfad8 ÚV N1: funkcionáři mají lokty (Rig.split_arm)
- 12fbbfa Dav na náměstí na kostrových sousedech (běží, ruce nahoře)
- a965178 Nosiči barikád na kostrových sousedech (RigCarrierPose)
- Sada testů hotová: žádná regrese z odbocky; opraveny zastaralé phasetest, turntest, part3test; card/vb jen jinak spouštěné; padá jen finaletest (rozhodnutí Richa), navtest nestabilní – viz docs/PLAYTEST_2026-11-23.md

## Hotovo (commity na `odbocky`)
- b764592 Mise Micka (kočka) do hloubky, `--cattest`
- 9bab9d9 / ca0a035 / ff5f1a9 Runner a heavy s kostrou (opt-in), ragdoll podle rešerše, křižovatka v polích

## Poznámky
- Po přidání nové `class_name` vždy `godot --headless --path . --import`, jinak skripty nenajdou třídu.
- `pkill -f vzor` nesmí obsahovat text z vlastního příkazu (zabije i sebe).
- Čekací smyčky: nikdy `pgrep -f` na text, který je v příkazu smyčky (najde sám sebe a čeká navždy).
- Snímky části 3: `--start=<zóna> --p3x=<route x>` (ne `--shot-x`, to bere světové x a start ho přebije). Delegovaný agent: dát mu přesný příkaz a ověřit, že se snímky liší.
- Codex lokálně: `codex --search exec -m gpt-6.1-terra -s workspace-write …`; Blender v sandboxu Codexu nejde, skripty spouštím já.
