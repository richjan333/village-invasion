# Kája z Tripo — 2026-10-19

Nový texturovaný hrdina nahrazuje tělo z Blenderu při načtení `Art.model("hero")`.
Původní `assets/models/hero.glb` zůstává zachovaný a dodává dosavadní zbraně.
Herní ovládání, kolize, statistiky zbraní a skript hráče se nemění.

## Podklady a generování

Předloha: `docs/reference/kaja_target_rifle.webp` (totožná s dodaným obrázkovým listem).
Tripo nejprve převedlo list na samostatnou postavu v T-póze bez zbraně,
aby puška a paže nebyly spojené do jediné statické geometrie.

| Krok | Úloha | Kredity |
|---|---|---:|
| T-póza, Seedream v5 | `3eba64e2-5bc7-411b-b1d0-21e7c82960c1` | 5 |
| Image-to-model, P1, limit 18 000, detailed PBR | `77fa61e6-32a9-4a13-90be-2a3cd6adb315` | 60 |
| Kontrola rigovatelnosti | `390a428d-f737-4f24-aacd-b410b9051c95` | 0 |
| Humanoidní rig v2 | `4eaeeabf-74ce-46e6-be2e-d13c176cb8df` | 25 |
| **Celkem** | | **90** |

Geometrie: 17 116 trojúhelníků, jeden skinned mesh; výška po normalizaci 1,80 m.
`spec=mixamo` bylo požadováno, služba však vrátila pojmenování `tripo::…`.
Adaptér podporuje názvy Tripo i běžné humanoidní názvy a jejich úpravu při importu Godotem.
Stažené originály, T-póza a lokální logy jsou v `work/tripo-kaja/`.
API klíč není součástí assetů ani zdrojových kódů.

## Zapojení

- `assets/tripo/kaja_rig.glb`: normalizovaná kostra, skin, UV a textury.
- `tools/prepare_kaja_tripo.py`: export pouze postavy, bez pomocné zobrazovací geometrie kostí.
- `scripts/visual/kaja_tripo.gd`: zachová uzly `LegL`, `LegR`, `ArmB`, `GunPivot/WeaponSocket`;
  původní tělo a ruce odstraní jen z runtime instance. Rotace nohou a kolen převádí
  na kostru, paže řeší dvoučlánkovým IK. Civilní režim zachová obě paže.
- `shaders/visual/tripo_character.gdshader`: zachovává albedo, normály a kanály PBR map,
  podporuje stávající zásahové bliknutí. Nepřidává silný obrys do detailů obličeje.
- `scripts/art.gd`: nový Kája je výchozí pro skutečný `Player` v hlavní hře, úvodu i druhé části.
  Model, adaptér a shader mají explicitní závislosti přes `preload`, aby byly zahrnuté při exportu.
  `--legacy-hero` zůstává pouze vývojové porovnání s původním tělem.

Godot `get/set_bone_pose_rotation` používá lokální rotaci včetně bind pózy;
animace tedy násobí původní lokální rotaci, nikoli jednotkovou rotaci.
Pózy čte adaptér každý snímek po herní logice; fyzický pohyb nadále řídí `Player`.
Dlaně mají samostatné prostorové orientace: spoušťová ruka směřuje do pažby,
podpůrná dlaň podpírá předpažbí. Prsty a palce se procedurálně sevřou kolem úchopu;
po odložení zbraně se vrátí do otevřené pózy. Loketní pole vedou lokty ven od trupu.
Poloha zbraně a úchopů respektuje dosah obou paží, takže IK nemusí zápěstí od úchopu odtrhnout.

## Reprodukce a kontrola

```bash
cd /mnt/disk3/ai/projekty/richard
blender -b --factory-startup --python tools/prepare_kaja_tripo.py -- \
  work/tripo-kaja/rig/model.glb assets/tripo/kaja_rig.glb
godot --headless --editor --path . --import
godot --headless --path . scenes/tests/kaja_tripo_test.tscn -- --nohighlight
godot --path . scenes/tests/kaja_tripo_test.tscn -- \
  --shotdir=/mnt/disk3/ai/projekty/richard/work/tripo-kaja/preview
godot --path . -- --skipintro
# Porovnání s původním tělem:
godot --path . -- --skipintro --legacy-hero
```

Cílený test ověřuje výběr nového těla, mapování kostí, neutrální postoj,
pohyb stehna, koleno, změnu míření, dosah zápěstí k úchopům (do 15 mm), sevření
prstů a jejich uvolnění v civilním režimu, přepnutí obou zbraní a zásahový materiál.
Headless používá `--nohighlight`, protože dummy renderer nevrací výchozí parametr
šířky shaderu staré zbraně, který očekává stávající `HeroHighlight`.

Herní `--selftest --nohighlight` hlásí PASS. V logu jsou ale i chyby
`Enemy._start_ragdoll` (`rp_node`/`linear_velocity`) a úniky při ukončení dummy rendereru.
Stejné chyby ragdollu reprodukuje kontrolní běh s `--legacy-hero`; nelze je považovat
za čistě procházející test ani za regresi způsobenou novým Kájou.

V této pracovní kopii nebyla nalezena uživatelem zmiňovaná složka LLM wiki;
kontext byl ověřen v README, NOTES, docs/GRAPHICS_F3.md a aktuálních skriptech hry.
Pro pokračování vycházet ze souborů projektu a předání; dostupnost externí paměti mezi sezeními nepředpokládat.

## Náhled současných animací

`scenes/tests/kaja_animation_preview.tscn` používá skutečný `Player`, fyzickou podlahu,
herní `Locomotion` a přebíjení zbraní. Postupně ukazuje klid, chůzi/běh,
změnu směru, skok s dopadem, přebití obou zbraní a civilní chůzi.
Náhled nepřidává nové pohyby do gameplaye: otočka stále používá původní zúžení
se zrcadlením, přebíjení sklopení zbraně a u karabiny pohyb zásobníku.
Plná prostorová otočka a ruční manipulace s municí ještě nejsou vytvořené.

```bash
godot --headless --fixed-fps 30 --path . scenes/tests/kaja_animation_preview.tscn -- --nohighlight
godot --path . --disable-vsync --fixed-fps 30 --write-movie work/tripo-kaja/animations.avi \
  scenes/tests/kaja_animation_preview.tscn
```
