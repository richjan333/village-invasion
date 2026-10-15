# Revize kódu – navigace, rozpad krytů, útěk sousedů, dav (RDJ-12 / RDJ-10b)

Jen čtení, žádná změna v `scripts/`. Větev `background-detail`, základ commitu e399eb8.

**Poznámka k metodě:** `tools/hermes.sh planner` selhal (`Profile 'terra-planner' does not exist`), takže revize vznikla jen čtením kódu.
Žádný nález nebyl ověřen dynamicky, kromě čtyř testů níže. Stav „potvrzeno" znamená potvrzeno čtením kódu (logika je jednoznačná), ne reprodukcí.

## Výchozí stav – headless testy (všechny OK, exit 0)

| test | výsledek |
|---|---|
| `--navtest` | OK, nejblíž hrdinovi: runner 0.53, heavy 8.85, drone 6.58 m; peak dronu 2.29 |
| `--covertest` | OK, pytle 24 zásahů, truhlík 37, vrak 54 |
| `--barricadetest` | OK, zhroucení po 12 zásazích, 1 soused za barikádou |
| `--crowdtest` | OK, po otevření dveří 0 lidí na náměstí |

V logu každého testu jsou jen známé hlášky na konci: `ObjectDB instances were leaked at exit` a `resources still in use at exit`. Jsou to výchozí hodnoty (navtest 6/2, ostatní 4/1), ne nová chyba.

## Nálezy

### scripts/enemy.gd
| # | řádek | popis | závažnost | stav | návrh |
|---|---|---|---|---|---|
| E1 | 424–426 | Při nedosažitelném cíli vrací `map_get_path` prázdnou cestu. Podmínka `_path.is_empty()` pak spustí nové hledání každý snímek místo každých 0,35 s, na každého nepřítele. Výsledek je výkonová špička a navíc `_path_i >= size` vrací přímý směr do krytu. | střední | potvrzeno | Při prázdné cestě nastavit `_path_in = 0.35` a nehledat znovu dřív; fallback použít pouze přímý směr. |
| E2 | 408–411 | `SphereShape3D` a `PhysicsShapeQueryParameters3D` se vytvářejí při každém volání (každý snímek, každý nepřítel). | nízká | potvrzeno | Držet je jako členy instance a měnit jen `transform` a `motion`. |
| E3 | 415 | `free[0]` padne, pokud `cast_motion` vrátí prázdné pole (při chybě dotazu). | nízká | potvrzeno (teoreticky) | `free.size() > 0 and free[0] >= 1.0`. |
| E4 | 405–426 | Cesta se počítá vůči `target.global_position` i s y; nevadí, protože y se zahazuje. | – | nepotvrzeno | Bez opravy; falešný poplach. |

### scripts/square.gd
| # | řádek | popis | závažnost | stav | návrh |
|---|---|---|---|---|---|
| S1 | 63 | Callback `func(): region.navigation_mesh = nm` drží region, který se může uvolnit (restart úrovně během asynchronního bakeu). Přiřazení pak jde na uvolněný objekt. | nízká | potvrzeno (teoreticky) | `if is_instance_valid(region)` v callbacku. |
| S2 | 87 | Filtr zkoumá jen `rotation.x`; solid otočený kolem z by dostal špatný obrys. Takový solid ve scéně není. | nízká | potvrzeno (latentní) | Zkontrolovat i `rotation.z`, nebo komentář. |
| S3 | 89 | Filtr bere střed solidu, ne jeho obrys; velký solid se středem těsně mimo oblast se do navigace nezapočte. Dnes se to netýká žádného solidu. | nízká | potvrzeno (latentní) | Rozšířit oblast filtru o půl velikosti. |
| S4 | 63 | Dva po sobě jdoucí rebaky se řídí příznakem `_rebake_pending`, takže se nepřekrývají. | – | nepotvrzeno | Správně, žádná oprava. |

### scripts/destructible.gd
| # | řádek | popis | závažnost | stav | návrh |
|---|---|---|---|---|---|
| D1 | 55 | `is_cover(collider)` volá `has_meta` dřív než `is_instance_valid`. U uvolněného objektu to vyvolá chybu. Kolize se po zhroucení nemaže, jen se vypíná, takže v praxi nenastane. | nízká | potvrzeno (teoreticky) | Přehodit pořadí: `is_instance_valid` první. |
| D2 | 63–68 | Tween otřesu si bere `base = v.scale` za běhu. Při rychlé střelbě se bere už zvětšená/zmenšená hodnota a měřítko krytu driftuje. Ověřeno čtením: tweeny nejsou zabité a jsou nezávislé. | nízká | potvrzeno | Uložit původní měřítko do meta při `setup`, nebo předchozí tween zabít (`kill`). |
| D3 | 90 | `_collapse` ignoruje `_pos`; spoléhá na `_level` jako statickou proměnnou. Při znovunačtení úrovně může ukazovat na starý `Level`, dokud `setup` neproběhne. | nízká | nepotvrzeno | `setup` ji přepisuje při každém buildu; testy to potvrzují. Bez opravy. |
| D4 | 116–121 | `_rebake_pending` zůstane `true`, když se `await` po timeru nedokončí kvůli změně scény (`_level.get_tree()` je null). | nízká | nepotvrzeno | Nešlo by ověřit bez změny scény za běhu; navrhnuto jen resetovat příznak v `setup`. |
| D5 | 19–31 | Vizuály krytu se hledají jen mezi dětmi `Level` a `Scenery`. Pokud baker scenérii sloučí, zůstane `vis` prázdné a zhroucení nic neschová. | střední | nepotvrzeno | Test `--covertest` hlásí 1–3 vizuály na kryt, takže funguje. Hlídat při dalších úpravách scenérie. |

