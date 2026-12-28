#pragma description Dragon Isles (1993): TERA.RSC map tiles
#pragma endian little

// Read by eng_LoadTiles (1f50:2455). Format: docs/formats/TERA.md.

import std.io;
import std.mem;
import std.sys;

enum Terrain : s8 {
    Water = 0,
    Rock = 1,
    Sand = 3,
    Grass = 4
};

struct Tile {
    u8 planes[256] [[comment("16x16: four planes of 64 bytes")]];
};

struct TileInfo {
    Terrain terrain;
    u8 first [[comment("first tile of the animation")]];
    u8 length [[comment("tiles of the animation, 0 = still")]];
} [[format("format_info")]];

fn format_info(ref TileInfo t) {
    return std::format("{}, {} from {}", t.terrain, t.length, t.first);
};

struct TileFile {
    u8 count;
    Tile tiles[count];
    TileInfo table[count];
};

TileFile tile_file @ 0x00;

std::assert(std::mem::size() == 1 + 259 * tile_file.count, "TERA.RSC is 1 + 259 * count bytes");
