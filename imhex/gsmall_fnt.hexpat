#pragma description Dragon Isles (1993): GSMALL.FNT font
#pragma endian little

// Read by eng_LoadFont (1f50:30b5): the characters 20h-9Fh, code page 862. Format: docs/formats/GSMALL.md.

import std.mem;
import std.sys;

struct Font {
    u16 width;
    u16 height;
    u8 characters[128 * width * height] [[comment("four planes for each character; 0 is not drawn")]];
};

Font font @ 0x00;

std::assert(std::mem::size() == 4 + 128 * font.width * font.height, "128 characters after the size");
