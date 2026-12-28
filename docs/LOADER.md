# The old-games.org repack

One circulating copy of Dragon Isles starts with a program that is not part of the game. This note is for anyone who has
that copy.

- `Go.bat` shows an advert and starts `Isle.exe`.
- `Isle.exe` (45,216 bytes, sha256 `fb0741b9…`) is a Turbo Pascal 7 program whose text reads "Game Loader V1.1, coded by
  Tal Lerner". It carries the strings `Dragon Isles` and `image3.rsc`, shows a picture, waits for a key, and then runs
  the second one as a program.
- `Image3.rsc` (110,320 bytes) is the game. It equals the released `ISLE.EXE` except for 13 bytes in Borland's copyright
  notice, which someone overwrote with `MasaElHaavar `. `SETUP.EXE` is altered the same way.

The released copies (MyAbandonware, archive.org) hold the game as `ISLE.EXE`, sha256 `c556cfd5…`. This project rebuilds
that file. The loader was read only far enough to identify it, and was not run.
