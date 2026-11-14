# Plán: rozptylová vrstva země pro části 2–3 (1 strana, k odsouhlasení Codexem)

**Cíl.** Spodních ~25 % záběrů částí 2–3 je prázdná zem (podklady `docs/homogenity_podklady.md`, hodnocení 4–7/10 proti části 1). Přidat jednu sdílenou vrstvu drobných předmětů v pruhu před drahou, hustotu ladit jedním parametrem, bez kolizí a bez propadu výkonu na Steam Decku.

## Návrh (v2 po review Codexu: opraveno pásmo, hook, výška terénu, rozpočet draw callů, měření, sjednocení s Litter)
- Nová třída `GroundScatter` (`scripts/part2/zones/ground_scatter.gd`): MultiMesh, deterministické RNG, bez stínů a kolizí. Sdílí s `Litter` (`scripts/litter.gd`, část 1) jen princip a `Art.toon`; `Litter` zůstává pro část 1 beze změny (jiná souřadnicová soustava `level.zone_at`, ruční hustoty); sloučení do jednoho systému je možné později, ne teď.
- **Hook** (`scripts/part2/part2.gd` ř. 75–90) ne plošně po `s.build`, ale u konkrétního rodiče každé větve: běžné zóny (`estate`, `industry`, `forest`, `jzd`) rodič = `root` / `b` stejně jako `s.build`; **`fields` se staví dvakrát** (`_build_fields(root,false)` a `(b,true)`), proto se rozptyl vkládá do každého rámce jen pro jeho polovinu (rámec A: x ≤ `JUNCTION_X`−35, rámec B: x ≥ `JUNCTION_X`+35, v místním x rodiče); `les3` v **fyzických** souřadnicích (`phys_x(z.x0..x1)`, stejně jako `s.build`); zóny za lesem (`zetor`, `pole3`, `letiste`) pod `Shift_<id>` s posunem `P3_EXTRA`, v route souřadnicích. Každá zóna dostane právě jednu instanci vrstvy (kontrola: jméno uzlu `GroundScatter_<id>` je jedinečné, test při stavbě).
- **Pásmo:** herní koridor je rovný a volný pro |z| < 3.4 (`nature.gd` `LANE`), proto jen z ∈ [3.8 + r, 8.0] (kde r je poloměr instance, takže okraj nezasahuje do koridoru), nikdy v dráze ani na silnici/apronu. Výška instance ≤ 0.30 m, takže nezakrývá Káju ani střelecké čáry.
- **Výška terénu** podle zóny, ne jednotně: profil zóny nese funkci `ground(x, z)`: pole/les `Nature.height(x, z, amp)` se skutečnou amplitudou zóny (u `les3` s fyzickým x), rovné zóny (JZD, apron, letiště, průmysl, sídliště) konstanta jejich dlaždice (JZD 0.0, letiště 0.03; ověří se při implementaci). Ověřeno snímkem na svahu.
- **Typy (3 MultiMeshe na úsek, ne 7):** `rock` (jeden zaoblený zploštělý blob, barva + měřítko na instanci: kameny, hrudy, štěrk, sláma), `tuft` (křížené kvadry: plevel, kvítí – barva na instanci), `flat` (plochý čtyřúhelník: list, puddle, skvrna – barva na instanci). Zónový profil volí váhy a barevné palety (pole = hrudy a sláma, les = listí a klacky, letiště = kameny a kvítí, JZD = bláto a sláma, průmysl/sídliště = štěrk a odpadky).
- **Kontakt se zemí:** `rock` zapuštěný o 40 % výšky, spodní třetina meshe ztmavená vrcholovými barvami (falešné AO, bez dalšího světla); `flat` leží ~2 mm nad povrchem; `tuft` zapuštěný stonkem. Svahy: normála se neřeší, instance jsou malé (≤ 0.3 m) a zapuštěné, kontrola snímkem na svazích.
- **Jeden parametr hustoty:** `GroundScatter.density` (výchozí 1.0, 0 = nic se nestaví), násobí všechny počty; deterministické: každá zóna generuje stejný proud kandidátů (seed zóny) a ponechá prvních `round(N·density)`, takže změna hustoty nemění zbylé pozice. Přepínače `-- --no-scatter`, `-- --scatter=0.6`. Strop 4000 instancí na zónu.
- **Výkon:** úseky 60 m × 3 typy = max. 3 MultiMeshe na úsek, `visibility_range_end` 90 m, `cast_shadow = OFF`, jeden materiál na typ, žádné skripty za běhu. Viditelných úseků ≤ 4 ⇒ ≤ 12 draw callů; rozpočet ≤ +12 draw callů a ≤ +0.4 M primitiv na záběr. Steam Deck na serveru neměřitelný, měří se HW-nezávislé počty (draw calls, objects, primitives) a čas na RX 9060 XT jako horní odhad.

## Měření a ověření
1. Existující dev výstup `--shot-info` (`scripts/main.gd` ř. ~1024: draw calls / objects / primitives / fps) – žádný nový přepínač. Záběry všech 9 zón 2–3 s `-- --no-scatter` a bez; stejné parametry kamery (`--start=<zóna> --shot-delay=4`; `zetor`, `les3`, `letiste`, `hangar` ověřeně fungují jako `--start`, pro `pole3` náhradou `--shot-x` s route x). Dále `--fpsprobe` při chůzi na JZD a letišti.
2. Před/po snímky + `--audit-look` (světové x) + hustota hran výřezu spodního pásu.
3. Hodnocení Claude + Codex + Haiku po všech zónách 2–3, výsledek do `docs/homogenita_hodnoceni.md`.
4. Kontrola: žádné uzly s kolizí (`Solid`/`CollisionShape3D` nepřibyde), žádné instance v |z| < 3.4, `--audit-overlap` pokud je dostupný, `git diff --check`.

## Rizika
Přehuštění (šum): hustota jedním parametrem a váhami zón; dvojí stavba polí: jedinečné jméno uzlu a půlky rámců; předměty v kopcích a kamenech: výška ≤ 0.30 m a zapuštění, kontrola snímky; výkon Decku: měřené počty a strop.

## Odsouhlaseno
Codex review 2. kolo: SCHVALUJI S PODMÍNKAMI (JZD jako rovná zóna – zapracováno; „`--start` nepodporuje zetor/les3/letiste“ je mylné: `--start=zetor|les3|letiste|hangar` jsem v téhle práci opakovaně použil a vytvořily správné snímky; pro `pole3` použít `--shot-x`).