### scripts/barricade_site.gd
| # | řádek | popis | závažnost | stav | návrh |
|---|---|---|---|---|---|
| B1 | 174–197 | `finish()` doplňuje kusy od `_next`, ale `_next` už zahrnuje sloty, které nosiči teprve nesou. Nosiči se při `finish` uvolní, takže až 3 sloty zůstanou prázdné a hromada má mezery. | střední | potvrzeno | Sledovat dokončené sloty (`_placed: Array[bool]`) a doplnit všechny, které chybí. |
| B2 | 169–171 | První stavitel, který opustí smyčku (`_next >= 9`), nastaví `complete = true` a aktivuje kryt, i když druhý nosič ještě nese poslední kus. | nízká | potvrzeno | Počítat položené kusy, ne přidělené sloty. |
| B3 | 206–211 | `take_hit` si bere `n.position.x` za běhu tweenu, takže při rychlé střelbě se pozice kusů driftuje (náhodná procházka ±0,04). | nízká | potvrzeno | Uložit původní `x` do meta nebo tween zabít před novým. |
| B4 | 223–227 | `_collapse` hází všechny děti, i ty uprostřed dopadu (tween `TRANS_BOUNCE`); dva tweeny se perou o pozici. | nízká | potvrzeno | Před `throw_piece` zabít běžící tweeny kusu. |
| B5 | 239–242 | Souseda zachrání jen v pásmu ±2,0 m kolem `site_x`, zatímco `cover` může být širší. Souseda mimo pásmo kryt ztratí, ale nepoběží. | nízká | nepotvrzeno | Barikáda je široká 2 m (sloty ±1,0); pásmo odpovídá. Bez opravy. |

### scripts/npc.gd
| # | řádek | popis | závažnost | stav | návrh |
|---|---|---|---|---|---|
| N1 | 305–354 | `say` přepíše `_bubble_node`. Když mluví dvakrát (např. hláška a „Do baráku!"), starý callback nuluje referenci na novou bublinu a nová se při uvolnění do `bubbles_open` nezapočítá → čítač „uteče" nahoru, další bubliny pak neslouží. | střední | potvrzeno | Držet počet vlastních otevřených bublin místo jedné reference, nebo `say` při otevřené bublině nejdřív zavřít. |
| N2 | 154–189 | `flee_to_house` nesníží `Game.npcs_alive`; sousedé, kteří utečou, se počítají jako živí. | nízká | nepotvrzeno | Zřejmě záměr („zachránění"); potvrdit se zadáním. |
| N3 | 168, 173 | Cíl útěku používá `position` (lokální) a pevné z 0,6; předpokládá rodiče v počátku. | nízká | potvrzeno (latentní) | Použít `global_position`. |
| N4 | 221–225 | `_target` může být uvolněná instance až 0,3 s po smrti; `threatened := _target != null` je pak `true`. | nízká | nepotvrzeno | Hodnotí se až dalším skenem; chování je neškodné. |

### scripts/crowd_person.gd
| # | řádek | popis | závažnost | stav | návrh |
|---|---|---|---|---|---|
| C1 | 145–154 | `_shout` zvyšuje `bubbles` a snižuje je až v callbacku tweenu. Když se člověk uvolní (`leave()` → `queue_free`) během bubliny, tween zmizí s ním a čítač `bubbles` zůstane navždy zvýšený. Po dvou takových se už nikdo neozve. Ověřeno čtením: tween je navázán na uzel. | střední | potvrzeno | Snížit čítač v `_exit_tree`, nebo tween vázat na strom (`get_tree().create_tween()`). |
| C2 | 112–115, 138 | Při `_leaving` a prázdné cestě (`size() == 0`) se podmínka uvolnění (`size() > 0`) nikdy nesplní a `_new_path` se volá každý snímek. | nízká | potvrzeno | Při prázdné cestě `queue_free()` nebo nastavit krátký cooldown. |
| C3 | 119–137 | Cíl úniku bere nejbližší bod z `SPAWNS`, ne nejbližší východ ze zbylých; cesta k uzavřenému spawnu (ÚV) může vést zpět do davu. | nízká | nepotvrzeno | `--crowdtest` ukazuje 0 lidí na náměstí; nelze doložit problém. |
| C4 | 84–86 | `global_position.y = 0` každý snímek bez ohledu na terén. | nízká | nepotvrzeno | Náměstí je ploché; bez opravy. |

## Doporučení

**Opravit v RDJ-10c / RDJ-10d (potvrzené, střední):**
1. **E1** – rozpočet hledání cesty u nedosažitelného cíle (výkon na náměstí).
2. **B1** (+ B2) – hromada barikády při `finish()` nemá mezery; sloučit se stavbou po etapách.
3. **N1** – únik čítače bublin v `npc.gd`.
4. **C1** – únik čítače bublin v `crowd_person.gd`.

**Nový úkol (nízká závažnost, hromadně):** E2, E3, S1, D1, D2, B3, B4, C2, N3.

**Bez opravy:** E4, S4, D3, D4, D5, B5, N2 (potvrdit záměr), N4, C3, C4.
