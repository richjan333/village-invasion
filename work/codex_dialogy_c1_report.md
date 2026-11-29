# Kontrola dialogů a textů – Invaze nad Lhotou

Kontrola zdrojových skriptů `scripts/**/*.gd`, 29. 11. 2026. Řazeno podle dopadu na porozumění hře. Opravy jsou návrhy; nic ve hře nebylo změněno.

## Rozsah a metoda

Prošel jsem české řetězce ve skriptech a jejich použití: úvod a domácnost, ulice a vedlejší mise, ÚV, stopy a JZD, cestu na letiště, let, loď, finále, menu, HUD, načítací tipy a nápisy. Prověřil jsem i podoby bez diakritiky a texty vytvářené z tabulek či za běhu. Interní identifikátory, komentáře, testy a obrazovky určené pouze vývoji nepočítám mezi hráčské texty. Zohlednil jsem podmínky spuštění a časování z kódu; hra nebyla spuštěna a přístupnost jednotlivých cedulí ani skutečná čitelnost na obrazovce nebyla ověřena hraním. Nejde o úplný přepis všech správných textů; níže jsou nálezy.

U limitu cca 110 znaků počítám samotný zobrazovaný text včetně mezer a interpunkce, u rozpoznané repliky bez oddělené jmenovky mluvčího. Delší trvalý text menu či instrukce automaticky nepovažuji za chybu. Zobrazená délka neříká sama o sobě, zda hráč stihne číst: uvádím též čas a případné předčasné přepsání. Hovorové tvary jako „seš“, „maj“ a „dobrý“ pokládám v přímé řeči za součást stylu.

## Vysoká závažnost – matoucí průchod a zásadní návaznost

### 1. Tip radí řešit neexistující úkol s reaktorem

- **Místo:** `scripts/ui/loading_screen.gd:41`.
- **Původní text:** „Reaktor se nedá střílet donekonečna. Hledej jiný způsob.“
- **Návrh:** „V reaktorové věži je cesta dole zapečetěná. Přejdi ji přes patra.“
- **Proč:** Aktuální úkol ve `scripts/part4/part4_story.gd:236` vede po schodech přes věž; v dané části není podle skriptů úkolem ničit reaktor. Tip může hráče přimět zkoušet nesprávnou mechaniku. Navržený text odpovídá skutečné trase.

### 2. Počet krav se mění mezi 80, 83 a 300

- **Místa a původní texty:** `scripts/part2/jzd_finale.gd:518`: „Teta Boženka: Tři? Kájo, ráno jich bylo osmdesát!“; `scripts/part3/part3_story.gd:123`: „Tři krávy jsou doma. Osmdesát jich chybí.“; `scripts/part4/part4_story.gd:215`: „Čmelák stojí na přistávací ploše. Někde pod podlahou je osmdesát krav.“; `scripts/part4/part4_story.gd:311`: „Kája: Třista krav ve skleněných koulích. Tamta vedle žvýká.“; `scripts/part4/part4_story.gd:330`: „Kája: Takhle je nosit nebudu. Osmdesát krav po jedné? To je na týden.“
- **Návrh:** Pokud má být po záchraně tří dalších **80 unesených**, změnit Boženčinu větu na „Tři? Kájo, ráno jich bylo třiaosmdesát!“ a text při vstupu do haly na „Kája: Osmdesát krav ve skleněných koulích. Tamta vedle žvýká.“ Alternativně sjednotit všechna čísla podle jiného zvoleného součtu.
- **Proč:** Při původních 80 kusech a třech zachráněných chybí 77; karta a pozdější replika ale tvrdí, že jich chybí 80. „Třista“ je navíc chybně zapsané a údaj 300 bez vysvětlení odporuje okolním 80. V závěru `scripts/part4/part4_landing.gd:582` Boženka počítá „Osmdesát jedna, osmdesát dvě…“; i tento vtip a stávající kusy v ohradě je při volbě celkového počtu třeba vzít v úvahu, nevyplývá z něj však jednoznačně konečný celkový počet.

### 3. Zahraniční stáž je zmíněna dříve, než ji někdo označí za stáž

