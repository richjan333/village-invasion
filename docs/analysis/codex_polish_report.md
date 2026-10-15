# Codex polish — 15. 10. 2026

Základ `be032d3`, větev `polish/codex`, Godot 4.7.2.

1. **Míření:** `player.gd` vybírá živého nepřítele pod myší podle projekce `visual_point()` a eliptické tolerance odvozené z výšky/poloměru. Cíl převádí na `aim_point()`; jinak používá původní rovinu. Gamepad, bot a kolizní paprsky zůstávají původní.

   Výpočet pro runnera: kamera C=(3;4,6;17), vizuální střed V=(8;0,8;3,7), FOV=52°, náklon −3°. Průsečík kurzoru se Z=0 je C+(V−C)·17/13,3=(9,391;−0,257;0). Skutečný pivot zbraně je (0,035;1,184;0). Odchylka směru **5,997°** přesahuje poloviční rozptyl **5,157°**. Centrální brok mine kapsli r=0,38 m; horní okraj kuželu ji zasáhne, ale zásah závisí na náhodném rozptylu. Po opravě centrální brok zasahuje.

2. **Dráty:** pouze `_wire_run()` v `level.gd`: jeden ArrayMesh/povrch na úsek ulice, pásky v XY široké 0,03 m, původních 12 segmentů a průvěs 0,55 m, barva (0,16;0,12;0,16), bez stínů.

3. **Bot:** nejbližší cíl v X/Z, `arena_aim`, přibližování/ústup, střídavé úhyby, návrat od hranic a přebíjení. `player.gd` přebírá botův `move_z`. Pro `--navtest` je autopilot vypnutý, aby nezabíjel měřené protivníky.

Ověření (úplné logy: `.godot/polish-*.log`):

```text
SELFTEST PASS
AIMTEST PASS: projected model selects collider and central pellet hits
WIRETEST PASS: one surface, 0.03 m width, original sag, no shadows
BOTTEST PASS: nearest X/Z target, arena aim, Z movement, reload
NAVTEST FAIL: heavy did not get around the buildings (19.7 m)
BOT RESULT: LOSE in 119.8s, kills=110, villagers=146/148, hp=0
ARENA BOT SMOKE: wave=2 kills=14 z_travel=33.41 reload=true
ARENA BOT PASS
```

Navtest má stejnou chybu heavy i na původním `be032d3` (`--skipintro --phase2 --navtest`). Běžný autoplay prohrál u x=352,9. Arénový smoke test používá původní hlavní scénu, autoplay, godmode a teleport; běží 3600 fyzikálních snímků.

Běh stejného autoplay s `--god` zůstal u x≈830 a byl ukončen SIGINT (kód 130), bez `BOT RESULT`. Poslední stav:

```text
t=435.0 x= 830.4 hp=100 kills=359 villagers=135/148 enemies=8 state=1
```

Arénová větev byla ověřena výše uvedeným smoke testem s `--god` a teleportem.

Úvodní import skončil kódem 0; sandbox blokoval listener a uložení nastavení editoru. Perftest skončil kódem 1: `X11 Display is not available`, Wayland také nedostupný. Headless neověřuje vzhled; při ukončení hry engine hlásí úniky prostředků.

**Commit/hash:** nevytvořen. `git add` selhal: `Unable to create …/index.lock: Read-only file system`; git metadata jsou mimo povolený zápis. Nic nebylo pushnuto ani přepnuto.

Sloučení: dva lokální zásahy a pomocná funkce v `player.gd`, jediná funkce v `level.gd`, samostatná větev v `bot.gd`. Ostatní souběžně upravované soubory beze změn.
