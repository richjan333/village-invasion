# JZD: střední úroveň modelů (mezi kvádry z kódu a Tripo)

Rich 2026-11-23: „velká míchanice geometrických modelů a Tripo… chce to vyvážit nebo udělat seznam středních modelů“.

## Stav (snímky x 1800 / 1880 / 1950, noc)
- **Tripo (detailní, s texturou):** balíky sena, traktor, kombajn v hale, vodárna, silo, vlek, kravín v dálce, sudy, bedny, kráva.
- **Z kódu, holé jednobarevné kvádry:** silážní žlaby (betonové stěny), betonové koryto, vrátnice a brána, dlouhá stodola s okny,
  strojní kůlna, řada kravínů v pozadí, ohrady, plůtky, paleta, lavičky, nástěnka, vodní nádrž.
- **Dlaždicové textury** (`TileClassify` → `TileTex`) už kvádry části 2 dostávají (beton, omítka, prkna, eternit, natřený plech),
  v noční JZD jsou ale skoro neviditelné (textura dělená svým průměrem, málo světla) a chybí materiály typické pro družstvo.
- Výsledek: vedle detailních Tripo modelů působí kvádry jako „šedé krabice“ – hlavní příčina nehomogenity (hodnocení 5–6/10).

## Co je „střední model“
Tvar zůstává z kódu (levný, dávkovaný, s kolizí kde je potřeba), ale:
1. **materiál s texturou**, která je vidět i v noci (silnější kontrast/zrno, vlastní materiály družstva),
2. **lámaná silueta a hrany**: lišty, okapy, patky, sloupky, římsy, zkosené hrany (2–6 kvádrů navíc na objekt, ne stovky),
3. **stopy používání**: skvrny od vody pod okapem, rez kolem šroubů, hnůj a sláma u paty, oprýskaná barva (dekály / druhý pás textury),
4. barevnost a lesk sladěné s Tripo (matný povrch, stejná sytost).

## Seznam objektů → zásah
| Objekt (soubor) | Dnes | Střední verze |
|---|---|---|
| Silážní žlaby (`jzd_details.yard`) | hladké šedé stěny | beton s otisky bednění (nová textura `formwork_concrete`), koruna stěny s ulomenými rohy, plachta přes část, pneumatiky na plachtě (Tripo pneu nebo válce) |
| Betonové koryto (`trough`) | šedá deska | beton + okraj z prken (už je), mokrý pruh, sláma |
| Dlouhá stodola / kravín (`barn`, `_cowshed`) | jednobarevné stěny, okna | vápenná omítka s mapami vlhkosti (`whitewash_lime`), sokl z hrubé omítky, eternitová střecha s okapem, větrací komínky na hřebeni |
| Strojní kůlna (`_machine_shed`) | sloupky + deska | vlnitý plech (`corrugated_metal`, už je ve `make_tiles`), rezavé pruhy, betonové patky |
| Vrátnice a brána (`entrance`) | kvádry | omítka + sokl, plechová stříška, závora s pruhy |
| Ohrady a plůtky | tenké kvádry | prkna s texturou dřeva, sloupky s čepičkou, chybějící prkno |
| Vodní nádrž (`_water_tank`) | válec | nýtovaný plech s rzí (`riveted_tank`) |
| Zem dvora | modrá plocha | beton se spárami + bláto a sláma (`yard_concrete_muck`) |

## Postup
1. **Codex (gpt-6.1-terra, image_gen):** nové surové textury → `tools/make_tiles.py` → `assets/textures/world/`, napojit do `TileTex.PRESETS` a `TileClassify` pro barvy JZD, test `tools/check_codex_art_tiles.gd`. Zápis průběhu do `work/PRUBEH.md`.
2. **Claude:** geometrie (lišty, okapy, patky, komínky, plachta s pneumatikami), noční viditelnost textur (ambient / `amount` v nočních zónách), snímky před/po + `--audit-look`.
3. Rozpočet: JZD má ~1090 draw callů; střední modely jdou do stávajících dávek (`Scenery._merge`, `depth_batch`), cíl +0 až +30.