- **Místa:** `scripts/part2/part2_cast.gd:424`, také záložní replika `scripts/part2/jzd_finale.gd:461`.
- **Původní text:** „Kája: Teto! Kde jsou krávy? Na ÚV říkali zahraniční stáž.“ / „Kája: Tak tohle je ta zahraniční stáž?“
- **Návrh:** „Kája: Teto! Kde jsou krávy? Na ÚV nevědí, kam zmizely.“ / „Kája: Tak takhle ty krávy mizí?“
- **Proč:** Na ÚV předseda naopak říká „A my nevíme kam“ (`scripts/uv_scene.gd:13`). Formulace „Dobytek vyslán na zahraniční stáž“ vzniká až v pozdějším možném úředním hlášení (`scripts/part2/jzd_finale.gd:437`), a to jen pro některé počty stop. Následující Boženčino „Stáž, prd!“ na řádku 428 by se po této opravě také mělo přepsat, např. „Žádná záhada! Odvezli je nahoru, světlem! Za kravínem se zase rozsvítilo – běž, já tě odsud kryju!“

### 4. Listopadový odběr se spojuje s květnovým únosem

- **Místo:** `scripts/part2/zones/zone_industry.gd:42–43`.
- **Původní text:** „Elektrikář Kuba: V listopadu po půlnoci dvacetkrát větší odběr. Vedení přes pole k JZD drží dvě stě kilowatt ve tmě.“ / „Elektrikář Kuba: Ty odběry sedí přesně na časy, kdy zmizely krávy.“
- **Návrh:** „Elektrikář Kuba: V noci po půlnoci dvacetkrát větší odběr. Vedení přes pole k JZD drží dvě stě kilowatt i ve tmě.“ Druhou větu ponechat, pokud jde o současný únos.
- **Proč:** Úvod datuje děj na 11. května 1984 (`scripts/story.gd:128`). Listopad může být minulý, ale následné výslovné propojení s časy zmizení krav vyžaduje vysvětlení půlročního odstupu, které hra v těchto replikách nedává. Stopový list na řádcích 372–373 o listopadu nemluví.

### 5. Dvě různá pravidla pro štít talíře – jeden vývojový text nevydávat za pravidlo hry

- **Místo:** `scripts/main.gd:1088`.
- **Původní text:** „Oranžový ŠTÍT drží, dokud létá doprovod. Pak střílej do talíře!“
- **Návrh:** „Talíř má štít. Střílej do něj, až začne táhnout krávu.“
- **Proč:** Aktuální bojový HUD ve `scripts/part2/jzd_finale.gd:216–218,356–358` říká, že štít padá při tažení krávy, nikoli po zničení doprovodu. **Omezení:** tento konkrétní text je pod vývojovým přepínačem `--shot-ui` a není doklad chyby při běžné hře; uvádím jej zvlášť kvůli matoucím screenshotům a vývojovým ukázkám.

## Střední závažnost – čas, oslovení a návaznost

### 6. Čas telefonátu neodpovídá úvodní kartě

- **Místa:** `scripts/story.gd:128`, `scripts/story.gd:459`.
- **Původní text:** „11. května 1984, 6:47“ / „KÁJA: Z okna? Strejdo, vždyť je teprve čtvrt na sedm…“
- **Návrh:** „KÁJA: Z okna? Strejdo, vždyť ještě není ani sedm…“
- **Proč:** Po 6:47 už není čtvrt na sedm. Obdobná replika o „šest ráno“ (`scripts/story.gd:332`) je spíše hrubé zaokrouhlení rozespalého člověka, nikoli stejně jistá chyba.

### 7. Den v týdnu neodpovídá datu, pokud neuplynulo několik dní

- **Místo:** `scripts/part4/part4_story.gd:218`.
- **Původní text:** „Kája: Tak. Dole samé mraky, nahoře večerní obloha a přede mnou vchod. Normální úterý.“
- **Návrh:** „Kája: Tak. Dole samé mraky, nahoře večerní obloha a přede mnou vchod. Normální den.“
- **Proč:** 11. května 1984 byl pátek; další ráno by byla sobota. Děj sice může přeskočit více dní a „normální úterý“ může být záměrná nadsázka, ale takový časový skok skripty výslovně nevyznačují. Návrh zachovává ironii bez vnucení délky děje.

### 8. Titul a úvod první části hovoří o jiné denní době

