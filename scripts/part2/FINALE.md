# Únosový paprsek / Poslední svoz

`Part2Setpieces` se vytváří jediným hookem v `Main.begin_part2()`.
Převezme existující traktor přes `ZoneFields.beam_site()`; na polní kulisy jinak nesahá.

- Pole: x=1410, první ukázka čeká na konec střetu, pozastaví Director.
  Uzel x=1405 / y=2.5 má 42 HP (3 zásahy Evidence 58).
  Odchod o 45 m ukázku bezpečně vypne; žádná kráva ani časový limit.
- Paprsek: varování 1.2 s → aktivní 2.5 s → klid 3.5 s.
  Tyrkysový aditivní kužel a obrys podlahy jsou shodné při každém varování.
  Damage 5 HP / 0.5 s respektuje Player.take_damage včetně jeho imunity.
- JZD: poslední střet Directoru je x=1792. Finále začne na x=1834 až po
  vyčištění vstupu. Jedenáctisekundové odhalení zvedne tři krávy.
  Vlastní konečné vlny: 2 runner + drone / 2 runner + heavy / 2 runner + 2 drone.
  Další etapa čeká na zničení uzlu **i** doprovodu a 5 s oddechu.
  Štíty odemykají vždy jeden uzel, na x=1850/1880/1910, y=3.
  Spawn helper dostane další pokus při neúspěchu; globální strop je 6.
- Zásahy do trupu se odrážejí. Krávy ani klec nemají bojovou kolizi.
  Cíl paprsku se volí během klidu; nový cíl vždy dostane plné varování.
- Třetí etapa otevře klec, spustí tři krávy, odlet a repliky. D5 se připíše
  teprve po záchraně; finále funguje i bez předchozích důkazů.
  Karta zakryje původní obrazovku první části a hra přejde do Game.State.WIN.
- Smrt ve finále: Enter obnoví plné zdraví a zásobník u x=1744, uzly a vlny
  začnou znovu; zabití a čas se vrátí na začátek pokusu. Les se neopakuje.

```bash
export XDG_DATA_HOME=/tmp/finale-data XDG_CONFIG_HOME=/tmp/finale-cfg
godot --headless --path . --import
godot --headless --path . -- --skipintro --beamtest
godot --headless --path . -- --skipintro --finaletest
godot --path . -- --skipintro --part2=fields
godot --path . -- --skipintro --part2=jzd
```

### Spuštění přímo na farmě (bez průchodu celou hrou)

```bash
godot --path . -- --jzd=window --god --infammo          # Boženčino okno, finále se spustí chůzí doprava
godot --path . -- --jzd=finale                          # x 1834: finále začíná samo
godot --path . -- --jzd=node2 --god                     # rovnou etapa 2/3 (uzel na x 1880)
godot --path . -- --jzd=node3 --clues=d1,d2,d3,d4       # etapa 3/3 s plnou složkou důkazů
godot --path . -- --jzd=end --clues=d1,d2,d3,d4         # rovnou záchrana, odlet a epilog
godot --path . -- --jzd=yard --shot=/tmp/yard.png --shot-delay=5
godot --path . -- --skipintro --part2=jzd --shot-x=1850 --finale=stage2   # totéž ručně
```

Místa: `gate` 1736, `yard` 1776, `window` 1806, `finale` 1834, `node1` 1850, `node2` 1880, `node3` 1910, `end` 1940;
`act1`–`act3` jsou zatím alias pro gate / finale / node3 a po stavbě nového JZD (docs/DESIGN_jzd_v2.md) se přepíšou
(tabulka `STAGES` v `zone_jzd.gd`). `node1`–`node3` a `end` samy přidají `--finale=stage1|2|3|rescue`.
`--finale=` lze zadat i zvlášť (`stage2`, `stage3`, `rescue`), `--clues=` označí důkazy jako nalezené.
Doplňky z běžných přepínačů: `--god`, `--infammo`, `--nospawn`, `--shot-x=N`, `--shot-delay=s`.
Šedý box stoupání z návrhu JZD v2 (`jzd_tower.gd`): `--jzdv2` ho postaví vedle dnešní farmy a vypne dnešní finále;
`--jzd=t1`…`t4` (patra 1–4) a `--jzd=leap` (před skokem k rameni) ho zapnou samy a postaví hrdinu na správnou výšku (`--at-y=`).
Test: `godot --headless --path . -- --jzdclimbtest` (bot vyskáče všech 21 ploch + pád do mezery).
Okénkové snímky potřebují `--disable-vsync` a první start trvá kolem minuty (kompilace shaderů).

Testy používají skutečné raycasty na layer 4, produkční časování, konečné
vlny, čekání na doprovod, checkpoint a skutečnou záchrannou tween sekvenci.
Neověřují ruční míření/gamepad, obrazovou čitelnost nebo dobu prvního průchodu.
Cílových 3–5 minut je třeba změřit při ručním hraní; HP nepřátel nejsou navýšená.
