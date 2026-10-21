# Part 2 – detail trasy po ÚV až do JZD

Pracovní strom `/tmp/p2-detail`, větev `p2-detail-codex`, 18. 10. 2026. Bez commitu.
Příběhovou autoritou zůstává `DESIGN_part2_dukazy_pribeh.md`: žádná dohoda ÚV s vetřelci, žádné vysvětlení motivu únosů.

## Provedené změny

- **Sídliště:** druhá řada paneláků za stromy, vstupní dvorky, záhony, rozvodné skříně, přepravky a dobové vývěsky. Detaily doplňují existující parkoviště, konev D1, Hubáčka a kočárkárnu.
- **Průmysl:** tři soustružnická pracoviště s ložem, suportem a ovládáním, nářaďové stěny, svazky trubek, bezpečnostní značení a plánovací humor. Existující jeřáby a průchozí haly zůstávají zachovány.
- **Pole:** instancované porosty u meze, příkopy s malými můstky, patníky a družstevní cedule. Okolí otočky ±35 m není zahlceno. Cedule a MultiMesh mají oddělené bounds pro správné ořezání obou rámců.
- **Les:** podrost, houby, větve, posed s žebříkem, lesní značení a jednorázový gag babičky s vetřelcem u hub. D4, přístřešek a burrower encountery zůstávají funkční.
- **JZD:** mléčnice/chladírna s tankem a potrubím, prázdné konve navazující na D1, patníky, servisní plochy, čísla nakládacích stání 01–03 a další provozní nápisy. Nová dekorace nemá kolize.
- **Přechody:** asfalt, polní cesta, lesní cesta a beton dvora se na hranicích barevně propojují. Přechod používá jeden povrch s barvami vrcholů; existující plynulé osvětlení soumrak → noc → před úsvitem zůstává zachováno.
- **Finále:** mateřská loď se ukáže až při záchraně/odletu, nikoliv předem. Odlet vyšle zvukový signál a ozvou se tři prostorově rozmístěné hlasy krav. Závěr obsahuje Kájovo odhalení, otázku „proč zrovna krávy?“ a zprávu ÚV ve variantách 0–2 / 3–4 / 5 důkazů. D5 se stále připisuje až po záchraně. Počet uzlů, zásahů a limit doprovodu se nemění.

## Opravené technické chyby

1. `Part2Kit.box/cyl`: `Block` kreslí přes `material_override`, ale `Art.merge_static` čte materiály povrchů. Materiál se nyní lokálně zpřístupní i slučování. Sloučené dekorace tak neztrácejí barvy a emisi; společný `art.gd` není upraven.
2. `Enemy._start_ragdoll`: hotové modely mají geometrii trupu přímo pod kořenem, bez historického uzlu `Body`. Adaptér vytvoří trup z neoddělených částí a připojí k němu končetiny. Opravuje chybu přístupu k neexistujícímu trupu při smrti runnera/heavy; GLB se nemění.
3. `HeroHighlight`: headless renderer může vrátit `null` pro nenastavenou výchozí šířku shaderu. Použije se skutečná výchozí hodnota shaderu 0.017 místo neplatného převodu `float(null)`. `player.gd` se nemění.
4. Samostatný test lesa/JZD se spouští jako `.tscn`, aby měl při načítání závislostí dostupné autoloady.

## Výkon a omezení ověření

Nová vegetace má jeden MultiMesh na krátký úsek (nejvýše 160 instancí); ostatní drobnosti jsou staticky sloučené po místních skupinách. Nové dekorace nepřidávají světla, stíny ani kolize. Povrchové přechody používají barvy vrcholů místo dvanácti materiálových povrchů. Nepřibyly nepřátelské vlny.

**Skutečné FPS, draw calls a výsledný obraz zde nejsou potvrzeny.** Spuštění okna selhalo na nedostupném X11/Wayland displeji. Pokus o vlastní Xorg s dummy ovladačem selhal na zákazu vytváření socketů v sandboxu. Nevznikly tedy použitelné screenshoty a nebylo možné je vizuálně prohlédnout. Headless časy nejsou herní FPS. Návrat barev do sloučených kulis může zvýšit počet materiálových povrchů proti původnímu chybnému jednobarevnému sloučení.