- **Místa:** `scripts/save_game.gd:16`, `scripts/story.gd:128`.
- **Původní text:** „Soumrak nad vesnicí“ / „11. května 1984, 6:47“.
- **Návrh:** Název části „Ráno nad vesnicí“; případně úmyslně zachovat „Soumrak“ jako metaforu a nechat jej potvrdit autorem.
- **Proč:** Úvod výslovně začíná ráno. „Soumrak“ může být obrazný název konce dosavadního světa, proto nejde o jistou faktickou chybu.

### 9. Vrátný Novotný střídá vykání a tykání Kájovi

- **Místo:** `scripts/part2/zones/zone_industry.gd:34,39`.
- **Původní text:** „Vrátný Novotný: Kdo je? Aha, Kája. Tak to je jiné, vás znám, tak projděte. Jenom to nikomu neříkejte.“ / „Novotný: Propustku ukaž, pak můžeš utíkat.“
- **Návrh:** Při sjednocení na tykání: „Vrátný Novotný: Kdo je? Aha, Kája. Tak to je jiné, tebe znám, tak projdi. Jenom to nikomu neříkej.“
- **Proč:** Obě repliky patří téže pojmenované postavě a spouštějí se v blízkosti hráče. Přepnutí může být záměrné, ale v textu k němu není důvod. Podobně předseda a tajemník v ÚV Kájovi nejprve vykají (`scripts/uv_scene.gd:17–19`), zatímco tajemník mu v závěru tyká (`scripts/uv_scene.gd:219`): možný záměrný přechod po seznámení, stojí za autorské rozhodnutí.

### 10. Neupřesněné „předtím“ při odpočinku v hájovně

- **Místo:** `scripts/part2/part2_checkpoint.gd:14`.
- **Původní text:** „KÁJA: Hajný tu má lékárničku i čaj. Ráno po svozu se hodí obojí.“
- **Návrh:** „KÁJA: Hajný tu má lékárničku i čaj. Po tom svozu se hodí obojí.“
- **Proč:** „Ráno po svozu“ může znamenat až následující ráno, zatímco přechod ze svozu na cestu traktorem neobsahuje výslovný střih přes noc. Úprava ponechává časový průběh otevřený.

### 11. Předčasně přepsaná replika v závěru

- **Místo:** `scripts/part4/part4_landing.gd:582–584`.
- **Původní text:** „Boženka: Osmdesát jedna, osmdesát dvě… Jedna ve skafandru! Ta si rozmyslí, co po nás chce.“
- **Návrh:** Ponechat text a další větu pustit až po 5 sekundách; případně zkrátit na „Boženka: Osmdesát jedna, osmdesát dvě… Jedna ve skafandru!“
- **Proč:** `_say` žádá 5 s, ale už po 3,4 s další `_say` přepíše stejný titulek Kájovou replikou. Jde o doložený problém časování, bez ohledu na délku textu.

## Střední závažnost – příliš dlouhé časované texty

### 12. Rozhlas v obchodním domě

- **Místo:** `scripts/mall/mall_mission.gd:70`.
- **Původní text:** „REPRODUKTORY OBCHODNÍHO DOMU: ...krrr... tady Pospíšil, vedoucí... zavřel jsem se v zázemí u ústředny... [pískot] ...ten pískot je k nám táhne!!!“
- **Návrh:** Rozdělit na dvě postupné repliky: „REPRODUKTORY OBCHODNÍHO DOMU: …krrr… tady Pospíšil, vedoucí. Jsem zavřený u ústředny…“ / „REPRODUKTORY OBCHODNÍHO DOMU: …[pískot] Ten pískot je táhne k nám!“ Každé dát vlastní dobu čtení.
- **Proč:** Po oddělení mluvčího zůstává asi 115 znaků na 5 s; navíc hráč poslouchá důležitou instrukci během pohybu. Výpustky `...` lze sjednotit na typografické `…`; více vykřičníků je možné ponechat, pokud patří ke stylu paniky.

### 13. Rozuzlení v obchodním domě je v jediné dlouhé zprávě

