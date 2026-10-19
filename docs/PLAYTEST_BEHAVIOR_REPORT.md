# Playtest – opravy chování (větev `fixes/playtest-behavior`, základ testing-f3 db3cf23)

> Integrační doplnění Codex: posed a modely ÚV jsou již hotové, statické dvojníky nahrazuje úprava stavby scény bez `BakedEraser`. Podpůrné střely nyní předávají skutečného střelce pro štít a odhození; vypnuté uzly po záblesku zhasnou. Následující původní výsledky patří samostatné Claudově větvi; integrované výsledky jsou v `PLAYTEST_FIXES.md`.

Commity: viz `git log` větve (poslední commit s tímto reportem je uveden v závěrečné zprávě; hash nelze zapsat do vlastního commitu).
Nedotčeno: všechny soubory grafiky/materiálů/umístění ze zadání. Integrační požadavky pro Codexe: `docs/CLAUDE_VISUAL_HANDOFF.md`.
Spuštění: `flatpak run org.godotengine.Godot --headless --path . -- --skipintro --behaviortest=<název>` (po přidání `class_name` nejdřív `--import`). Kinematické testy jedou v reálném čase (MilanScene/UvScene čekají na hodiny).

## Výsledky testů (všechny na finálním stavu větve)
| Test | Výsledek |
|---|---|
| `--deathtest` | OK (před opravou FAIL: části ragdollu pod podlahou) |
| `--barricadetest` | OK (stupně 0-1-2-3, 3 varování, zhroucení) |
| `--behaviortest=carry` | OK – nesení max 1.35 m/s (okno 0.3 s), bez nákladu max 2.2 m/s, náklad vždy v rukou, 12/18 kusů za 40 s, po fázi 2 žádný nosič nezůstane a všech 18 slotů je obsazeno |
| `--behaviortest=granny` | OK – 5 ran, shoz, odnese vetřelce a odejde do domu za 18 s, uzly uklizeny |
| `--behaviortest=industry` | OK – vetřelec u závory chodí tam a zpět (1175.9–1180.1), strážný zvedá ruku, hledání v kapsách, svědci gestikulují při titulku |
| `--behaviortest=inert` | OK – všech 8 živých herců se hýbe, když je hrdina poblíž |
| `--behaviortest=hunter` | OK – 8–9 výstřelů, 6 zásahů, značka cíle + zamíření, 3/3 vetřelci padnou bez pomoci hráče |
| `--behaviortest=bozenka` | OK – 11–14 výstřelů, 9 zásahů, 3/3 vetřelci padnou |
| `--behaviortest=clue` | OK – komentář k první stopě 1×, „?“, popisek „[E] Prohlédnout konev“, složka, Tab, další stopa v cíli |
| `--behaviortest=uv` (Codex ověřil) | OK 70.6 s; `uvskip` OK 3.7 s po Enter |
| `--behaviortest=nodes` | OK – buňky 3→2→1→0, záblesk, text štítu, „VYPNUTO“ |
| `--behaviortest=ending` | OK – 17.2 s s přeskočením Enter, karta ÚV 5/5 + závěrečná karta |
| `--beamtest`, `--finaletest` | OK (finále 40 s epilogu v reálném čase) |
| `--part2test` | OK; `--selftest` PASS |
| `--walktest` | OK: trasa 1010..1948, 4/5 stop (pátá je finále), 5/5 checkpointů, 13 střetů, 59 zabití, 3 záměrné smrti |

Integrační aktualizace: původní `--uvtest` chybně očekával starý návrat na náměstí. Očekávání nyní odpovídá začátku druhé části na x=1010; celý test znovu prošel (`UVTEST OK`).

