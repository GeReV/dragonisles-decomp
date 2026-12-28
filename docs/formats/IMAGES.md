# IMAGES.RSC and IMAGE2.RSC

Pictures of the units, buildings, dragons and screens. The files have **no header, no count and no directory**: image
records follow one another, and the program knows where a group starts and how many images it has. Integers are
little-endian. Addresses are those of `ISLE.EXE` loaded at segment 1000h.

## Image record

Read by `eng_LoadImages` (`1f50:2dd5`), one field at a time, into an element of a table of 10-byte records.

| off | size | field | read at | stored in the record at |
|---|---|---|---|---|
| 0 | 1 | dx, signed: added to x when the image is drawn on the map (`1f50:0037`) | `2e3a` | +8 |
| 1 | 1 | dy, signed: added to y | `2e62` | +9 |
| 2 | 2 | w, width in pixels | `2e8a` | +4 |
| 4 | 2 | h, height in rows | `2eb2` | +6 |
| 6 | w·h | pixels | `2f32`, into memory from `GetMem(w*h)` (`2edd`) | +0, pointer |

The order in the file is not the order in memory. The loop is a `repeat … until first > last` (`2f3c`–`2f47`), so at
least one image is read.

**Pixels** are one byte each, a palette index, **plane by plane**: `w div 4 * h` bytes for the columns 0, 4, 8 …, then as
many for the columns 1, 5, 9 …, and so on. This is the order in which `vga_DrawSprite` (`1d56:0fbe`) writes the four
planes of the unchained video mode. Every width is a multiple of 4. **Colour 0 is not drawn.**

## Groups

| file | position | images | table and first element | loaded at | what |
|---|---|---|---|---|---|
| `IMAGES.RSC` | 0 | 296 (0–295) | `2690:4644`, 0 | `1000:c1dc` | everything on the map |
| `IMAGE2.RSC` | 0 | 39 (0–38) | `2690:6da4`, 0 | `1000:c1f8` | ship, clouds, moon and the like 0–11, shadow 12, dragon 13–38 |
| `IMAGE2.RSC` | 358Eh | 6 (39–44) | `2690:6da4`, 90 | `1000:b861` | new game: three small figures and three portraits |
| `IMAGE2.RSC` | 4252h | 5 (45–49) | `2690:6da4`, 90 | `1000:bd04`, `1000:be96`, `1c2a:102c` | menu, intro, ending; 49 is the title, 312×96 |
| `IMAGE2.RSC` | E10Ch | 3 (50–52) | `2690:6da4`, 90 | `1000:bc0f` | during play; 52 is the bar below the map, 320×48 |

The last three groups go through `eng_LoadExtraImages` (`1f50:2f6a`), which frees the group before it. It compares only
the position with that of the group already loaded, not the count. The groups fill both files exactly.

In `IMAGES.RSC`, images 0–117 are the same for both sides (cursor, arrows, window edges, explosions, ship, buildings)
and 118–295 are the 178 images of one side: units, fountains (287–291) and the small flag (292–295).

## Colours of the two sides

The file holds one set of side images. At the start the program copies it three times (`1000:c213`; table elements
296–473 for side 1, 474–651, and 652–829, a copy that only `eng_ColourVariants` changes) and changes the pixels in memory:

- `eng_ColourSide` (`1f50:28c9`) replaces the key colours 4Dh, 22h and 1Ch by the three shades of the owner's flag colour,
  from the table at `2690:014a` (3 bytes for each of the colours 0–4, and a sixth row of white, used at `1000:c231`).
- `eng_ShiftSideColours` (`1f50:2cfb`) moves E9h–ECh to FCh–FFh in the set of side 1, so that the skin colours of the two
  peoples can differ. `eng_SetSideColours` (`1f50:05d9`) loads those entries, according to the race.
- `eng_ColourVariants` (`1f50:2bba`) gives the fountain images 287–291 of the copies other shades (`2690:09c6`).
- `eng_ColourDragon` (`1f50:29f6`) does the same for the dragon, with the key colours 4Bh, 20h, 19h, 4Dh, 22h, 1Ch, B1h, 86h.
  It reads 26 templates from element 65 on. The last, element 90, is also the first of the extra images, so after the
  start the wrong picture is read for it, and the last dragon image keeps its old colours. This is a bug of the game.

## Palette

| entries | set by | value |
|---|---|---|
| 10h–E7h | `vga_SetGamePalette`, loop `1d56:19c0`–`1a1f` | cube of 6×6×6, red fastest; levels 0, 15, 27, 39, 51, 63 from `2690:0144` |
| 5–11, E3h–E6h, E8h–FFh | the same, 35 calls `1d56:1a2e`–`1c55` | single colours; E3h–E6h replace four of the cube |
| 2, 3, 4, 12 | `vga_SetColourScheme` (`1d56:18b6`), row 0 of `2690:00b4` | shades of the text |
| E9h–ECh, FCh–FFh | `eng_SetSideColours` (`1f50:05d9`) | skin of side 0 and side 1 |
| 14, 16–179 | `vga_SetScreenPalette` (`1d56:1c5c`), on story and title screens only | two blue ramps and groups of single colours |

Entries 0, 1 and 13–15 are never set in play and keep the BIOS default of mode 13h. The images at 4252h are drawn with
`vga_SetScreenPalette` (`1000:bd0e`), all others with the game palette. The levels are 6 bits wide.

## Checked by `scripts/rsc-dump --check`

The positions and counts above are read from the code. Walked from them, the records fill 85,808 and 73,990 bytes without
a gap or an overlap. The widest image is 320×48, the highest 312×96. The ImHex pattern is
`imhex/images_rsc.hexpat`.
