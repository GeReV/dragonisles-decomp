#pragma description Dragon Isles (1993): SLOT1.SAV to SLOT5.SAV saved games
#pragma endian little

// Nine blocks, 207 + 44 * object_count bytes, written at 1000:5140 and read at 1000:5302. No signature, no checksum.
// Format: docs/formats/SAVES.md (objects and sides: docs/formats/EARTH.md).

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

struct Plan {
    s16 free_posts;
    s16 next_attack [[comment("turns")]];
    s16 poor_until [[comment("turn")]];
    s16 spare_1 [[comment("never read")]];
    s16 spare_2 [[comment("never read")]];
    bool builder_out;
    Kind want_building [[comment("0 = none")]];
    Kind want_unit [[comment("0 = none")]];
    Kind favourites[4];
};

struct Player {
    u8 flag_colour;
    u8 level;
    s32 money [[comment("1/64 $")]];
    s16 income;
    s16 spending;
    s16 mill_bonus;
    u8 race;
};

struct Settings {
    s16 humanity;
    s16 fights_won;
    s16 fights_lost;
    s16 level;
    s16 enemy_min_profit;
    s16 island_years;
    s16 game_years;
    s16 enemy_bonus;
    s16 difficulty [[comment("always 0")]];
    s16 song_1 [[comment("track of MUSIC.MBK")]];
    s16 song_2;
    u8 people_flag[4];
    u8 dragon_wait;
    u8 dragon_parry;
    s32 score;
    u8 name_length;
    char player_name[16] [[comment("CP862, in the order of the screen")]];
};

struct SavedGame {
    u8 description_length;
    char description[20] [[comment("CP862, in the order of the screen")]];
    u16 island;
    u16 object_count;
    Object objects[object_count];
    Side sides[2];
    Plan plan;
    Player players[2];
    Settings settings;
    u16 turn;
};

SavedGame saved_game @ 0x00;

std::assert(std::mem::size() == 207 + 44 * saved_game.object_count, "a saved game is 207 + 44 * objects bytes");
