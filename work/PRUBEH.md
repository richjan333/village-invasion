# Průběh práce – přehled úloh (Claude, lokálně na Decku; aktuálně větev `testing-C1`)

Aktualizuji průběžně. „Běží“ = proces na pozadí, „Čeká“ = fronta, „Hotovo“ = commitnuto.

## testing-C1 (2026-11-29, Claude samostatně do 17:00, z testing-v4)
Zadání Riche: detaily světa, četnost objektů, návaznost animací a rozhovorů, Blender kde třeba, mechaniky, Windows build pro testery; push na Giteu i GitHub povolen.
- [x] 440106d Kapitoly v menu, F12 hlášení chyby, cheaty jen v debug buildu, export Windows (šablony 4.7.1 staženy), PRO_TESTERY.txt
- [x] Export ověřen: zip 989 MB, Linux build ze stejného .pck naběhne z menu → Kapitoly → JZD
- [x] Úkol HUD „Sousedé staví barikády“ se po startu dál v příběhu už neukazuje; OBČANÉ jen v 1. části
- [x] Zásahový kříž (bílý zásah, červený zabití), Nastavení → Hra: obtížnost Snadná/Normální/Těžká
- [x] Codex: kontrola dialogů (work/codex_dialogy_c1_report.md) → opraveno: krávy 83/80, „zahraniční stáž“ zazní na ÚV, čas 6:47, sobota, tykání Novotného, dlouhé repliky rozděleny, překlepy
- [x] finaletest: test stavěl Káju mimo farmu (route místo world x); epilog: dlouhá chůze k oknu → stmívačka; shrnutí stop ve dvou bublinách
- [x] f3957f6 … 2db642b: HUD scénky, šipky k vetřelcům, vrána z Blenderu, četnost (muka, kříže, kameny, kmeny, sestavy, barikády), lampy v lešení, závora, cedule, karta úvodu, les za družstvem (hrdina v kopci), obchoďák, přistání ve večerním světle, hlášky z balíčku, nápověda ovládání u Kapitol, ikona exe, Codex review (3 nálezy opraveny)
- [x] Testy: self, phase, intro, uv, part2, finale, part3, part4, save (s --save-dir!), cover, arena, death, cat, box, barricade, walk, home, landing, bugreport – vše OK
- [x] e3b532f: střelba jen na obrazovce + sousedé nestřílejí do obchoďáku (Rich během dne), gamepad A ve scénkách, svítilna – nápověda
- [x] Finální balíček z čistého klonu: build/Invaze_testing-C1_2026-11-29.zip (b4e0f7c: po druhém Codex review + ikona exe ve všech velikostech), ověřen Linux exportem
- Gitea (192.168.1.46:3000) od ~15:50 nedostupná → pushnuto jen na GitHub; Giteu pushnout, až poběží
- Souhrn pro Riche: docs/TESTING_C1.md

## 2026-11-30 (Claude, Rich: „pokračuj ve vylepšování hry“)
- [x] 56c64e2 Vedlejší úkol „Slabikář“ (Rich: naučit se jazyk vetřelců a číst jejich texty): `scripts/part4/alien_primer.gd`, písmo s PUA kopiemi znaků (`tools/alien_font/make_alien_font.py`), `AlienScript.learn()` přepisuje nápisy po písmenech; 5 listů (paluba, nástěnka chodby A, vitrína v laboratoři, sčítání krav v hale, stolička ve strojovně); uložení `Save.run.alien`; test `--primertest`
- [x] Chodby lodi: A kajuty (šatna, jídelna s jídelníčkem, kajuta s kravami, uklízecí robot), B sklad kořisti ze Země (5 hromádek se štítky), C koberec a portréty velitele; certifikát na můstku. `--shot-xs` v lodi nefunguje, fotit po jednom `--p4x`.
- [x] Ptáci v lese (Rich: prolétají stromy): pěnkavy mířily na bidýlka v route x, ale létaly ve world x (posun ~1200 m) → nikdy nedosedly a letěly napříč lesem; teď world_x + let před první řadou stromů (z −1,9)
- [x] Tmavý kvádr na začátku JZD = „mechový balvan“ ze 3 kvádrů v `detail_pass.round3_forest` → zaoblené kameny (`detail_pass.boulder`). Nástroj `--pick=x:y[@s]` (scripts/dev/blink_probe.gd): co je pod pixelem snímku.
- [x] Codex review dnešních commitů (work/codex_review_primer.log, codex_review_corridors.log): 3 nálezy opraveny (poslední list odemykal celé písmo; `|` bez glyfu; prázdné palety s cedulemi v chodbě C)
- [x] Popředí lodi (`ShipPolish._ship_edge`): sady podle místností místo stejných 7 sestav všude; lékárničky na zdech 30 % → 12 %
- [x] Snímky všech kapitol bez SCRIPT ERROR
- [x] Večer: Vraní paseka (Rich: strašidelný les, mlha, blesky, vrány; zvolil noční les 2. části, atmosféra + boj) – `crow_clearing.gd`
- [~] `docs/TRIPO_KANDIDATI.md` – průběžný seznam modelů na převod do Tripo (Rich ochoten zaplatit)

