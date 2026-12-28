# Symbols of the original executable

`ISLE/` holds the symbol table of `ISLE.EXE`, exported from this project's Ghidra analysis.

Addresses are `segment:offset` as the program is loaded at segment `1000` (Ghidra's default for an MZ file), so
DGROUP is `2690`. That is the same form as the `{ FUNCTION: … }` and `{ GLOBAL: … }` annotations in `src`.

| file | rows | columns |
|---|---|---|
| `functions.csv` | 447 | `entry,name`: every routine, the game's own and the Turbo Pascal runtime's |
| `data.csv` | 372 | `address,length,label`: every named data object, typed constants and variables |
| `segments.csv` | 13 | `orig_seg,name,label_prefix,init_end,note`: the code segments and DGROUP, and the rebuild unit each one became. `label_prefix` marks a data object as that unit's. `init_end` is set only on the DATA row: it is DGROUP's first variable, and the typed constants lie below it |

`scripts/tpcmp` reads all three to find where each original routine and data object begins and ends. A routine runs
from its entry to the next one, so `functions.csv` must list every routine, runtime included. A data object's
owning unit comes from the `{ GLOBAL: … }` annotation that declares it, or else from its label prefix.

Routines called `System.…`, `Crt.…` and `Dos.…`, and data called `System_…` and `Crt_…`, are the Turbo Pascal runtime's (from Function ID, or role names
where it has none). The rest are this project's names for the game's code and data. Only the keyboard unit's
original name, KBD, is known: an earlier game of the authors, Super Kof, has the same unit. The prefixes `scr_`, `vga_`,
`eng_`, `lng_`, `snd_`, `mou_` and `kbd_` name the unit, and `nul_` stands for UNIT4. The main program's names have no
prefix, nor have routines private to a unit and many shared variables; for a routine, the segment tells the unit. `data.csv` leaves out
objects that have no name. `segments.csv` is hand-written.
