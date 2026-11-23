# Rig vetřelce runner

Skript byl spuštěn v Blenderu 5.2.0 LTS; exportoval `assets/tripo/props/alien_runner_rig.glb`.
Zdrojový GLB nebyl měněn. Síť má 40082 trojúhelníků a kostra 27 deformujících kostí.
Váhy: automatické Bone Heat; vrcholů doplněných nejbližší kostí: 0. Váhy jsou omezeny na čtyři a normalizovány.
Akce idle, run, attack, flinch a leap jsou v NLA při 30 fps. Náhledy jsou čtyři boční fáze; náhled vah zleva zobrazuje Spine3, UpperArm.L, Tail2.

Důležité pro kontrolu: zadaná kostra nemá kosti jednotlivých prstů; idle proto lehce ohýbá celou ruku, nikoli samostatné prsty. Poloha kostí a rozdělení vah jsou měřené, ale automatické a vyžadují vizuální kontrolu zejména na drápech, hřebenu a ostnech. Ověřte také výsledné deformace a animace v Godotu.

Spuštění z kořene projektu:
```sh
flatpak run --filesystem=/home/deck/projekty/village-invasion org.blender.Blender -b -P tools/rig_alien_runner.py --
```
