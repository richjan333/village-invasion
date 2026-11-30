# testing-C1 – verze pro testery na Windows (2026-11-29)

Větev `testing-C1` vznikla z `testing-v4` (celá hra). Claude samostatně, zadání Riche: detaily ve světě, četnost objektů,
návaznost animací a rozhovorů, Blender kde třeba, herní mechaniky, příprava pro testery na Windows.

## Balíček pro testery
- `tools/export_windows.sh` → `build/Invaze_testing-C1_<datum>.zip` (Invaze.exe, Invaze.pck, PRO_TESTERY.txt).
  Šablony exportu Godot 4.7.1 jsou v `~/.var/app/org.godotengine.Godot/data/godot/export_templates/4.7.1.stable/` (staženy z GitHubu Godotu).
- Vývojové složky (`work/`, `docs/`, `tools/`, `experiments/`, `addons/`) do balíčku nejdou (`export_presets.cfg`).
- Návod pro testery: [PRO_TESTERY.txt](PRO_TESTERY.txt) (spuštění, ovládání, F12, Kapitoly, co testovat, problémy).
- Ověřeno: Linux export ze stejného .pck naběhne, menu → Kapitoly → JZD hraje. Samotné .exe na Windows jsem spustit nemohl.

### Hotový balíček (2026-11-30 6:47, všechny animace)
`build/Invaze_testing-C1_2026-11-30.zip` (1,01 GB; sha256 začíná `670dc5d9…`), vyrobený z čistého klonu commitu `ec7704e`
(tedy přesně z gitu; v menu vpravo dole je verze „testing-C1 ec7704e“). Obsah: `Invaze.exe`, `Invaze.pck`, `PRO_TESTERY.txt`.
Ověřeno Linux exportem ze stejného klonu: menu, Kapitoly (JZD, Tuzex, Let, Paluba talíře, Přistání), F12 hlášení.
Nový balíček: `tools/export_windows.sh` (nejlépe v čistém klonu větve – `.import` soubory nejsou v gitu a pracovní kopie může mít jiné nastavení importu).

### Balíček 2026-11-30 večer (Slabikář, Vraní paseka, obtížnost, gag s vyklepáváním)
`build/Invaze_testing-C1_2026-11-30.zip` (1,02 GB; sha256 začíná `a61a02eb…`), z čistého klonu commitu `fe642d4` (pushnuto na Giteu i GitHub).
Ověřeno Linux exportem ze stejného .pck: Vraní paseka (2. část) a Slabikář (4. část) bez chyb. Ranní balíček přejmenován na `…_2026-11-30_rano.zip`.

## Novinky pro testery
| Co | Kde |
|---|---|
| **Kapitoly** v hlavním menu – nová hra od kteréhokoli místa (30 míst, Kája se zbraní) | `scripts/ui/chapters_panel.gd`, `Save.start_chapter` |
| **F12 = hlášení chyby** – snímek, místo, pozice, verze, PC, GPU, FPS, konec logu, vlastní poznámka; složka se otevře | `scripts/bug_report.gd` (autoload `BugReport`) |
| Verze v rohu menu (větev, commit, datum – zapisuje export) | `version.txt` při exportu |
| Cheaty F1–F10 jen ve vývojové verzi (v exportu `-- --cheats`) | `scripts/cheats.gd` |
| Export při prvním spuštění na celou obrazovku (okno 1920×1080 se nevejde na notebook) | `scripts/settings.gd` |
| Pauza → „Nahlásit chybu (F12)“ (i pro gamepad; snímek je ze hry, ne z menu) | `scripts/ui/pause_menu.gd` |
| Záložní vykreslování `--rendering-method gl_compatibility` ověřeno (JZD se vykreslí bez chyb) | návod |

## Mechaniky
- **Zásahový kříž** u zaměřovače: bílý = zásah, červený a větší = zabití.
- **Šipky na okraji obrazovky** k vetřelcům těsně mimo záběr (rodí se mimo obraz, často za zády).
- **Obtížnost** (Nastavení → Hra): Snadná / Normální / Těžká – zásahy ubírají 55 % / 100 % / 140 %, léčení v klidu do 60 / 35 / 25 HP. Platí hned.
- Režim scénky v HUD: při scéně na ÚV, v závěru JZD a v úvodu 3. části zmizí panely, úkol i zaměřovač, zůstanou titulky.

