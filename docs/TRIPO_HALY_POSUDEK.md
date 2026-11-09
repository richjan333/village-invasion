# Posudek: celé úseky hal (včetně jeřábů) jako Tripo modely (2026-11-09)

**Doporučení: ne celé haly. Ano stroje, jeřábová kočka a hák, a z hal skládat modulární sadu; stěny, střechy a nosníky nechat z kvádrů s texturami.**

## Proč ne celá hala jedním modelem
* **Rozlišení textury.** Tripo vypálí jednu texturu (2048 px, v režimu „detailed“ jen o málo víc) na celý model. Hala 32 × 8 × 10 m má na jeden metr ~60 px, kdežto náš kvádr s dlaždicovou texturou má 512 px na 1,2–1,9 m (~300 px/m). Výsledek by byl rozmazaný a měkký vedle ostatních věcí.
* **Přesné rovné linie.** Kolejnice jeřábu, nosníky a rámy vrat Tripo „zvlní“ (vidět už na obývací stěně a vodárně). U jeřábové dráhy na 30 m by byla vidět každá křivka.
* **Průhled a řez.** Haly ve hře jsou odkryté (chybí přední stěna, hrdina chodí uvnitř). Tripo dělá uzavřené skořepiny; vnitřek by musel být „hladký“ z jednoho obrázku a nesedí na kolize.
* **Polygony a draw cally.** Celá hala by byla 40–60 k trojúhelníků s jedním materiálem; opakování modulů (instancing) a kvádry s TileTex jsou levnější.
* **Kredity.** Jeden úsek haly ~35–60 kr, ale první pokus skoro vždy nevyjde (viz obývací stěna, druhý pokus byl bokem). 3 haly × několik pokusů = víc než zbývá.

## Co funguje
1. **Stroje a rekvizity** (soustruh, frézka, vozík, jeřábová kočka s hákem, pytle, bedny): malé, jedna textura stačí, jsou vidět zblízka. Hotovo v dávce 8.
2. **Jeřáb jako sestava**: konstrukce (nosníky, kolejnice) z kvádrů s texturou `rust_metal`/`corrugated_metal`, **pojezd s kočkou a hákem jako Tripo** (kratší model, opakuje se). Háku a kabelu se přidá animace ve hře.
3. **Modulární sada hal z kvádrů** + textury z Codexu (už hotové, `TileClassify` je pozná podle barvy): pilíř, sloupy, vrata, okno, střešní vazník; Tripo jen pro **detailní kusy** (vrata s mřížkou, skříň rozvaděče, potrubí s ventily).
4. **Pokud Rich chce celou halu v Tripu:** jen **fasádu / čelo haly** (jedna strana, ~12 × 6 m, ne uvnitř) jako jeden model po 60 kr (hq), a to až po schválení náhledu z obrázku (5 kr).

## Odhad
Modulární sada (8–10 modulů z kvádrů) ≈ 0 kr, 1–2 dny práce; Tripo kusy do hal (dávka 8) ≈ 280 kr; celá hala jedním modelem ≈ 150 kr bez záruky.
