# SETUP.DAT, SCORE.DAT and SLOT1.SAV to SLOT5.SAV

The files that the game or its setup program writes. None has a signature or a checksum. A longint is 4 bytes, an integer 2,
both signed and little-endian. `string[n]` is a length byte and n characters in code page 862; Hebrew stands in the order of
the screen, from left to right.

## SETUP.DAT (2 bytes)

Written by `SETUP.EXE`, read in one go at `1f50:0827`.

| off | size | field | used at |
|---|---|---|---|
| 0 | 1 | language: 0 English, anything else Hebrew | `1f50:0841` |
| 1 | 1 | sound: 1 AdLib, 3 none, anything else PC speaker | `1f50:085a`, `086d` |

The file is required: without it, or with only one byte, the game ends with an error. "No sound" is the speaker with a flag
that silences its tunes; the sound effects are still heard, as nothing tests the flag for them.

## SCORE.DAT (170 bytes)

The ten best results, read in one go by `scr_LoadScores` (`1c2a:0ab4`, read at `0b4e`) into `2690:2b12`, and written the same
way by `scr_SaveScores` (`1c2a:0b83`, `0bdd`). Entry:

| off | size | field | stored at |
|---|---|---|---|
| 0 | 4 | points, longint | `1c2a:12a7` |
| 4 | 13 | name, `string[12]` | `1c2a:1293` |

The release has no such file. If it cannot be opened, the table is filled with "- Empty -" and 0 (`0ae5`–`0b36`).

**Bug:** `scr_AddScore` (`1c2a:11d0`) looks for the place of a result from the tenth entry upwards and does not stop at the first
(`11f9`–`121a`). A result better than all ten is next compared with "entry 0" at `2690:2b01`, where other variables stand. If the
number there is not smaller, all goes well and the result becomes entry 1. If it is smaller, the search goes on downwards;
then those variables are copied into entry 1 as if they were a score, and the result is written over memory below the table.

The `SCORE.DAT` of the repack looks like a victim of this. Entry 2 has 0 points and an empty name, like such a copy that
was moved down later, and its last six bytes, like
those of entry 1, are `01 01 F0 00 3D 01`: two booleans and two integers, 240 and 317, as they stand below the table (`2690:2b0c` to
`2b11`). Entries 5 to 9 hold negative points and impossible name lengths (128, 171, 255); where they come from is not
known. `rsc-dump` reports such entries but does not count them as an error, since the file has the right size.

## SLOTn.SAV (207 + 44·n bytes)

Written at `1000:5140` and read at `1000:5302`, in nine blocks that are copies of the variables. n is the number of objects.

| off | size | block | written, read at (segment 1000h) | variable |
|---|---|---|---|---|
| 0 | 21 | description, `string[20]`; the menu reads it alone (`5013`) | `51f6`, `53a1` | |
| 21 | 2 | island, 1–10 | `5213`, `53be` | `2690:c780` |
| 23 | 2 | n, number of objects | `5230`, `53eb` | `2690:c784` |
| 25 | 44·n | objects, as in [EARTH.md](EARTH.md) | `5251`, `540c` | `2690:7190` |
| 25 + 44n | 88 | two sides, as in EARTH.md | `526e`, `5429` | `2690:c794` |
| 113 + 44n | 17 | plan of the computer | `528b`, `5446` | `2690:c7ec` |
| 130 + 44n | 26 | two players of 13 bytes | `52a8`, `5463` | `2690:c7fe` |
| 156 + 44n | 49 | settings | `52c5`, `5480` | `2690:2ac6` |
| 205 + 44n | 2 | turn | `52e2`, `549d` | `2690:c78c` |

**Plan** (17 bytes): six integers and bytes that steer the computer.

| off | size | field | evidence, segment 1000h |
|---|---|---|---|
| 0 | 2 | posts of guards to fill | `37e3`, `7f35` |
| 2 | 2 | turns to the next attack, 2,240 at first | `0171`, `a29d` |
| 4 | 2 | turn up to which its money is held down | `0177`, `a272` |
| 6 | 4 | two integers that are written (`017f`, `0182`, `0452`) and never read | |
| 10 | 1 | a peasant is on his way to build a home | `a1bf` |
| 11 | 1 | kind of building it wants, 0 = none | `a019` |
| 12 | 1 | kind of unit it wants, 0 = none | `97bc` |
| 13 | 4 | the kinds of unit its people prefers | `a3f4`, `a44e` |

**Player** (13 bytes), 0 = the human player, 1 = the computer:

| off | size | field | evidence, segment 1000h |
|---|---|---|---|
| 0 | 1 | colour of the flag, 0–4 | `0cd0`, `ba06` |
| 1 | 1 | stage of civilisation, 0–2 | `0980` |
| 2 | 4 | money in 1/64 $, longint | `75bc`, `8f5c` |
| 6 | 2 | income of the turn | `a085` |
| 8 | 2 | spending of the turn | `3b53` |
| 10 | 2 | extra money from wind mills | `a56a` |
| 12 | 1 | race, 0–2 | `018e`, `bac5` |

**Settings** (49 bytes):

| off | size | field | evidence, segment 1000h |
|---|---|---|---|
| 0 | 2 | count for the humanity bonus; only 0 is ever written | `01b6`, `a9bb` |
| 2, 4 | 2, 2 | dragon fights won and lost on this island | `b502`, `b508` |
| 6 | 2 | technology level | `018b`, `4bb3` |
| 8 | 2 | least profit of the computer | `01de`, `a244` |
| 10, 12 | 2, 2 | years of this island, years of the game | `b795`, `b817` |
| 14 | 2 | extra income of the computer | `01b1`, `a21a` |
| 16 | 2 | difficulty; always 0, because the answer of the player is overwritten (`bbc1`) | `01ad` |
| 18, 20 | 2, 2 | track while the island is played, track of the attack | `b634`, `a2c5` |
| 22 | 4 | flag colours of the four enemy peoples | `0cf2`, `0d42` |
| 26, 27 | 1, 1 | the enemy dragon: extra wait before a blow, skill at parrying | `ae46`, `5f60` |
| 28 | 4 | score, longint | `aa62` |
| 32 | 17 | name of the player, `string[16]` | `b8ff` |

**Not saved:** the map and the two dragons. Loading sets the island up from `EARTH.RSC` between the blocks for the island and the
number of objects (`53d5`), so planted fields are lost, and both dragons start again at home (`551d`, `5524`).

**Odd:** if a slot file cannot be opened, the game says so; a file that is too short ends the program with a run-time error, because
only the opening is checked (`5364`). After loading from the menu during play, the skin colours of the game before stay, since
they are set only at the start of an island (`b5e6`, `b5f5`).

The ImHex patterns are `imhex/setup_dat.hexpat`, `imhex/score_dat.hexpat` and `imhex/slot_sav.hexpat`.
