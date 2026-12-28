#pragma description Dragon Isles (1993): EARTH.RSC islands
#pragma endian little

// Ten islands, one after another, with no header. Their positions are the ten longints at 2690:099e of ISLE.EXE, which
// scripts/rsc-dump --check compares with this file. Read by eng_LoadIsland (1f50:2549). Format: docs/formats/EARTH.md.

import std.io;
import std.mem;
import std.sys;

enum Owner : u8 {
    Player = 0,
    Computer = 1,
    Nobody = 5
};

enum Kind : s8 {
    FadingSite = 0x00,
    ShipRear = 0x02,
    UnclaimedFountain = 0x03,
    FreeSlot = 0x04,
    FadingBuilding = 0x05,
    DyingUnit = 0x06,
    Particle = 0x08,
    Missile = 0x09,
    FireBall = 0x0A,
    Blast = 0x0D,
    Ship = 0x0E,
    BuildingSite = 0x11,
    Peasant = 0x12,
    Monk = 0x13,
    Swordsmen = 0x14,
    Cavalry = 0x15,
    Archer = 0x16,
    Ninja = 0x17,
    Elephant = 0x18,
    BatteringRam = 0x19,
    Spy = 0x1A,
    PeasantsHome = 0x1B,
    Monastery = 0x1C,
    KnightsBarracks = 0x1D,
    ArcherBarracks = 0x1E,
    SecretService = 0x1F,
    Stables = 0x20,
    Tower = 0x21,
    Statue = 0x22,
    Temple = 0x23,
    WindMill = 0x24,
    OilFountain = 0x25,
    HealingFountain = 0x26
};

enum Order : s8 {
    None = 0,
    Build = 1,
    Work = 2,
    Attack = 3,
    Defend = 4,
    Follow = 5,
    Go = 6,
    GoTo = 7,
    Train = 8,
    Pray = 9,
    GoSettle = 10,
    WaitAttack = 11
};

struct Object {
    s16 x [[comment("pixels")]];
    s16 y [[comment("pixels; the foot of the object")]];
    Owner owner;
    Kind kind;
    Order order;
    s16 step_x;
    s16 step_y;
    s16 destination_x;
    s16 destination_y;
    u8 mode;
    s16 first_image [[comment("in the table of IMAGES.RSC; 296 and more are side 1")]];
    s16 frame;
    bool is_building;
    s8 facing [[comment("-1 = looks left")]];
    s16 full_hit_points;
    s16 hit_points;
    u8 by_kind[16] [[comment("depends on the kind, see docs/formats/EARTH.md")]];
    s16 strength;
} [[format("format_object")]];

fn format_object(ref Object o) {
    return std::format("{} at ({},{})", o.kind, o.x, o.y);
};

struct Side {
    s16 grow_limit [[comment("turns between two peasants of a home")]];
    s16 home_x;
    s16 home_y;
    s16 count[19] [[comment("objects of the kinds 12h-24h")]];
};

struct Island {
    u16 width [[comment("columns")]];
    u16 height [[comment("rows")]];
    u8 map[width * height] [[comment("tile numbers, column by column")]];
    u16 object_count;
    Object objects[object_count];
    Side sides[2];
} [[format("format_island")]];

fn format_island(ref Island i) {
    return std::format("{}x{}, {} objects", i.width, i.height, i.object_count);
};

std::assert(std::mem::size() == 67660, "EARTH.RSC is 67660 bytes");

Island island_1 @ 0x0000 [[comment("Comodo island")]];
Island island_2 @ 0x0D3A [[comment("Gemini Isles")]];
Island island_3 @ 0x2175 [[comment("Hoove Island")]];
Island island_4 @ 0x39C5 [[comment("Ram's bay")]];
Island island_5 @ 0x5839 [[comment("Snow Isles")]];
Island island_6 @ 0x7883 [[comment("Dragon Island")]];
Island island_7 @ 0x98DB [[comment("Palatin Island")]];
Island island_8 @ 0xB713 [[comment("Ivory Island")]];
Island island_9 @ 0xD9F1 [[comment("Isle of Wight")]];
Island island_10 @ 0xFEB3 [[comment("the scene of the intro, 1000:be7d")]];
