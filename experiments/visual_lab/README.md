# Lhota — grafický prototyp v2

Samostatný Godot projekt pro obec v teplém denním světle a noční les. Používá kopie existujících assetů, úpravy hran v Blenderu, PBR materiály, lokální odrazy a novou geometrickou trávu. Žádné herní mechaniky.

Otevři tento `project.godot` v Godotu 4.7.2 (Forward+ / Vulkan). Hlavní projekt hry se nemění; `../.gdignore` zabraňuje jeho skenování této laboratoře.

## Scény

- `village.tscn`: sestavení obce; F6 nebo F5 z tohoto projektu.
- `forest.tscn`: sestavení lesa; otevřít a F6.
- `village_baked.tscn`, `forest_baked.tscn`: plná editovatelná hierarchie s kamerou, bez sestavovacího skriptu.

`lab.gd` staví pouze vizuály. Postavy jsou statické modely; nepohybují se a nestřílejí.

## Reprodukce renderů

```bash
godot --headless --editor --import --path .
godot --path . res://village.tscn -- --out=/tmp/obec.png --save-scene
godot --path . res://forest.tscn -- --out=/tmp/les.png --save-scene
godot --path . res://village.tscn -- --grass-detail --out=/tmp/trava.png
```

Skutečný render vyžaduje grafický backend; headless/dummy renderer neposkytuje obrazové ověření. Interní viewport je 1920 × 1080. `--wide` přepne na vzdálenější kameru. `--out` ukládá PNG a JSON s měřením po 240 snímcích. `--save-scene` přepíše odpovídající uloženou scénu. Pro srovnání používej stejnou kameru; detail trávy záměrně používá jinou.

## Tráva a povrchy

Šest prohnutých stébel na trs, čtyři varianty, barevně odstupňované kořeny a konce, šumová hustota, jemně zvlněný podklad krajnice. Tiling MultiMesh omezuje vykreslování mimo záběr. Tráva nemá animovaný vítr ani kolize. Náměstí bude potřebovat plošné masky a dělení v X i Z; současná krajnice není univerzální scatter pro celou mapu.

Podrobné parametry, shadery a předání pro náměstí jsou v kořenovém `graficka_verze_2.md` repozitáře.

## Blender a assety

`assets/` obsahuje hotové odvozené GLB a potřebné textury. `blender/` obsahuje editovatelné příklady zaobleného domu, auta a přepracovaných smrků; je vynechán z Godot importu. Importované assety lze také otevřít přímo v Blenderu.

`prepare_assets.py` obnovuje kopie ze zdrojové složky a aplikuje bevel; tím přepíše assety laboratoře. Následný `refine_pines_cards.py` přestaví koruny a `merge_static_assets.py` slučuje pouze statické kopie. Spouštět vědomě, nikoli automaticky při každém otevření projektu. Hotový projekt jejich spuštění nevyžaduje.

## Ověření a limity

Skutečné PNG jsou v `renders/`; nejsou generované AI. JSON obsahuje nastavení a průměr process delta statické scény, nikoli GPU benchmark ani výkon celé hry. Ověřeno na RX 9060 XT. Logy zachovávají varování ovladače RADV a Texture RID při ukončení. Původní headless `verify_lab.gd` hlásí strukturální PASS, ale dummy renderer také hlásí úniky při shutdownu; nelze ho vydávat za zcela čistý runtime test.

Materiály jsou stylizované aproximace PBR. Původní herní mechaniky, hlavní scéna a společný `Art` pipeline tímto commitem integrovány nejsou.