- **Místo:** `scripts/mall/mall_mission.gd:220`.
- **Původní text:** „Kája vytáhl zástrčku z ústředny. Pískot utichl a z reproduktoru ještě zachrčelo: „...Pospíšil, vedoucí. Chlapče, ty jsi mě zachránil! Vem si aspoň tu rohlíkovou přepážku.““
- **Návrh:** Rozdělit: „Kája vytáhl zástrčku. Pískot utichl.“ / „Pospíšil: Chlapče, ty jsi mě zachránil! Vem si aspoň tu rohlíkovou přepážku.“ Každý text zobrazit samostatně dost dlouho.
- **Proč:** Celé vyprávění má 171 znaků; volání sice uvádí 5,6 s, ale po 3,2 s jej další zpráva přepíše ve stejném pruhu (`scripts/mall/mall_mission.gd:221–223`, `scripts/hud.gd:536–540`). Oddělení repliky od vypravěče současně odstraní problematickou kombinaci úvodní výpustky a vložených uvozovek. V reportu jsou vnější české uvozovky jen pro označení celého citátu; v samotném zdroji jsou vnitřní uvozovky kolem Pospíšilových slov správně párové.

### 14. Velitelovo vysvětlení původu únosů

- **Místo:** `scripts/part4/part4_story.gd:472`.
- **Původní text:** „Velitel: Vaše hlášení. Podle statistik jsou nejvýkonnější obyvatelé planety krávy. Dojnice Jarmila, plán splněn na stočtyřicet procent.“
- **Návrh:** Dvě bubliny: „Velitel: Podle vašich statistik jsou nejvýkonnější obyvatelé planety krávy.“ / „Velitel: Dojnice Jarmila, plán splněn na sto čtyřicet procent.“
- **Proč:** Bez jmenovky má replika 126 znaků na 5,4 s a nese důležitou pointu. Základní číslovka se zde píše odděleně: „sto čtyřicet“.

### 15. Úvodní karta hry

- **Místo:** `scripts/story.gd:128`.
- **Původní text:** „Kája ještě spí. Z rádia hlásí cvičný poplach. Nad vesnicí se ale snáší stříbrné talíře a strejda Milan to pochopil jako první.“
- **Návrh:** „Kája ještě spí. Rádio hlásí cvičný poplach. Nad vesnicí se snášejí talíře. Strejda Milan už ví, že nejde o cvičení.“
- **Proč:** Text má 126 znaků, karta má parametr držení 3,6 s. I zkrácené znění je vhodné nechat déle nebo rozdělit; čte se zároveň s názvem, datem a časem.

### 16. Dynamické shrnutí všech stop přesahuje limit

- **Místa:** `scripts/part2/jzd_finale.gd:430–434,465–470,520–523`.
- **Původní text při všech třech stopách:** „Kája: konev dopadla na střechu shora; Kubův list o vysokém nočním odběru k JZD; spálený kruh se stopami jen dovnitř – a teď to vidím na vlastní oči. Všechno do sebe zapadá.“
- **Návrh:** Rozdělit podle skutečně nalezených stop, např. „Kája: Konev na střeše, noční odběr a spálený kruh…“ / „Kája: Teď to vidím na vlastní oči. Všechno do sebe zapadá.“ Dynamicky vynechávat chybějící stopy.
- **Proč:** Varianta se třemi stopami má 166 znaků bez jmenovky. Kód sice délce přizpůsobuje dobu zobrazení, takže ji nelze prohlásit za objektivně nečitelnou, stále však přesahuje požadovaných cca 110 znaků na bublinu.

### 17. Dvě dlouhé závěrečné stránky mají krátký pevný čas

- **Místa a původní texty:** `scripts/part4/part4_landing.gd:591`: „ZÁPIS DO EVIDENCE / Ráno přijel předseda z ÚV. Dvakrát obešel talíř, poklepal na něj a otevřel knihu. / „Zemědělský stroj, jeden kus. Pořízeno z vlastních zdrojů. Zásluhy si zapíšu osobně.““; `scripts/part4/part4_landing.gd:593`: „ZEMĚDĚLSKÉ NOVINY / ÚSPĚŠNÁ SKLIZEŇ V JZD RUDÝ ŘÍJEN / Plán splněn na 140 %, dojnice Jarmila vzorným pracovníkem. / O vetřelcích ani slovo. / Kája noviny složil a strčil do kapsy.“ Lomítka zde označují zalomení řádků.
- **Návrh:** První stránku zkrátit na „ZÁPIS DO EVIDENCE / Předseda obešel talíř a zapsal: / „Zemědělský stroj, 1 ks. Pořízen z vlastních zdrojů.““ Druhou na „ZEMĚDĚLSKÉ NOVINY / ÚSPĚŠNÁ SKLIZEŇ V JZD RUDÝ ŘÍJEN / Plán: 140 %. Jarmila je vzorná pracovnice. / O vetřelcích ani slovo.“ Nebo stránky rozdělit a poskytnout delší či hráčem potvrzovaný čas.
- **Proč:** Mají přibližně 187 a 174 znaků včetně zalomení, na každou připadá stejná prodleva 4,8 s plus prolínačky (`scripts/part4/part4_landing.gd:601–608`). Jde o závěrečné vyprávění, ne o trvalé menu.