- **Žádná střelba z neviditelna** (Rich 2026-11-29: střelec mimo záběr v obchoďáku): vetřelci střílejí, jen když jsou na obrazovce;
  sousedé z ulice už nestřílejí do interiéru obchoďáku (stojí na stejném x, jen 400 m v hloubce, a cíl vybírali jen podle x/y);
  vetřelci v obchoďáku se rodí těsně za okrajem záběru, ne 30 m daleko na konci místnosti.
- Gamepad: tlačítko A přeskočí scénky, potvrdí restart po smrti, pokračování po konci části i konec hry (dřív jen Enter / mezerník).
- Svítilna: když se setmí, hra řekne klávesy (L svítilna / zapalovač, H zhasnout); silnější odlesk na Káju.

## Návaznost příběhu a rozhovorů (podle kontroly Codexu, `work/codex_dialogy_c1_report.md`)
- Krávy: Boženka „ráno jich bylo třiaosmdesát“ (3 zachráněné + 80 chybějících), na lodi „Osmdesát krav“ (bylo „Třista“).
- „Zahraniční stáž“ teď nejdřív zazní na ÚV (tajemník), až pak ji Kája cituje Boženě.
- 6:47 vs. „čtvrt na sedm“ → „ještě není ani sedm“; „normální úterý“ → „sobota“ (11. 5. 1984 byl pátek).
- Vrátný Novotný Kájovi tyká; „řídicí věž“, „JZD Rudý říjen“, překlepy (dojí, zlatý, ze zázemí).
- Dlouhé repliky rozděleny (Pospíšil v obchoďáku, velitel lodi, shrnutí stop v JZD), Boženčino počítání krav už nepřepíše další replika, závěrečné stránky drží podle délky.
- Tip při načítání o reaktoru odpovídá skutečné cestě (přes patra).
- Závěr JZD: dlouhá cesta Káji k oknu (až 30 s ticha) → krátké stmívání; nápověda „přeskočit“ nepřetéká do 3. části.
- 3. část: pozdravy z 2. části (Boženka „Stáž, prd!“, Pepa, hajný) se ráno neopakují a nemluví do scének.
- HUD: odpočet „Sousedé staví barikády“ se po startu dál v příběhu neukazuje; „OBČANÉ“ jen v 1. části; „ZÁPISNÍK“ jen ve 2. části.

## Svět – rozmístění a četnost
- Boží muka, strašáci a úly na polích mají minimální rozestupy (120 / 45 / 70 m) – dřív dvoje muka vedle sebe u cedule.
- Kamení v popředí polí 1,38 → 0,6 na metr; bílé trsy na pole3 pryč (četly jako střepy).
- Vrány: nový model z Blenderu (`tools/make_crow.py` → `assets/models/crow.glb`) místo tří černých kvádrů (na polích, na sloupcích, na plotu letiště).
- Sousedé v oknech/na střechách: sousední postavy (do 3 m) mají různé modely (dřív dvě stejné babičky vedle sebe ve Staré obci).
- Lampy na Sídlišti II stály uprostřed plošin lešení → posunuty do mezer.
- Cedule: sloupky za deskou (prořezávaly nápis), cedule u zadní brány JZD už nestojí za Zetorem, „VĚŽ – VSTUP“ nezakrývá rozpis směn.
- Závora u brány letiště kratší a níž (prořezávala nápis brány).
- Keříky na Sídlišti za ÚV v obrubníku (stály na asfaltu); stejné sestavy v popředí (kolo s kýblem, lavička, keře) mají rozestup.
- Les za družstvem (ráno): křížek u cesty byl každých ~35 m (jako hřbitov) → nejvýš jeden na 150 m. Noční les: velký kmen v popředí už ne v každém 30m úseku.
- Lampy lešení „Akce Z“ (Sídliště II) přesunuty do mezer mezi plošinami (stojí je kód `Level._street_lamps`).
- Šev mezi lesem a polem na začátku pole3 zakrývá pás keřů za cestou.
- Chodby lodi: žádný pevný rytmus 7/28 m (pořád stejná hromada beden na stejném místě) – náhodné rozestupy a nápisy.
- Načtená hra / start v kopcovitém lese za družstvem: hrdina stál uvnitř kopce a propadl se → postaví se na zem.
- Obchoďák: když Kája vedlejší úkol nechá být a jde dál, vrátí se hlavní úkol „Dojdi na konec obce“.
- Barikády z harampádí: každá má vlastních pár druhů krámů (trámy, žebříky, prkna, trpaslík…); dřív měla každá všech šest stejných.
- Přistání u družstva (konec hry) v podvečerním slunci místo zamlžené noční modři; nad talířem už nevisí štítek „ZEMĚDĚLSKÝ STROJ, 1 KS“ (prozrazoval pointu závěrečné stránky).
- Hlášky obránců za barikádami, sousedů v oknech a ošetřování v domech se berou z promíchaného balíčku (žádné opakování, dokud nezazní všechny); barikády mají jeden společný rytmus (dřív si skákaly do řeči), přibylo 8 hlášek.
- Start z Kapitol / načtení: krátce se ukáže nápověda ovládání (jinak ji tester přeskočil s úvodem); s gamepadem tlačítka gamepadu.

