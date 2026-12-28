# GSMALL.FNT

The only font of the game. Read by `eng_LoadFont` (`1f50:30b5`), called at `1f50:08ef` for font 0.

| off | size | field | read at | stored in |
|---|---|---|---|---|
| 0 | 2 | width of a character: 8 | `3105` | `2690:ccdc + 2*font` |
| 2 | 2 | height: 8 | `312c` | `2690:cce0 + 2*font` |
| 4 | w·h·128 | 128 characters | `31af` | memory from `GetMem` (`3157`), pointer at `2690:ccd4 + 4*font` |

4 + 128·64 = 8,196 bytes, the size of the file.

- The first character is 20h and the last 9Fh (`1f50:3224`–`3236`), so the Hebrew letters of code page 862 (80h–9Ah) are in it.
- A character has the pixel layout of an image ([IMAGES.md](IMAGES.md)): one byte per pixel, four planes, colour 0 not drawn.
- Character 40h is not an `@` but a small star with eight rays, the cursor of the input field. It alone has the fixed colours
  3Eh, 69h and 93h.
- All other pixels are palette entries 2, 3, 4 and 12, which `vga_SetColourScheme` (`1d56:18b6`) sets. So a text changes colour with
  the palette, not with the pixels.
- `eng_DrawText` (`1f50:31d7`) writes from left to right only. Hebrew text is therefore stored in the order in which it
  stands on the screen, the reverse of the order in which it is read.
- The program has room for two fonts and loads one.

The ImHex pattern is `imhex/gsmall_fnt.hexpat`.
