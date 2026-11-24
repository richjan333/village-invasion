# Analýza session 2026-11-23/24: jak se pracovalo a co z toho přenést jinam

## Co se za session udělalo (26 commitů na `odbocky`)
- Kostry a animace: runner, heavy, 6 sousedů, Milan; sousedé v oknech a za krytem s puškou (IK), dav, nosiči barikád, lokty funkcionářům ÚV.
- Tři vedlejší mise do hloubky (kočka, bedna, kůlna) s automatickými testy.
- Zóny: křižovatka v polích, JZD (textury + detaily + noc), průmysl (přestavba + potrubní most), obchoďák (motivace + nápisy).
- Testy: celá sada (23) proti původní větvi; tři zastaralé testy opraveny, nalezena chyba AI dronu.

## Co fungovalo (a proč)

### 1. Jedno vlákno jako procesor s frontou – „CPU s výpočty“
- Každá dlouhá operace (Godot 1–3 min, Blender, Codex) běží **na pozadí**; mezitím se dělá další úkol. Výsledek přijde jako notifikace.
- Prakticky: Claude často měl 2–3 věci rozjeté naráz (snímky zóny + render v Blenderu + Codex generuje textury) a sám psal kód čtvrté.
- **Přenést:** u každého příkazu delšího než ~1 min `run_in_background`; nikdy nečekat v popředí („vystydne cache“, a hlavně se zbytečně stojí).

### 2. Přehled úloh v souboru (`work/PRUBEH.md`)
- Sekce *Běží / Rozpracováno / Čeká / Hotovo / Poznámky*. Zapisuje do něj Claude i Codex (Codex dostal pokyn připsat řádek o svém průběhu).
- Přežije přerušení (limit, nová session), uživatel vidí stav bez ptaní, sekce *Poznámky* sbírá poučení z chyb.
- **Přenést:** u delší práce vždy jeden soubor se stavem; delegovaný agent do něj píše jen svůj řádek.

### 3. Delegace podle síly nástroje
- **Claude**: plán, kód, integrace, ověřování, commity.
- **Codex (`gpt-6.1-terra`)**: rešerše na webu (`codex --search exec …`), generování textur (image_gen), skript pro Blender. Zadání vždy jako soubor `work/codex_*.md` s přesným seznamem souborů, které smí měnit, a „žádný git“.
- **Blender headless**: rigování, měření a rendery spouští Claude (v sandboxu Codexu flatpak nejde).
- **Přenést:** delegovat to, co je pomalé nebo specializované (rešerše, obrázky), ale výsledek vždy ověřit a commitnout sám.

### 4. Ověřování obrazem, ne domněnkou
- Každá vizuální změna = snímek nebo video (`--shot`, `--write-movie`), u videa kontaktní list (ffmpeg `tile`) nebo výřez detailu.
- Chyby nalezené jen díky tomu: trubky stojící svisle místo podél lávky, gumový běh, rozlétající se ragdoll, nohy souseda visící pod oknem, kabát přilepený na stehna, natrhané vlasy.
- **Přenést:** nikdy nehlásit „hotovo“ u vizuální věci bez obrázku; měření (ortografické rendery s mřížkou) místo odhadu poloh.

### 5. Opt-in přepínače místo přepisování
- Kostrové postavy jsou za `--rig-runner / --rig-heavy / --rig-villager`, lokty ÚV vypne `--no-uv-elbows`. Hra se starými modely dál funguje, uživatel může porovnat a rozhodnout.
- **Přenést:** riskantní změnu chování dávat za přepínač, výchozí stav přepnout až po schválení.

### 6. Testy jako záchranná síť a srovnání s původní větví
- Každá mise dostala headless test (`--cattest`, `--boxtest`, `--pantrytest`), ragdoll `--deathtest`.
- Celá sada se pustila proti větvi **i** proti čisté původní větvi (git worktree) – tak se odlišilo „rozbil jsem to“ od „bylo to rozbité už dřív“.
- **Přenést:** před ohlášením výsledku pustit stávající testy; každé selhání ověřit na výchozí větvi.

### 7. Ptát se jen na rozhodnutí, ne na fakta
- `AskUserQuestion` jen tam, kde volba patřila uživateli (kostry vs. víc dílů, podoba lávky). Fakta (stav větví, kde je kód, co je už hotové) si Claude dohledal sám – a našel tak několik bodů z plánu, které už byly hotové (J8, L4, R5, R6).

### 8. Krátké, časté commity s popisným textem
- 26 commitů; každý popisuje *co a proč*. Žádný push bez souhlasu.

## Co se nepovedlo / poučení (zapsané i v `work/PRUBEH.md`)
- `pkill -f vzor` / `pgrep -f vzor` najde i vlastní příkaz, pokud vzor obsahuje jeho text → zabil import, čekací smyčka visela navždy.
- Nová `class_name` v Godotu → nutný `--import`, jinak zmatečné chyby kompilace.
- Flatpak aplikace vidí jen povolené složky (`--filesystem=`) a mění pracovní adresář → absolutní cesty.
- Dočasné soubory v `/tmp/...` zmizely po pauze → používat scratchpad session.
- Ragdoll: první pokus podle vlastní intuice selhal třikrát; až rešerše (Codex na webu) dala správný postup. **U neznámé techniky rešerše dřív, ne po třetím pokusu.**
- Spouštění testů: dva „selhávající“ testy jen potřebovaly jiný přepínač (`--skipintro`, `--shot=`) → přečíst test, než se prohlásí za rozbitý.

## Šablona pro pracovní Claude (zkopírovat do CLAUDE.md nebo prvního promptu)
```
- Dlouhé příkazy (>1 min) vždy na pozadí; mezitím pracuj na dalším úkolu.
- Veď work/PRUBEH.md: Běží / Rozpracováno / Čeká / Hotovo / Poznámky (poučení z chyb). Delegovaný agent píše jen svůj řádek.
- Delegace: rešerše a generování obsahu na pomocného agenta se zadáním v souboru (povolené soubory, žádný git); výsledek vždy ověř a commitni sám.
- Vizuální/uživatelské změny ověř snímkem nebo videem, ne odhadem.
- Riskantní změny za přepínač; výchozí stav měň až po schválení.
- Před hlášením „hotovo“ pusť existující testy; každé selhání ověř na výchozí větvi (git worktree).
- Ptej se jen na rozhodnutí, fakta dohledej. Krátké commity, push jen se souhlasem.
- Neznámá technika → nejdřív rešerše, pak implementace.
```