## Testy
Headless, vše prošlo: selftest, phasetest, introtest, uvtest, part2test, finaletest (opraven – stavěl Káju 1200 m mimo farmu a čekal WIN, který po přidání 3. části nenastane), part3test, part4test, savetest (pozor: jen s `--save-on --save-dir=…`, jinak píše do skutečných uložení), covertest, arenatest, deathtest, cattest, boxtest, barricadetest, walktest (projde 2. část: 3/3 stopy, 5/5 odpočívadel), hometest, landingtest, bugreporttest.
Codex review větve (`work/codex_review_c1.log`): 3 nálezy (ikony mimo git, hlášení bez ovládání gamepadem, zmizelý odpočet barikád) – opraveny.

## Výkon (RX 7700 XT, Ryzen 5 7600X, 2560×1362)
`--perfprobe`: finále JZD ~80 FPS, sídliště ~70 FPS, letiště ~84 FPS. GPU má rezervu (9–10 ms), limituje CPU: skripty 13–15 ms na snímek,
rozprostřené po mnoha uzlech (`--perf-bisect` nenašel jeden velký zdroj). Na slabším notebooku čekám 30–40 FPS; FPS je v každém hlášení F12.

## Co nechávám na Richovi
- Imatrikulace obou Čmeláků je v textuře stejná (OK-AIX).
- Interiér lodi (4. část) má v každé místnosti podobné rekvizity na podobných místech; při hraní to tolik nevadí, ale stálo by za samostatné kolo.
- Úvod hry „Soumrak nad vesnicí“ začíná v 6:47 ráno (Codex upozornil; nechal jsem jako metaforu).
- ÚV vs. MNV (satira, nechávám).
- Noční les (2. část) je hodně tmavý; zvýšení ambientu v `part2_env.gd` nemělo viditelný účinek (světlo lesa zřejmě řídí ještě něco dalšího) – vráceno.
- V popředí na začátku JZD (route x ≈ 1724) leží tmavý hranatý kus (nejspíš kámen z `forest_foreground.gd`), čte se jako krabice.
- Na Windows jsem .exe spustit nemohl; ověřený je Linux export ze stejného .pck z čistého klonu (menu, Kapitoly vč. letu, talíře a přistání, F12).

## Blikající kosočtverce na polích (Rich 2026-11-29) – OPRAVENO
Byly to NaN pixely: `ground_organic.gdshader` počítal `pow(COLOR.rgb, 2.2)` a barva vrcholu terénu byla na vlnitých polích místy lehce pod nulou.
Tenké proužky NaN se při pohybu kamery mihly na jeden snímek a bloom z nich udělal zářící kosočtverec (tyrkysový/černý střed = NaN v kanálech).
Postup: detektor záblesků na videu (`tools/blink_ab.sh`, `tools/blink_detect.py`) → s vypnutým bloomem 0 → bisekce skrýváním skupin (`--hide-vis=`)
→ terén polí → shader. Po opravě 23 → 0 ze 160 snímků (pole, les, pole3). Balíček 18:20 opravu obsahuje.

