# Načítací obrazovky

Autoload `Loading` (`scripts/ui/loading_screen.gd`). Obrazovka má obrázek místa (hotové stillky z `assets/rest/`, pro 1. část pohled na ulici z menu, pro loď nakreslená silueta talíře), „2. ČÁST“, název části, název místa, tip a pruh načítání. Nad hrou i menu je ve vrstvě 120 (pauza je 100) a blokuje klikání, takže dvojklik na „Nová hra“ nezačne hru dvakrát.

## Kdy se ukáže
- **Nová hra / Pokračovat / Načíst hru** (`Save._enter_game`): obrazovka podle uložené části, u nové hry 1. část.
- **Odlet Čmelákem** (hangár → let), **přistání talíře** (`Part4Story`), **po přistání Čmeláka zpátky do hry** (část 4) a **opakování po smrti** (`Main` → `Loading.reload_scene`).
- **F5** (přeskok na další část), když ta část staví svět (cesta k JZD, část 3). Přeskoky uvnitř ulice se nezakrývají.
- Přechody 1. → 2. části a 2. → 3. části už kryje černá titulní karta (`hud.card_in`), tam se obrazovka nepřidává.

## Jak to funguje
Godot staví vesnici synchronně v `Main._ready`, takže se během stavby nic na obrazovce nehýbe: obrázek a pruh se vykreslí naposledy na „Stavím svět…“ a zůstanou, dokud svět nestojí. Soubor scény se načítá na vlákně (pruh se hýbe), pak se obrazovka dvakrát vykreslí a teprve potom se scéna přepne. Zmizí nejdřív po 1,8 s (ať nebliká) a u načtené hry až když Kája stojí na uloženém místě (nejdéle po 12 s).

Dva způsoby použití v kódu:
```gdscript
Loading.go_to_scene("res://scenes/main.tscn", "talir")   # přepnutí celé scény pod obrazovkou
await Loading.cover("bozenka"); ...těžká stavba...; await Loading.uncover()   # stavba uvnitř běžící scény
```
`stage` = id z `Save.STAGES` (`"ulice"`, `"estate"`, `"let"`, `"pristani"` …), prázdný = začátek hry. Nová část = položka v `Save.STAGES`; obrázek se vybírá v `PICTURES` (jinak pohled na ulici), část 4 má kresbu talíře.

## Kdy ne
Jen při běhu z menu, při běhu bez vývojových přepínačů, nebo s `--loading`. Jakýkoli jiný přepínač za `--` obrazovku vypne (testy a snímky nesmějí čekat), `--no-loading` ji vypne vždy, bez okna (headless) se nikdy neukáže.

## Snímek
`godot --path . scenes/menu.tscn -- --menu --loading-shot=<png> --loading-stage=<id>` uloží obrazovku a skončí (jen UI, do 15 s i na serveru bez GPU).

Ukázky: `docs/loading/ulice.jpg` (1. část), `estate.jpg` (2. část), `talir.jpg` (4. část).
