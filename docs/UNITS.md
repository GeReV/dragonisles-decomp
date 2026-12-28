# The units and how the source reproduces their layout

`ISLE.EXE` has a program segment, eight game units and three runtime units. Their order in the EXE fixes the `uses` clauses:
Turbo Pascal lays out code segments, typed constants and variables in the reverse of the order in which units finish
compiling, and runs the initializations in that finishing order. A unit finishes before the unit that uses it, unless the
used unit is already being compiled (a circular `uses` in the implementation).

## Order in the original

| segment | unit | initialization | typed constants (DGROUP) | variables (DGROUP) |
|---|---|---|---|---|
| `1000` | MAIN (program) | | `0002`–`007c` | `2a48`–`2b11` |
| `1c2a` | SCREENS | | `007e`–`009d` | `2b12`–`2bbb` |
| `1d56` | VGA | | `009e`–`0149` | `2bbc`–`2bbf` |
| `1f50` | ENGINE | 6th | `014a`–`09d4` | `2bc0`–`cce3` |
| `22de` | UNIT4 | 5th (empty) | | |
| `22df` | LANG | | `09d6`–`1dbb` | `cce4`–`cd38` |
| `22ef` | SOUND | | `1dbc`–`28a7` | `cd3b`–`cdb5` |
| `242a` | MOUSE | 4th (empty) | | `cdb6`–`ce72` |
| `24ad` | KBD | 3rd (empty) | `28a8`–`2a05` | `ce74`–`cef1` |
| `24cb` | Crt | 2nd | | `cef2`–`cf04` |
| `252d` | Dos | | | |
| `2537` | System | 1st | `2a06`–`2a47` | `cf06`–`d153` |

The names of the units are this project's, except KBD, which is known from the authors' earlier Super Kof. UNIT4 is a unit of
which only the empty initialization is left; its name and purpose are unknown.

The DGROUP ranges come from the code's references to data: each unit's block is contiguous, and only the unit itself and the
units that use it can refer to it. Many of ENGINE's constants (the names, prices and strengths of the kinds) are used by the
main program alone, but they lie between two constants of ENGINE.

## The `uses` clauses that reproduce it

```pascal
program Isle;    uses Dos, Crt, Screens, Vga, Engine, Unit4, Lang, Sound, Mouse, Kbd;
unit Screens;    implementation uses Crt, Kbd, Vga, Engine, Sound, Lang;
unit Vga;        implementation uses Engine;
unit Engine;     implementation uses Dos, Crt, Kbd, Mouse, Sound, Lang, Unit4, Vga;
unit Mouse;      implementation uses Dos, Kbd, Vga, Engine;
```

SCREENS starts first, and its implementation reaches VGA, whose implementation reaches ENGINE. ENGINE then finishes Kbd,
Mouse, Sound, Lang and Unit4 in this order, then itself, then VGA, then SCREENS. If SCREENS names Sound before Vga, SOUND and
MOUSE change places.

Other clauses could give the same order, and the EXE can't tell which the authors wrote.

## The assembler module

`{$L TIMER.OBJ}` in SOUND's implementation puts the module after the unit's last routine, at `22ef:0e70`. `src/TIMER.ASM`
assembles to the same code as the timer module of the authors' The Skateboard Kid. Build: `scripts/asmbuild src/TIMER.ASM --out
build/obj`, then `pasbuild --units build/obj` (the Makefile does both).
