#pragma description Dragon Isles (1993): SETUP.DAT language and sound
#pragma endian little

// Read at 1f50:0827. Format: docs/formats/SAVES.md.

import std.mem;
import std.sys;

enum Language : u8 {
    English = 0,
    Hebrew = 1
};

enum Sound : u8 {
    AdLib = 1,
    PcSpeaker = 2,
    NoSound = 3
};

struct Setup {
    Language language [[comment("anything but 0 is Hebrew")]];
    Sound sound [[comment("anything but 1 and 3 is the speaker")]];
};

Setup setup @ 0x00;

std::assert(std::mem::size() == 2, "SETUP.DAT is 2 bytes");