## Nižší závažnost – jazyk a jednotnost názvů

### 18. Překlep v epilogu

- **Místo:** `scripts/part4/part4_landing.gd:592`.
- **Původní text:** „Cedule u ohrady konečně platí: / STAV DOBYTKA ODPOVÍDÁ EVIDENCI. / Boženka doí. Jarmila ve skafandru žvýká.“
- **Návrh:** „Cedule u ohrady konečně platí: / STAV DOBYTKA ODPOVÍDÁ EVIDENCI. / Boženka dojí. Jarmila ve skafandru žvýká.“
- **Proč:** Chybí písmeno „j“ ve slově „dojí“. Lomítka označují zalomení řádků.

### 19. Shoda oslovení

- **Místo:** `scripts/part2/part2_cast.gd:422`.
- **Původní text:** „Teta Boženka: Kájo! Chlapče zlatá, ty jsi tu! Teta tu drží frontu sama.“
- **Návrh:** „Teta Boženka: Kájo! Chlapče zlatý, ty jsi tu! Teta tu drží frontu sama.“
- **Proč:** Přívlastek se má shodovat s mužským oslovením „chlapče“; alternativně „Duše zlatá“ zachová ženský tvar.

### 20. Předložka před „zázemí“

- **Místo:** `scripts/mall/mall_mission.gd:173`.
- **Původní text:** „KÁJA: Dovnitř. WASD – pohyb, myš – míření. Pískot jde odněkud z zázemí.“
- **Návrh:** „KÁJA: Dovnitř. WASD – pohyb, myš – míření. Pískot jde odněkud ze zázemí.“
- **Proč:** Kvůli výslovnosti se zde předložka vokalizuje na „ze“.

### 21. Účelové přídavné jméno u věže

