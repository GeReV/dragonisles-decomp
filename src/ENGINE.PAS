unit Engine;
{ Dragon Isles' engine unit. It holds the state that the whole game shares (the map, the objects, the two sides, the
  dragons) and the tables of kinds and orders; it loads and draws images, tiles, islands and text; and it starts and
  ends the program.

  Hebrew is stored in visual order, last letter first, in the CP862 character set; the comments give it in reading
  order. }
{$S+,X+}
interface

type
  { one byte for each cell of the map, column by column }
  TCells = array[0..5999] of Byte;
  PCells = ^TCells;

  TPixels = array[0..65519] of Byte;
  PPixels = ^TPixels;

  TEditText = string[80];

  { something on the map: a unit, a building or site, or an effect }
  TObject = record
    X: Integer;
    Y: Integer;
    Owner: Byte;
    Kind: ShortInt;
    Order: ShortInt;
    StepX: Integer;
    StepY: Integer;
    Dx: Integer;
    Dy: Integer;
    Mode: Byte;
    Ii: Integer;  { the first of its images }
    Ci: Integer;  { the one on display, counted from Ii }
    IsBuilding: Boolean;
    Facing: ShortInt;
    InitDamage: Integer;
    Hp: Integer;

    case Integer of
      0: ( { a unit }
        Resident: Integer;
        Follow: Integer;
        WorkLeft: Integer;
        SiteOrShot: Integer;
        Opponent: Integer;
        PostX: Integer;
        PostY: Integer;
        TurnDir: Integer;
        Strength: Integer);
      1: ( { a building }
        RealKind: ShortInt;     { the kind it is when finished or claimed }
        NextStage: Integer;     { turns per building stage; 0 when finished }
        SiteTimer: Integer;
        Occupants: Integer;
        Capacity: Integer;
        Reach: Integer);        { how far a tower shoots }
      2: ( { a training building }
        Same: array[1..5] of Byte;
        ToTrain: ShortInt);
      3: ( { something in the air }
        Spare: Integer;
        Height: Integer);
  end;

  PObject = ^TObject;

  TSide = record
    GrowLimit: Integer;
    HomeX: Integer;
    HomeY: Integer;
    Count: array[18..36] of Integer;  { how many it has of each kind, KIND_PEASANT to KIND_WIND_MILL }
  end;

  TPlan = record
    FreePosts: Integer;
    NextAttack: Integer;
    PoorUntil: Integer;
    Spare1: Integer;
    Spare2: Integer;
    BuilderOut: Boolean;
    WantBuilding: ShortInt;
    WantUnit: ShortInt;
    Favourites: array[0..3] of ShortInt;
  end;

  TPlayer = record
    Colour: Byte;
    Level: Byte;
    Money: LongInt;
    Income: Integer;
    Spending: Integer;
    MillBonus: Integer;
    Race: Byte;
  end;

  TDragon = record
    SpeedX: Integer;
    SpeedY: Integer;
    DirX: Integer;
    DirY: Integer;
    LastDirX: Integer;
    LastDirY: Integer;
    X: Integer;
    Y: Integer;
    Height: Integer;
    Trail: array[0..7] of Byte;
    TrailPos: Byte;
    Phase: Byte;
    Wait: Byte;
    Counter: Byte;
    Facing: ShortInt;
    State: Byte;
  end;

  TImage = record
    Data: PPixels;
    W: Integer;
    H: Integer;
    Dx: ShortInt;
    Dy: ShortInt;
  end;

  TTile = record
    Terrain: ShortInt;
    First: Byte;
    Len: Byte;
  end;

