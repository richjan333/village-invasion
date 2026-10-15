# Plán: další kroky (stav 12. 10. 2026, větev `background-detail`)

Hotovo v této sérii: navigace nepřátel na náměstí, drony nad krytem, zničitelné kryty (pytle, truhlíky, vraky), zničitelné barikády na ulici
s útěkem sousedů do domů, lepší smrt příšer, poškození nepřátel (kouř, kulhání), stopy po střelách, sousedé v oknech vykloněni ven,
prchající občané na náměstí. Opravena chyba: `Fx.burst` bez `restart()` se v Godotu 4.7 nevykresloval.

## Další kroky (v doporučeném pořadí)

1. **Revize kódu přes `terra-planner`** (`tools/hermes.sh planner "..."`, jen čtení). Zaměřit na: navigaci (`enemy.gd` `_steer`, `square.gd` `bake_nav`),
   rozpad krytů (`destructible.gd`), útěk sousedů (`barricade_site.gd`, `npc.gd`), dav (`crowd_person.gd`). Výsledky ověřit, planner dává i falešné poplachy.
2. **Měření výkonu.** Strop je 400 volání vykreslení (viz `PLAN_milestones_3_5.md`). Trosky, stopy po zásazích, kouř a dav přidávají uzly;
   změřit na náměstí za boje a po rozpadu všech krytů. Při překročení sloučit drobnosti (pytle, kameny) do jedné sítě.
3. **Poškození barikád na ulici po etapách.** Teď se barikáda najednou rozletí. Přidat vizuální etapy (pokřivení, upadávající kusy, kouř)
   a varování sousedů („drží to naposled!").
4. **Dav na náměstí reaguje na boj.** Při dopadu střely nebo výbuchu se občané vrhnou k zemi, někdo klopýtne, část uteče do budov.
5. **Zvuky k novým věcem.** Rozpad pytlů a barikády, kroky a výkřiky davu, dopad zabité příšery (teď jen existující `hit`).

## Starší nápady

- Kája: prsty a pěsti, výraz obličeje, animace přebíjení (viz NOTES.md).
- Nové modely sousedů, Milana a vetřelců ve stylu Káji.
- Nová auta (zadavatel je označil za špatná).
- Suť po vraku: přidat trvalé doutnání; zvážit lepší model než složené kvádry.
- Zploštění zabitých příšer je jemné; případně zvětšit.

## Vývojářské příznaky přidané v této sérii

`--navtest`, `--covertest`, `--barricadetest`, `--crowdtest` (headless testy, přidat `--skipintro --autoplay`),
`--demoshots=složka`, `--demodeath=složka`, `--democrowd=složka` (snímky, potřebují okno, ne `--headless`).
`--perftest` (volání vykreslení, objekty a čas snímku na náměstí: klid, boj, po rozpadu všech krytů; strop +400 proti klidu;
  `godot --disable-vsync --path . -- --skipintro --autoplay --perftest`, potřebuje okno, ne `--headless`).
Po přidání nového `class_name` skriptu pustit jednou `godot --headless --path . --import`.
