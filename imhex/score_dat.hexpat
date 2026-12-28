#pragma description Dragon Isles (1993): SCORE.DAT best results
#pragma endian little

// Ten entries, read by scr_LoadScores (1c2a:0ab4), written by scr_SaveScores (1c2a:0b83). A bug of the game can fill
// entries with bytes of other variables. Format: docs/formats/SAVES.md.

import std.mem;
import std.sys;

struct Score {
    s32 points;
    u8 name_length [[comment("at most 12 in a sound entry")]];
    char name[12] [[comment("CP862, in the order of the screen")]];
};

Score scores[10] @ 0x00;

std::assert(std::mem::size() == 170, "SCORE.DAT is 10 entries of 17 bytes");