const
  SIDE_IMAGES = 178;        { images of the units and buildings of one side }
  FIRST_SIDE_IMAGE = 118;   { of side 0; then come side 1, the highlighted images and the templates }

  { what an object is (TObject.Kind); 27..40 are buildings }
  KIND_GONE = 0; KIND_HIDDEN = 2; KIND_UNCLAIMED = 3; KIND_FREE = 4; KIND_RUBBLE = 5; KIND_DYING = 6;
  KIND_MOVING = 7; KIND_PARTICLE = 8; KIND_MISSILE = 9; KIND_FIRE_BALL = 10; KIND_TIMED = 11; KIND_BLAST = 13;
  KIND_SHIP = 14; KIND_SITE = 17; KIND_PEASANT = 18; KIND_MONK = 19; KIND_SWORDSMEN = 20; KIND_CAVALRY = 21;
  KIND_ARCHER = 22; KIND_NINJA = 23; KIND_ELEPHANT = 24; KIND_RAM = 25; KIND_SPY = 26; KIND_HOME = 27;
  KIND_MONASTERY = 28; KIND_KNIGHTS = 29; KIND_ARCHERS = 30; KIND_SECRET = 31; KIND_STABLES = 32;
  KIND_TOWER = 33; KIND_STATUE = 34; KIND_TEMPLE = 35; KIND_WIND_MILL = 36; KIND_OIL = 37; KIND_HEALING = 38;
  KIND_CASTLE = 39; KIND_FORTRESS = 40; KIND_LONG_BOW = 41;

  { a unit's order (TObject.Order) }
  ORDER_NONE = 0; ORDER_BUILD = 1; ORDER_WORK = 2; ORDER_ATTACK = 3; ORDER_DEFEND = 4; ORDER_FOLLOW = 5;
  ORDER_GO = 6; ORDER_GO_TO = 7; ORDER_TRAIN = 8; ORDER_PRAY = 9; ORDER_GO_SETTLE = 10; ORDER_WAIT_ATTACK = 11;

  { what an object is doing (TObject.Mode) }
  MODE_BUZZER = 0; MODE_SHIP_REAR = 2; MODE_SAIL_IN = 3; MODE_LANDING = 4; MODE_SAIL_OUT = 5;
  MODE_ORDER_DONE = 6; MODE_READY = 7; MODE_PUFF = 8; MODE_INSIDE = 9; MODE_BUILDING = 11; MODE_FIGHTING = 12;
  MODE_STRIKING = 13; MODE_SHOOTING = 14; MODE_HARVEST = 15; MODE_DUCH = 16; MODE_OBSTACLE = 17;

  { what a dragon is doing (TDragon.State) }
  DRAGON_RISING = 0; DRAGON_FLYING = 1; DRAGON_BEATEN = 2; DRAGON_RESTING = 3; DRAGON_THROWN = 4;
  DRAGON_FIGHTING = 5; DRAGON_SPITTING = 6; DRAGON_WON = 7;

  { the light, the middle and the dark shade of each player colour }
  { GLOBAL: ISLE 2690:014a eng_ColourShades }
  ColourShades: array[0..5, 0..2] of Byte = (
    (231, 188, 145), (201, 164, 127), (21, 20, 19), (196, 160, 124),
    (102, 59, 16), (231, 231, 231));
  { the first of the four palette entries of each side }
  { GLOBAL: ISLE 2690:015c eng_SideColour }
  SideColour: array[0..1] of Byte = (233, 252);
  { the x of a step in each of eight directions; its y is that of the direction two further on }
  { GLOBAL: ISLE 2690:015e eng_TrailStep }
  TrailStep: array[0..7] of ShortInt = (3, 2, 0, -2, -3, -2, 0, 2);
  { GLOBAL: ISLE 2690:0166 TrainedUnit }
  TrainedUnit: array[KIND_MONASTERY..KIND_STABLES] of ShortInt = (
    KIND_MONK, KIND_SWORDSMEN, KIND_ARCHER, KIND_NINJA, KIND_CAVALRY);
  { GLOBAL: ISLE 2690:016c Trainer }
  Trainer: array[KIND_MONK..KIND_SPY] of ShortInt = (
    KIND_MONASTERY, KIND_KNIGHTS, KIND_STABLES, KIND_ARCHERS, KIND_SECRET,
    KIND_STABLES, KIND_KNIGHTS, KIND_SECRET);
  { GLOBAL: ISLE 2690:0174 DebrisTab }
  DebrisTab: array[KIND_HOME..KIND_HEALING, 0..1] of Integer = (
    (93, 5), (93, 5), (93, 7), (93, 7), (99, 7), (101, 7), (95, 7), (99, 9),
    (97, 9), (103, 9), (95, 7), (95, 7));
  { GLOBAL: ISLE 2690:01a4 TrainedPic }
  TrainedPic: array[KIND_MONASTERY..KIND_STABLES] of Integer = (148, 159, 175, 241, 209);
  { GLOBAL: ISLE 2690:01ae UnitPic }
  UnitPic: array[KIND_PEASANT..KIND_LONG_BOW] of Integer = (
    118, 148, 159, 209, 175, 241, 257, 273, 225, 85, 38, 46, 50, 54, 72, 58,
    80, 76, 68, 287, 287, 62, 62, 192);
  { GLOBAL: ISLE 2690:01de BuildTime }
  BuildTime: array[KIND_HOME..KIND_WIND_MILL] of Byte = (10, 20, 10, 10, 10, 10, 20, 30, 30, 30);
  { GLOBAL: ISLE 2690:01e8 eng_FlagPos }
  FlagPos: array[KIND_HOME..KIND_HEALING, 0..1] of Integer = (
    (0, -1), (-12, -1), (-10, -3), (6, -6), (-2, -10), (-8, 0), (-2, -9),
    (-4, -23), (-1, -12), (-8, 12), (8, 16), (8, 16));
  { GLOBAL: ISLE 2690:0218 HitPointsOf }
  HitPointsOf: array[KIND_PEASANT..KIND_FORTRESS] of Integer = (
    30, 10, 40, 60, 40, 60, 140, 140, 50, 50, 120, 160, 160, 160, 160, 160, 80,
    120, 120, 15, 15, 240, 300);
  { GLOBAL: ISLE 2690:0246 Price }
  Price: array[KIND_MONK..KIND_LONG_BOW] of Byte = (
    80, 40, 60, 40, 120, 120, 60, 80, 14, 200, 40, 40, 100, 100, 80, 160, 200,
    120, 0, 0, 100, 140, 120);
  { GLOBAL: ISLE 2690:025e Upkeep }
  Upkeep: array[KIND_HOME..KIND_HEALING] of Byte = (2, 4, 4, 4, 4, 4, 0, 0, 4, 4, 0, 0);
  { GLOBAL: ISLE 2690:026a StrengthOf }
  StrengthOf: array[0..1, KIND_PEASANT..KIND_SPY] of Byte = (
    (0, 0, 3, 4, 2, 5, 10, 25, 3), (0, 2, 5, 7, 3, 8, 17, 40, 5));
  { GLOBAL: ISLE 2690:027c BobTab }
  BobTab: array[0..17] of ShortInt = (0, 0, 1, 2, 2, 3, 3, 3, 3, 2, 2, 1, 0, 0, -1, -1, -1, -1);
  { GLOBAL: ISLE 2690:028e RiseTab }
  RiseTab: array[0..8] of ShortInt = (2, 12, 19, 25, 30, 34, 37, 39, 40);
  { GLOBAL: ISLE 2690:0298 eng_LevelFiles }
  LevelFiles: array[1..10] of string[12] = (
    'lvl1.sav', 'lvl2.sav', 'lvl3.sav', 'lvl4.sav', 'lvl5.sav', 'lvl6.sav',
    'lvl7.sav', 'lvl8.sav', 'lvl9.sav', 'lvl10.sav');
  { GLOBAL: ISLE 2690:031a KindNames }
  KindNames: array[KIND_PEASANT..KIND_LONG_BOW] of string[18] = (
    'Peasant', 'Monk', 'Swordsmen', 'Cavalry', 'Archer', 'Ninja', 'Elephant',
    'Battering ram', 'Spy', 'Peasant''s home', 'Monestry', 'Knights bar.',
    'Archer bar.', 'Secret service', 'Stables', 'Tower', 'Statue', 'Temple',
    'Wind mill', 'Oil Fountain', 'Healing fountain', 'Castle', 'Fortress',
    'Long Bow');
  { GLOBAL: ISLE 2690:04e2 KindNamesHeb }
  KindNamesHeb: array[KIND_PEASANT..KIND_LONG_BOW] of string[12] = (
    { logical 'איכר' }
    #$98#$8B#$89#$80,
    { logical 'נזיר' }
    #$98#$89#$86#$90,
    { logical 'אביר' }
    #$98#$89#$81#$80,
    { logical 'פרש' }
    #$99#$98#$94,
    { logical 'קשת' }
    #$9A#$99#$97,
    { logical 'נינג'ה' }
    #$84''''#$82#$90#$89#$90,
    { logical 'פיל' }
    #$8C#$89#$94,
    { logical 'איל נגוח' }
    #$87#$85#$82#$90' '#$8C#$89#$80,
    { logical 'סייר' }
    #$98#$89#$89#$91,
    { logical 'בית איכרים' }
    #$8D#$89#$98#$8B#$89#$80' '#$9A#$89#$81,
    { logical 'מנזר' }
    #$98#$86#$90#$8E,
    { logical 'מחנה אבירים' }
    #$8D#$89#$98#$89#$81#$80' '#$84#$90#$87#$8E,
    { logical 'מחנה קשתים' }
    #$8D#$89#$9A#$99#$97' '#$84#$90#$87#$8E,
    { logical 'שרות חשאי' }
    #$89#$80#$99#$87' '#$9A#$85#$98#$99,
    { logical 'אורוות' }
    #$9A#$85#$85#$98#$85#$80,
    { logical 'מגדל' }
    #$8C#$83#$82#$8E,
    { logical 'שער נצחון' }
    #$8F#$85#$87#$96#$90' '#$98#$92#$99,
    { logical 'מקדש' }
    #$99#$83#$97#$8E,
    { logical 'טחנת רוח' }
    #$87#$85#$98' '#$9A#$90#$87#$88,
    { logical 'מעיין נפט' }
    #$88#$94#$90' '#$8F#$89#$89#$92#$8E,
    { logical 'מעיין החיים' }
    #$8D#$89#$89#$87#$84' '#$8F#$89#$89#$92#$8E,
    { logical 'טירה' }
    #$84#$98#$89#$88,
    { logical 'מבצר' }
    #$98#$96#$81#$8E,
    { logical 'קשת+' }
    '+'#$9A#$99#$97);
  { GLOBAL: ISLE 2690:061a IslandNames }
  IslandNames: array[1..10] of string[20] = (
    'Comodo island', 'Gemini Isles', 'Hoove Island', 'Ram''s bay',
    'Snow Isles', 'Dragon Island', 'Palatin Island', 'Ivory Island',
    'Isle of Wight', '?');
  { GLOBAL: ISLE 2690:06ec IslandNamesHeb }
  IslandNamesHeb: array[1..10] of string[20] = (
    { logical 'קומודו' }
    #$85#$83#$85#$8E#$85#$97,
    { logical 'איי התאומים' }
    #$8D#$89#$8E#$85#$80#$9A#$84' '#$89#$89#$80,
    { logical 'אי הפרסה' }
    #$84#$91#$98#$94#$84' '#$89#$80,
    { logical 'מפרץ האיל' }
    #$8C#$89#$80#$84' '#$95#$98#$94#$8E,
    { logical 'איי השלג' }
    #$82#$8C#$99#$84' '#$89#$89#$80,
    { logical 'אי הדרקון' }
    #$8F#$85#$97#$98#$83#$84' '#$89#$80,
    { logical 'אי המראה' }
    #$84#$80#$98#$8E#$84' '#$89#$80,
    { logical 'אי השנהב' }
    #$81#$84#$90#$99#$84' '#$89#$80,
    { logical 'הפאלאטין' }
    #$8F#$89#$88#$80#$8C#$80#$94#$84,
    '?');
  { GLOBAL: ISLE 2690:07be DetailLevel }
  DetailLevel: Byte = 3;
  { GLOBAL: ISLE 2690:07c0 eng_IslandFile }
  IslandFile: string[20] = 'earth.rsc';
  { GLOBAL: ISLE 2690:07d6 OrderNames }
  OrderNames: array[0..1, 0..11] of string[18] = (
    ('No order', 'Build', 'Work', 'Attack', 'Defend', 'Follow', 'Go', 'Go', 'Train', 'Pray', 'GoSettle',
      'Waitattack'),
    (
      { logical 'חופשי' }
      #$89#$99#$94#$85#$87,
      { logical 'בנה ' }
      ' '#$84#$90#$81,
      { logical 'עבוד' }
      #$83#$85#$81#$92,
      { logical 'התקף' }
      #$93#$97#$9A#$84,
      { logical 'הגן ' }
      ' '#$8F#$82#$84,
      { logical 'הכון' }
      #$8F#$85#$8B#$84,
      { logical 'נוע ' }
      ' '#$92#$85#$90,
      { logical 'נוע ' }
      ' '#$92#$85#$90,
      { logical 'עמדת ירי' }
      #$89#$98#$89' '#$9A#$83#$8E#$92,
      { logical 'התפלל' }
      #$8C#$8C#$94#$9A#$84,
      '?',
      { logical 'הכון' }
      #$8F#$85#$8B#$84));
  { GLOBAL: ISLE 2690:099e eng_IslandPos }
  IslandPos: array[0..9] of LongInt = (0, 3386, 8565, 14789, 22585, 30851, 39131, 46867, 55793, 65203);
  { GLOBAL: ISLE 2690:09c6 eng_VariantShades }
  VariantShades: array[0..4, 0..2] of Byte = (
    (142, 184, 226), (37, 44, 51), (127, 164, 201), (52, 88, 124), (19, 20, 21));

var
  { GLOBAL: ISLE 2690:2bc0 eng_Map }
  Map: TCells;
  { the count planes: for each cell, how many buildings keep a home (BuildCount) or another building (BlockCount)
    off it }
  { GLOBAL: ISLE 2690:4330 eng_BuildCount }
  BuildCount: PCells;
  { GLOBAL: ISLE 2690:4334 eng_BlockCount }
  BlockCount: PCells;
  { the top left corner of the view, in half tiles and in pixels }
  { GLOBAL: ISLE 2690:4338 ViewX }
  ViewX: Integer;
  { GLOBAL: ISLE 2690:433a ViewY }
  ViewY: Integer;
  { GLOBAL: ISLE 2690:433c eng_MapHeight }
  MapHeight: Integer;
  { GLOBAL: ISLE 2690:433e eng_MapWidth }
  MapWidth: Integer;
  { GLOBAL: ISLE 2690:4340 eng_MapCells }
  MapCells: Integer;
  { GLOBAL: ISLE 2690:4342 eng_Tiles }
  Tiles: array[0..255] of TTile;
  { GLOBAL: ISLE 2690:4642 eng_TileCount }
  TileCount: Byte;
  { GLOBAL: ISLE 2690:4644 eng_Images }
  Images: array[0..1007] of TImage;
  { GLOBAL: ISLE 2690:6da4 eng_Extra }
  Extra: array[0..95] of TImage;
  { GLOBAL: ISLE 2690:7164 Objects }
  Objects: array[0..500] of TObject;
  { GLOBAL: ISLE 2690:c780 Island }
  Island: Integer;
  { the object that was created last, and the last one in use }
  { GLOBAL: ISLE 2690:c782 Gac }
  Gac: Integer;
  { GLOBAL: ISLE 2690:c784 Acn }
  Acn: Integer;
  { the last image that LoadExtraImages loaded, or 0 }
  { GLOBAL: ISLE 2690:c786 eng_LastExtra }
  LastExtra: Integer;
  { GLOBAL: ISLE 2690:c788 GameSpeed }
  GameSpeed: ShortInt;
  { GLOBAL: ISLE 2690:c789 FastScrolls }
  FastScrolls: ShortInt;
  { GLOBAL: ISLE 2690:c78a Blink }
  Blink: Boolean;
  { GLOBAL: ISLE 2690:c78c Turn }
  Turn: Integer;
  { GLOBAL: ISLE 2690:c78e TurnMod24 }
  TurnMod24: Integer;
  { GLOBAL: ISLE 2690:c790 TurnMod4 }
  TurnMod4: Integer;
  { the clock at the end of the last wait }
  { GLOBAL: ISLE 2690:c792 eng_LastTick }
  LastTick: Integer;
  { GLOBAL: ISLE 2690:c794 Sides }
  Sides: array[0..1] of TSide;
  { GLOBAL: ISLE 2690:c7ec Plan }
  Plan: TPlan;
  { GLOBAL: ISLE 2690:c7fe Players }
  Players: array[0..1] of TPlayer;
  { the window of OpenWindow and UnrollWindow }
  { GLOBAL: ISLE 2690:c818 eng_WinX1 }
  WinX1: Integer;
  { GLOBAL: ISLE 2690:c81a eng_WinY1 }
  WinY1: Integer;
  { GLOBAL: ISLE 2690:c81c eng_WinX2 }
  WinX2: Integer;
  { GLOBAL: ISLE 2690:c81e eng_WinY2 }
  WinY2: Integer;
  { GLOBAL: ISLE 2690:c820 Dragons }
  Dragons: array[0..1] of TDragon;
  { GLOBAL: ISLE 2690:c860 eng_DataFile }
  DataFile: file;
  { 1 while the player has picked a unit, MarkedUnit, to send somewhere }
  { GLOBAL: ISLE 2690:c8e0 MarkKind }
  MarkKind: Byte;
  { GLOBAL: ISLE 2690:c8e2 MarkedUnit }
  MarkedUnit: Integer;
  { GLOBAL: ISLE 2690:c8e4 LineWidth }
  LineWidth: Integer;
  { GLOBAL: ISLE 2690:c8e6 eng_Font }
  Font: Integer;
  { where in the file the images came from that LoadExtraImages loaded, or -1 }
  { GLOBAL: ISLE 2690:c8e8 eng_ExtraPos }
  ExtraPos: LongInt;
  { the objects in the view, in the order in which DrawAll draws them }
  { GLOBAL: ISLE 2690:c8ec eng_DrawList }
  DrawList: array[1..500] of Integer;
  { GLOBAL: ISLE 2690:ccd4 eng_FontData }
  FontData: array[0..1] of PPixels;
  { GLOBAL: ISLE 2690:ccdc eng_FontWidth }
  FontWidth: array[0..1] of Integer;
  { GLOBAL: ISLE 2690:cce0 eng_FontHeight }
  FontHeight: array[0..1] of Integer;

function HeapFunc(Size: Word): Integer;
procedure DrawOnMap(X, Y: Integer; Image: TImage);
procedure DrawImage(X, Y: Integer; Image: TImage);
procedure DrawImageCentred(X, Y: Integer; Image: TImage);
procedure DrawOnScreen(X, Y: Integer; Image: TImage);
procedure DrawOnMapDir(X, Y: Integer; Image: TImage; Direction: ShortInt);
procedure WaitSpeed;
procedure WaitTwoTicks;
procedure WaitTick;
procedure SetSideColours(Side, Scheme: Integer);
procedure StartUp;
procedure Quit(Message: string; Dump: Boolean);
procedure GrowCrops;
procedure AnimateTiles(Left, Top: Integer);
procedure DrawObject(ObjNo: Integer);
procedure DrawAll;
procedure OpenWindow(X1, Y1, X2, Y2: Integer);
procedure UnrollWindow;
procedure RevealPage;
procedure DrawRoundBox(X, Y, Width, Height: Integer);
procedure DrawPanel(X, Y, Width, Height: Integer);
procedure DrawSmallMap(X, Y, ScaleX, ScaleY: Integer; Border: Boolean);
procedure IncArea(Counts: PCells; X, Y, Width, Height: Integer);
procedure AddBuildingArea(X, Y: Integer);
procedure RemoveBuildingArea(X, Y: Integer);
procedure AddHomeArea(X, Y: Integer);
procedure RemoveHomeArea(X, Y: Integer);
procedure LoadTiles(FileName: string; Position: LongInt);
procedure LoadIsland(IslandNo: Integer; Full: Boolean);
procedure ClearAreaMaps;
procedure RebuildAreaMaps;
procedure SaveLevelObjects;
procedure LoadLevelObjects;
procedure DrawBottomBar;
procedure ColourSide(SetNo: Integer; Colour: Byte);
procedure ColourDragon(SetNo, Skin1, Skin2, Skin3, Belly1, Belly2, Colour: Integer);
procedure ColourVariants;
procedure ShiftSideColours;
procedure LoadImages(FileName: string; Position: LongInt; First, Last: Integer; var Table);
procedure LoadExtraImages(Position: LongInt; Count: Integer);
procedure FreeExtraImages;
procedure OpenFile(var F: file; FileName: string);
procedure LoadFont(FileName: string; FontNo: Byte);
procedure DrawText(X, Y: Integer; Text: string);
procedure DrawTextAligned(X, Y: Integer; Text: string; Align: Byte);
procedure EditString(X, Y, FieldLen: Integer; var Text: TEditText);
procedure WaitKey(Rounds: Integer);
procedure WaitKeyOrClick;

implementation

uses Dos, Crt, Kbd, Mouse, Sound, Lang, Unit4, Vga;

const
  { two more scan codes }
  SC_BACKSPACE = 14; SC_DELETE = 83;

  FIRST_FLAG = 292;         { of side 0: four pictures of a waving flag }
  DRAGON_IMAGES = 26;       { in Extra: images of one dragon }
  FIRST_DRAGON_IMAGE = 13;  { of dragon 0; dragon 1 follows, then the templates }
  FIRST_LOADED = 90;        { in Extra: the first of the images that are loaded when they are needed }
  MAP_BYTES = 6000;
  GRASS = 2;                { a tile }
  FIRST_CROP = $CC;         { a tile; it and all that follow are crops }

type
  TImages = array[0..1007] of TImage;

{ The heap error function: ends the program when memory runs out. }
{ FUNCTION: ISLE 1f50:000e eng_HeapFunc }
function HeapFunc(Size: Word): Integer;
begin
  { The result is never set. TP also calls HeapError with size 0 after each allocation, and ignores the result. }
  if Size <> 0 then
    { logical 'טעות' }
    Quit('Error #1 '#$9A#$85#$92#$88, False);
end;

{ Draws an image at a map position, clipped to the 320 by 192 map window. }
{ FUNCTION: ISLE 1f50:0037 eng_DrawOnMap }
procedure DrawOnMap(X, Y: Integer; Image: TImage);
var
  CutTop, CutBottom, CutRight, CutLeft: Integer;
begin
  X := X - ViewX * 8 + Image.Dx;
  Y := Y - ViewY + Image.Dy;

  if (X > 319) or (X + Image.W - 1 < 0) or (Y > 191) or (Y + Image.H - 1 < 0) then
    Exit;

  if (X >= 0) and (Y >= 0) and (X + Image.W - 1 <= 319) and (Y + Image.H - 1 < 192) then
    DrawSprite(X, Y, Image.W div 4, Image.H, Image.Data)
  else
  begin
    if X < 0 then
      CutLeft := -X
    else
      CutLeft := 0;

    if X + Image.W - 1 > 319 then
      CutRight := X + Image.W - 320
    else
      CutRight := 0;

    { Y is set to 0 before the bottom is looked at, so an image that starts above the window and is taller than it
      loses too much at the bottom }
    if Y < 0 then
    begin
      CutTop := -Y;
      Y := 0;
    end
    else
      CutTop := 0;

    if Y + Image.H - 1 > 191 then
      CutBottom := Y + Image.H - 192
    else
      CutBottom := 0;

    DrawSpriteClipped(X, Y, Image.W div 4, Image.H, CutTop, CutBottom, CutLeft, CutRight, Image.Data);
  end;
end;

{ Draws an image at a screen position, without clipping and without the image's own offset. }
{ FUNCTION: ISLE 1f50:0192 eng_DrawImage }
procedure DrawImage(X, Y: Integer; Image: TImage);
begin
  DrawSprite(X, Y, Image.W div 4, Image.H, Image.Data);
end;

{ As DrawImage, with X in the middle of the image. }
{ FUNCTION: ISLE 1f50:01d8 eng_DrawImageCentred }
procedure DrawImageCentred(X, Y: Integer; Image: TImage);
begin
  DrawSprite(X - Image.W div 2, Y, Image.W div 4, Image.H, Image.Data);
end;

{ As DrawOnMap, but at a screen position and clipped to the whole screen, 320 by 240. }
{ FUNCTION: ISLE 1f50:022c eng_DrawOnScreen }
procedure DrawOnScreen(X, Y: Integer; Image: TImage);
var
  CutTop, CutBottom, CutRight, CutLeft: Integer;
begin
  X := X + Image.Dx;
  Y := Y + Image.Dy;

  if (X > 319) or (X + Image.W - 1 < 0) or (Y > 239) or (Y + Image.H - 1 < 0) then
    Exit;

  if (X >= 0) and (Y >= 0) and (X + Image.W - 1 <= 319) and (Y + Image.H - 1 < 240) then
    DrawSprite(X, Y, Image.W div 4, Image.H, Image.Data)
  else
  begin
    if X < 0 then
      CutLeft := -X
    else
      CutLeft := 0;

    if X + Image.W - 1 > 319 then
      CutRight := X + Image.W - 320
    else
      CutRight := 0;

    if Y < 0 then
    begin
      CutTop := -Y;
      Y := 0;
    end
    else
      CutTop := 0;

    if Y + Image.H - 1 > 239 then
      CutBottom := Y + Image.H - 240
    else
      CutBottom := 0;

    DrawSpriteClipped(X, Y, Image.W div 4, Image.H, CutTop, CutBottom, CutLeft, CutRight, Image.Data);
  end;
end;

{ As DrawImage, mirrored left to right. }
{ FUNCTION: ISLE 1f50:0370 eng_DrawImageFlipped }
procedure DrawImageFlipped(X, Y: Integer; Image: TImage);
begin
  DrawSpriteFlipped(X, Y, Image.W div 4, Image.H, Image.Data);
end;

{ As DrawOnMap, mirrored when Direction is negative. The image's own offset is not mirrored. }
{ FUNCTION: ISLE 1f50:03b6 eng_DrawOnMapDir }
procedure DrawOnMapDir(X, Y: Integer; Image: TImage; Direction: ShortInt);
var
  CutTop, CutBottom, CutRight, CutLeft: Integer;
begin
  if Direction >= 0 then
    DrawOnMap(X, Y, Image)
  else
  begin
    X := X - ViewX * 8 + Image.Dx;
    Y := Y - ViewY + Image.Dy;

    if (X > 319) or (X + Image.W - 1 < 0) or (Y > 191) or (Y + Image.H - 1 < 0) then
      Exit;

    if (X >= 0) and (Y >= 0) and (X + Image.W - 1 <= 319) and (Y + Image.H - 1 < 192) then
      DrawSpriteFlipped(X, Y, Image.W div 4, Image.H, Image.Data)
    else
    begin
      if X < 0 then
        CutLeft := -X
      else
        CutLeft := 0;

      if X + Image.W > 320 then
        CutRight := X + Image.W - 320
      else
        CutRight := 0;

      if Y < 0 then
      begin
        CutTop := -Y;
        Y := 0;
      end
      else
        CutTop := 0;

      if Y + Image.H - 1 > 191 then
        CutBottom := Y + Image.H - 192
      else
        CutBottom := 0;

      DrawSpriteMirrored(X, Y, Image.W div 4, Image.H, CutTop, CutBottom, CutLeft, CutRight, Image.Data);
    end;
  end;
end;

{ Holds the game to the speed the player chose: waits until GameSpeed + 1 clock ticks have passed since the last
  wait. Only the low byte of the BIOS tick count is used, so the wait during which it wraps ends early. }
{ FUNCTION: ISLE 1f50:0528 eng_WaitSpeed }
procedure WaitSpeed;
begin
  while Abs(Mem[$40:$6C] - LastTick) < GameSpeed + 1 do;

  LastTick := Mem[$40:$6C];
end;

{ Waits until two clock ticks have passed since the last wait. }
{ FUNCTION: ISLE 1f50:0567 eng_WaitTwoTicks }
procedure WaitTwoTicks;
begin
  while Abs(Mem[$40:$6C] - LastTick) < 2 do;

  LastTick := Mem[$40:$6C];
end;

{ Waits until the clock has ticked since the last wait. }
{ FUNCTION: ISLE 1f50:05a0 eng_WaitTick }
procedure WaitTick;
begin
  while Abs(Mem[$40:$6C] - LastTick) < 1 do;

  LastTick := Mem[$40:$6C];
end;

{ Sets the four palette entries of a side to one of five colour schemes. }
{ FUNCTION: ISLE 1f50:05d9 eng_SetSideColours }
procedure SetSideColours(Side, Scheme: Integer);
var
  First: Integer;
begin
  First := SideColour[Side];

  { the green of 26 in schemes 2 and 4 breaks the steps of 7, but it is what the game has }
  case Scheme of
    0:
      begin
        SetColour(First, 63, 43, 33);
        SetColour(First + 1, 56, 36, 26);
        SetColour(First + 2, 49, 29, 19);
        SetColour(First + 3, 42, 22, 12);
      end;

    1:
      begin
        SetColour(First, 43, 23, 13);
        SetColour(First + 1, 36, 16, 6);
        SetColour(First + 2, 29, 9, 0);
        SetColour(First + 3, 22, 2, 0);
      end;

    2:
      begin
        SetColour(First, 63, 23, 13);
        SetColour(First + 1, 56, 26, 6);
        SetColour(First + 2, 49, 9, 0);
        SetColour(First + 3, 42, 2, 0);
      end;

    3:
      begin
        SetColour(First, 63, 50, 0);
        SetColour(First + 1, 56, 44, 0);
        SetColour(First + 2, 47, 37, 0);
        SetColour(First + 3, 38, 30, 0);
      end;

    4:
      begin
        SetColour(First, 13, 23, 63);
        SetColour(First + 1, 6, 26, 56);
        SetColour(First + 2, 0, 9, 49);
        SetColour(First + 3, 0, 2, 42);
      end;
  end;
end;

{ Starts the video mode, the keyboard, the mouse and the sound, and loads the music and the font. The language and
  the sound device are in SETUP.DAT, which SETUP.EXE writes. }
{ FUNCTION: ISLE 1f50:07c5 eng_StartUp }
procedure StartUp;
var
  Unused: string;
  F: file;

  Setup: record
    Hebrew: Boolean;
    Sound: Byte;  { 1 AdLib, 2 PC speaker, 3 none }
  end;
begin
  Setup.Hebrew := True;
  Silent := True;
  Device := DEVICE_NONE;

  HeapError := @HeapFunc;
  Randomize;
  InitModeX;
  Install;
  Detect;

  OpenFile(F, 'setup.dat');
  BlockRead(F, Setup, 2);
  Close(F);

  if Setup.Hebrew then
    SetLanguage(1)
  else
    SetLanguage(0);

  if Setup.Sound = 1 then
    Device := DEVICE_ADLIB
  else
    Device := DEVICE_SPEAKER;

  Silent := Setup.Sound = 3;
  ResetAdLib;
  InitSound;

  if Device = DEVICE_ADLIB then
    LoadSong(0, 'music.mbk', 0);

  ClearPages(0);
  SetGamePalette;
  LastTick := 0;
  DrawPageNo := 0;

  FillChar(Images, SizeOf(Images), 0);
  GetMem(BuildCount, MAP_BYTES);
  GetMem(BlockCount, MAP_BYTES);
  LoadFont('gsmall.fnt', 0);
  Font := 0;
end;

{ Ends the program with a message, in text mode. With Dump it also prints the number of objects and some data on the
  one that was created last. }
{ FUNCTION: ISLE 1f50:0915 eng_Quit }
procedure Quit(Message: string; Dump: Boolean);
begin
  TextMode;
  WriteLn(Message);

  if Dump then
  begin
    WriteLn('acn:', Acn);
    WriteLn('gac:', Gac);

    if (Gac >= 1) and (Gac <= Acn) then
    begin
      WriteLn(' ci:', Objects[Gac].Ci);
      WriteLn(' ii:', Objects[Gac].Ii);
      WriteLn(' x,y:', Objects[Gac].X, ' ', Objects[Gac].Y);
    end;
  end;

  Remove;
  StopMusic;
  CloseSound;
  Halt;
end;

{ Lets the crops grow. Each call visits every 64th cell of the map, from a random one on. Each of the three crops
  has four tiles, and growth stops at the last, the ripe one. The tile after it is the reaped field, which turns into
  grass. }
{ FUNCTION: ISLE 1f50:0aa8 eng_GrowCrops }
procedure GrowCrops;
var
  Tile, Cell, Cells: Integer;
begin
  Cell := Random(64);
  Cells := MapWidth * MapHeight;

  while Cell < Cells do
  begin
    Tile := Map[Cell];

    if Tile = $D0 then
      Map[Cell] := GRASS
    else if Tile = $D5 then
      Map[Cell] := GRASS
    else if Tile = $DA then
      Map[Cell] := GRASS
    else if (Tile >= FIRST_CROP) and (Tile < $DA) and (Tile <> $CF) and (Tile <> $D4) and (Tile <> $D9) then
      Inc(Map[Cell]);

    Inc(Cell, 64);
  end;
end;

{ Moves the animated tiles in the map window on by one step every second turn. }
{ FUNCTION: ISLE 1f50:0b47 eng_AnimateTiles }
procedure AnimateTiles(Left, Top: Integer);
var
  Col, Row, Cell, Tile, LastCol, LastRow: Integer;
begin
  if Left + 20 < MapWidth then
    LastCol := Left + 20
  else
    LastCol := Left + 19;

  if Top + 12 < MapHeight then
    LastRow := Top + 12
  else
    LastRow := Top + 11;

  for Col := Left to LastCol do
    for Row := Top to LastRow do
    begin
      Cell := Col * MapHeight + Row;
      Tile := Map[Cell];

      if Tiles[Tile].Len > 0 then
        Map[Cell] := Tiles[Tile].First + Turn div 2 mod Tiles[Tile].Len;
    end;
end;

{ Draws one object of the map. A building also gets its owner's flag and, when it is damaged, cracks; a ship gets
  three flags. }
{ FUNCTION: ISLE 1f50:0c4c eng_DrawObject }
procedure DrawObject(ObjNo: Integer);
var
  X, Y, ImageNo: Integer;
  Unused: Integer;
  Obj: PObject;
  ImageText, ObjectText: string;
  Kind: ShortInt;
begin
  Obj := @Objects[ObjNo];
  Kind := Obj^.Kind;

  { it is inside a building }
  if Obj^.Order = ORDER_TRAIN then
    Exit;

  ImageNo := Obj^.Ci + Obj^.Ii;

  if (ImageNo < 0) or (ImageNo > 1007) then
  begin
    { the two texts are not used in the message }
    Str(ImageNo, ImageText);
    Str(ObjNo, ObjectText);
    { logical 'טעות' }
    Quit('Error #4 '#$9A#$85#$92#$88, True);
  end;

  X := Obj^.X;

  { a unit that fights is drawn a little to the side }
  if (Kind <= KIND_SPY) and (Kind >= KIND_PEASANT) then
    if Obj^.Mode = MODE_FIGHTING then
    begin
      if Obj^.Facing < 0 then
        Inc(X, 6)
      else
        Dec(X, 4);
    end
    else if Obj^.Mode = MODE_STRIKING then
      if Obj^.Facing < 0 then
        Inc(X, 10)
      else
        Dec(X, 10);

  if (Kind = KIND_FIRE_BALL) or (Kind = KIND_PARTICLE) then
    Y := Obj^.Y - Obj^.Height
  else
    Y := Obj^.Y;

  { a unit under the group command flashes, and so does the marked one, faster }
  if (TurnMod4 = 0) and (Kind >= KIND_PEASANT) and (Kind <= KIND_SPY) and (Obj^.Resident = -1)
    or Blink and (MarkKind = 1) and (MarkedUnit = ObjNo) then
    Inc(ImageNo, 2 * SIDE_IMAGES);

  DrawOnMapDir(X, Y, Images[ImageNo], Obj^.Facing);

  if Kind >= KIND_HOME then
    DrawOnMap(FlagPos[Kind, 0] + X, FlagPos[Kind, 1] + Y, Images[Obj^.Owner * SIDE_IMAGES + FIRST_FLAG + TurnMod4]);

  { cracks, large or small }
  if (Kind >= KIND_MONASTERY) and (Kind <> KIND_STATUE) and (Kind <= KIND_WIND_MILL) then
    if Obj^.Hp < 20 then
      DrawOnMap(X, Y, Images[16])
    else if Obj^.Hp < 40 then
      DrawOnMap(X, Y, Images[22]);

  if Kind = KIND_SHIP then
    if Obj^.Mode <> MODE_SHIP_REAR then
    begin
      ImageNo := Obj^.Owner * SIDE_IMAGES + FIRST_FLAG + Turn mod 4;

      if Obj^.Facing < 0 then
      begin
        DrawOnMap(X + 22 + 11, Y - 22, Images[ImageNo]);
        DrawOnMap(X + 9 + 11, Y - 16, Images[ImageNo]);
        DrawOnMap(X + 35 + 11, Y - 10, Images[ImageNo]);
      end
      else
      begin
        DrawOnMap(X + 22, Y - 22, Images[ImageNo]);
        DrawOnMap(X + 9, Y - 10, Images[ImageNo]);
        DrawOnMap(X + 35, Y - 16, Images[ImageNo]);
      end;
    end;
end;

{ Draws everything that stands on the map window: the shadows of the dragons, then the objects from the farthest to
  the nearest, then the dragons. }
procedure DrawAll;
var
  Count, MinX, MaxX, MaxY, I, J: Integer;
  Unused1, Unused2: Integer;
  Obj: PObject;

  { where the parts of the two dragons are; part 1 is the head }
  Parts: array[0..1, 1..8] of record
    X, Y: Integer;
  end;

  Visible: array[0..1] of Boolean;
  TrailDir: array[0..1] of ShortInt;  { more than 0: the body trails downwards on the screen }

  { Sorts part of the draw list by the y of the objects (quicksort). }
  { FUNCTION: ISLE 1f50:0f6b SortByY }
  procedure SortByY(Lo, Hi: Integer);
  var
    I, J, Pivot, Swap: Integer;
  begin
    Pivot := Objects[DrawList[Lo]].Y;
    I := Lo + 1;
    J := Hi;

    while I <= J do
    begin
      while (I <= J) and (Objects[DrawList[I]].Y <= Pivot) do
        Inc(I);

      while (J >= I) and (Objects[DrawList[J]].Y > Pivot) do
        Dec(J);

      if I < J then
      begin
        Swap := DrawList[I];
        DrawList[I] := DrawList[J];
        DrawList[J] := Swap;
      end;
    end;

    Swap := DrawList[J];
    DrawList[J] := DrawList[Lo];
    DrawList[Lo] := Swap;

    if J - 1 > Lo then
      SortByY(Lo, J - 1);

    if J + 1 < Hi then
      SortByY(J + 1, Hi);
  end;

  { Works out where the parts of a dragon are. Each part lies behind the one before it, opposite to the direction in
    which the dragon flew at that time. }
  { FUNCTION: ISLE 1f50:1081 LayOutDragon }
  procedure LayOutDragon(DragonNo: Integer);
  var
    Dx, Dy, X, Y, I, Pos: Integer;
  begin
    X := Dragons[DragonNo].X;
    Y := Dragons[DragonNo].Y;
    Parts[DragonNo, 1].X := X;
    Parts[DragonNo, 1].Y := Y;

    Pos := Dragons[DragonNo].TrailPos;
    TrailDir[DragonNo] := -TrailStep[(Dragons[DragonNo].Trail[Pos] + 2) mod 8];

    for I := 1 to DetailLevel + 1 do
    begin
      Dx := -TrailStep[Dragons[DragonNo].Trail[Pos]];
      Dy := -TrailStep[(Dragons[DragonNo].Trail[Pos] + 2) mod 8];

      if Pos = 0 then
        Pos := 7
      else
        Dec(Pos);

      X := 2 * Dx + X;
      Y := Y + Dy;
      Parts[DragonNo, I + 1].X := X;
      Parts[DragonNo, I + 1].Y := Y;
    end;

    { the tip of the tail is only half as far away }
    Dx := -TrailStep[Dragons[DragonNo].Trail[Pos]];
    Dy := -TrailStep[(Dragons[DragonNo].Trail[Pos] + 2) mod 8];
    X := X + Dx;
    Y := Dy div 2 + Y;
    Parts[DragonNo, DetailLevel + 3].X := X;
    Parts[DragonNo, DetailLevel + 3].Y := Y;
  end;

  { Draws a dragon, its parts raised by the height of the flight and by a wave that runs along the body. The parts
    that are nearer are drawn last. The rider's actions are seen only when that is the head. }
  { FUNCTION: ISLE 1f50:128a DrawDragon }
  procedure DrawDragon(DragonNo: Integer);
  var
    Phase, Height, I, First, Action: Integer;
  begin
    if Visible[DragonNo] then
    begin
      Height := Dragons[DragonNo].Height;
      Phase := Dragons[DragonNo].Phase;
      First := DragonNo * DRAGON_IMAGES + FIRST_DRAGON_IMAGE;

      if TrailDir[DragonNo] > 0 then
      begin
        DrawOnMap(Parts[DragonNo, 1].X, Parts[DragonNo, 1].Y - Height - BobTab[Phase],
          Extra[First + Dragons[DragonNo].Trail[Dragons[DragonNo].TrailPos]]);

        for I := 1 to DetailLevel do
          DrawOnMap(Parts[DragonNo, I + 1].X,
            Parts[DragonNo, I + 1].Y - Height - BobTab[(Phase + 18 - I * 2) mod 18], Extra[First + 20]);

        I := DetailLevel + 1;
        DrawOnMap(Parts[DragonNo, I + 1].X,
          Parts[DragonNo, I + 1].Y - Height - BobTab[(Phase + 18 - I * 2) mod 18], Extra[First + 21]);

        Inc(I);
        DrawOnMap(Parts[DragonNo, I + 1].X,
          Parts[DragonNo, I + 1].Y - Height - BobTab[(Phase + 18 - I * 2) mod 18], Extra[First + 22]);
      end
      else
      begin
        I := DetailLevel + 2;
        DrawOnMap(Parts[DragonNo, I + 1].X,
          Parts[DragonNo, I + 1].Y - Height - BobTab[(Phase + 18 - I * 2) mod 18], Extra[First + 22]);

        Dec(I);
        DrawOnMap(Parts[DragonNo, I + 1].X,
          Parts[DragonNo, I + 1].Y - Height - BobTab[(Phase + 18 - I * 2) mod 18], Extra[First + 21]);

        for I := DetailLevel downto 1 do
          DrawOnMap(Parts[DragonNo, I + 1].X,
            Parts[DragonNo, I + 1].Y - Height - BobTab[(Phase + 18 - I * 2) mod 18], Extra[First + 20]);

        if Dragons[DragonNo].Counter > 0 then
        begin
          Action := First + 7 + Dragons[DragonNo].Counter;
          DrawOnMapDir(Parts[DragonNo, 1].X, Parts[DragonNo, 1].Y - Height - BobTab[Phase], Extra[Action],
            Dragons[DragonNo].Facing);
        end
        else
          DrawOnMap(Parts[DragonNo, 1].X, Parts[DragonNo, 1].Y - Height - BobTab[Phase],
            Extra[First + Dragons[DragonNo].Trail[Dragons[DragonNo].TrailPos]]);
      end;
    end;
  end;

{ FUNCTION: ISLE 1f50:1736 eng_DrawAll }
begin
  for I := 0 to 1 do
  begin
    Visible[I] := not ((Dragons[I].X < ViewX * 8 - 32) or (Dragons[I].X > ViewX * 8 + 320 + 32)
      or (Dragons[I].Y < ViewY - 64) or (Dragons[I].Y > ViewY + 192 + 64));

    if Visible[I] then
    begin
      LayOutDragon(I);

      for J := 1 to DetailLevel + 3 do
        DrawOnMap(Parts[I, J].X, Parts[I, J].Y, Extra[12]);
    end;
  end;

  Count := 0;
  Obj := @Objects[1];
  I := 1;
  MinX := ViewX * 8 - 32;
  MaxX := MinX + 320 + 32 + 32;
  MaxY := ViewY + 192 + 32;

  while I <= Acn do
  begin
    if (Obj^.Kind > KIND_FREE) and (Obj^.X >= MinX) and (Obj^.Y >= ViewY) and (Obj^.X <= MaxX)
      and (Obj^.Y <= MaxY) then
    begin
      Inc(Count);
      DrawList[Count] := I;
    end;

    Inc(I);
    Inc(Word(Obj), SizeOf(TObject));
  end;

  if Count > 1 then
    SortByY(1, Count);

  for I := 1 to Count do
    DrawObject(DrawList[I]);

  if Dragons[0].Y < Dragons[1].Y then
  begin
    DrawDragon(0);
    DrawDragon(1);
  end
  else
  begin
    DrawDragon(1);
    DrawDragon(0);
  end;
end;

{ Draws an empty window with ragged sides on the page that is not shown. UnrollWindow then shows it. }
{ FUNCTION: ISLE 1f50:192f eng_OpenWindow }
procedure OpenWindow(X1, Y1, X2, Y2: Integer);
var
  Y, Odd, ImageNo: Integer;
begin
  SetDrawPage(1 - ShownPageNo);
  FillRect(X1, Y1, X2 + 4, Y2, $2D);

  WinX1 := X1;
  WinY1 := Y1;
  WinY2 := Y2;
  WinX2 := X2;

  Odd := 0;
  Y := Y1;

  while Y < Y2 do
  begin
    if Random(3) = 0 then
      ImageNo := Odd + 4 + 2
    else
      ImageNo := Odd + 4;

    DrawSprite(X1 - 8, Y, 2, 16, Images[ImageNo].Data);

    if Random(3) = 0 then
      ImageNo := Odd + 4 + 2
    else
      ImageNo := Odd + 4;

    DrawSpriteFlipped(X2 + 1, Y, 2, 16, Images[ImageNo].Data);
    Odd := 1 - Odd;
    Inc(Y, 16);
  end;
end;

{ Shows the window that OpenWindow drew: a scroll that unrolls from its middle line. }
{ FUNCTION: ISLE 1f50:1a39 eng_UnrollWindow }
procedure UnrollWindow;
var
  Half, X, Odd, Top, Height: Integer;
begin
  SetDrawPage(ShownPageNo);
  Height := WinY2 - WinY1 + 1;
  Odd := 0;
  Half := 0;

  if FastScrolls <> 0 then
    Half := Height div 2 - 12;

  while Height div 2 > Half do
  begin
    Inc(Half, 6);

    if Height div 2 < Half then
      Half := Height div 2;

    Top := Height div 2 + WinY1 - Half;
    CopyRect(1 - DrawPageNo, DrawPageNo, WinX1 div 4 - 3, Top, (WinX2 - WinX1 + 1) div 4 + 7, Half * 2);

    DrawImage(WinX1 - 8 - 2, Top - 18, Images[Odd + 8]);
    DrawImageFlipped(WinX2 - 9, Top - 18, Images[Odd + 8]);
    DrawImage(WinX1 - 8 - 2, Half * 2 + Top - 1, Images[Odd + 12]);
    DrawImageFlipped(WinX2 - 9, Half * 2 + Top - 1, Images[Odd + 12]);

    X := WinX1 - 8 - 2 + 20;

    while WinX2 - 9 > X do
    begin
      DrawImage(X, Top - 16, Images[Odd + 10]);
      DrawImage(X, Half * 2 + Top + 1, Images[Odd + 10]);
      Inc(X, 16);
    end;

    Odd := 1 - Odd;
  end;
end;

{ Shows the other page in 80 columns, each of which runs up the screen at its own speed. }
{ FUNCTION: ISLE 1f50:1c0b eng_RevealPage }
procedure RevealPage;
var
  Speeds, Bottoms: array[0..79] of Integer;  { in quarters of a row }
  Height, Y, Col: Integer;
  Done: Boolean;
begin
  for Col := 0 to 79 do
  begin
    Bottoms[Col] := 960;
    Speeds[Col] := Random(6) + 4;
  end;

  repeat
    Done := True;

    for Col := 0 to 79 do
      if Bottoms[Col] > 0 then
      begin
        Done := False;
        Y := Bottoms[Col] - Speeds[Col];

        if Y < 0 then
          Y := 0;

        Height := Speeds[Col];

        if Height mod 4 <> 0 then
          Inc(Height, 4);

        CopyRect(1 - DrawPageNo, DrawPageNo, Col, Y div 4, 1, Height div 4);
        Bottoms[Col] := Bottoms[Col] - Speeds[Col];
      end;
  until Done;
end;

{ Draws a filled box with a border, without its four corner pixels. }
{ FUNCTION: ISLE 1f50:1d25 eng_DrawRoundBox }
procedure DrawRoundBox(X, Y, Width, Height: Integer);
begin
  FillRect(X, Y + 1, X + Width - 1, Y + Height - 2, $F7);
  FillRect(X + 1, Y, X + Width - 2, Y + Height - 1, $F7);
  FillRect(X + 1, Y + 1, X + Width - 2, Y + Height - 2, $F6);
end;

{ Draws a filled panel with a border of two shades. }
{ FUNCTION: ISLE 1f50:1d99 eng_DrawPanel }
procedure DrawPanel(X, Y, Width, Height: Integer);
begin
  FillRect(X, Y, X + Width - 1, Y + Height - 1, $22);
  FillRect(X + 1, Y + 1, X + Width - 2, Y + Height - 2, $28);
  FillRect(X + 2, Y + 2, X + Width - 3, Y + Height - 3, $2E);
end;

{ Draws the small map with its centre at (X, Y): ScaleX by ScaleY pixels for each cell, and one pixel for each unit
  and each building. Battering rams, spies and building sites are not shown. }
{ FUNCTION: ISLE 1f50:1e11 eng_DrawSmallMap }
procedure DrawSmallMap(X, Y, ScaleX, ScaleY: Integer; Border: Boolean);
var
  I, J, Tile, Colour: Integer;
begin
  X := X - MapWidth * ScaleX div 2;
  Y := Y - MapHeight * ScaleY div 2;

  if Border then
    DrawRoundBox(X - 2, Y - 2, MapWidth * ScaleX + 4, MapHeight * ScaleY + 4);

  for I := 0 to MapWidth - 1 do
    for J := 0 to MapHeight - 1 do
    begin
      Tile := Map[I * MapHeight + J];

      case Tile of
        0, 1, 6..$17:
          Colour := $C4;

        2..5, FIRST_CROP..$FF:
          Colour := $22;

        $18..$1B:
          Colour := $E2;

        $1C..$3B:
          Colour := $6A;

        $3C..$4B, $70..$77:
          Colour := $BE;

        $4C..$5D:
          Colour := $DC;

        $5E..$66:
          Colour := $27;

        $67..$6F:
          Colour := $26;

        $78..$81:
          if Random(2) = 0 then
            Colour := $FA
          else
            Colour := $FB;

        $82..$89:
          Colour := $CB;

        $8A..$99, $BA..$CB:
          Colour := $38;

        $9A..$B9:
          Colour := $D2;
      end;

      FillRect(I * ScaleX + X, J * ScaleY + Y, I * ScaleX + ScaleX - 1 + X, J * ScaleY + ScaleY - 1 + Y, Colour);
    end;

  for I := 1 to Acn do
    if (Objects[I].Kind >= KIND_PEASANT) and (Objects[I].Kind <= KIND_ELEPHANT) then
      PutPixel(Objects[I].X * ScaleX div 16 + X, Objects[I].Y * ScaleY div 16 + Y,
        ColourShades[Players[Objects[I].Owner].Colour, 0])
    else if Objects[I].Kind >= KIND_HOME then
      PutPixel(Objects[I].X * ScaleX div 16 + X, Objects[I].Y * ScaleY div 16 + Y,
        ColourShades[Players[Objects[I].Owner].Colour, 1]);
end;

{ Adds 1 to each cell of a rectangle in one of the two count planes. The clipping has three mistakes, which the game
  has: a negative X or Y makes the rectangle smaller but does not move it, the height is clipped with the width of
  the map, and a rectangle that begins on the map may run over its far edge. }
{ FUNCTION: ISLE 1f50:2131 eng_IncArea }
procedure IncArea(Counts: PCells; X, Y, Width, Height: Integer);
var
  Cell: ^Byte;
  Rows: Integer;
begin
  Cell := @Counts^[X * MapHeight + Y];

  if X < 0 then
  begin
    Width := Width + X;
    X := 0;
  end;

  if Y < 0 then
  begin
    Height := Height + Y;
    Y := 0;
  end;

  if X >= MapWidth then
  begin
    Width := Width - X + MapWidth - 1;
    X := MapWidth - 1;
  end;

  if Y >= MapHeight then
  begin
    Height := Height - Y + MapWidth - 1;
    Y := MapHeight - 1;
  end;

  while Width > 0 do
  begin
    Rows := Height;
    Dec(Width);

    while Rows > 0 do
    begin
      Dec(Rows);
      Inc(Cell^);
      Inc(Word(Cell));
    end;

    Inc(Word(Cell), MapHeight - Height);
  end;
end;

{ Takes 1 from each cell of a rectangle in one of the two count planes, without any clipping. }
{ FUNCTION: ISLE 1f50:21f0 eng_DecArea }
procedure DecArea(Counts: PCells; X, Y, Width, Height: Integer);
var
  Cell: ^Byte;
  Rows: Integer;
begin
  Cell := @Counts^[X * MapHeight + Y];

  while Width > 0 do
  begin
    Rows := Height;
    Dec(Width);

    while Rows > 0 do
    begin
      Dec(Rows);
      Dec(Cell^);
      Inc(Word(Cell));
    end;

    Inc(Word(Cell), MapHeight - Height);
  end;
end;

{ Turns the crops in a rectangle of the map into grass. }
{ FUNCTION: ISLE 1f50:224b eng_ClearGrowth }
procedure ClearGrowth(X, Y, Width, Height: Integer);
var
  Cell: ^Byte;
  Rows: Integer;
begin
  Cell := @Map[X * MapHeight + Y];

  while Width > 0 do
  begin
    Rows := Height;
    Dec(Width);

    while Rows > 0 do
    begin
      Dec(Rows);

      if Cell^ >= FIRST_CROP then
        Cell^ := GRASS;

      Inc(Word(Cell));
    end;

    Inc(Word(Cell), MapHeight - Height);
  end;
end;

{ Marks the 3 by 3 cells round a building as taken. }
{ FUNCTION: ISLE 1f50:22af eng_AddBuildingArea }
procedure AddBuildingArea(X, Y: Integer);
begin
  X := X div 16 - 1;
  Y := Y div 16 - 1;
  IncArea(BlockCount, X, Y, 3, 3);
  IncArea(BuildCount, X, Y, 3, 3);
  ClearGrowth(X, Y, 3, 3);
end;

{ Undoes AddBuildingArea, but for the crops. }
{ FUNCTION: ISLE 1f50:231c eng_RemoveBuildingArea }
procedure RemoveBuildingArea(X, Y: Integer);
begin
  X := X div 16 - 1;
  Y := Y div 16 - 1;
  DecArea(BlockCount, X, Y, 3, 3);
  DecArea(BuildCount, X, Y, 3, 3);
end;

{ As AddBuildingArea, for a peasant's home: no other home may stand in the 9 by 7 cells round it. }
{ FUNCTION: ISLE 1f50:2376 eng_AddHomeArea }
procedure AddHomeArea(X, Y: Integer);
begin
  X := X div 16;
  Y := Y div 16;
  IncArea(BlockCount, X - 1, Y - 1, 3, 3);
  ClearGrowth(X - 1, Y - 1, 3, 3);
  IncArea(BuildCount, X - 4, Y - 3, 9, 7);
end;

{ Undoes AddHomeArea, but for the crops. }
{ FUNCTION: ISLE 1f50:23f1 eng_RemoveHomeArea }
procedure RemoveHomeArea(X, Y: Integer);
begin
  X := X div 16;
  Y := Y div 16;
  DecArea(BlockCount, X - 1, Y - 1, 3, 3);
  DecArea(BuildCount, X - 4, Y - 3, 9, 7);
end;

{ Loads the map tiles into video memory, and the table that describes them. }
{ FUNCTION: ISLE 1f50:2455 eng_LoadTiles }
procedure LoadTiles(FileName: string; Position: LongInt);
var
  Pixels: array[0..255] of Byte;
  TileNo: Byte;
begin
  OpenFile(DataFile, FileName);
  Seek(DataFile, Position);
  BlockRead(DataFile, TileCount, 1);

  for TileNo := 1 to TileCount do
  begin
    BlockRead(DataFile, Pixels, 256);
    LoadTile(Pixels[0], TileNo - 1);
  end;

  BlockRead(DataFile, Tiles, TileCount * SizeOf(TTile));
  SetMapSkip;
  Close(DataFile);
end;

{ Loads the map of an island, counted from 0; with Full also its objects and the data of the two sides. }
{ FUNCTION: ISLE 1f50:2549 eng_LoadIsland }
procedure LoadIsland(IslandNo: Integer; Full: Boolean);
var
  F: file;
  Unused: Integer;
begin
  OpenFile(F, IslandFile);
  Seek(F, IslandPos[IslandNo]);
  BlockRead(F, MapWidth, 2);
  BlockRead(F, MapHeight, 2);
  MapCells := MapWidth * MapHeight;
  BlockRead(F, Map, MapCells);

  if Full then
  begin
    BlockRead(F, Acn, 2);
    BlockRead(F, Objects[1], Acn * SizeOf(TObject));
    BlockRead(F, Sides, SizeOf(Sides));
  end;

  Close(F);
end;

{ Clears the two count planes. }
{ FUNCTION: ISLE 1f50:2655 eng_ClearAreaMaps }
procedure ClearAreaMaps;
begin
  FillChar(BuildCount^, MAP_BYTES, 0);
  FillChar(BlockCount^, MAP_BYTES, 0);
end;

{ Works out the two count planes again from the objects. }
{ FUNCTION: ISLE 1f50:2685 eng_RebuildAreaMaps }
procedure RebuildAreaMaps;
var
  I: Integer;
begin
  ClearAreaMaps;

  for I := 1 to Acn do
  begin
    { no effect: a place for a breakpoint, like the one below }
    if I = 15 then
      I := I;

    if Objects[I].IsBuilding and (Objects[I].Kind >= KIND_SITE) then
      if Objects[I].RealKind = KIND_HOME then
        AddHomeArea(Objects[I].X, Objects[I].Y)
      else
        AddBuildingArea(Objects[I].X, Objects[I].Y);

    if BuildCount^[50 * MapHeight] > 0 then
      I := I;
  end;
end;

{ Writes the objects and the data of the two sides to the file of the current island. }
{ FUNCTION: ISLE 1f50:274b eng_SaveLevelObjects }
procedure SaveLevelObjects;
var
  F: file;
begin
  Assign(F, LevelFiles[Island]);
  Rewrite(F, 1);
  BlockWrite(F, Acn, 2);
  BlockWrite(F, Objects[1], Acn * SizeOf(TObject));
  BlockWrite(F, Sides, SizeOf(Sides));
  Close(F);
end;

{ Reads back what SaveLevelObjects wrote. }
{ FUNCTION: ISLE 1f50:27f1 eng_LoadLevelObjects }
procedure LoadLevelObjects;
var
  F: file;
begin
  Assign(F, LevelFiles[Island]);
  Reset(F, 1);
  BlockRead(F, Acn, 2);
  BlockRead(F, Objects[1], Acn * SizeOf(TObject));
  BlockRead(F, Sides, SizeOf(Sides));
  Close(F);
  RebuildAreaMaps;
end;

{ Draws the bar below the map window. }
{ FUNCTION: ISLE 1f50:289b eng_DrawBottomBar }
procedure DrawBottomBar;
begin
  DrawSprite(0, 192, Extra[92].W div 4, Extra[92].H, Extra[92].Data);
end;

{ Paints a set of images of units and buildings in a player's colour. The templates, the fourth set, show which
  pixels to paint. }
{ FUNCTION: ISLE 1f50:28c9 eng_ColourSide }
procedure ColourSide(SetNo: Integer; Colour: Byte);
var
  First, Last, Template, ImageNo, I: Integer;
  Pixel: Byte;
begin
  First := SetNo * SIDE_IMAGES + FIRST_SIDE_IMAGE;
  Template := 3 * SIDE_IMAGES + FIRST_SIDE_IMAGE;
  Last := First + SIDE_IMAGES - 1;

  for ImageNo := First to Last do
  begin
    for I := 0 to Images[ImageNo].W * Images[ImageNo].H - 1 do
    begin
      Pixel := Images[Template].Data^[I];

      if Pixel = $4D then
        Images[ImageNo].Data^[I] := ColourShades[Colour, 0]
      else if Pixel = $22 then
        Images[ImageNo].Data^[I] := ColourShades[Colour, 1]
      else if Pixel = $1C then
        Images[ImageNo].Data^[I] := ColourShades[Colour, 2];
    end;

    Inc(Template);
  end;
end;

{ Paints a set of dragon images: three shades of its skin and two of its belly are given one by one, and the clothes
  of the rider get the three of Colour. The templates are the third set. The last of them shares its place with the
  first image that LoadExtraImages loads, so after such a load the last image of the set keeps its old colours. }
{ FUNCTION: ISLE 1f50:29f6 eng_ColourDragon }
procedure ColourDragon(SetNo, Skin1, Skin2, Skin3, Belly1, Belly2, Colour: Integer);
var
  Pixel, I, Template, ImageNo, First, Last: Integer;
begin
  First := SetNo * DRAGON_IMAGES + FIRST_DRAGON_IMAGE;
  Last := First + DRAGON_IMAGES - 1;
  Template := 2 * DRAGON_IMAGES + FIRST_DRAGON_IMAGE;

  for ImageNo := First to Last do
  begin
    for I := 0 to Extra[ImageNo].W * Extra[ImageNo].H - 1 do
    begin
      Pixel := Extra[Template].Data^[I];

      if Pixel = $4B then
        Extra[ImageNo].Data^[I] := Skin1
      else if Pixel = $20 then
        Extra[ImageNo].Data^[I] := Skin2
      else if Pixel = $19 then
        Extra[ImageNo].Data^[I] := Skin3
      else if Pixel = $4D then
        Extra[ImageNo].Data^[I] := ColourShades[Colour, 0]
      else if Pixel = $22 then
        Extra[ImageNo].Data^[I] := ColourShades[Colour, 1]
      else if Pixel = $1C then
        Extra[ImageNo].Data^[I] := ColourShades[Colour, 2]
      else if Pixel = $B1 then
        Extra[ImageNo].Data^[I] := Belly1
      else if Pixel = $86 then
        Extra[ImageNo].Data^[I] := Belly2;
    end;

    Inc(Template);
  end;
end;

{ Paints five images of each set after the first in shades of their own. The game loads four sets, so the last pass
  finds only empty images. }
{ FUNCTION: ISLE 1f50:2bba eng_ColourVariants }
procedure ColourVariants;
var
  First, Last, ImageNo, I: Integer;
  SetNo, Pixel: Byte;
begin
  for SetNo := 1 to 4 do
  begin
    First := SetNo * SIDE_IMAGES + 287;
    Last := First + 4;

    for ImageNo := First to Last do
      for I := 0 to Images[ImageNo].W * Images[ImageNo].H - 1 do
      begin
        Pixel := Images[ImageNo].Data^[I];

        if Pixel = VariantShades[0, 0] then
          Images[ImageNo].Data^[I] := VariantShades[SetNo, 0]
        else if Pixel = VariantShades[0, 1] then
          Images[ImageNo].Data^[I] := VariantShades[SetNo, 1]
        else if Pixel = VariantShades[0, 2] then
          Images[ImageNo].Data^[I] := VariantShades[SetNo, 2];
      end;
  end;
end;

{ Moves the images of side 1 from the palette entries of side 0 to its own, so that each side can have its colours. }
{ FUNCTION: ISLE 1f50:2cfb eng_ShiftSideColours }
procedure ShiftSideColours;
var
  First, Last, ImageNo, I: Integer;
  Unused: Integer;
  Pixel: Byte;
begin
  First := FIRST_SIDE_IMAGE + SIDE_IMAGES;
  Last := First + SIDE_IMAGES - 1;

  for ImageNo := First to Last do
    for I := 0 to Images[ImageNo].W * Images[ImageNo].H - 1 do
    begin
      Pixel := Images[ImageNo].Data^[I];

      if (Pixel >= SideColour[0]) and (Pixel <= SideColour[0] + 3) then
        Images[ImageNo].Data^[I] := Pixel - SideColour[0] + SideColour[1];
    end;
end;

{ Loads images First to Last of a table (Images or Extra) from a position in a file. }
{ FUNCTION: ISLE 1f50:2dd5 eng_LoadImages }
procedure LoadImages(FileName: string; Position: LongInt; First, Last: Integer; var Table);
begin
  OpenFile(DataFile, FileName);
  Seek(DataFile, Position);

  repeat
    BlockRead(DataFile, TImages(Table)[First].Dx, 1);
    BlockRead(DataFile, TImages(Table)[First].Dy, 1);
    BlockRead(DataFile, TImages(Table)[First].W, 2);
    BlockRead(DataFile, TImages(Table)[First].H, 2);
    GetMem(TImages(Table)[First].Data, TImages(Table)[First].W * TImages(Table)[First].H);
    BlockRead(DataFile, TImages(Table)[First].Data^, TImages(Table)[First].W * TImages(Table)[First].H);
    Inc(First);
  until First > Last;

  Close(DataFile);
end;

{ Loads a group of images from IMAGE2.RSC, in place of the group that was loaded before. Nothing happens if it is
  the same one. The first group takes the place of the last dragon template, whose memory is then lost. }
{ FUNCTION: ISLE 1f50:2f6a eng_LoadExtraImages }
procedure LoadExtraImages(Position: LongInt; Count: Integer);
begin
  if ExtraPos = Position then
    Exit;

  if LastExtra > 0 then
    FreeExtraImages;

  LoadImages('image2.rsc', Position, FIRST_LOADED, FIRST_LOADED + Count - 1, Extra);
  LastExtra := FIRST_LOADED + Count - 1;
  ExtraPos := Position;
end;

{ Frees the group of images that LoadExtraImages loaded. }
{ FUNCTION: ISLE 1f50:2fcd eng_FreeExtraImages }
procedure FreeExtraImages;
var
  I: Integer;
begin
  for I := FIRST_LOADED to LastExtra do
    FreeMem(Extra[I].Data, Extra[I].W * Extra[I].H);

  LastExtra := 0;
end;

{ Opens a file, or ends the program with an error message. }
{ FUNCTION: ISLE 1f50:3043 eng_OpenFile }
procedure OpenFile(var F: file; FileName: string);
begin
  Assign(F, FileName);
  {$I-}
  Reset(F, 1);
  {$I+}

  if IOResult > 0 then
    { logical 'טעות' }
    Quit('Error #5 '#$9A#$85#$92#$88' : ' + FileName, False);
end;

{ Loads a font and makes it the current one. It has 128 characters, from the space on. }
{ FUNCTION: ISLE 1f50:30b5 eng_LoadFont }
procedure LoadFont(FileName: string; FontNo: Byte);
var
  F: file;
  Unused: Integer;
begin
  OpenFile(F, FileName);
  BlockRead(F, FontWidth[FontNo], 2);
  BlockRead(F, FontHeight[FontNo], 2);
  GetMem(FontData[FontNo], FontWidth[FontNo] * 128 * FontHeight[FontNo]);
  BlockRead(F, FontData[FontNo]^, FontWidth[FontNo] * 128 * FontHeight[FontNo]);
  Close(F);
  Font := FontNo;
end;

{ Writes a text in the current font. Characters that the font does not have, or that would run over the right edge
  of the screen, leave a gap. }
{ FUNCTION: ISLE 1f50:31d7 eng_DrawText }
procedure DrawText(X, Y: Integer; Text: string);
var
  I: Byte;
begin
  for I := 1 to Length(Text) do
    if (Text[I] >= ' ') and (Text[I] <= #$9F) and (X + I * FontWidth[Font] <= 320) then
      DrawSprite(X + I * FontWidth[Font] - FontWidth[Font], Y, FontWidth[Font] div 4, FontHeight[Font],
        @FontData[Font]^[(Ord(Text[I]) - 32) * FontWidth[Font] * FontHeight[Font]]);
end;

{ Writes a text that starts at X (Align 0), has its middle there (1), or ends LineWidth pixels to the right of X (2).
  In Hebrew 0 and 2 change places. }
{ FUNCTION: ISLE 1f50:32dd eng_DrawTextAligned }
procedure DrawTextAligned(X, Y: Integer; Text: string; Align: Byte);
begin
  if Language = HEBREW then
    Align := 2 - Align;

  if Align = 0 then
    DrawText(X, Y, Text)
  else if Align = 1 then
    DrawText(X - Length(Text) * 4, Y, Text)
  else
    DrawText(X + LineWidth - Length(Text) * 8, Y, Text);
end;

{ Lets the player edit a text in a field of FieldLen characters. Enter accepts it, Esc makes it empty. In Hebrew the
  text stands at the right and is typed from right to left. }
{ FUNCTION: ISLE 1f50:3382 eng_EditString }
procedure EditString(X, Y, FieldLen: Integer; var Text: TEditText);
var
  I, Pos: Integer;
  Key: ShortInt;
  Ch: Char;
begin
  FillRect(X, Y, FieldLen * 8 + X + 5, Y + 8 + 5, $91);
  FillRect(X + 1, Y + 1, FieldLen * 8 + X + 4, Y + 8 + 4, $BC);

  if Language = HEBREW then
  begin
    Pos := FieldLen - Length(Text);

    while Length(Text) < FieldLen do
      Text := ' ' + Text;
  end
  else
  begin
    Pos := Length(Text) + 1;

    while Length(Text) < FieldLen do
    begin
      Inc(Text[0]);
      Text[Length(Text)] := ' ';
    end;
  end;

  DrawText(X + 3, Y + 3, Text);

  repeat
    if Pos > FieldLen then
      Pos := FieldLen;

    if Pos = 0 then
      Pos := 1;

    { the cursor; the font has a star in the place of the @ }
    repeat
      DrawText(X + 3 + Pos * 8 - 8, Y + 3, '@');
      DrawText(X + 3 + Pos * 8 - 8, Y + 3, Text[Pos]);
    until KeyWaiting;

    FillRect(X + 3 + Pos * 8 - 8, Y + 3, X + 3 + Pos * 8 - 1, Y + 3 + 7, $BC);
    DrawText(X + 3 + Pos * 8 - 8, Y + 3, Text[Pos]);
    Key := ReadKey;

    if Language = HEBREW then
      Ch := HebrewKeys[Key]
    else
      Ch := EnglishKeys[Key];

    if Key = SC_LEFT then
      Dec(Pos)
    else if Key = SC_RIGHT then
      Inc(Pos)
    else if Ch >= ' ' then
    begin
      Text[Pos] := Ch;
      FillRect(X + 3 + Pos * 8 - 8, Y + 3, X + 3 + Pos * 8 - 1, Y + 3 + 7, $BC);
      DrawText(X + 3 + Pos * 8 - 8, Y + 3, Text[Pos]);

      if Language = HEBREW then
        Dec(Pos)
      else
        Inc(Pos);
    end
    else if Language = HEBREW then
    begin
      if (Key = SC_BACKSPACE) and (Pos < FieldLen) or (Key = SC_DELETE) then
      begin
        if Key = SC_BACKSPACE then
          Inc(Pos);

        { the last step copies the length byte, but a space then takes its place }
        for I := Pos downto 1 do
          Text[I] := Text[I - 1];

        Text[1] := ' ';
        FillRect(X + 3, Y + 3, X + 3 + Pos * 8 - 1, Y + 3 + 7, $BC);
        DrawText(X + 3, Y + 3, Text);
      end;
    end
    else if (Key = SC_BACKSPACE) and (Pos > 1) or (Key = SC_DELETE) then
    begin
      if Key = SC_BACKSPACE then
        Dec(Pos);

      for I := Pos to FieldLen - 1 do
        Text[I] := Text[I + 1];

      Text[FieldLen] := ' ';
      FillRect(X + 3 + Pos * 8 - 8, Y + 3, X + 3 + FieldLen * 8, Y + 3 + 7, $BC);
      DrawText(X + 3, Y + 3, Text);
    end;
  until (Ch = #27) or (Ch = #13);

  { take the spaces off again; a text of nothing else keeps one }
  if Ch = #27 then
    Text := ''
  else if Language = ENGLISH then
  begin
    while (Length(Text) > 1) and (Text[Length(Text)] = ' ') do
      Dec(Text[0]);
  end
  else
    while (Length(Text) > 1) and (Text[1] = ' ') do
      Text := Copy(Text, 2, Length(Text) - 1);
end;

{ Waits for a key, but not longer than Rounds rounds of WaitSpeed. }
{ FUNCTION: ISLE 1f50:384b eng_WaitKey }
procedure WaitKey(Rounds: Integer);
begin
  Flush;

  while (Rounds > 0) and not KeyWaiting do
  begin
    WaitSpeed;
    Dec(Rounds);
  end;

  Flush;
end;

{ Waits for a key, or for the left mouse button to be pressed. }
{ FUNCTION: ISLE 1f50:387b eng_WaitKeyOrClick }
procedure WaitKeyOrClick;
begin
  Flush;

  repeat
    if KeyWaiting then
    begin
      ReadKey;
      Exit;
    end;

    if ButtonPressed(0) then
    begin
      repeat
      until not ButtonPressed(0);

      Exit;
    end;
  until False;
end;

{ FUNCTION: ISLE 1f50:38b8 eng_Init }
begin
  Font := 0;
  LastExtra := 0;
  ExtraPos := -1;
end.
