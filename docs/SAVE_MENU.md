# Hlavní menu, ukládání a nastavení

Menu je úvodní scéna projektu (`scenes/menu.tscn`, `scripts/ui/main_menu.gd`). Pauza (Esc / Start) je autoload `Pause` (`scripts/ui/pause_menu.gd`) a platí ve hře i v letu a při přistání.

## Co hra ukládá
Uložená pozice = bod příběhu (`--start=` jméno části, viz `Save.STAGES` v `scripts/save_game.gd`), u rovných úseků a odpočívadel i přesné x, zbraně v ruce, nalezené stopy z 2. části (`evidence.found`), počet sestřelených a čas hraní. Po načtení má Kája plné zdraví a zásobník.
- **Automatické uložení** (slot 0): na začátku každé nové části (`Main._save_tick`), u odpočívadel (`Part2Checkpoints.activated`) a při vstupu do letu a přistání. Nikdy nejde dozadu (návrat po cestě slot nepřepíše starším bodem).
- **Sloty 1–3**: ručně z pauzy. Uloží se aktuální místo, pokud to jde bezpečně (ne při boji, cutscéně, smrti); jinak poslední bod. V domě (před ulicí) se neukládá. Panel ukládání to hráči napíše: „Uloží se: <místo>“, při boji „Teď to nejde přesně… uloží se poslední bezpečné místo: <místo>“, a zda po načtení stojí přesně tam, nebo na začátku úseku (`Save.save_note`, `Save.spot_is_live`).
- **Smrt po načtení** (od 2026-11-22): boje za místem uložení se po načtení počítají jako hotové (`Part2Director.skip_to`) a smrt vrací hrdinu na uložené místo (`Main._save_restore` nastaví `checkpoints.last_position`). Dřív smrt po načtení vrátila hrdinu na začátek 2. části a znovu spustila všechny boje od sídliště. Test: `-- --savetest-death --load-slot=N --save-dir=D` (ověřeno pro les, pole, věž, hangár, letiště, chodbu, halu krav a můstek s bossem).
- Po smrti mimo 2. část (ta má vlastní odpočívadla) Enter načte poslední automatické uložení běhu, pokud nějaké je; jinak scéna začne znovu jako dřív.
- Soubory: `user://saves/slot_N.json` + náhled `slot_N.jpg`; zápis přes `.tmp` a přejmenování, verze formátu `Save.VERSION`. Poškozený nebo novější soubor se ignoruje.

## Nastavení
`user://settings.cfg` (autoload `Settings`): hlasitost (celková, hudba, efekty; sběrnice `Hudba` a `Efekty`), zobrazení (okno / celá obrazovka, velikost okna, VSync, limit FPS, MSAA, kvalita vykreslení 50–100 %, třesení obrazovky) a přenastavení kláves a myši (až 3 vazby na akci; gamepad zůstává výchozí). Exportovaná hra začíná v celé obrazovce.

## Vývojové přepínače
- Jakýkoli přepínač za `--` přeskočí menu; takový běh **neukládá** (kromě `--save-on`). `--menu` menu zobrazí, `--menu-view=load|settings|controls`, `--menu-shot=<png>`, `--menu-press=Continue|NewGame`.
- `--save-dir=<adresář>` přesměruje uložené pozice, `--load-slot=N` spustí hru jako po načtení slotu N, `--no-pause` vypne Esc, `--nohud` schová HUD (snímky).
- Testy: `-- --savetest --save-on --save-dir=D --skipintro --start=fields --nospawn` zapíše uložení a ověří je; `-- --savetest-load --load-slot=N --save-dir=D` ověří, kde hrdina po načtení stojí; `-- --savetest-pause=<dir> ...` (okenní běh) projde pauzu a uložení.
- Nová část hry = nová položka v `Save.STAGES` (jméno jako `--start=`); test `--savetest` hlídá, že všechny části a zóny v seznamu jsou.
