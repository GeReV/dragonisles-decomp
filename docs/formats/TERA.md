# TERA.RSC

The tiles of the map and what they mean. Read by `eng_LoadTiles` (`1f50:2455`), called at `1000:bc40` and `1000:bfb0`,
both with position 0.

| off | size | field | read at | stored in |
|---|---|---|---|---|
| 0 | 1 | n, number of tiles: 219 | `24ae` | `2690:4642` |
| 1 | n·256 | tiles, 16×16 pixels | `24e4`, one at a time | video memory, `A000:9600 + 64*t` in each plane, by `vga_LoadTile` (`1d56:1f05`, called at `24fc`) |
| 1 + n·256 | n·3 | table, one entry per tile | `2525` | `2690:4342` |

1 + 219·259 = 56,722 bytes, the size of the file.

**Tile:** four planes of 64 bytes, plane p with the columns p, p+4, p+8, p+12, row by row. All 256 colours are drawn, colour
0 too. The palette is the game palette ([IMAGES.md](IMAGES.md)).

**Table entry:**

| off | size | field | used at |
|---|---|---|---|
| 0 | 1 | terrain class, signed | `1000:1f7c`, `20b0`, `20cb`, `2530`, `2553`, `2a55` |
| 1 | 1 | first tile of the animation | `1f50:0c16` |
| 2 | 1 | number of tiles of the animation, 0 = the tile stands still | `1f50:0be6`, `0bf6` |

| class | tiles | meaning |
|---|---|---|
| 0 | 78 | water and coast: nobody walks there |
| 1 | 47 | rock, trees: nobody walks there |
| 3 | 46 | shallow water, sand: units walk (`1000:2f5e` wants 2 or more) and buildings stand (`1000:1f2b` wants 3), but no Peasant's home |
| 4 | 48 | grass, fields, streams: homes (`1000:1f2b`) and fountains (`1000:0e8b`, `0f80`) too |

Class 2 does not occur. `eng_AnimateTiles` (`1f50:0b47`) writes `first + (turn div 2) mod length` into the cell of the map
itself, so the tile numbers in a map in memory change during play. Lengths 2 and 3 occur.

**Crops:** the tiles CCh–DAh are three crops. The peasants plant the first stage (CCh, D1h, D6h), and `eng_GrowCrops`
(`1f50:0aa8`) lets it grow to CFh, D4h, D9h and turns the reaped fields D0h, D5h, DAh back into tile 2.

**Odd:** the tiles take video memory 9600h–CCBFh, which is also the start of the third page (9600h). The program uses that
page only on screens that need no tiles, and loads the file again before it draws a map.

The ImHex pattern is `imhex/tera_rsc.hexpat`.