## Večerní přídavky (Rich: „přidej hezké efekty, modely i objekty“, „na začátku je nalevo prázdno“)
- Začátek mapy: za prvními zahradami druhá řada domků, stromy a ploty v mezerách, kaple s lipami, kravín se senem, studna, traktor.
- Model **čapího hnízda** na betonovém sloupu s čápem (`tools/make_stork.py`): nad střechami na začátku, na poli 2. části, u polní cesty 3. části.
- Model **mopedu Pionýr** (`tools/make_moped.py`) u plotů v 1. části a na dvoře JZD.
- **Nábojnice**: karabina a pistole vyhazují mosaznou nábojnici, brokovnice při přebíjení dvě červené patrony (`scripts/casings.gd`).

## Druhý večer (Rich: „celý začátek v domě si vem na paškál“, „animace chtějí detaily“)
- **Úvod v domě:** dům už nevisí v černé prázdnotě – stojí ve vesnici (skutečné domy a stromy ze hry, ranní nebe, plot, paneláky na obzoru), nad vesnicí krouží talíř.
  Během hledání přeletí talíř nízko nad střechou: měkký kužel světla projede pokoji, dům se otřese, lampy zablikají, rozhlas zapraská, Kája reaguje.
- Prohledatelná místa mají poskakující „?“; stačí 3 místa (bylo 4), pak Kája vzpomene na půdu. Telefonát jde odklikávat (Enter / mezerník / A).
- V domě se neukazuje panel „sestřeleno / občané / -4 m“.
- **Telefon:** ruka se sluchátkem u ucha, loket dopředu a dolů (dřív paže nad hlavou a sluchátko u krku). Šňůra vede k ruce.
- **Postel:** Kája leží v posteli (vznášel se nad matrací); skutečné modrobílé proužkované pyžamo (`tools/make_pajama_tex.py`), dřív byla „pyžamem“ jen přebarvená bunda.
- **Flinta přes rameno:** ruce ji už nesvírají nad hlavou, blízká ruka drží řemen. Hledání u postele: dřep před postelí (stál na matraci).
- **Přebíjení:** brokovnice dolů k pasu s hlavní dolů, karabina a pistole k hrudi, Kája se dívá na zbraň (dřív se přebíjelo v míření u oka).
- Nové modely: dodávka **Škoda 1203** (`tools/make_van.py`) na JZD a občas na parkovištích. Stopy po kulkách na zdech a autech i v boční ulici.
- Barikády mají zase objemné krámy vespod (trámy a žebříky naležato dělaly nízké hromady, které nevypadaly jako kryt).
- **Smrt Káji:** kolena se podlomí, pád na záda, zbraň klesne (dřív strnulý pád). **Útěk souseda** po rozbití barikády končí ve dveřích domu se zvukem dveří.
- **Krávy v závěru:** dopad s doskokem, rozejdou se po ohradě a pasou se; vedle ohrady odklušou pryč (dřív se kupily na jednom místě a vedlejší zajely do země).
- Seznam animací a stav: `work/ANIMACE_C1.md`. Headless testy: `tools/run_tests.sh <jména>`.

## Jak se pracovalo (analýza session)
- **Smyčka:** snímky všech 30 kapitol + snímky ze středu zón + nahrávky scének (`tools/record.sh`, kontaktní archy přes ffmpeg) → nález → oprava → headless test → nový snímek. Nejvíc nálezů daly snímky ze středu zón a kontaktní archy videí (opakování hlášek, prázdný epilog, uvízlý autopilot).
- **Codex:** kontrola textů (25 nálezů, většina převzata) a dvakrát review větve (5 nálezů, všechny opraveny). Review po menších commitech (`--commit <sha>`) doběhne za pár minut.
- **Co zdržovalo:** visící procesy Godotu po `timeout` (flatpak/bwrap je nezabije) – dva běžely hodiny a zpomalily vše tak, že to vypadalo na zaseknutí hry; `savetest` bez `--save-dir` zapsal do skutečných uložení (vráceno). Kontrolovat `ps -C godot-bin` po každém timeoutu.
- **Na co si dát pozor příště:** balíček pro testery vyrábět z čistého klonu (pracovní kopie má jiné `.import`), ověřit exportované spuštění, ne jen editor.

