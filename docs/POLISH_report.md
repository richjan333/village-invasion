# Polish: profesionálnější grafika a mechanika (15. 10. 2026)

Větev `polish/all` (základ `be032d3`). Každá část vznikla ve vlastní větvi `polish/*` a je sloučená bez konfliktů. Před/po snímky jsou v `docs/polish/`.

## Grafika
| Změna | Soubory | Poznámka |
|---|---|---|
| Barvy a hloubka: saturace 1,4 → 1,05, kontrast 1,25 → 1,1, hloubková mlha (25–52 m, hustota 0,7, aerial perspective) | `env.gd` | druhá a třetí řada domů ustupuje, ulice zůstává ostrá |
| Kája: dvojnásobný obrys (min. 0,014) a silnější okraj (0,32 → 0,6) jen na hrdinovi | `hero_highlight.gd`, `player.gd` | `--nohighlight` pro A/B snímky; stín pod nohama byl zkoušen a vyřazen (z boční kamery není vidět) |
| HUD: shodné panely vlevo i vpravo, barva zdraví zelená → žlutá → červená, bílý „damage chip“, červená viněta při zranění, ikony brokových nábojů, průběh přebíjení, titulky nahoře | `hud.gd`, `hurt_vignette.gdshader` | `--hud-demo` simuluje zranění |
| Kamera blíž (vzdálenost 17 → 15, výška 4,6 → 4,3): Kája o čtvrtinu větší, pravítko vzdálenosti celé v záběru | `camera_rig.gd` | |
| Pravítko pod silnicí: číslice po 5 m, malé čárky po 5 m, číslice mizí za 40 m od kamery | `level.gd` (`_ruler_fives`) | |
| Podzemí: tmavší a klidnější kameny, trubky, žebříky | `underground.gd` | světlý pás je pravítko, ne podzemí |
| Dráty: jeden pás na ulici místo desítek aliasovaných čar | `level.gd` (`_wire_run`) | Codex |
| **Náves ve Staré obci**: studna u plotu pryč, na jejím místě pomník s červenou hvězdou (tři stupně = původní kolize), záhony, lípy, úřední deska, pět chalup se zahradami za plotem | `village_green.gd`, `level.gd` | úsek 697–757 m byl holá pláň |
| **Lešení „Akce Z“: nové ocelové trubkové lešení** (stojky, příčle, šikmá ztužidla, dřevěné paluby s fošnami, zábradlí, žebříky, bezpečnostní síť, lampy, cedule, výstražné pásy) | `scaffold.gd`, `level.gd` | staré: plovoucí desky + plot zvětšený ×6,7 |

## Mechanika
| Změna | Soubory |
|---|---|
| Míření podle skutečně nakresleného modelu nepřítele. Model je až 3,7 m před kolizí, kurzor na středu mířil o 6,0° vedle při polovičním rozptylu 5,2° | `player.gd` (Codex) |
| Heavy nabíjí 0,4 s před salvou (třesení + zvuk), runner má nápřah 0,2 s a mine, pokud hrdina uskočí nebo vyskočí | `enemy.gd` |
| Odhoz zasaženého a krátké ochromení, takže odhoz je vidět; hitstop při zabití | `enemy.gd`, `game_state.gd` |
| Mrtví vetřelci ztmavnou překryvem | `enemy.gd` |
| Strop přepadení se dodržuje (`maxi(2, …)` vynucoval aspoň dva), vyklonění z krytu jen při skutečném výstřelu | `spawner.gd`, `player.gd` |
| Zabrání úniku počítadel bublin, smyčce hledání cesty a driftu měřítka krytů; E1–E3 z revize | `crowd_person.gd`, `destructible.gd`, `square.gd`, `enemy.gd` |
| Bot umí bojovat v aréně | `bot.gd` (Codex) |
| **Průchod lešením**: hrdina skáče jen 1,3 m, po zemi pod dlouhou palubou došel do slepé uličky u stěny 2,2 m. Mezera má teď paletu cihel (1,1 m, kolize) jako schod | `scaffold.gd` |

