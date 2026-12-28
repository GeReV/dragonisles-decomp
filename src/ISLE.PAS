program Isle;
{ Dragon Isles (1993): the main program. This file has its declarations and its body; the routines are in MAIN1.INC to
  MAIN4.INC. The order of the names in `uses`, here and in the units, fixes the order of the segments, the constants
  and the variables in the EXE (docs/UNITS.md). $V- lets shorter strings be passed to `var` string parameters, and $X+
  lets a function be called as a procedure. }
{$S+,X+,V-}

uses Dos, Crt, Screens, Vga, Engine, Unit4, Lang, Sound, Mouse, Kbd;

type
  TSettings = record
    Humanity: Integer;  { only ever 0, so the bonus for it is always the same }
    FightsWon: Integer;  { fights between the dragons on this island }
    FightsLost: Integer;
    Level: Integer;  { technology level: which buildings are on offer }
    EnemyMinProfit: Integer;  { least income of the computer }
    IslandYears: Integer;
    GameYears: Integer;
    EnemyBonus: Integer;  { extra income of the computer }
    Difficulty: Integer;  { always 0: NewGameScreen asks, but the answer is dropped }
    Song1: Integer;
    Song2: Integer;
    PeopleFlag: array[1..4] of Byte;  { colour of the flag of each enemy people }
    DragonWait: Byte;  { how long the enemy's dragon waits before a strike }
    DragonParry: Byte;  { and how well it parries }
    Score: LongInt;
    PlayerName: string[16];
  end;

const
  { money is counted in 64ths of a dollar, and time in turns, 64 to a year }
  DOLLAR = 64; YEAR = 64;

  { how an island ended (IslandResult) }
  RESULT_QUIT = 1; RESULT_WON = 2; RESULT_LOST = 3; RESULT_SKIPPED = 4;

  { 0 locked, 1 the first key combination was pressed, 2 the cheat keys work; it is 2 in every known copy }
  { GLOBAL: ISLE 2690:0002 CheatLevel }
  CheatLevel: Integer = 2;

  { where a test island would put the homes (StartIsland); in the game they have no effect }
  { GLOBAL: ISLE 2690:0004 StartX }
  StartX: array[1..10] of Integer = (400, 880, 720, 200, 800, 900, 900, 880, 700, 400);
  { GLOBAL: ISLE 2690:0018 StartY }
  StartY: array[1..10] of Integer = (240, 380, 260, 200, 360, 300, 200, 400, 700, 300);

  { map codes of the three crops when sown; 3 more is ripe }
  { GLOBAL: ISLE 2690:002c CropCell }
  CropCell: array[0..2] of Byte = (204, 209, 214);

  { places of the piles of coins that show the money }
  { GLOBAL: ISLE 2690:0030 CoinCol }
  CoinCol: array[1..8] of Integer = (0, 2, 1, -2, -1, 4, 3, 5);
  { GLOBAL: ISLE 2690:0040 CoinRow }
  CoinRow: array[1..8] of Integer = (0, 0, 1, 0, 1, 0, 1, 2);

  { how many buildings are on offer at each level; the program can ask for level 10, and finds the 0 that follows }
  { GLOBAL: ISLE 2690:0050 MenuSize }
  MenuSize: array[1..9] of Byte = (4, 6, 7, 9, 10, 10, 11, 11, 11);

  { and in which order }
  { GLOBAL: ISLE 2690:005a MenuKinds }
  MenuKinds: array[1..11] of ShortInt = (
    KIND_HOME, KIND_KNIGHTS, KIND_ARCHERS, KIND_TOWER, KIND_STABLES, KIND_WIND_MILL, KIND_MONASTERY, KIND_SECRET,
    KIND_TEMPLE, KIND_CASTLE, KIND_STATUE);

  { the ? becomes the number of the saved game }
  { GLOBAL: ISLE 2690:0066 SlotFile }
  SlotFile: string[9] = 'slot?.sav';

  { direction 0..7 of a step (x, y): 0 right, 2 up, 4 left, 6 down }
  { GLOBAL: ISLE 2690:0070 DirectionOf }
  DirectionOf: array[-1..1, -1..1] of Byte = ((3, 4, 5), (2, 0, 6), (1, 0, 7));

  { colours of the stars behind the new-game screen }
  { GLOBAL: ISLE 2690:007a StarColours }
  StarColours: array[0..2] of Byte = (217, 160, 124);

var
  { some object of the computer had its turn }
  { GLOBAL: ISLE 2690:2a48 EnemyAlive }
  EnemyAlive: Boolean;

  { GLOBAL: ISLE 2690:2a49 DebugMode }
  DebugMode: Boolean;

  { 0 while the island goes on, then a RESULT_ constant }
  { GLOBAL: ISLE 2690:2a4a IslandResult }
  IslandResult: Byte;

  { the money on display }
  { GLOBAL: ISLE 2690:2a4c MoneyShown }
  MoneyShown: LongInt;

  { what the search for enemies found: the nearest one (0 = none), its distance, and the same enemy again if it is
    within range and if it is touching }
  { GLOBAL: ISLE 2690:2a50 Nearest }
  Nearest: Integer;
  { GLOBAL: ISLE 2690:2a52 NearestDist }
  NearestDist: Integer;
  { GLOBAL: ISLE 2690:2a54 InRange }
  InRange: Integer;
  { GLOBAL: ISLE 2690:2a56 Touching }
  Touching: Integer;

  { the last four messages, a ring }
  { GLOBAL: ISLE 2690:2a58 MessageLines }
  MessageLines: array[0..3] of string[25];

  { the line to be written next }
  { GLOBAL: ISLE 2690:2ac0 MessageTop }
  MessageTop: Integer;

  { the sound effect to be played this turn }
  { GLOBAL: ISLE 2690:2ac2 Pending }
  Pending: record
    Sound: Byte;
    Priority: Integer;  { at an odd address, so a record field }
  end;

  { GLOBAL: ISLE 2690:2ac6 Settings }
  Settings: TSettings;

  { command to all units this turn: 0 none, ORDER_ATTACK, ORDER_DEFEND, ORDER_GO (to the dragon) or COMMAND_RELEASE }
  { GLOBAL: ISLE 2690:2af7 GroupCommand }
  GroupCommand: Byte;

  { where the computer's dragon flies to }
  { GLOBAL: ISLE 2690:2af8 Target }
  Target: record
    Fixed: Boolean;
    X, Y: Integer;  { at odd addresses, so record fields }
  end;

  { it spits fire when it gets there }
  { GLOBAL: ISLE 2690:2afd FireAtTarget }
  FireAtTarget: Boolean;

  { the view is catching up with the player's dragon }
  { GLOBAL: ISLE 2690:2afe ViewChasing }
  ViewChasing: Boolean;

  { the computer's people on this island, an index of SideNames }
  { GLOBAL: ISLE 2690:2b00 EnemyPeople }
  EnemyPeople: Integer;

  { cleared once, never read }
  { GLOBAL: ISLE 2690:2b02 DragonsMet }
  DragonsMet: Boolean;

  { nothing uses these eight bytes; their types are unknown }
  Unused: array[0..3] of Word;

  { a unit waits in reserve; only the debug text shows it }
  { GLOBAL: ISLE 2690:2b0c AnyReserve }
  AnyReserve: Boolean;

  { the computer may still build }
  { GLOBAL: ISLE 2690:2b0d EnemyBuilds }
  EnemyBuilds: Boolean;

  { the pointer on the map; also the centre for sounds }
  { GLOBAL: ISLE 2690:2b0e PointerX }
  PointerX: Integer;
  { GLOBAL: ISLE 2690:2b10 PointerY }
  PointerY: Integer;

{$I MAIN1.INC}
{$I MAIN2.INC}
{$I MAIN3.INC}
{$I MAIN4.INC}

{ FUNCTION: ISLE 1000:c193 entry }
begin
  StartUp;
  LoadScores;
  LoadImages('images.rsc', 0, 0, 295, Images[0]);
  LoadImages('image2.rsc', 0, 0, 38, Extra[0]);
  LastExtra := 0;

  { a copy of the pictures for each colour that a side or a dragon can have at the same time }
  CloneImages(Images[0], 118, 295, 3);
  CloneImages(Extra[0], 13, 38, 2);
  ColourSide(2, 5);
  ColourVariants;
  ShiftSideColours;
  ColourDragon(0, 21, 20, 19, 177, 134, Players[0].Colour);  { the colour is not set yet; Intro does this again }

  GameSpeed := 1;
  FastScrolls := 0;
  DebugMode := False;
  EffectsOn := True;

  Intro;
  MainMenu;
  Quit('done', False);
end.