## 2026-11-30 (Claude samostatně do 15:00; Rich: „pokračuj ve vylepšování hry“)
- **Vedlejší úkol „Slabikář“** (Rich: naučit se jazyk vetřelců a číst jejich nápisy): posádka se učí česky z ukradeného školního slabikáře.
  Kniha leží v bedně „ZEMĚ – ŠKOLA“ na palubě (Kája si jí při příletu všimne), čtyři vytrhané listy jsou po lodi (nástěnka v chodbě A,
  vitrína v laboratoři, sčítání krav v hale, automat na seno ve strojovně). Každý list naučí pár písmen a ta se na **všech** nápisech lodi
  hned ukážou česky – nápisy jdou číst postupně. Panel se stránkou, počitadlo „SLABIKÁŘ n/5“, písmena se ukládají. Po celém slabikáři
  si Kája přečte certifikát velitele a velitel na to v úvodu souboje odpoví. Podrobně: `docs/alien_script.md`, test `--primertest`.
- **Chodby lodi** mají každá svůj ráz: A kajuty posádky (šatna, jídelna s jídelníčkem „PO: SENO…“, kajuta „dočasně krávy“, uklízecí robot),
  B sklad kořisti ze Země (lednice s televizí, kytara a zesilovač, strašák s kolečkem, gauč „rezervováno: velitel“, psí bouda – každé se štítkem),
  konec C koberec a portréty velitele. Nápisy jsou v písmu posádky – další důvod se ho naučit.
- **Ptáci v lese** (Rich: prolétají stromy): pěnkavy mířily na bidýlka v jiných souřadnicích (o ~1200 m vedle), nikdy nedosedly a letěly
  napříč lesem skrz stromy. Teď sedají na sloupky u cesty a létají před první řadou stromů. Hejno špačků u polní cesty (3. část) kroužilo
  v korunách háje – drží se před ním.
- **Tmavý kvádr na začátku JZD** byl „mechový balvan“ ze tří kvádrů → zaoblené kameny s mechem.
- Vývojový nástroj `--pick=x:y` (co je pod pixelem snímku) – takhle se kvádr našel.
- **Popředí lodi**: v pásu před kamerou byla v celé lodi stejná sedmice sestav (stolek s červenou krabicí, tři lahve, lampa…) v každém záběru.
  Teď má každá místnost svou sadu (kufry v chodbě, chladicí box se zkumavkami v laboratoři, trpaslík a kolo ve skladu, balík sena v hale),
  větší rozestupy a občas volné místo. Lékárniček na zdech je méně.
- Codex review dnešních změn: 3 nálezy opraveny (poslední list slabikáře sám odemkl celé písmo; čárky `|` bez znaku v písmu; prázdné palety s cedulemi v chodbě C).
- `docs/TRIPO_KANDIDATI.md`: průběžný seznam modelů k převodu do Tripo kvality s odhadem kreditů.

### Večer 2026-11-30: Vraní paseka (Rich: „strašidelná lesní část – mlha, blesky, vrány… Ravenholm, ale přeloženo“)
Vlastní česká verze strašidelného místa (nic převzatého z Half-Life): druhá polovina nočního lesa (route x 1628–1704) je **Vraní paseka** –
mýtina, kde hajný viděl stoupat krávy do talíře.
- Opuštěná hájovna s propadlou střechou, dveřmi vrzajícími ve větru a lampou, která v okně svítí, i když tam nikdo nebydlí; rozbitý plot,
  studna, křivé dřevěné kříže, suché stromy, cedule „VRANÍ PASEKA“, hustá mlha u země. Přední řady smrků vykácené.
- **Bouřka**: v pasece blesk každých 5–11 s (studený záblesk, klikatý blesk na nebi, hrom), ve zbytku lesa občas vzdálený. Blesk na okamžik
  ukáže tmavé postavy stojící hluboko mezi stromy – při dalším už stojí jinde.
- **Vrány** na střeše hájovny, plotě, studni, křížích a sloupcích; při blesku, výstřelu nebo když Kája přijde blízko vzlétnou a krouží
  nad pasekou a krákají. Pěnkavy do paseky nelétají.
