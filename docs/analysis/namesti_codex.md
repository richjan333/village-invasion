# Náměstí — část A, kroky 1–3

Implementováno podle `docs/PLAN_namesti_uv_okna_codex.md`: P0, P1 a z P2 fasády a drobné rekvizity u okrajů.

- Všech 17 krytů má jedinou specifikaci polohy, HP, natočení a rozměrů kolize v `Square.COVER`. Každý má explicitní samostatný vizuální kořen; párování s `Solid` zůstává podle X/Z s tolerancí 0,1 m.
- Vizuální kořeny krytů vznikají v obou režimech přímo z kódu a nepodléhají nahrazení statickou scenérií. Sloučené detaily fasád a dlažba jsou také generované za běhu. Bake ukládá kolize, ostatní statické bloky a běžné rekvizity; neukládá duplicitní vizuály krytů.
- Beton truhlíků vyplňuje skutečných 1,6 m kolize; vegetace zůstává nízká. Pytle mají tři pevné řady, vraky tmavá okna, rez a poškozenou kapotu. Detaily jsou sloučené po materiálech, kryty zůstávají jednotlivě zničitelné.
- Levý vnitřní nástup je na `X0 + 25,25`, zadní příčný rozptyl je ±0,3 m. Spawn se ověřuje proti objemu kolize i navigační mapě. Šest nástupů odlišují barvy dlažby, zadní uličky také barevné pásy na fasádách, a krátká světelná výstraha před spawnem; výstražná světla mají mimo výstrahu nulovou energii.
- ÚV má tmavý portál, římsu a dvě teplé plochy. Ve stavu OPEN zesílí jejich emise a mimo záběr se objeví ukazatel cíle na hraně obrazovky.
- Pás dlažby o šířce 3,8 m se větví kolem rakety. Je to jediná neprůhledná materiálová plocha se dvěma půlkami napojenými na ose, bez překrývajících se decalů.
- Fasády doplňují sokly, římsy, parapety, kulturní plakáty a roleta obchodu. Čtyři skupiny nízkých detailů u okrajů obsahují koš, noviny, opravenou dlažbu a kanál. Nové dekorace nemají kolize; původní kolizní půdorysy a nejméně 3,5 m široké zadní uličky se nemění.
- Navigace kontroluje i počáteční překryv objemu: `cast_motion()` jej ignoruje a samotný středový paprsek mine roh vraku. Menší tolerance navigačních bodů a vypnuté kličkování při obcházení brání zkracování rohů. Neúspěšná cesta se znovu hledá nejvýše po 0,35 s. Asynchronní rebake kontroluje platnost regionu.

`uv_scene.gd`, `camera_rig.gd`, `level.gd` a `env.gd` nebyly upraveny.

## Reprodukce

```bash
godot --headless --path . -- --bake-scenery --force
for test in navtest covertest crowdtest barricadetest; do
    godot --headless --path . -- "--$test" || break
done
for test in navtest covertest crowdtest barricadetest; do
    godot --headless --path . -- --codeworld "--$test" || break
done
godot --headless --path . scenes/tests/square_layout_test.tscn
godot --headless --path . scenes/tests/square_layout_test.tscn -- --codeworld
```

V sandboxu byly proměnné `XDG_DATA_HOME` a `XDG_CONFIG_HOME` přesměrovány do `/tmp`, aby Godot mohl zapisovat logy a nastavení.

## Ověření

Bake: `BAKE-SCENERY props=4188 err=0`. Z výstupu byly převzaty sekce náměstí; původní záznamy ostatních částí mapy, jejich jména a ID byly zachovány. Plný bake jinak náhodně přemísťuje sousedy mimo náměstí i mění ID uzlů. Výsledná scéna má 4188 uzlů pod kořenem. Test rozložení kontroluje všech 17 unikátních vizuálních kořenů, HP, rozměry, natočení, zachované materiály a orientaci dlažby. Dále kontroluje 20 vzorků z každého ze šesti nástupů před i po zničení všech krytů a ukazatel ÚV ve stavech OPEN/DONE.

Požadované renderované snímky byly vyvolány v obou režimech:

```bash
godot --path . -- --skipintro --nospawn \
  --shot=/tmp/wt-namesti/docs/analysis/shots/namesti_after.png \
  --shot-arena --shot-ax=22 --shot-z=-8 --shot-dist=34 --shot-height=16 --shot-delay=3
# Pro druhý snímek přidat --codeworld a změnit název na namesti_after_codeworld.png.
```

Oba pokusy skončily kódem 1: sandbox odmítá připojení k X11 i Waylandu (`Operation not permitted`, `Unable to create DisplayServer`). PNG nevznikly. Vizuální posouzení, kontrola ve stupních šedi a GPU/draw-call měření proto zůstávají neověřené. Některé headless běhy a bake při vypínání hlásí zbývající ObjectDB/resources; je nutné je odlišit od výsledků testových assertions.

| Ověření | Běžná scenérie | `--codeworld` |
|---|---|---|
| `navtest` | OK | OK |
| `covertest` | OK | OK |
| `crowdtest` | OK | OK při opakování |
| `barricadetest` | OK | OK |
| `square_layout_test.tscn` | OK | OK |

U `crowdtest` první běh v `--codeworld` selhal na požadavku, aby někdo upadl; opakování prošlo. `_on_shock()` volí náhodně úkryt (20 %), klopýtnutí (15 %) nebo pád (65 %), takže požadavek na alespoň jeden pád u malé skupiny není zaručený. Jde o omezení stávajícího testu; chování davu ani test v `main.gd` nebyly změněny. Navigační test po opravě překryvu hlásil nejbližší vzdálenost těžkého nepřítele 8,95 m (limit 10 m), před opravou přibližně 19,7 m.
