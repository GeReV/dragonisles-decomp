#pragma description Dragon Isles (1993): MUSIC.MBK AdLib music
#pragma endian little

// Read by snd_LoadSong (22ef:09b1), played by snd_Player (22ef:079a) at 96 ticks a second. Format: docs/formats/MUSIC.md.

import std.mem;
import std.sys;

enum EventType : u8 {
    Note = 0,
    NoteOff = 1,
    Instrument = 2,
    End = 3
};

bitfield Command {
    voice : 4;
    EventType type : 4;
};

struct Event {
    u16 delay [[comment("ticks before this event")]];
    Command command;
    u8 value [[comment("note, or number of the instrument")]];
    u8 volume [[comment("of a note; 80h = full")]];
};

struct Track {
    u16 length [[comment("bytes, a multiple of 5")]];
    Event events[length / 5];
};

struct Music {
    u8 count;
    Track tracks[count];
};

Music music @ 0x00;

std::assert(sizeof(music) == std::mem::size(), "the tracks fill the file");
