# Rozdělení práce: Claude + Codex + Hermes (pilot 2026-11-12)

Cíl: Claude delegoval aktivně, ale bezpečně a levně. Nic z toho nepřebíjí pokyny Richa.

## Role
| Agent | Dělá | Nedělá |
|---|---|---|
| **Claude** | plánování, Godot scény (`.tscn`/`.tres`), ověření (spuštění hry, testy, `--audit-overlap`), slučování, finální rozhodnutí | |
| **Codex** | textury/assety (Blender headless, viz `AGENTS.md`), code review (`codex review`), mechanické refaktory (přejmenování, typování, přesun kódu) | scény `.tscn`, `project.godot`, git metadata hlavního worktree |
| **Hermes** | výzkum a dlouhé úlohy na pozadí (`hermes-bg.sh`), rešerše knihoven/postupů, sumarizace | cokoli, co mění hru, bez worktree (`-w`) a Claudovy kontroly |

## Pravidla
1. **Sériově**: vždy jeden agent po druhém (server se jinak přetíží). `hermes-bg.sh` to hlídá zámkem, orchestrátor `flock`em.
2. **Zadání je samostatné**: cíl, soubory (které smí/nesmí měnit), kritérium hotovo. Agent nevidí naši konverzaci.
3. **Claude výstup vždy ověří** (diff, spuštění, testy) dřív, než ho někam sloučí. Výsledek Hermes/Codexu je návrh, ne fakt.
4. **Žádný push ani merge bez Richova souhlasu.** Změny dělají agenti ve větvi / worktree (`hermes -w`, `codex` s `-C`), ne ve větvi, kterou má Rich rozdělanou.
5. **Dlouhý review = malý rozsah**: `codex review --commit <sha>` nad obřími commity vyprší (pilot: 37f5b99 neskončil za 280 s). Review dělej po částech/souborech.
6. **Bez tajemství v zadání** (tokeny, `ha-token.txt`, `.env`).
7. Spotřeba: Hermes výchozí profil `gpt` = lokální gpt-oss-20b (zdarma, slabší); `worker` = deepseek, `planner` = gpt-6-luna (placené).

## Jak
```
# Hermes na pozadí (výstup v /mnt/disk3/ai/orchestrator/logs/hermes-*.out)
/mnt/disk3/ai/orchestrator/hermes-bg.sh [-p profil] [-w] [-t sekundy] "zadání"
# Codex review
codex review --commit <sha>            # nebo --uncommitted, --base <větev>
# Fronta s failoverem při limitu (claude/codex/hermes)
cd /mnt/disk3/ai/orchestrator && python3 orch.py add "úkol" --cwd /mnt/disk3/ai/projekty/richard --providers codex,hermes --autocommit off
```

## Lokální „mravenec“: llama.cpp na :8041 (2026-11-17)
- Běží `gpt-oss-20b` (Q4_K_M, kontext 65 536, ~19 tok/s na GPU serveru), OpenAI-kompatibilní API `http://127.0.0.1:8041/v1`. V Hermesovi je to výchozí profil `gpt` (zdarma, bez tokenů).
- Je to „uvažující“ model: odpověď přichází až po úvaze, dej `max_tokens` aspoň 1500, jinak vrátí prázdný text.
- **Hodí se na:** třídění a shrnutí logů, výpisy a tabulky z `grep` výstupů, jednoduché inventury (seznam nápisů/boud), přepis do češtiny, prvotní návrh textů replik. **Nehodí se na:** úpravy kódu, rozhodnutí o hře, cokoli, kde záleží na přesnosti čísel (vždy zkontrolovat).
- **Zátěž:** model sedí v téže GPU jako Godot. Neposílej mu dlouhé úlohy, když běží screenshoty/videa (`--write-movie`, bisect) a posílej jen jeden požadavek najednou. Nic neposílej s tajemstvím.
- Pořadí volby: nejdřív mravenec (jednoduché čtení/třídění), pak Hermes `worker` (rešerše přes disk a web), Codex (kód, Blender), Claude (scény, ověření).

## Pořadí modelů podle Richových zkušeností (2026-11-17)
Od nejsilnějšího po nejslabší: **Opus > Sonnet > GPT 6.1 terra > GPT 6 luna > Hermes > gpt-oss-20b (lokální :8041)**.
- Těžké nebo nejasné věci (scény, příběh, ladění, kdy si nejsme jistí příčinou): Claude (Opus/Sonnet).
- Náročnější kódování a Blender (nový model, přepis logiky, víc souborů): Codex s `gpt-6.1-terra` (limit: 5 h 100 %, týden 91 % k 2026-11-17).
- Běžné úpravy podle přesného zadání: Codex `gpt-6-luna` (výchozí v `~/.codex/config.toml`).
- Čtení, inventury, rešerše: Hermes `worker`; drobné třídění a shrnutí: lokální gpt-oss-20b.
- Codex pracuje v samostatném worktree `richard-tv2-cx` (větev `tv2-cx`), aby nepřepisoval soubory při měření v `richard-tv2`; commituje a pushuje Claude po kontrole.

## Herní PC: spouštění hry, snímky a měření (od 2026-11-22)
Rich rozhodl: server (stárne, grafiku mu zabírá jazykový model) drží Giteu, Codex, Hermes, mravence a noční úlohy; **Godot s oknem, snímky, videa a měření FPS běží na herním PC** `deck@192.168.1.45` (SteamOS v režimu plochy, RX 7700 XT, 144 Hz monitor).
- Ze serveru: `tools/pc_run.sh [-b větev | -s worktree] [-i] [-H] [-E "engine args"] -- <přepínače hry>`; `@OUT@` v přepínačích = složka výsledků, ty se vrátí do `/mnt/disk3/ai/projekty/pc_out/<čas>` (nebo `-o`). Příklad: `tools/pc_run.sh -- --start=chodba --p4x=5270 --nospawn --god --shot=@OUT@/a.png --shot-delay=6` (snímek ~1 min), výkon `-- --perfprobe=jzd --perf-warm=8 --perf-secs=20 --jzd=finale --god`.
- `-b` bere větev z Gitey (musí být pushnutá), `-s` nahraje rozdělané soubory z worktree na serveru (bez .git/.godot/.import). Po nových assetech nebo `class_name` přidej `-i` (import).
- Na PC je samostatný worktree `~/projekty/vi-agent` (z Richova klonu `~/projekty/village-invasion`, který agenti **nemění**), Godot `~/godot/Godot_v4.7.2-stable_linux.x86_64`, SSH klíč `~/.ssh/id_ed25519_voxel_server`. Během běhu se Richovi na PC otevře okno hry; jeden běh naráz.
- Když PC neodpovídá (vypnutý, herní režim), skript skončí kódem 3: počkej nebo se zeptej Riche, nepouštěj okenní Godot na serveru (bez přihlášené plochy jede přes llvmpipe ~17 min na snímek).
- Klon z Gitey na PC je pomalý (~60 KB/s), proto worktree ze stávajícího klonu; `git fetch` v něm dělá skript.
