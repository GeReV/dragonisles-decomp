# MUSIC.MBK

Six pieces of music for the AdLib card. Read whole by `snd_LoadSong` (`22ef:09b1`), called at `1f50:0899` with slot 0 and
position 0, and only if the sound device is the AdLib (`22ef:09cc`). The file has no signature and no checksum.

| off | size | field | read at |
|---|---|---|---|
| 0 | 1 | number of tracks: 6 | `0adf`, into the low byte of a word that is cleared first (`0ac3`) |
| 1 | … | the tracks, one after another | loop `0b28`–`0bb3` |

Track:

| off | size | field | read at |
|---|---|---|---|
| 0 | 2 | length of the events in bytes, a multiple of 5 | `0b5e` |
| 2 | length | events of 5 bytes | `0b9f` |

Event, as the player `MusicTick` (`22ef:079a`) uses it:

| off | size | field | used at |
|---|---|---|---|
| 0 | 2 | delay before this event, in ticks of 1/96 s (`22ef:0cda`) | `09a4` |
| 2 | 1 | high nibble: command; low nibble: voice | `092f`–`0938` |
| 3 | 1 | note, or number of the instrument | `0945`, `096f` |
| 4 | 1 | volume of a note, 80h = full | `094e` |

| command | what |
|---|---|
| 00h | note on (`0953`) |
| 10h | note off (`0961`) |
| 20h | set the instrument of the voice (`0974`); the 152 instruments are in the program, `2690:21fc`, not in the file |
| 30h | end: start again if the track repeats (`0981`–`0990`), else stop |

Each track has one end event, its last.

| track | offset | bytes with the length | events | length | played at |
|---|---|---|---|---|---|
| 0 | 0001h | 12,032 | 2,406 | 121.3 s | menu `1000:bcf4`, intro `1000:bebc`; islands 7–9; attacks on islands 2–4 |
| 1 | 2F01h | 3,662 | 732 | 74.2 s | attacks on islands 1 and 5–9 (`1000:a2cf`) |
| 2 | 3D4Fh | 82 | 16 | 13.5 s | new game `1000:b847` |
| 3 | 3DA1h | 617 | 123 | 10.0 s | `1c2a:0522`, `1c2a:1014` |
| 4 | 400Ah | 1,047 | 209 | 14.0 s | `1000:a8f9`, `1c2a:0c13`, ending `1c2a:1003` |
| 5 | 4421h | 7,502 | 1,500 | 112.4 s | islands 1–6, by the settings (`1000:b63e`, `1000:b67b`) |

The program does not check the number of a track against the count in the file (`22ef:0c30`).

The tunes for the PC speaker are not in a file. They are tables in the program (`2690:1dbc`, `210c`, `2170`).

The ImHex pattern is `imhex/music_mbk.hexpat`.