## Běží (pozadí)
- Codex paseka: Hotovo částečně: omítka 0,96/1,06, šindel 1,47/0,85, prkna 1,49/0,95, kámen 1,24/1,17; presety a klasifikace pro route x 1622–1710. Válec studny, vlastní dveře a kind 4 (zelená cedule a vodorovné latě) klasifikátor obcházejí. Godot test sandbox nespustil; Claude ověří test a noční vzhled ve hře.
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
- Večer 2026-11-26 (2): závěrečný záběr s navigátory, dopravák v 2. mezeře, hlášky vysílačky, oprava navtest (dron drží obletovou trasu 1,2 s; 3/3 OK). Finální boss přepracován (7d77a23): kostrový heavy 1,6× s čepicí, chůze přes Locomotion/AlienRig, za pultem v 1. fázi, obchází pult ve 2., skok s razítkem a rázovými vlnami ve 3. (`--boss-shots=…%t` s `--start=mustek --p4x=5677`, `--legacy-boss`). PART4TEST OK. Vše pushnuto na `testing-v4`.
- Příště: Rich zahraje bosse (přeskočí Kája vlnu? není skok moc tvrdý? čepice/razítko), zjistit správný přepínač celohry s botem (`--test` nic nespouští), R1 blikání čeká na popis z hraní, rozhodnutí o finaletest a kostech jako výchozích.
- Let 2026-11-26 večer (větev `testing-v4` = `odbocky`, pushnuto po 45fadc5, dál jen lokálně): soumrak kolo 2, paluba za soumraku, bouřková stěna (`--storm-flash`), mezery v mracích (`FlightRoute.GAPS`), závěrečný záběr přistání (`--finale-shots`), přechod do moře mraků, vlak nad poli (`--train-here`), jasné ráno, moře mraků bez mléka (sRGB barvy vrcholů), mraky s tvarem (sRGB obláčků + přeladění soumraku), hlášky vysílačky (`FlightRoute.RADIO`). FLIGHTTEST vždy OK, PART3TEST OK po finále. Codex review hotové (1 nález opraven). Pushnuto.
- Soumrak u lodi, kolo 2 (commit po 9da2be0): pás oblohy nad mořem, obláčky zbarvené souběžně s oblohou, bez přepalu, jantarová světla navádění. FLIGHTTEST OK. Snímky `work/shots/fly_dusk4/sheet.png`, `fly_dusk6`. Paluba za soumraku hotová (sukně trupu s průzory, okna, reflektory, obsluha s terčíky), FLIGHTTEST OK. Snímky `work/shots/deck3`. Bouřková stěna v úseku V mracích hotová (`--storm-flash`, snímky `work/shots/storm4`). Mezery v mracích hotové (FlightRoute.GAPS, snímky `work/shots/gap1`).
- Hangár 68a050b (oblouková klenba, štít s nápisem, interiér, `--hangar-open`). Let: mračná podlaha bez hrany, bóje místo komínů, vzdálená loď až k palubě, méně mlhy, polní cesta s kolejemi (FLIGHTTEST a PART3TEST OK). Snímky letu: `work/shots/flyshots2.sh <tag>` (jeden běh, `--flight-shots`), přehled `--flight-cam=zpět,nahoru`.
- Letiště „z prázdného plátna“ (Rich 2026-11-26): nový `letiste_site.gd` – pruhy sečené trávy, dráha s prahy, plnicí plocha s přístřeškem a 2 Čmeláky, sklad PHM, příhradový stožár, meteobudka, pojezdová dráha s bránou, sklad agrochemikálií, kravín+stodola, větrolam (Tripo duby). Plot už neprochází věží a hangárem. Vrata hangáru: klidné panely. Popředí pročištěno. Hotovo 55ee18b (3 kola podle snímků, PART3TEST OK). Dráha (světlejší pás, bílo-oranžové tabule), cedule dílny a celá věž (kabina, ochozy, fasáda, interiér) – další commit.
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
- Sada testů hotová: žádná regrese z odbocky; opraveny zastaralé phasetest, turntest, part3test; card/vb jen jinak spouštěné; padá jen finaletest (rozhodnutí Richa), navtest opraven (dron drží obletovou trasu 1,2 s, 3/3 OK) – viz docs/PLAYTEST_2026-11-23.md

## Hotovo (commity na `odbocky`)
- b764592 Mise Micka (kočka) do hloubky, `--cattest`
- 9bab9d9 / ca0a035 / ff5f1a9 Runner a heavy s kostrou (opt-in), ragdoll podle rešerše, křižovatka v polích

## Poznámky
- Po přidání nové `class_name` vždy `godot --headless --path . --import`, jinak skripty nenajdou třídu.
- `pkill -f vzor` nesmí obsahovat text z vlastního příkazu (zabije i sebe).
- Čekací smyčky: nikdy `pgrep -f` na text, který je v příkazu smyčky (najde sám sebe a čeká navždy).
- Snímky části 3: `--start=<zóna> --p3x=<route x>` (ne `--shot-x`, to bere světové x a start ho přebije). Delegovaný agent: dát mu přesný příkaz a ověřit, že se snímky liší.
- Codex lokálně: `codex --search exec -m gpt-6.1-terra -s workspace-write …`; Blender v sandboxu Codexu nejde, skripty spouštím já.