## Pozorování 1–10
1. **Smrt vetřelců** (`enemy.gd`): ragdoll se fyzikálně počítal v pruhu z=3.7, kde podlaha nesahá (z≤3) → části propadaly; navíc `_death_impact` přesouval uzel s tělem. Fyzika je v rovině z=0 (obraz o `_vz` dál), `Ragdoll` je `top_level`, kloub v pivotu končetiny, zmrazení ve vzduchu tělo sníží na zem, saucer recyklace zvedá a zmenšuje všechny části, střepy dronu stejně v z=0.
2. **Nošení barikád** (`barricade_site.gd`, `locomotion.gd` styl `carrier`): 1.35 m/s (těžké 1.1), zpět 2.2; náklad v rukou (paže zvednuté, zbraň skryta), shrbení při pokládce; při fázi 2 nosič položí, co drží, a jde domů; 3 nosiči, start 2–12 s.
3. **Výbor ÚV** (`uv_committee.gd`, `uv_scene.gd`): povstání při příchodu, pohled na mluvčího (předseda nejdřív čte papíry), otočení přes rameno ke slidům, úlek při výbuchu (předseda si upraví kravatu), razítkování, posun karabiny po stole, předseda vstává na „Jděte“; skip zachován.
4. **Babička** (`part2_cast.gd`, `estate_life.gd`): vyklepe vetřelce, ten spadne, odnese ho do vchodu a zmizí.
5. **Po ÚV** (`part2_evidence.gd`, `uv_scene.gd`): tip „[E] je prohlédne“, „?“ nad stopou, Kájova věta při přiblížení (1×), popisek podle stopy, záblesk složky, Tab = celá složka, další stopa v cíli.
6. **Průmysl** (`StageActor`, `Life.finish`): zapečené postavy nahrazeny živými; závora/strážný/vetřelec ve smyčce, razítkující hlídač, gesta svědků při titulcích.
7. **Uzly** (`abduction_beam.gd`, `part2_setpieces.gd`, `jzd_finale.gd`): „NAPÁJECÍ UZEL“, 3 buňky, šipka na cíli, záblesk/otřes/plovoucí text při zásahu, text štítu, slábnoucí paprsek, výbuch a „VYPNUTO“; vysvětlení v titulku + nápovědě; po tutoriálu se vrací původní úkol.
8. **Hajný** (`StageShooter`): rytmus značka → 0.55 s zamíření → výstřel, 5 ran a přebití; dialogy při příchodu, po střetu (ukáže na fotku), po D4.
9. **Boženka**: totéž, brokovnice, 2 rány + přebití, dolet 22 m.
10. **Rozuzlení** (`jzd_finale.gd`): poznání při odhalení podle nejnovější stopy; epilog: rozhlas „tři sta procent“, signál talíře, dvě siluety `mothership.glb`, „Búúú“, Boženka „Tři? Ráno jich bylo osmdesát.“, závěr Káji sestavený ze skutečně nalezených stop, „Krávy unášejí mimozemšťané.“ / „No jo, ale proč zrovna krávy?“; karta ÚV podle počtu stop (0–2 stáž, 3–4 „příčina vyšetřována“, 5 pravda + „Pak ji upravíme“ + „…Už jsem to napsala“); závěrečný přehled D1–D5 a odemčený komentář k 3. části. Enter/Space přeskakují.

## Omezení (upřímně)
- Zvuk bučení zatím není. Text „Búúú“ je vizuální náhrada; při integraci byla odstraněna nevhodná transponovaná siréna.
- Vyřešeno integrací: Hajný stojí na posedu a statičtí dvojníci se vynechávají při stavbě scény; `BakedEraser` byl odstraněn.
- Vizuálně kontrolováno jen screenshoty (babička, nošení, hunter/Boženka bez viditelných cílů v záběru, uzel, ÚV); epilogové karty a siluety lodí jsem nezkoumal v obraze.
- Vyřešeno integrací: štít jezdce a odhození respektují skutečného střelce, ověřeno zásahy spojence zepředu a zezadu.
- Epilog trvá ~40 s (přeskočitelný); poměr obtížnosti se podpůrnou palbou nemě­řil ručním hraním.
- Test `uv_committee`: gaze/gesta jsou měřena na pivotech, ne obrazově.
- Nový headless běh vždy hlásí leak varování enginu při ukončení (existovalo i dříve).
