# Rozptylová vrstva země: měření draw callů (`--shot-info`, 1920×1080, stejný záběr, bez / s `--no-scatter`)

| Zóna (`--start=`) | draws bez → s | objects | primitives bez → s |
|---|---|---|---|
| za-uv | 861 → 864 | 1398 → 1401 | 2 876 215 → 2 879 471 |
| prumysl | 774 → 781 | 1299 → 1306 | 2 507 570 → 2 513 814 |
| pole | 713 → 715 | 1150 → 1152 | 1 133 323 → 1 136 605 |
| les | 698 → 706 | 1124 → 1132 | 3 241 983 → 3 252 959 |
| jzd | 1061 → 1068 | 1520 → 1527 | 2 526 613 → 2 536 681 |
| zetor | 544 → 546 | 1056 → 1058 | 1 416 987 → 1 425 733 |
| les3 | 354 → 360 | 879 → 885 | 1 841 498 → 1 851 578 |
| letiste | 662 → 673 | 1161 → 1172 | 898 687 → 931 759 (po úpravě palet trsů) |

Rozpočet plánu (≤ +12 draw callů, ≤ +0,4 M primitiv na záběr) drží: +2…+11 draw callů, +3 k…+33 k primitiv. FPS na serveru neměřeno (RX 9060 XT není reprezentativní pro Steam Deck, vysoké fps by klamalo); počty draw callů/objektů/primitiv jsou na HW nezávislé.
