# Hratelná grafická verze testing-f3

Základ: aktuální `origin/testing-f2`, commit `ad9b25b860300806a2b258fa1c02a9ac73bf7341`. Větev vznikla přímo z tohoto bodu; nejde o nahrazení hry demonstračními scénami. Původní `scenes/scenery.tscn`, herní kolize, spawny, řízení hráče, rigy, navigace a údaje o krytech zůstávají zachovány.

## Integrovaná grafika

- Stylizované PBR: materiály omítky, betonu, kovu, laku, skla, dřeva, látky a vegetace. Zachována vlastní textura, vertex barvy, procedurální vzory oděvů, tváře, emisní části a bliknutí po zásahu.
- Denní profil obce a náměstí podle `graficka_verze_2.md`: teplé slunce, chladná výplň, Filmic, SSAO/SSIL, mírná hloubková atmosféra a lokální odrazy. Bez celoplošného CRT a bez globálního přepálení sytosti.
- V druhé části zachováno plynulé přecházení zón. Les má samostatný noční profil, volumetrickou mlhu a SSR. Mokrost se týká materiálu silnice při přechodu do noci; suché denní náměstí se nemění v zrcadlo a lesní pěší cesta se nepřevádí na asfalt.
- Paneláky T5/T6/T7: původní půdorys a počet podlaží, menší okna, skutečná ostění, parapety, rámy, závěsy za průsvitným sklem a zapuštěné lodžie se stěnami a zábradlím.
- Nové hřiště: trubkové rámy, jednotlivá oka řetězů, tvarovaný plech skluzavky, otevřené kruhy prolézačky, pískoviště a drobné vybavení. Kotevní bod hřiště zůstává původní. Duplicitní žlutá plocha pískoviště prorůstající stromem je skryta pouze vizuálně.
- Zaoblené kopie domů, aut, plotu a lampy, se zachovanými pojmenovanými částmi; postavy se neslučují do statických objektů.
- Jemnější listnaté koruny a atlasové smrky, květiny v záhonech, nové květináče a dřevěné lamely laviček.
- Tráva: geometrická stébla ve čtyřech variantách, prostorové dávky 4 × 4 m, vznikající postupně v okolí hráče. Masky vycházejí ze skutečných trávníků, cest a překážek; žádné nové kolize, žádné kaskádové stíny trávy. Podklad zohledňuje okolí cest a kmenů. Vegetace je zatím statická, bez větru.
- TAA omezuje třpyt jemné vegetace. Hráč si ponechává zvýraznění obrysu; dav a nepřátelé nepřidávají druhý obrysový průchod každému povrchu.

## Vazby na hratelnost a editor

`Art.model()` vybírá vylepšené statické modely z `assets/visual/`, původní GLB v `assets/models/` zůstávají k dispozici. Volající používají stejné názvy modelů, takže změny platí také pro uloženou mapu, editor a druhou část. `Prop` a jeho pick-gizmo zůstávají funkční.

Sousedé z původních panelákových markerů se za běhu přiřazují novým otvorům v odpovídajícím podlaží. Počet, výzbroj a příznaky fáze postav zůstávají zachovány; NPC v nové lodžii používá postoj za krytem. okna již nedostávají původní příliš velkou dodatečnou okenní desku.

Každý zničitelný květináč má nový vizuál i listy pod svým původním kořenem krytu. Zničitelnost, HP a collider nejsou odvozeny z nového modelu. Při sloučení statické dekorace se zachovávají samostatné MultiMesh koruny, animované části postav zůstávají v původních pivotech.

## Ověření

Godot 4.7.2, Forward+, AMD RX 9060 XT. Prošly:

- základní `--selftest`: pohyb, skok, střelba, zásah a krytí;
- `--hometest`: dům a návaznost interiéru;
- `--part2test`: vstup a herní smyčka druhé části;
- `--turntest`: otočení kamery a pokračování do lesa;
- `--walktest`: fyzický průchod 1010–1948 m, 13 střetů, 5/5 checkpointů, 4/5 stop (pátá je součástí finále), 59 zabití a tři záměrná ověření smrti/respawnu;
- `square_layout_test.tscn` s uloženou mapou i `--codeworld`: 17 krytů, spawny, navigace před a po zničení, chování vstupu;
- `graphics_f3_test.tscn`: maska trávy a průchody, zachování colliderů, animované pivots, flash materiálů, alpha-scissor jehličí a zachování korun při slučování.

Náhledy v `docs/testing_f3/` pocházejí ze skutečné běžící hry s HUDem, nikoli z laboratorní kopie. Automatické spuštění přímo v pozdější zóně může ještě ukazovat hlášení rané fáze hry; přirozený průchod ověřuje `walktest`.

Renderer a dummy backend při ukončení některých běhů stále hlásí Texture RID / resource cleanup warnings. Funkční výsledek testu a ukončovací hlášení jsou odlišeny; nejde o tvrzení o dokonale čistém logu enginu.

## Spuštění a reprodukce

```sh
git switch testing-f3
godot --headless --editor --import --path .
godot --path .

# Přímé herní náhledy
godot --path . -- --skipintro --god --nospawn --shot-x=385 --shot-delay=7 --shot=/tmp/f3-estate.png
godot --path . -- --skipintro --god --nospawn --shot-arena --shot-ax=22 --shot-z=-12 --shot-delay=5 --shot=/tmp/f3-square.png
godot --path . -- --skipintro --god --part2=forest --shot-x=1640 --shot-delay=5 --shot=/tmp/f3-forest.png

# Kontroly
godot --headless --path . -- --selftest
godot --headless --path . -- --skipintro --walktest
godot --headless --path . scenes/tests/square_layout_test.tscn
godot --headless --path . scenes/tests/square_layout_test.tscn -- --codeworld
godot --headless --path . scenes/tests/graphics_f3_test.tscn
```

Při načtení větve se nové modely musí importovat. Obrazové ověření vyžaduje grafický renderer; `--headless` poskytuje funkční kontroly, nikoli náhradu renderu. Nejde o předpočítané GI ani path tracing.

## Výkonové porovnání s F2

Stejný vestavěný `--perftest`, postupně na stejném hostu bez souběžného jiného Godotu, 1280 × 720, vsync vypnutý:

| Scéna | F2 draw calls | F3 draw calls | F2 průměr frame delta | F3 průměr frame delta |
|---|---:|---:|---:|---:|
| Klidné náměstí | 2935 | 2489 | 51,40 ms | 51,23 ms |
| Boj (3 nepřátelé, 9 občanů) | 3388 | 2808 | 72,20 ms | 65,43 ms |
| Po zničení krytů | 3174 | 2730 | 71,25 ms | 59,80 ms |

Jde o naměřenou frame delta běžící hry na zatíženém desktopovém serveru, nikoli o izolovaný GPU timestamp nebo příslib konkrétního FPS. Počet občanů v pozdější fázi se mírně liší jejich přirozeným pohybem. Pevný limit přírůstku draw callů v testu je 400: původní F2 v tomto běhu dosáhla 453 (FAIL), finální F3 319 (OK). Limit testu se nezvyšoval.

Čtyři kaskády a 85 m z malého vizuálního prototypu byly pro celou hru drahé. Finální herní profil proto používá dvě kaskády a 55 m. Zlepšení materiálů, SSAO/SSIL a vegetace zůstává, opakovaný obrysový průchod davu je odstraněn. To je záměrná úprava laboratorního návrhu podle měření skutečné hry.
