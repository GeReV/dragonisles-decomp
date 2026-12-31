# Dragon Isles — decompilation

A source reconstruction of **Dragon Isles** (Hebrew: איי הדרקון), a 1993 MS-DOS strategy game by Udi and Yuval Aharoni with
music by Roy Bar-Haim, published by BUG Multisystem Ltd.

![Title screen](.github/screenshot.png)

The game was written in Borland Turbo Pascal 6.0. The Pascal source in this repository compiles with Turbo Pascal 6.0, and
its timer module assembles with Turbo Assembler 2.0, to the original `ISLE.EXE` and `SETUP.EXE`, **byte for byte**, with one
[documented difference](#the-known-difference) that is not code.

[superkof-decomp](https://github.com/GeReV/superkof-decomp) and [skate-decomp](https://github.com/GeReV/skate-decomp) do the
same for Super Kof and The Skateboard Kid, two earlier games of the authors. Most of the tools here come from them.

No game files are included. To use anything here you need your own copy of the game.

| file | sha256 |
| --- | --- |
| `ISLE.EXE` | `c556cfd533f3e42047d68c312c71c992dae34d846376b6d34038c17c4bd3dbe6` |
| `SETUP.EXE` | `8fb9e069fdf656c4981bf7416a9dfca67bfd9a5d01817fe8c1b0c32b948d6214` |
| `IMAGES.RSC` | `0ec95d65b67d295ba21fc001104d4a6d50df7b96a0cd64ae893394522e034be1` |
| `IMAGE2.RSC` | `9310e3509b61f6c41b6bfcb5213d10b7d92d9ef5c1b59d73b5d0dbd7f9fcd473` |
| `EARTH.RSC` | `a6657760bccaf8fdd28d43f7dc65b2ec73984da418d4d47804fc37acf900b19b` |
| `TERA.RSC` | `c749077a537f6211b3a8d27dc63b9574fa9166dabdd138ba0c817f9b0953c74b` |
| `GSMALL.FNT` | `d0ef8c470975981b6cf9d2564143c4f0b20257ab12476edbd5168dbbd28866bb` |
| `MUSIC.MBK` | `a9874ec35d2e48edc506598646c5ff65e5e21dd20536d05a9ac58fec55bf737e` |

Put them in `orig/released/` at the repository root (`orig/` is git-ignored), with the `SETUP.DAT` that came with the game: it
will not start without one. One circulating copy hides the game behind a loader; see `docs/LOADER.md`.

## Language

The game plays in English or Hebrew. There are three ways to change between them:

- Run `SETUP.EXE`. It is in Hebrew only: the first question is the language (1 Hebrew, 2 English), the second the sound
  (1 AdLib or Sound Blaster, 2 PC speaker, 3 none). It writes the answers to `SETUP.DAT`, which the game reads when it starts.
- Edit `SETUP.DAT`. The first of its two bytes is the language: 0 is English, 1 is Hebrew.
- Press Tab on an island. This lasts until the program ends, and the names of the peoples stay in the language the game
  started in.

## The known difference

The source builds the files as Turbo Pascal writes them. The released files differ from that in two ways, neither of them code:

- In the runtime library's notice, "Portions Copyright" has a small c in both EXEs, probably from the authors' own copy of the
  library (`docs/RUNTIME.md`).
- `ISLE.EXE` has 896 more bytes after its end, mostly spaces. DOS never loads them, and they are not the authors': they
  hold the file's own size without them and several Windows file times of 12 and 13 July 2002. An unidentified Windows
  program must have added them then or later.

`make check` applies this difference with `scripts/release-delta`, and nothing else, and requires both results to be equal to
the released files. `scripts/lib/tpcmp/delta.py` has the bytes.

## Layout

| path | what |
| --- | --- |
| `docs/PROGRAM.md` | how the game works: start-up, the course of a game, a turn, units and buildings, the computer player, the dragons, keys, known defects |
| `docs/RUNTIME.md` | why the runtime in the rebuild is the original's: the test and the raw byte check |
| `docs/UNITS.md` | how the units' order in the EXE fixes their `uses` lists, and where `TIMER.OBJ` is linked |
| `docs/formats/` | the data files: images, tiles, islands, font, music, and the files the game writes |
| `docs/LOADER.md` | what the loader in one circulating copy is |
| `src/ISLE.PAS` | the main program: typed constants and variables at their original addresses, and the statement part |
| `src/MAIN1.INC` … `MAIN4.INC` | the main program's routines, in their original address order |
| `src/SCREENS.PAS` | unit: the opening and ending scenes, story pages, windows, the score table |
| `src/VGA.PAS` | unit: 320×240 Mode X graphics: the tile map, sprite blitters, palette |
| `src/ENGINE.PAS` | unit: the map, the objects and their drawing, files, text, start-up and exit; most of the shared types and data |
| `src/LANG.PAS` | unit: all texts in English and Hebrew |
| `src/SOUND.PAS`, `src/TIMER.ASM` | unit: AdLib and PC-speaker music and effects; the timer interrupt (INT 8) in assembler, linked with `{$L TIMER.OBJ}` |
| `src/MOUSE.PAS`, `src/KBD.PAS` | units: the mouse (INT 33h) and choosing an area of the screen; the keyboard interrupt handler (INT 9) |
| `src/UNIT4.PAS` | a unit of which only an empty initialization is left |
| `src/SETUP.PAS` | the setup program, `SETUP.EXE` |
| `src/harness/` | small programs that build one unit at a time against the game's runtime (see Building) |
| `scripts/pasbuild`, `scripts/asmbuild`, `scripts/tpcmp` | build a program of `src`; assemble `TIMER.ASM`; compare a build with the original (see Building) |
| `scripts/release-delta` | applies the known difference to a build |
| `scripts/rsc-dump` | checks and decodes the data files |
| `scripts/callsites` | lists the calls to a routine of `ISLE.EXE`, with the instructions before each |
| `scripts/rtl-rawcheck` | byte-walks the runtime segments of a build against the original (see `docs/RUNTIME.md`) |
| `scripts/ghidra/ImportSymbols.java` | a Ghidra script that applies `symbols/ISLE/` to an import of `ISLE.EXE` (see Ghidra) |
| `imhex/` | ImHex patterns for the data files (see ImHex) |
| `symbols/` | the original executable's symbol table: every routine and named data object, by address (see `symbols/README.md`) |

Each routine carries an annotation naming the original routine it reproduces, by segment:offset in the original
executable:

```pascal
{ FUNCTION: ISLE 1000:0c07 PlayPendingSound }
```

Each global has a matching `{ GLOBAL: ISLE 2690:xxxx name }`. Hebrew text in the game is stored in CP862 in visual
(reversed) order. The source writes those bytes as `#$xx` codes, with the readable text in a comment.

## Extracting the resources

`rsc-dump` is a single-file Python script (Python 3.11+, standard library only). It runs under
[uv](https://docs.astral.sh/uv/) via its shebang, or as `python3 scripts/rsc-dump`. It takes the places, counts and palettes
from the code and data of `ISLE.EXE`.

```sh
make resources                    # -> build/resources/
scripts/rsc-dump --check          # only check: every byte of every file accounted for
```

It writes the images, the map tiles, the font, the ten island maps with their starting objects, and JSON or CSV files for the
islands, the music, the settings, the scores and saved games. `SCORE.DAT` and `SLOT1.SAV` to `SLOT5.SAV`, which the game writes,
are read from `orig/` if they are there.

## Building

The build runs Borland's command-line tools under DOSBox-X. Neither is distributed here.

You need:

- GNU make, for the targets below (optional: the scripts can be run directly);
- `ndisasm` (from [NASM](https://www.nasm.us/)), only for `scripts/callsites`;
- [uv](https://docs.astral.sh/uv/), which runs the Python tools and fetches their one dependency (capstone, for `tpcmp`);
- Turbo Pascal 6.0, the 10-23-1990 release. Only two files are used. Put them in `toolchain/tp60-1990/`:

  | file | sha256 |
  | --- | --- |
  | `TPC.EXE` | `2feaeb1bb125eccc44470755440098500fae8239fc74291da71b233f9445473d` |
  | `TURBO.TPL` | `65079b04179d219cc7ef02ba6c4c344f43c8ab3e741b61eb1e992f4dc3156b33` |

- Turbo Assembler 2.0, for `src/TIMER.ASM`. Put `TASM.EXE` in `toolchain/tasm20/`:

  | file | sha256 |
  | --- | --- |
  | `TASM.EXE` | `672cc3814fb66fcb73550aa5ad98049bb52ebcd66c66dcdedbe81d83335e62ff` |

- DOSBox-X, as `toolchain/dosbox-x/dosbox-x`, or named by the `TPFIDB_DOSBOX` environment variable (tested
  with 2026.10.01). It only hosts the compiler and assembler, which it runs headless.

```sh
make            # -> build/ISLE/ISLE.EXE and build/SETUP/SETUP.EXE (+ .MAP, TPC.LOG)
make check      # build, apply the known difference, require both equal to the released files
make compare    # build, then compare it routine by routine (below)
make runtime    # build the runtime harness and check its runtime segments
make test       # the test suites
make resources  # decode the data files into build/resources/
make run        # build, then play it in DOSBox-X (from build/run/, so orig/ is never written to)
make clean      # remove build/
```

`make` rebuilds when a file in `src` changes. `make run` copies the data files and, once, `SETUP.DAT` beside the
built EXE, so settings, scores and saved games persist between runs. Pass extra DOSBox-X
options with `DOSBOX_ARGS='...'`.

Underneath, `scripts/pasbuild FILE.PAS` builds any program of `src`, the harnesses included. One that uses the sound unit
needs the timer module first:

```sh
scripts/asmbuild src/TIMER.ASM --out build/obj
scripts/pasbuild src/ISLE.PAS --units build/obj
```

### Comparing with the original

`scripts/tpcmp` compares a build with the original routine by routine. It reports each one as EXACT (same bytes),
EQUAL (same after relocations, call targets and data addresses are mapped through `symbols/ISLE/`), or a match
percentage, with an instruction diff on request. It also compares the typed constants byte for byte, where it can
place them. It guided the
work while the build was not yet identical.

```sh
scripts/tpcmp build/ISLE/ISLE.EXE --gate          # summary; --gate also compares the files raw
scripts/tpcmp build/ISLE/ISLE.EXE --diff 1000:0c07
```

`src/harness/` holds small programs that each link one or more units against the game's exact set of runtime
routines (`RTLSET.PAS`). They were used to match each unit before the whole program was identical, and the tests
still build them. `docs/RUNTIME.md` shows that this runtime set links byte-identical to the game's, which is what
the harnesses rely on.

### Tests

```sh
make test                                    # both suites
scripts/tests/tpcmp/run-tests [pytest args]  # the comparison tool and the builds
scripts/tests/rsc-dump/run-tests             # the resource decoder
```

The first suite builds the fixtures, the harnesses and the whole game, so it needs the toolchain and `orig/`. One test
asserts that the build, with the known difference, is byte-identical to `orig/released/ISLE.EXE`.

`scripts/lib/tpbuild/` comes from the author's tp-fidb project and is published here under this repository's license.

## ImHex

`imhex/` holds [ImHex](https://imhex.werwolv.net/) patterns for the game's data files. Open the file in ImHex, then
load the pattern in the Pattern Editor.

- `images_rsc.hexpat` shows `IMAGES.RSC` and `IMAGE2.RSC`, `tera_rsc.hexpat` the tiles, `earth_rsc.hexpat` the ten islands,
  `gsmall_fnt.hexpat` the font and `music_mbk.hexpat` the music.
- `setup_dat.hexpat`, `score_dat.hexpat` and `slot_sav.hexpat` show the files the game writes.

All of them run in ImHex 1.38.1 on the original files, and what they read there agrees with `scripts/rsc-dump`. They also
run without the window: `imhex --pl run -i orig/released/TERA.RSC -p imhex/tera_rsc.hexpat`.

## Ghidra

`scripts/ghidra/ImportSymbols.java` names every routine and data object of `symbols/ISLE/` in a Ghidra import of
`ISLE.EXE`. Import the file with the default options (it then loads at segment `1000`, the base the addresses
assume), copy the script into a Ghidra script directory such as `~/ghidra_scripts`, run `ImportSymbols` from the
Script Manager and pick the `symbols/ISLE/` directory. Routines the analysis missed are created, and a runtime name
such as `System.SCopy` goes into a `System` namespace. Run it before or after auto-analysis. Headless:

```sh
analyzeHeadless PROJECT_DIR PROJECT -import orig/released/ISLE.EXE \
    -scriptPath scripts/ghidra -postScript ImportSymbols.java symbols/ISLE
```

The script checks every address first and changes nothing if one lies outside the program, which is what a
different load base gives. Tested with Ghidra 12.3 (a local build).

## License

The contents of this repository are released under the MIT License (see `LICENSE`). Dragon Isles itself, its
executable and its data files belong to their copyright holders and are not part of this repository.
