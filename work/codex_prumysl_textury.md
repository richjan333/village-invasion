# Zadání pro Codex: textury pro průmyslovou zónu

Kontext: průmyslová zóna (část 2, x 1168–1348, `scripts/part2/zones/zone_industry.gd`) působí hračkovitě: sytě oranžové nosníky,
plochá tyrkysová stěna, béžové obdélníky místo oken. Claude předělává geometrii a barvy; ty dodáš textury, stejně jako u JZD
(`work/codex_jzd_textury.md` – stejný postup: `image_gen` → `tools/tiles_raw/` → `python3 tools/make_tiles.py` → `assets/textures/world/`,
presety v `scripts/visual/tile_tex.gd`, pravidla v `scripts/visual/tile_classify.gd`).

## Textury (matné, mírně stylizované, kolmý pohled, rovnoměrné světlo, střední kontrast – zrno vidět i v šeru)
- `painted_steel` – natřená ocel šedozelená (jako stroje a konstrukce v ČSSR továrně), oprýskaná barva, rez na hranách, šmouhy oleje.
- `factory_window` – ocelové tovární okno s hustou mřížkou příček (cca 6×4 tabulek na dlaždici), špinavé matné sklo, pár rozbitých/zaslepených tabulek plechem. Strukturovaný vzor (přidej do `STRUCTURED`).
- `sooty_brick` – začouzená režná cihla, tmavší spáry, výkvěty, saze nahoře. Strukturovaný vzor.
- `factory_floor` – betonová podlaha haly s olejovými skvrnami, žlutými zbytky čar, spárami po 3 m.

## Napojení – přesné barvy, které Claude v `zone_industry.gd` použije (jen pro x 1168 ≤ x < 1348):
- `Color("5b6466")` → `painted_steel` (sloupy, nosníky, regály),
- `Color("6d7a74")` → `corrugated_metal` (horní část zadní stěny; textura už existuje),
- `Color("7e4638")` → `sooty_brick` (cihlový sokl stěny),
- `Color("3a4a50")` → `factory_window` (okenní pásy),
- `Color("5d5f58")` → `factory_floor` (podlaha haly; je to tenký kvádr přes celou délku haly).
Pravidla dej před obecná pravidla (stejně jako JZD blok s `JZD_X0/JZD_X1`), barvu úrovně neměň (dělení průměrem zůstává).
Uprav `tools/check_codex_art_tiles.gd` o nové očekávané presety (spouštět nemusíš).

## Pravidla
- Měň jen: `tools/tiles_raw/`, `tools/make_tiles.py`, `assets/textures/world/` (nové soubory; existující textury neměň),
  `scripts/visual/tile_tex.gd`, `scripts/visual/tile_classify.gd`, `tools/check_codex_art_tiles.gd`, `work/PRUBEH.md`.
- Žádný git commit. Česky, stručně.
- Do `work/PRUBEH.md` (sekce „Běží (pozadí)“) připiš jeden řádek „Codex průmysl: …“ s průběhem a na konci výsledek (textury, seam score, napojení). Ostatní řádky neměň.
