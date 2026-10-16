# Scéna v ÚV – zadání úkolu „Kam zmizely krávy z JZD?" (RDJ-22)

Návrh obsahu i provedení animace, která se spustí, když Kája vstoupí do Ústředního výboru
(po boji na náměstí, `arena.gd` → `_open_door()`, objective „Vejdi do Ústředního výboru"; dnes po vstupu následuje konec 1. části v `hud.gd`).

## 1. Volba provedení

| Varianta | Pro | Proti |
|---|---|---|
| 1. Slidy (prezentace) | levné, dá se udělat přes `hud.card_in` | mimo styl hry, statické |
| **2. Animace v herním enginu (doporučeno)** | využije stávající postavy, kamery, bubliny a „cutaway" řez budovou jako v domě (`story.gd`); žádný nový pipeline | nutný interiér ÚV (1 místnost) + 3 úředníci |
| 3. Jiná animace (kreslená / 2D) | nejlepší satira | nový pipeline, rozbije styl, drahé |

**Doporučení: kombinace 2 + prvek 1.** Základ je scéna v enginu (kamera zůstává 2.5D boční, jako v domě). Do ní je vložená
„prezentace" – diaprojektor/plátno v místnosti, na kterém úředník promítá slidy (grafy „Plán splněn na 110 %", mapa JZD, siluety krav).
Slidy jsou tedy součástí herní scény (vtip se zdvojí), ne samostatná varianta. Tím máme preferovanou animaci a zároveň nejlevnější obsah slidů.

## 2. Postavy