Pro desktop je připravená `scripts/part2/detail_review.tscn`: 16 zastávek, tři fáze otočky, stejný pohled na klid/šest nepřátel/trosky v JZD a pohled na únos a záchranu. Každý záběr měří 120 snímků po zahřátí, vypíše průměr/maximum draw calls a času snímku a uloží PNG. Boj/trosky kontrolují navýšení nejvýše 400 volání proti klidu. Bez GPU nepředstírá měření a provede jen strukturální regresní kontroly.

## Testování

```bash
cd /tmp/p2-detail
export XDG_DATA_HOME=/tmp/p2-detail-data
export XDG_CONFIG_HOME=/tmp/p2-detail-config
godot --headless --path . --import

for test in part2test turntest beamtest finaletest ridertest burrowertest walktest; do
    godot --headless --path . -- --skipintro "--$test" || break
done

godot --headless --path . scripts/part2/zones/fields_test.tscn
godot --headless --path . scripts/part2/zones/forest_jzd_test.tscn
godot --headless --path . scripts/part2/detail_review.tscn

# Desktop: screenshoty a skutečné měření (výchozí rozlišení 1280×720).
godot --disable-vsync --path . scripts/part2/detail_review.tscn -- \
    --p2-review=/tmp/p2-review

# Volný průchod a konkrétní pohled:
godot --path . -- --skipintro --part2=forest
godot --path . -- --skipintro --part2=jzd --shot-x=1850 --shot=/tmp/jzd.png

# Regenerace pouze dvou nových zvuků:
python3 tools/make_part2_audio.py
```

Ověřeno: `PART2TEST OK`, `TURNTEST OK` (chyba výměny kamery přibližně 0.000002 px), `BEAMTEST OK`, `FINALETEST OK`, `RIDERTEST OK`, `BURROWERTEST OK`, `WALKTEST OK`, `FIELDSTEST OK`, `FOREST_JZD_TEST OK`, `ESTATE_INDUSTRY_TEST OK`, `P2DETAIL OK`. Automatický průchod: 1010–1948, 4/5 cestovních důkazů (D5 patří finále), 5/5 checkpointů, 13 střetů, 59 zabití a 3 návraty po smrti. `P2DETAIL` ověřuje i zachování materiálů/emise po skutečném sloučení, varianty zprávy a skrytou mateřskou loď.

Prošly také `NAVTEST OK`, `COVERTEST OK`, `ARENATEST PASS`, `CROWDTEST OK`, `BARRICADETEST OK` a `GAGTEST OK`. Finální opakování celé trasy po všech změnách: `WALKTEST OK`, 59 zabití, 3 návraty, 293.1 herních sekund; finální strukturální kontrola `P2DETAIL OK`. Protokoly jsou v `/tmp/p2-detail-checks/`. Některé běhy při ukončení vypisují upozornění Godotu na ObjectDB/RID/resource cleanup; ta nejsou důkazem chyby herního průchodu ani měřením výkonu. První souběžný běh crowdtest narazil na právě importované nové WAV; pro výsledek platí opakovaný běh po dokončení importu.

## Co zbývá

Na desktopu spustit obrazovou prohlídku, porovnat čitelnost nápisů, siluety nepřátel, intenzitu opravených emisí a švy při otočce. Změřit rozpočet na cílovém GPU, poslechnout prostorové zvuky a ručně projít finále myší/gamepadem v 16:9 a 21:9. Bez tohoto kroku nelze poctivě označit výtvarné a výkonové doladění za definitivně uzavřené.

Kancelář ÚV, `uv_scene.gd`, `square.gd`, hotové modely v `assets/models`, `player.gd`, `art.gd`, `npc.gd` ani `crowd_person.gd` nebyly upraveny. Vše zůstává v pracovním stromě.
