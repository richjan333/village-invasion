# Úkol pro Codex: kontrola dialogů a textů hry (jen čtení, nic needituj)

Projekt: Godot hra „Invaze nad Lhotou (ČSSR 1984)“, texty jsou česky přímo ve skriptech `scripts/**/*.gd`
(Game.say(...), bubliny sousedů, repliky scének, cedule k.label(...), HUD, menu, tabulky DIALOG/LINES/RADIO apod.).

Udělej:
1. Najdi všechny české texty viditelné hráčem (repliky, titulky, cedule, úkoly, menu).
2. Najdi a vypiš:
   - pravopisné chyby, překlepy, chybějící diakritiku (např. "Bozenka" místo "Boženka" v textu pro hráče), špatné uvozovky;
   - nekonzistence jmen a oslovení (Kája/Karel, teta Boženka, strejda Milan, JZD Rudý říjen, Čmelák …), tykání/vykání téže postavy;
   - nenávaznosti v příběhu: replika odkazuje na věc, která se ještě nestala nebo se stala jinak; úkol v HUD neodpovídá tomu, co hráč právě dělá;
   - příliš dlouhé repliky (víc než ~110 znaků na jednu bublinu / titulek), které se nestihnou přečíst;
   - anachronismy vůči roku 1984 v ČSSR.
3. Ke každému nálezu: soubor:řádek, původní text, navržená oprava, krátké zdůvodnění. Seřaď podle závažnosti.

Výstup zapiš do `work/codex_dialogy_c1_report.md` (jediný soubor, který smíš vytvořit). Nic jiného neměň, git nepoužívej.
