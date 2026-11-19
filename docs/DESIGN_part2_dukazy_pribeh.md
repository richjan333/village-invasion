# 2. část – Kam zmizely krávy? Příběh, důkazy, nepřátelé a otočka

Doplněk k `DESIGN_part2_codex.md` (technika, zóny, obtížnost). **Tento dokument má přednost, kde se příběh liší** (Codexův návrh počítal s dohodou ÚV s vetřelci –
ta je zrušena, viz § 1). Humor míří na byrokracii a na to, že nikdo nechce uznat to, co je vidět, ne na skutečné osoby.

## 1. Příběh (opravená verze)

**Žádná dohoda s vetřelci neexistuje a nikdy neexistovala.** Vetřelci jsou nepřátelé. Krávy zmizely, protože je **unášejí mimozemšťané** – klasický historický vtip
o UFO a dobytku. ÚV nic netuší, jen potřebuje na plenární schůzi vysvětlení, „kam zmizely krávy z JZD", a proto posílá Káju.

- **Cíl 2. části:** Kája zjistí, že krávy unášejí mimozemšťané. Dokáže to na vlastní oči (finále v JZD).
- **Proč** je unášejí, to se **nevysvětluje** – navazuje další část. 2. část končí otázkou, ne odpovědí.
- **Vtip a motor humoru:** všichni v okolí mají vlastní (absurdní) vysvětlení, jen ne to nasnadě. „Krávy emigrovaly." „Mají propustku." „Jsou na zahraniční stáži."
  Čím víc důkazů je, tím jasnější to je pro hráče a tím tvrdohlavěji to nechce vidět okolí. ÚV vyslovenou pravdu *zapíše jako něco jiného* („pak ji upravíme").
- **Kájův oblouk:** na začátku „Za mléko!" a věří, že jde o chybu v evidenci → po D1 se diví → po D3 ví, že je to paprsek → v JZD vidí únos naživo
  → na konci: „Krávy unášejí mimozemšťané." A všichni kolem: „No jo, ale *proč* zrovna krávy?" (sklapne se: další část).

### Kdo co nevidí (aby šlo o satiru, ne o spiknutí)

| Postava | Její vysvětlení | Proč je vtipné |
|---|---|---|
| Hubáček (balkón) | „Krávy emigrovaly. Slyšel jsem, že tam dávají víc mléka." | popírá fakt, že konev zmizela shora |
| vrátný Novotný | „Já je nepustil. Já jen *nechal*." | formalita přebíjí realitu |
| traktorista Fanda | „To není dobytek, to je základní prostředek!" | traktor mu je milejší než kráva |
| lesník Hajný | „Nahlásil jsem to. Dostal jsem razítko." | hlásí, nikdo nekoná |
| dojička Boženka | „Já to říkám od jara!" | jediná, kdo to vidí správně, ale nikdo jí nevěřil |
| **ÚV** (hlášení) | „Dobytek je na zahraniční stáži." | nechce slyšet pravdu |

## 2. Zápisník

Po odchodu z ÚV dá tajemník Kájovi zápisník. Hráč může na trase zapsat tři nepovinné stopy klávesou E; HUD ukazuje počet 0/3 až 3/3. Za každou stopu získá až tři náboje do zásobníku, případně deset zdraví při plném zásobníku; po třetí stopě se zdraví a zásobník doplní.

## 3. Tři stopy

- **D1 – konev** (sídliště, X ≈ 1100): plná konev dopadla na střechu shora.
- **D2 – Kubův list odběru** (průmysl, X ≈ 1284): po půlnoci čerpá vedení k JZD dvacetkrát víc proudu než přes den.
- **D3 – spálený kruh** (pole před křižovatkou, X ≈ 1410): stopy vedou jen dovnitř.

Hajný zůstává svědkem a v JZD hráč vidí únos na vlastní oči; ani jedno není položka zápisníku. Vynechané stopy nebrání dokončení.

## 4. Konec části

Po záchraně krav příběh pokračuje třetí částí; závěrečné hlášení pro ÚV se nezobrazuje.

## 5. Souboje a nový nepřítel

V této části převažují **drony** (vzdušné, krávy/paprsky/doprovod) a přidává se **jeden nový typ**.

### Poměr nepřátel podle zón

| Zóna | Runner | Drone | Heavy | Nový (jezdec) | Poznámka |
|---|---:|---:|---:|---:|---|
| Sídliště | 3 | 1–2 | 0 | 0 | učení karabiny |
| Průmysl | 2 | 3 | 1 | 1 | **první setkání s jezdcem** (jednotlivě) |
| Pole | 2 | 4 | 0–1 | 2 | otevřený prostor, drony nad polem, jezdec se rozjede |
| Les | 2 | 3 | 1 | 1 | jezdec špatně v lese, vyhnout se kmenům; hlavně drony |
| JZD | 2 | 3–4 | 1 | 1–2 | finále s talířem |

### Nový vetřelec: **Jezdec** (navržený)

Jezdící robot – jedno velké kolo (nebo dvě malá) s kopulí a anténou, hlídací/zvědná jednotka vetřelců. *Název v kódu:* `rider`. Pracovní česky „Jezdec".

- **Role:** rychlý útočník po zemi, který **se rozjede v přímce**. Mezi runnerem (rychlý ale křehký) a heavy (pomalý ale tvrdý).
- **Chování:**
  1. Pozice → telegraf: svítí oko a vzadu se zvedne prach, 0,8 s.
  2. **Nájezd** po přímce rychlostí ~7,5 m/s ke Kájovi (dosah až ~14 m).
  3. **Přeskočitelný:** výška těla ~0,9 m, Kájův skok je 1,3 m → dobře načasovaný skok ho přeletí, hráč se tím vyhne zásahu.
  4. Po minutí se zastaví, zatočí (0,6 s zranitelné) a znovu se rozjede. Střela zepředu se odrazí od štítu, zranitelný je **bok a oko**.
- **Staty (návrh):** HP 40 (3 zásahy karabinou 14), nárazem 18 poškození, rychlost 7,5, tah 3 s mezi nájezdy.
- **Model:** `assets/models/rider.glb` (nízké, kulaté, tmavé jako ostatní vetřelci, jedno velké kolo, kopule s tyrkysovým okem), postavit v Blenderu přes MCP stejným postupem jako karabinu (skript `tools/make_rider.py`).
- **Animace:** kolo se otáčí podle rychlosti; telegraf = nakloní se dopředu; po minutí smykem zatočí. Jednoduché, bez Locomotion (nemá nohy).
- **Zvuk:** bzučivé kolo, vysoký pískot při nájezdu.
- **Kryt:** kryty pro Káju jsou v poli řídké; Jezdec se hodí i do lesa jen omezeně (kmeny ho zastaví).
- **Volitelný variant:** „Sběrný dron" – dron zvedající krávu paprskem; zničení ho přinutí kravu pustit (záchrana kusu jako bonus). Nepovinné, jen pokud zbude rozpočet.

## 6. Otočka na poli (kamera 90°)

**Záměr:** uprostřed polí je polní křižovatka. Kája jde po polní cestě doprava (X), dojde na kolmou cestu, kamera se **otočí o 90°** a on dál pokračuje po kolmé cestě (do hloubky předchozího záběru). Zajímavá vsuvka mezi dvěma stejně vypadajícími úseky.

### Umístění
- Zóna Pole X 1348–1548, křižovatka přibližně X ≈ 1450 (po D3 a před druhou polovinou zóny).
- Označení: rozcestník „JZD Rudý Říjen →". Klidná pasáž bez bojové vlny (vlna před, vlna po).

### Jak to udělat (doporučení)
Hra je stavěná na boční kameře a pohybu po X (zamčené Z mimo náměstí). Otočit celý svět by rozbilo AI i fyziku. Doporučuji **„swap trick"**:

1. **Dva rámce.** Úsek před křižovatkou je ve světě jako dosud (osa X). Úsek za křižovatkou se postaví **jako samostatný blok ve vlastním rámci** (cesta zase po X) o ~1000 m dál (např. X ≈ 2450). Okolí křižovatky se postaví **dvakrát**: jednou v rámci A, jednou v rámci B, otočené o 90° tak, aby pohled z nové kamery vypadal stejně jako pohled ze staré.
2. **Otočka.** Kája dojde ke středu křižovatky, hráč je 3 s zamčený, kamera obletí hráče o 90° kolem osy Y (ease in/out); ostatní hra je v klidu.
3. **Výměna.** Na konci obletu (kdy oba pohledy splývají) se v jednom snímku hráč přesune do rámce B na odpovídající místo, kamera `snap()`, parametr `view_yaw` zpět na 0. Hráč a kamera si ničeho nevšimnou.
4. **Pokračování.** Rámec B pokračuje po X: druhá polovina polí, pak les a JZD.

### Co k tomu bude potřeba
- `camera_rig.gd`: parametr `view_yaw` (oblet kolem hráče) a metoda `snap()` respektující nový rámec; úprava `Game.level_min_x/max_x` pro rámec B.
- `level.gd` / nový `part2_world.gd`: builder zóny s parametrem rotace a posunu, aby se okolí křižovatky stavělo z jedné funkce dvakrát.
- Světlo: slunce se nemění; po obletu se otočí stíny (je to žádoucí efekt: ukáže, že jsme zabočili).
- Pozadí a hranice světa pro rámec B (kopce, horizont), checkpoint na křižovatce.
- **Test:** `--turntest` – hráč dojde ke křižovatce, proběhne oblet, hráč je v rámci B, nepohnul se v pohledu a může dál pokračovat po X.

### Riziko a prototyp
Hlavní riziko je viditelný „skok" při swapu (rozdíl mezi rámcem A a B v okolí). Doporučuji **prototyp jako první řez**: jen křižovatka bez nepřátel, ověřit na snímcích před/po výměně (rozdíl pixelů). Pokud švy vadí, záložní řešení je krátký **přechod do tmy/mlhy** (0,4 s) místo plynulého obletu.

## 7. Rozhlas – lež se vzdaluje (aktualizováno)

| Zóna | Hlášení | Poznámka |
|---|---|---|
| Náměstí / ÚV | „Plán splněn na sto deset procent." | oficiální |
| Sídliště | „Návštěvnost obce je mimořádná. Občané, nepřekážejte hostům." | vychýlení |
| Průmysl | „Prostoj: 0 minut." | tikání zastaveného stroje |
| Pole | „Dobytek je na zahraniční stáži." | absurdní doslovnost |
| Les | šum, praskání | rozhlas končí |
| JZD | po finále: „Stav dobytka se zvýšil z nuly na tři sta procent." | statistika zachrání lež |

## 8. Svědci (postavy, bez změny role)

pan Hubáček (balkon), babička Mářa (gag s hráběmi), vrátný Novotný, elektrikář Kuba (pomoc s uzlem), traktorista Fanda, lesník Hajný, dojička Boženka.
Žádný není povinnou zastávkou, žádný nesmí zemřít v boji.

## 9. Co bylo zrušeno oproti Codexovu návrhu

- **Žádná dohoda ÚV s vetřelci**, žádný manifest „CELÝ OKRES", žádný přepravní list s odesílatelem ÚV. Kubův list a únos na vlastní oči vedou ke stejnému závěru.
- **Vetřelci jsou jen nepřátelé**; únosy dělají „mimozemšťané" (stejní vetřelci, ale paprsek je jejich *nakládací* technika).
- **Proč krávy** se v 2. části nevysvětluje.

## 10. Implementační poznámky

- Data důkazů v jedné tabulce `scripts/evidence_data.gd` (id, zóna, x, prop, kaja_line, folder_text, next_objective, witness).
- `evidence.gd` (interakce E, složka v HUD, stav v checkpointu); texty do `scripts/part2_text.gd`.
- Nový nepřítel `rider` v `enemy.gd` (nový `cfg` + chování nájezd/telegraf), model `rider.glb` z Blenderu.
- Testy: `--evidencetest`, `--turntest`, `--ridertest` (nájezd, přeskočení, odraz štítu).