- **Kája** – stojí ve dveřích, drží flintu (úředníci mu ji nejdřív vezmou/„zaregistrují" – gag, vrátí se na konci).
- **Soudruh předseda** – za dlouhým stolem, velký, brýle, odznak; mluví jen frázemi.
- **Soudruh tajemník** – ovládá projektor, neustále kývá, opravuje předsedu.
- **Soudružka zapisovatelka** – píše na stroji, každé Kájovo slovo přepíše jinak („zapíšeme: nadšení").
- (volitelně) **Telefon** – zvoní, předseda ho zvedá, říká jen „Ano. Ano. Plán se plní." a pokládá.
- Rekvizity: stůl s lampou a zeleným suknem, portrét (neurčitý „generální tajemník" – silueta, bez konkrétní osoby), vlajky, plátno,
  `crt.glb`, `desk.glb`, `boombox`, hrnek s čajem, hromada razítek. Krávy: `cow.glb`, `cow2.glb` už existují (modely i v galerii).

## 3. Scénář (cca 60–75 s, přeskočitelné Enterem/mezerníkem)

Zvuk: hluchá akustika, tikání hodin, psací stroj, hudba – zpomalená fanfára.

1. **Vstup (5 s).** Dveře ÚV se zavřou za Kájou (bouchnutí, ztlumí se střelba z náměstí). Kamera cutaway: místnost, tři úředníci
   nehnutě u stolu, jako by se nic nedělo. Nad hlavou rozhlas: „Plán je splněn…" Kája: „Soudruzi, venku jsou vetřelci!"
2. **Ignorování krize (10 s).** Předseda, bez pohledu na Káju: „Kájo, nemáme čas. Zítra je plenární schůze." Tajemník: „Vetřelci jsou
   vedení jako *zvýšená návštěvnost*." Zapisovatelka: „Do zápisu: *Kulturní výměna se zahraničím probíhá plánovaně.*" Venku exploze, lustr se zhoupne,
   nikdo se nehne, jen předseda si upraví kravatu.
3. **Skutečný problém (15 s).** Tajemník zhasne a pustí projektor. **Slid 1:** graf výroby mléka, křivka padá k nule; popisek „*dočasná stagnace*".
   **Slid 2:** mapa okresu s JZD, červená tečka „JZD Rudý Říjen – Lhota". **Slid 3:** fotka prázdné ohrady, pod ní: „Stav krav: 0 ks. Stav hlášení krav: 100 %".
   Předseda (vážně, poprvé): „Soudruhu, krávy zmizely. Všechny. Jedna po druhé… *a my nevíme kam.*"
4. **Satirický vrchol (15 s).** Proč to vadí: Slid 4: „Bez krav není mléko. Bez mléka není máslo. Bez másla není socialismus."
   Tajemník: „Podle pětiletého plánu jsou krávy *strategická surovina*." Zapisovatelka: „A hlavně se bez nich nedá splnit plán na 110 %."
   Předseda: „Američani na nás útočí, ale krávy – ty jsou *důležité*." (Obrat: vetřelci jsou vedlejší, krávy hlavní.)
   Kája: „A to mám jako… já?" Předseda: „Máte flintu a oči. Máme jen razítka."
5. **Zadání úkolu (10 s).** Předseda slavnostně vstane, předá Kájovi **průkaz s razítkem „SPECIÁLNÍ VYŠETŘOVATEL KRAV"**
   a složku „TAJNÉ – MLÉKO". Tajemník: „Najdete JZD, zjistíte, co se stalo s krávami, a podáte *kladnou zprávu*." Kája: „A když zprávu nebude kladná?"
   Všichni (ticho) → tajemník: „Pak ji upravíme." Předseda: „Jděte. Za mléko!" Zapisovatelka: „A za máslo."
6. **Odchod (5 s).** Zadní dveře do dvora se otevřou, vidíme silueta polí a v dálce JZD s věží na siláž; z nebe spadne stříbrný talíř, mimochodem.
   Karta na černém: „**1. část – KONEC.  2. část: Kam zmizely krávy?**" (stejná karta jako dnes `hud.gd`, změna jen textu: nový úkol
   místo „plán splněn na 110 %").

### Úkol hráče (objective po scéně)
„Najdi JZD Rudý Říjen a zjisti, co se stalo s krávami" (na HUD přes `hud.set_objective`). Možné sekundární: „Sbírej důkazy: mléčné konve, stopy."

## 4. Satirické prvky (shrnutí)
- Úřednická řeč místo reakce (vetřelci = „zvýšená návštěvnost").
- Statistika vs. realita (0 krav = 100 % plán).
- Krávy jako strategická surovina důležitější než lidé.
- Zápis upravuje realitu („Pak ji upravíme").
- Obrat: obrana vesnice je vedlejší – hlavní je mléko.
- Žádné skutečné politické osoby, jen archetypy; humor míří na byrokracii, ne na lidi.

## 5. Technické provedení (odhad)
Použít vzor z `story.gd`: `hud.card_in/out`, `Game.say` pro titulky s tweeny, `cam.focus_pos/focus_dist` pro najetí, `level.swap_to_exterior` obdobně `level.enter_uv_interior`.

| Část | Práce |
|---|---|
| Interiér ÚV (1 místnost, stůl, plátno, vlajky, portrét-silueta) | nový builder `uv_room.gd` (podobně `square.gd`/house cutaway) |
| 3 úředníci | varianty NPC modelu v `tools/make_characters.py` (oblek, brýle) – použít `crowd_person.gd`/`locomotion` pro gesta |
| Projektor + slidy | `Sprite3D`/`SubViewport` s texturami slidů (generované Pythonem v `tools/`, 4–5 obrázků 1024×576 v retro stylu) |
| Dialogy | titulky `Game.say`, bubliny nad hlavou; hlasy: krátké „mumlání" syntetizované v `tools/make_audio.py` (jako zvuky davu) |
| Skript scény | `scripts/uv_scene.gd`, sekvence `await _wait()`, skip na Enter |
| Návaznost | z `arena.gd` po vstupu do dveří ÚV; po scéně nastavit nový objective, další level „JZD" |

Rozsah: ~1,5–2 pracovní dny (scéna + modely + slidy), dá se rozdělit: (a) interiér+kamera, (b) úředníci, (c) slidy+text, (d) skript+audio.

## 6. Rozhodnutí a produkční zadání

- **Provedení (schváleno):** animace v herním enginu se slidy promítanými na plátno.
- **Tón (schváleno):** ponechat navrženou lehkou satiru.
- **Přeskočení:** scéna půjde přeskočit Enterem/mezerníkem a spustí se jen při prvním vstupu do ÚV.
- **Jazyk:** české titulky a dialogy.
- **Odhalení:** příčina zmizení krav zůstane do druhé části nezodpovězená.

### Předání do implementace

Po vstupu do ÚV spustit cutaway scénu v herní grafice. Dialogy a slidy mají předat úkol **„Najdi JZD Rudý Říjen a zjisti, co se stalo s krávami“**; ten se po skončení zobrazí přes `hud.set_objective`. Scéna končí kartou „1. část – KONEC. 2. část: Kam zmizely krávy?“ a hráč pokračuje směrem k JZD. Vtipy zůstávají zaměřené na byrokratický jazyk a statistiky; nepoužívat skutečné politické osoby.

### Rozsah tohoto návrhu

Tento dokument uzavírá obsahové a vizuální rozhodnutí pro RDJ-22. Implementační odhad zůstává přibližně 1,5–2 pracovní dny; samotné vytvoření scény, modelů a návaznosti ve hře je navazující implementační práce.