- Lekačka při prvním průchodu kolem hájovny: blesk přímo nad hlavou, dveře prásknou, lampa v okně zhasne („…Je tam někdo? Haló?!“),
  po chvíli se dveře zase se zavrzáním otevřou a lampa znovu svítí.
- Výkon: paseka i s nepřetržitou bouřkou ~80 FPS (možných) na RX 7700 XT, stejně jako zbytek lesa.
- Název zóny „VRANÍ PASEKA“, Kájova replika při vstupu, vlastní ambientní zvuk (vítr, vrány, žádná kukačka).
- Nové setkání u hájovny (x 1645): „Z mlhy u hájovny něco leze“ – vrtáci ze země a běžci z obou stran.
- Kód `scripts/part2/zones/crow_clearing.gd`, zvuky `tools/make_storm_audio.py` (hrom, vzdálený hrom, vrzání). Snímky: `--start=forest --shot-x=1650 --storm-flash`.
- Codex review Vraní paseky (`work/codex_review_paseka.log`): 4 nálezy opraveny (počet setkání v kontraktním testu lesa, záblesk zůstal
  svítit po odchodu z lesa uprostřed blesku, po smrti/teleportu z paseky se do HUD vypsalo „LES“ místo skutečné zóny, první blízký blesk
  mohl po vstupu čekat až 26 s).
- Scénový test `scripts/part2/zones/forest_jzd_test.tscn` hlásil „heavy blocked“ na 24 místech lesa: sonda ukázala, že pokaždé narážel
  jen na terén hrbolaté cesty (`LaneCollider`), ne na překážku. Test terén cesty vynechává a prochází (FOREST_JZD_TEST OK).

### Noc 2026-11-30 (Rich: „pokračuj“, textury Codexem, obtížnost a rozložení protivníků, znovu překryvy)
- **Obtížnost mění i počet vetřelců** (dřív jen sílu zásahů): Snadná o jednoho méně v každé skupině setkání, v 1. části méně živých
  vetřelců a pomalejší přísun; Těžká naopak. Rozbor rozložení protivníků po celé hře: `docs/OBTIZNOST.md`.
- **Textury Vraní paseky od Codexu** (omítka, šindel, prkna, kámen) a hájovna čitelná v noci.
- **Audit překryvů** (`--audit-overlap`, 1. část i celá 2.–4. část): opraveno – moped u brány JZD stál uvnitř stohu sena, nákladní robot na
  palubě lodi projížděl Čmelákem a bednami, dvě kryokomory v chodbě A rostly do sebe, dva stohy sena v JZD stály v sobě, moped v 1. části
  v bedně. Ostatní nálezy jsou záměrné (povalený sud u ohně, plot ve spáleném kruhu, nakloněné rozbité ploty, hranice dříví, vetřelec visící
  ze sušáku) nebo dvojí započtení stejného objektu.
- Test lesa `forest_jzd_test` opraven (hlásil terén cesty jako překážku).
- Kameny, trsy a kapradí rozhazované po zemi (`GroundScatter`) se nově vyhýbají předmětům z registru (lavičky, koše, sudy…) – kámen ležel
  mezi nohama lavičky. Lavičky a koše v popředí sídliště stojí na dlaždici, ne na holém asfaltu silnice.
- **Gag s vyklepáváním vetřelce** (sídliště za ÚV, Rich: „přeanimuj“): sušák má skutečnou výšku (byl 3,4 m – děda na vetřelce nedosáhl),
  vetřelec s kostrou visí přes tyč jako koberec (trup a ruce dolů, nohy za tyč, houpe se ve větru, rozhlíží se), každá rána ho rozhoupe,
  zmáčkne, rozhodí mu ruce a vyklepe z něj prach (čím dál méně). Děda se napřahuje celým tělem, po třetí ráně si odfrkne nad prachem,
  poslední ranou vetřelce shodí, ten se zplácne na zem a cuká nohou; pak ho děda chytí za ocas a odtáhne na zádech do vchodu.
  Před sušákem už nestojí šňůra s prádlem ani rozvodná skříň (zakrývaly ho). Kód `scripts/part2/actors/carpet_alien.gd`, `Part2Cast._granny_gag`.