- **Místo:** `scripts/part3/part3_story.gd:90`.
- **Původní text:** „Vylez na řídící věž. Operátor ví, kde jsou klíče od hangáru.“
- **Návrh:** „Vylez na řídicí věž. Operátor ví, kde jsou klíče od hangáru.“
- **Proč:** Věž je určena k řízení provozu; jde o účelové přídavné jméno „řídicí“. Viz [pravidlo ÚJČ pro účelová a dějová přídavná jména](https://prirucka.ujc.cas.cz/?id=750). Tento text je při startu z uloženého bodu věže; v běžném průchodu se nemusí objevit.

### 22. Název družstva v zápisu s malými písmeny

- **Místa a původní texty:** `scripts/part2/part2.gd:292`: „JZD Rudý Říjen →“; `scripts/part2/part2_evidence.gd:172`: „JZD Rudý Říjen“; `scripts/part2/zones/fields_crossroads.gd:51`: „↑  JZD Rudý Říjen  3 km“; `scripts/part2/zones/fields_details.gd:95`: „JZD Rudý Říjen →“; `scripts/part2/part2_cast.gd:406`: „Kája: JZD Rudý Říjen. Tady dojí teta Boženka… Teto?! Jsi tu?“.
- **Návrh:** V těchto smíšených zápisech sjednotit na „JZD Rudý říjen“. Například „JZD Rudý říjen →“ a „Kája: JZD Rudý říjen. Tady dojí teta Boženka… Teto?! Jsi tu?“
- **Proč:** `scripts/save_game.gd:32` už používá podobu „JZD Rudý říjen“; všechny velké litery na vývěsních štítech rozdíl nerozlišují. U názvu podle historické události je malé „ř“ obvyklá pravopisná podoba, pokud autor nezvolil jiný oficiální zápis. Vývojové texty `scripts/main.gd:1087,1798` a nepoužívané pole `next` ve `scripts/part2/zones/zone_industry.gd:374` mají stejnou podobu s velkým Ř; neuvádím je jako potvrzené texty běžného průchodu.

### 23. Číslovka ve zvláštní variantě při zachování 300

- **Místo:** `scripts/part4/part4_story.gd:311`.
- **Původní text:** „Kája: Třista krav ve skleněných koulích. Tamta vedle žvýká.“
- **Návrh:** Pokud by se autoři rozhodli ponechat 300, „Kája: Tři sta krav ve skleněných koulích. Tamta vedle žvýká.“ Jinak použít sjednocené číslo z nálezu 2.
- **Proč:** Základní číslovka „tři sta“ se píše odděleně. Tento bod neopravuje příběhový nesoulad počtů.

### 24. Druhá část má dva odlišné názvy

- **Místa:** `scripts/save_game.gd:16`, `scripts/uv_scene.gd:201`.
- **Původní text:** „Kam zmizely krávy?“ / „2. část: Tajemství zmizelých krav“.
- **Návrh:** Sjednotit na „Tajemství zmizelých krav“, například ve slovníku názvů části použít stejný text.
- **Proč:** Názvy se zobrazují v různých hráčských obrazovkách pro stejnou část hry. Není to příběhový rozpor, ale může to mást při výběru kapitoly a načítání.

## Dobové reálie a záměrná stylizace

### 25. Vesnický „Ústřední výbor“ jako místní úřad – historická licence

- **Místa a původní texty:** `scripts/main.gd:661`: „Dojdi na konec obce – na ÚV“; `scripts/arena.gd:194`: „Vejdi do Ústředního výboru“; `scripts/uv_scene.gd:13`: „PŘEDSEDA: Soudruhu, krávy zmizely. Všechny. A my nevíme kam.“
- **Návrh pro historicky věrnější prostředí:** „Dojdi na konec obce – na MNV“; „Vejdi do místního národního výboru“; titul předsedy ponechat. Při této variantě sjednotit související cedule, repliky, názvy oblastí a technické odkazy podle konkrétního použití.
- **Proč:** Dobové dokumenty rozlišují místní národní výbory a vyšší orgány; [parlamentní dokument z roku 1981](https://www.psp.cz/eknih/1981cnr/tisky/t0021_00.htm) popisuje místní národní výbory ve střediskových obcích. Celostátní ústřední výbor ve vesnici vykonávající roli místní správy je nepravděpodobný. **Nejde o jistý anachronismus:** ÚV jako instituce v roce 1984 existoval a hra jej může záměrně absurdně umístit do Lhoty. Zásah by měnil opakovaný satirický motiv, a proto je to autorská volba, ne mechanická korektura.

## Prověřeno bez jednoznačného nálezu

- „SPARTAKIÁDA 1985“ na `scripts/level.gd:546` není sama o sobě anachronismus v květnu 1984: přípravy a publikace k akci existovaly předem, viz [Národní knihovna ČR – podklady ke spartakiádě 1985](https://www.ptejteseknihovny.cz/dotazy/spartakiada-v-roce-1985).
- Čmelák je dobový letoun, nikoli automaticky anachronismus; [Letecké muzeum v Kunovicích](https://www.muzeum-kunovice.cz/let-z-37-cmelak/) uvádí vznik a parametry typu. Výrok, že se dostane nad mraky, nelze bez určené výšky mraků či lodi označit za fakticky chybný.
- Hledání hráčsky zobrazeného „Bozenka“ a dalších zřejmých ASCII podob jmen nenalezlo potvrzený případ; `bozenka` ve slovnících a názvech uzlů je interní identifikátor, zatímco viditelné jméno je „Boženka“. „Kája“ a „Karel“ nelze bez rozporuplného kontextu pokládat za dvě různá jména téže postavy.
- Dlouhé ovládací pokyny, trvalé nápovědy a menu jsem neposuzoval podle limitu bublin automaticky. U některých replik může hra text předčasně nahradit jinou událostí i mimo výše doložené případy; k úplnému posouzení souběhu by byl potřeba průchod hrou.
