# Plán: hloubka a stylizace světa (stav 9. 10. 2026)

Cíl: svět vypadá jako `docs/reference/look_target_mock.webp` (postavy ignorovat), méně plošší, „Kája je malé kolečko ve velkém stroji“.

## Rozpracované věci čekající na integraci (udělat jako první)
1. **Opus – živé pozadí**: izolovaný worktree, větev `bg-details` (`scripts/ambient.gd`, vypínač `Ambient.ENABLED`, snímky `docs/ambient/`). Postup: zkontrolovat zprávu agenta, `git merge bg-details`, spustit `--selftest/--phasetest/--exittest/--hometest`, změřit volání vykreslení (strop +400), vyfotit 6 míst, commit.
2. **Codex – auta**: modely `car_skoda120`, `car_trabant601`, `car_wartburg353` v `/mnt/disk3/ai/projekty/richard-codex/assets/models_codex/*_codex.glb`, bundly v `docs/codex_cars/` (tagy `*-codex-rNN` importovat: `git fetch <bundle> 'refs/tags/*:refs/tags/*'`, pak `git reset --mixed <poslední tag>`). Integrace do hry: Škoda → `assets/models/car_teal.glb`, Trabant → `car_pink.glb`, Wartburg → nový `car_wartburg.glb` (přidat do `level.gd` na pár míst, kolidér podle rozměrů, staré verze zálohovat jako `_v2`). Referenční fotky jsou v `docs/reference/cars/` (licence v SOURCES.txt).

## Pořadí prací na stylizaci
(Hotovo 9. 10.: A hloubka, B obloha+vrstvy, auta, Opusovo pozadí. C osvětlení: pokus o měkčí toon s chladnými stíny zahozen, byl bledý a rušil silnici. Zbývá D, E, F, G.)
A. **Experiment s hloubkou (A/B se stejnými snímky)**: domy odsadit o 4 až 6 m za plot (z = −5 až −7 místo −1,5; okna a sousedi jsou na z = −1,15 a balkony −0,85, takže je posunout s domem), předzahrádky, popředí v z = +2 až +6 (keře, auta, listy), kamera blíž a širší (FOV 55–60 při vzdálenosti ~12, sklon −10° až −12°), tilt-shift rozostření, mlha dřív (od ~14 m), nízké slunce s dlouhými stíny, některé domy otočit o 10–25°. Porovnat snímky `--shot-x=40/85/170/252/318/420` před a po, rozhodnout.
B. **Obloha a pozadí**: slunce s září, oblaka (billboardy nebo shader), vrstvy kopců, siluety města a televizní věže s atmosférickou perspektivou (světlejší a modřejší s dálkou).
C. **Osvětlení**: měkčí toon rampa (`shaders/toon.gdshader`), barevné stíny (tyrkysová/fialová), kontaktní stíny (SSAO už je), rim světlo.
D. **Vegetace a živé ploty (Codex, Blender)** podle reference: kulaté koruny s highlighty, květiny; živé ploty před domy.
E. **Sada detailů domů (Codex)**: čísla, schránky, okapy, lampy, truhlíky, antény, texturovaný chodník s žlábkem a kanály.
F. **HUD**: ikony (dům, srdce, náboje), zaoblený panel.
G. Nezpracované návrhy z analýzy: tuzexové bony, sousedé házející zásoby, walkman, rozdělení `level.gd`, překrývání bublin.

## Poznámky pro pokračování
- Snímky v okně: vždy `godot --disable-vsync --path . -- --shot=... --skipintro --shot-delay=2 --shot-x=… --shot-dist=… --shot-height=…`, jinak běží 1 snímek/s.
- Testy hlavy: `godot --headless --path . -- --selftest|--phasetest|--exittest|--hometest`.
- Nikdy `git checkout <soubor>` na rozpracovaných souborech; nikdy `rm` přes proměnné.
- Push jen po souhlasu uživatele (už jednou dal; repo `origin`, větev `chars-01`).
