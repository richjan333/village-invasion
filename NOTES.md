# Poznámky k vývoji (nápady / TODO)

Stav: hotovo – úvod v domě, fázový systém, sousedé viditelní + bubliny + přebíjení, krytí s troskami, nové rozložení mapy, vstup do rodinných domů (větve intro-house → phases → neighbours). Zbývá doladit podle hraní.

## Chyby
- Za barikádami nejsou sousedé vidět; v oknech se objevují a mizí. Mají tam být vidět pořád.
- Při startu v logu: `Cannot get path of node as it is not in a scene tree` (`art.gd:114`, volá `level.gd:198` v `_dress_windows`).

## Sousedé
- Animace přebíjení lámací kulovnice.
- Pozice: okna, za barikádami, na střechách (podle fáze, viz níž).
- Nad hlavou textová bublina, kde volají na hrdinu, ať se jde schovat. Věty se losují náhodně (seznam níž).

### Věty pro bubliny
1. „Schovej se, ty blázne, zastřelí tě!"
2. „Běž do krytu, Franto, rychle!"
3. „Dolů! Dolů, říkám, ať tě nezasáhnou!"
4. „Do baráku, než tě sundají!"
5. „Lehni si za ty pytle, ty troubo!"
6. „Neblbni, nestůj tam jak tvrdej Y!"
7. „Pozor, nahoře je ten dron!"
8. „Zalez, já to tady jistím!"
9. „Za barikádu, honem, ať tě nemusím zachraňovat!"
10. „Sbal se do bezpečí, manželka ti už chystá oběd!"

## Časový průběh (fáze)
**První minuta**
- Sousedé jen v oknech.
- Žádné barikády v ulicích.
- V ulicích jen lampy, auta, lavičky (žádné bedny).
- Rozhlas hlásí občanům, ať stavějí barikády.

**Po 1. minutě**
- Sousedé i na střechách.
- Vyrostou barikády.
- Ulice se zaplní bednami a sutinami.

## Rodinné domy
- Hrdina může vejít do dveří; po 5 s se uzdraví.
- Do budoucna sem může patřit savepoint.

## Rozložení mapy (zleva doprava)
1. Rodinné domy vedle sebe (cca 10–15)
2. Paneláky
3. Samoobsluha
4. Kino
5. „Náměstí"
6. Tuzex
7. Hasičárna
8. Paneláky
9. Rodinné domy

## Krytí
- Střely dopadají do barikády, lítají trosky a prach.
- Hrdina ani sousedé v krytu nejsou zasaženi.

## Bubliny sousedů (upřesnění)
- Bublina se spawnuje přiblížením hráče a jen jednou na souseda.

## Úvod v domě (prodloužit)
- Hrdina se jmenuje Kája (Karel).
- Vypnout blikání v okně (nedává smysl).
- Kája vstane, slyší sirény. Popisek: jdi se podívat z okna.
- E u okna: pohled z okna (animace ulice s vetřelci).
- Hláška: takhle teda ne, žádní imperialističtí zřízenci nebudou útočit na nás.
- Popisek: najdi flintu.
- Přidat půdu jako 3. patro domu.
- Kája musí projít dům a zkoušet předměty. U každého humorná hláška, proč tam flinta být nemůže.
- Flinta je na půdě. Hláška: snad ji děda dobře vyčistil.
- Pak hra pokračuje jako dosud.

## Výstup z domu
- Animace otevření dveří.
- První soused: strejda Milan. Pohyb se pozastaví, kamera se přiblíží.
- Milan: „Kájo, schovej se, jsou tu Američani!!!"
- Kája: nikdo ho tu imperializovat nebude, jde na ÚV, ať mu řeknou, co dál.
- Hra pokračuje.
