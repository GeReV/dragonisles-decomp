#pragma description Dragon Isles (1993): IMAGES.RSC and IMAGE2.RSC pictures
#pragma endian little

// Image records follow one another with no header and no count. The positions and counts are in ISLE.EXE, at the calls of
// eng_LoadImages (1f50:2dd5) and eng_LoadExtraImages (1f50:2f6a); scripts/rsc-dump --check reads them from there and
// proves that the groups fill both files. This pattern tells the files apart by their size.
// Format: docs/formats/IMAGES.md.

import std.io;
import std.mem;

struct Image {
    s8 dx [[comment("added to x on the map")]];
    s8 dy [[comment("added to y")]];
    u16 width [[comment("pixels, a multiple of 4")]];
    u16 height [[comment("rows")]];
    u8 pixels[width * height] [[comment("four planes of width/4 x height bytes; 0 is not drawn")]];
} [[format("format_image")]];

fn format_image(ref Image i) {
    return std::format("{}x{} at ({},{})", i.width, i.height, i.dx, i.dy);
};

if (std::mem::size() == 85808) {  // IMAGES.RSC
    Image images[296] @ 0x0000 [[comment("1000:c1dc; 0-117 common, 118-295 one side")]];
}
if (std::mem::size() == 73990) {  // IMAGE2.RSC
    Image start_images[39] @ 0x0000 [[comment("1000:c1f8; 13-38 are the dragon")]];
    Image new_game_images[6] @ 0x358E [[comment("1000:b861")]];
    Image title_images[5] @ 0x4252 [[comment("1000:bd04 1000:be96 1c2a:102c")]];
    Image play_images[3] @ 0xE10C [[comment("1000:bc0f; the last is the bar below the map")]];
}