## Chyby, které testy nezachytily (opraveno při kontrole)
- `get_meta_or_default` v Godotu neexistuje: každý zásah do krytu hlásil chybu a kryty se nerozpadaly, ale agent hlásil „testy v pořádku“.
- Odhoz nepřátel smazal volání `_die()`: nepřátelé neumírali.
- Zásah runnera byl v podmínce, kterou nápřah sám vynuloval: runner nikdy neublížil.
- Červený záblesk viněty se při zdraví nad 30 % hned rušil (Codex).
- Třesení heavyho přepisoval `Locomotion.apply` (Codex).
- Bot v `--navtest` byl vypnutý, což měnilo scénář testu: heavy vycházel 19,7 m místo 8,9 m.

## Ověření
`--selftest`, `--hometest`, `--phasetest`, `--navtest`, `--covertest`, `--barricadetest`: OK. `--crowdtest` je nespolehlivý (viz Otevřené). Autoplay prohrává kolem x≈355 jako dřív (lešení „sídliště II“ není příčina), s teleportem před lešení bot dojde až k bráně.

## Otevřené
- `--crowdtest` občas selže hláškou „nikdo nespadl / nikdo nezakopl“: chování davu používá `randf`, test počítá jen lidi v dosahu výbuchu. Na čistém základu selhal v 4 z 8 běhů, na `polish/all` také ve 4 z 8: to není regrese, test je nespolehlivý.
- Zbývající návrhy Codexu, které jsem nezačal kvůli riziku konfliktu s Paperclipem (`main.gd`, `level.gd`): opakování domů a rytmus sekcí, bot v aréně nad rámec smoke testu, zásah NPC v knockbacku (směr jen od hráče).
- Sloučení do hlavní větve: Paperclip upravuje ve sdílené kopii `_ruler` (`level.gd`) a `main.gd`; moje změny v `level.gd` jsou lokální (`_ruler_fives`, `_wire_run`, `_platform`, jedno volání po načtení scény).


## Polish 2 (16. 10. 2026): hotovo ve větvi `polish2/all` -> `polish/all`
| Bod | Soubory | Stav |
|---|---|---|
| Brutalistní obchodní dům (buben, deska, věžák, nádrž, nápisy), bez červeného plotu a s novým chodníkem a obrubníkem | `department_store.gd`, `village_green.gd` | hotovo, ověřeno snímky |
| Smrt vetřelců (runner, heavy, dron; kruhový pool skvrn, `--deathtest`) | `enemy.gd`, `death_fx.gd`, `main.gd` | hotovo |
| Kájův dům: rekvizity, plynulý odchod, interakce na E; `--introtest` opraven | `level.gd`, `story.gd`, `main.gd` | hotovo |
| Náměstí na konci: tramvaj a autobus místo žluté kostky, zastávka, plakátovací sloup, koše, vlajky, nebezpečné zóny v aréně | `square.gd`, `arena.gd` | hotovo, kouř z vraků a sousoší zatím ne |
| UV scéna: místnost přesunuta z budovy do záběru, skutečné postavy bez pušek, projektor, slidy, `--uvtest`, `--uvshot=` | `uv_scene.gd`, `main.gd` | hotovo |

Chyby, které z Codexu a z testů vyšly až při pohledu na snímky:
- sklo a lišta obchoďáku byly bílé (chyběly příznaky barvy ve vrcholech materiálu),
- UV místnost ležela 12 m uvnitř budovy a nebyla vidět,
- úředníci drželi pušky (modely vesničanů je mají jako podřízený uzel),
- po odstranění plotu zmizel i vzhled chodníku (dlážděný pruh existuje jen do x=680 a od x=857).

Zbývá: kolmá ulice s otočením kamery (prototyp), kouř z vraků a sousoší na náměstí, tribuna.
