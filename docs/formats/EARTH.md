# EARTH.RSC

The ten islands: map, objects and the two sides at the start. The file has **no header and no directory**. The start of each
island is a longint in the table at `2690:099e` of `ISLE.EXE`. Read by `eng_LoadIsland` (`1f50:2549`).

| off | size | field | read at | stored in |
|---|---|---|---|---|
| 0 | 2 | w, columns of the map | `2596` | `2690:433e` |
| 2 | 2 | h, rows | `25b2` | `2690:433c` |
| 4 | w·h | map: one tile number per cell, **column by column** (cell = column·h + row) | `25d8` | `2690:2bc0`, 6,000 bytes |
| 4 + w·h | 2 | n, number of objects | `25fa` | `2690:c784` |
| 6 + w·h | 44·n | objects, numbered from 1 | `261a` | `2690:7190`, room for 500 |
| 6 + w·h + 44·n | 88 | two side records of 44 bytes | `2636` | `2690:c794` |

The last three blocks are read only if the second parameter is true (`25e2`). The program checks neither the size of the
map nor the number of objects.

| island | name (`2690:061a`) | offset | map | objects |
|---|---|---|---|---|
| 1 | Comodo island | 0000h | 50×50 | 18 |
| 2 | Gemini Isles | 0D3Ah | 69×45 | 45 |
| 3 | Hoove Island | 2175h | 62×57 | 59 |
| 4 | Ram's bay | 39C5h | 78×57 | 74 |
| 5 | Snow Isles | 5839h | 76×67 | 70 |
| 6 | Dragon Island | 7883h | 78×57 | 85 |
| 7 | Palatin Island | 98DBh | 74×45 | 98 |
| 8 | Ivory Island | B713h | 76×67 | 85 |
| 9 | Isle of Wight | D9F1h | 76×67 | 96 |
| 10 | ? | FEB3h | 37×27 | 31 |

Each island ends where the next begins, and the tenth at the end of the file (67,660). Island 10 is the
scene of the intro (`1000:be7d`), loaded with its objects; as an island to play it is reached only with a cheat key.

The file is not all that stands on an island: `1000:00ea` adds one to three ships of the player at fixed places
and one to seven fountains at random ones, and resets the players, the plan of the computer and the dragons.

## Object (44 bytes)

The same record is used in the saved games ([SAVES.md](SAVES.md)). Offsets in the evidence column are in segment 1000h
unless another is given.

| off | size | field | evidence |
|---|---|---|---|
| 0 | 2 | x, in pixels of the map | `7810`, `1f50:0ce4` |
| 2 | 2 | y; the foot of the object | `7857`, `1f50:0d5a` |
| 4 | 1 | owner: 0 player, 1 computer, 5 nobody | `8efc` |
| 5 | 1 | kind, signed, see below | `8eef`, `1f50:0c72` |
| 6 | 1 | order, signed, see below | `769b`, `1f50:0c7d` |
| 7 | 4 | two integers: step or speed in x and y; the first is another flag for a fighting unit | `2e3c`, `2e45`, `38bf` |
| 11 | 2 | destination x | `7782` |
| 13 | 2 | destination y | `77c9` |
| 15 | 1 | mode: what it is doing now | `76bf` |
| 16 | 2 | first image of its set, in the table of [IMAGES.md](IMAGES.md) | `1f50:0c91` |
| 18 | 2 | image within the set | `1f50:0c8a` |
| 20 | 1 | 1 for buildings, sites and fountains | `83d6` |
| 21 | 1 | 0, or −1 = looks left (drawn mirrored) | `1f50:0db2` |
| 22 | 2 | full hit points | `78dc` |
| 24 | 2 | hit points left | `3773` |
| 26 | 16 | depends on the kind, see below | |
| 42 | 2 | strength | `8912` |

Bytes 26–41, the main uses:

| kinds | fields |
|---|---|
| units 13h–1Ah | 26 building he is in (−1 = follows the group); 28 object he follows; 30 training; 34 opponent; 36, 38 post; 40 way round an obstacle |
| Peasant | 26 distance of the nearest enemy; 28 crop; 30 turns of work left, from 640; 32 building site |
| buildings | 26 real kind (byte); 27 growth or next stage; 29 work done on a site; 31 units inside, or kind in training (byte); 33 room; 35 range |
| fountains | 26 real kind (byte); 36 number of the picture copy |

| kind | what | kind | what | kind | what |
|---|---|---|---|---|---|
| 0, 5, 6 | site, building, unit that fades away | 14h | Swordsmen | 1Eh | Archer barracks |
| 2 | rear half of a ship at the shore | 15h | Cavalry | 1Fh | Secret service |
| 3 | unclaimed fountain | 16h | Archer | 20h | Stables |
| 4 | free slot | 17h | Ninja | 21h | Tower; also castle and fortress |
| 8, 9 | flying piece, missile | 18h | Elephant | 22h | Statue |
| 0Ah, 0Dh | fire ball, explosion | 19h | Battering ram | 23h | Temple |
| 0Eh | half of a ship | 1Ah | Spy | 24h | Wind mill |
| 11h | building site | 1Bh | Peasant's home | 25h, 26h | oil fountain, healing fountain |
| 12h, 13h | Peasant, Monk | 1Ch, 1Dh | Monastery, Knights' barracks | 27h–29h | castle, fortress, long bow: only in menus |

Orders: 0 none, 1 build, 2 work, 3 attack, 4 defend, 5 follow, 6 go, 7 go to an object, 8 train (inside a building, not
drawn, `1f50:0c7d`), 9 pray, 10 go and settle, 11 wait to attack. The names of kinds and orders are the author's
(`2690:031a`, `2690:07d6`).

## Side (44 bytes)

| off | size | field | evidence |
|---|---|---|---|
| 0 | 2 | turns between two peasants of one home; 640 everywhere | `1000:9013` |
| 2 | 2 | home x: where the dragon starts | `1000:0063` |
| 4 | 2 | home y | `1000:0076` |
| 6 | 38 | number of objects of the kinds 12h–24h, an integer for each | `1000:0a5c` |

`rsc-dump --check` compares the counts with the objects of the file; they agree on all ten islands.

## Odd

- 46 of the 661 objects are free slots (kind 4): 35 with owner 0 and image 30 on islands 5, 6, 7 and 9, and 11 with owner 1.
- Island 7 holds a unit that is just dying (object 61, kind 6), as if the island had been saved from a running game.
- Fields that a kind does not use hold leftovers. Object 40 of island 8 has `8A 46 08 30 E4 8B F8 8A` from offset 7 on, which
  is 8086 code.
- Order 5 (follow) stands in four objects of island 3. The program never gives that order itself.
- Island 4 has one object of the player, a cavalry unit (kind 15h, owner 0).
- The program can write and read `lvl1.sav` to `lvl10.sav` (`1f50:274b`, `1f50:27f1`): the number of objects, the objects and
  the sides, just as here. They are left from the author's level editor, and no copy of the game has one.

The ImHex pattern is `imhex/earth_rsc.hexpat`.
