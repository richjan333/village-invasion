# Milan round 01 — základ vinylové postavy

QA: NO-SHIP. 33 952 trojúhelníků, správné pivoty, výška 1,72 m,
identické zrcadlené končetiny po triangulaci, bez externích textur.
Topologický audit PASS. Klidová kontrola odhalila 11 vzorků levé nohavice
v boční stěně kabátu; round02 rozšíří spodní kabát, nikoli toleranci testu.

Všech šest renderů ukazuje skutečný GLB. Proti milan_target.png:
- Zachované barvy, otevřený dlouhý kabát, šle, baret, silná pracovní obuv.
- Ramenní spoj působí odděleně; doplnit zaoblené sedlo ramene.
- Knír má oddělené kulové konečky; spojit do dvou droopujících objemů.
- Hlava je proti širokým ramenům příliš úzká; rozšířit obličej a baret.
- Kapsle prstů jsou čitelné ze strany, čelní pohled zobrazuje hranu dlaně.

Kája po extrakci do toylib: geometrie, uzly a materiály přesně shodné s r12;
39 336 trojúhelníků. Původní verifier i nynější verifier FAIL na stejných
3448 kolizních vzorcích v klidu. Požadavek změnit jej na PASS současně
s nulovou geometrickou změnou nelze splnit.

Předloha byla vytvořena vestavěným image_gen, prompt zachovává popis uživatele,
Kája je pouze stylová kotva. Předloha má mikroteksturu tvídu; GLB používá
jednoduchý matný materiál bez textur podle herního kontraktu.
