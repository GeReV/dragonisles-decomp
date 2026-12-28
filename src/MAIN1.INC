{ Included in ISLE.PAS, the first part of the main program: setting up an island, creating objects, sound requests,
  buttons and other parts of the screens, the report and the island map, looking objects up, and the step of a walking
  object. }

type
  TCaption = string[42];

  { any table of images }
  TImageTable = array[0..1007] of TImage;

const
  { places in Images }
  POINTER_IMAGES = 0;     { the first pointer }
  FLAG_IMAGES = 17;       { a flag of each colour }
  STATUE_IMAGE = 80;
  HOME_IMAGE = 85;        { the peasants' home, and what it looks like at level 1 and 2 }
  HOME_IMAGE_1 = 34;
  HOME_IMAGE_2 = 89;
  FOUNTAIN_IMAGE = 287;

  NOBODY = 5;             { owner of a fountain that is not claimed yet }

procedure NewUnit(X, Y, FirstImage: Integer; Kind: ShortInt; Order, Owner: Byte); forward;
procedure TestSetup; forward;
procedure NewShip(X, Y, Owner: Integer); forward;
procedure CentreViewOn(ObjNo: Integer); forward;
procedure NewFountain(Kind, ImageCopy: Byte); forward;

{ Sends the enemy's dragon home. On the first island, and in debug mode, it is put far off the map instead. }
{ FUNCTION: ISLE 1000:0000 SetTargetToHome }
procedure SetTargetToHome;
begin
  Target.X := Sides[1].HomeX;
  Target.Y := Sides[1].HomeY;
  Target.Fixed := True;
  FireAtTarget := False;

  if DebugMode or (Island = 1) then
  begin
    Dragons[1].X := 8000;
    Target.X := 8000;
  end;
end;

{ Puts a side's dragon at its home, about to rise. The player's pointer goes with it. }
{ FUNCTION: ISLE 1000:003c ResetDragon }
procedure ResetDragon(Side: Integer);
begin
  with Dragons[Side] do
  begin
    X := Sides[Side].HomeX;
    Y := Sides[Side].HomeY;
    State := DRAGON_RISING;
    Height := 0;
    Phase := 0;

    if Side = 0 then
    begin
      PointerX := X;
      PointerY := Y;
    end;
  end;
end;

{ Sets up an island: its map and objects, the computer player and both dragons. Mode 0 is the game. Above 0 it is a
  test with both homes at X, Y: 2 loads the objects of a saved level, any other starts with three peasants. Nothing
  asks for a test any more. }
procedure StartIsland(IslandNo: Byte; X, Y, Mode: Integer);
var
  Unused: Integer;

  { Creates Count peasants at one point. }
  { FUNCTION: ISLE 1000:00ba NewPeasants }
  procedure NewPeasants(X, Y: Integer; Owner, Count: Byte);
  begin
    while Count > 0 do
    begin
      Dec(Count);
      NewUnit(X, Y, 118, KIND_PEASANT, ORDER_NONE, Owner);
    end;
  end;

{ FUNCTION: ISLE 1000:00ea StartIsland }
begin
  Island := IslandNo;
  ClearAreaMaps;
  LoadIsland(IslandNo - 1, Mode = 0);
  PlayEffect(5, 128);

  if Mode = 0 then
    RebuildAreaMaps;

  FillChar(Players[1], SizeOf(Players[1]), 0);
  FillChar(Plan, SizeOf(Plan), 0);
  FillChar(Dragons, SizeOf(Dragons), 0);

  Players[1].Money := 500 * DOLLAR;
  Plan.NextAttack := 35 * YEAR;
  Plan.PoorUntil := 30 * YEAR;
  Plan.Spare1 := 0;
  Plan.Spare2 := 10 * YEAR;

  Settings.Level := Island;

  { on island 9 this gives level 10, for which MenuSize has no entry }
  if (Players[0].Race = 0) and (Island <= 9) then
    Inc(Settings.Level);

  Settings.FightsWon := 0;
  Settings.FightsLost := 0;
  Settings.EnemyBonus := Settings.Difficulty * 20;
  Settings.Humanity := 0;

  if Island >= 4 then
    Inc(Settings.EnemyBonus, (Island - 3) * 10);

  case Island of
    1:
      begin
        Players[1].Level := 0;
        Settings.EnemyMinProfit := 0;
        Players[1].Race := 0;
        EnemyPeople := 1;
        Settings.Song1 := 5;
        Settings.Song2 := 1;
      end;

    2, 3, 4:
      begin
        Players[1].Level := 1;
        Settings.EnemyMinProfit := 12;
        Settings.DragonParry := 3;
        Settings.DragonWait := 1;
        Players[1].Race := 1;
        EnemyPeople := 2;
        Settings.Song1 := 5;
        Settings.Song2 := 0;
      end;

    5, 6:
      begin
        Players[1].Level := 2;
        Settings.EnemyMinProfit := 30;
        Settings.DragonParry := 4;
        Settings.DragonWait := 0;
        Players[1].Race := 0;
        EnemyPeople := 3;
        Settings.Song1 := 5;
        Settings.Song2 := 1;
      end;

    7, 8, 9:
      begin
        Players[1].Level := 2;
        Settings.EnemyMinProfit := 50;
        Settings.DragonParry := 5;
        Settings.DragonWait := 0;
        EnemyPeople := 4;
        Players[1].Race := 2;
        Settings.Song1 := 0;
        Settings.Song2 := 1;
      end;
  end;

  if Mode > 0 then
  begin
    EnemyPeople := 1;
    DebugMode := True;
    FillChar(Sides, SizeOf(Sides), 0);

    if Mode = 2 then
      LoadLevelObjects
    else
      Acn := 0;

    TestSetup;
    Sides[0].GrowLimit := 10 * YEAR;
    Sides[1].GrowLimit := 10 * YEAR;

    if Mode <> 2 then
      NewPeasants(X, Y, 1, 3);

    Players[1].Money := 25000 * DOLLAR;
    Sides[1].HomeX := X;
    Sides[1].HomeY := Y;
    Sides[0].HomeX := X;
    Sides[0].HomeY := Y;
    CentreViewOn(Gac - 1);
    Settings.Level := 9;
  end
  else
  begin
    NewFountain(KIND_OIL, 3);

    case IslandNo of
      1:
        begin
          Plan.Favourites[0] := KIND_SWORDSMEN;
          Plan.Favourites[1] := KIND_SWORDSMEN;
          Plan.Favourites[2] := KIND_SWORDSMEN;
          Plan.Favourites[3] := KIND_SWORDSMEN;
          NewShip(0, 540, 0);
          CentreViewOn(Gac);
          Players[0].Money := 40 * DOLLAR;
        end;

      2:
        begin
          Players[0].Money := 240 * DOLLAR;
          NewShip(0, 400, 0);
          CentreViewOn(Gac);
          Plan.Favourites[0] := KIND_CAVALRY;
          Plan.Favourites[1] := KIND_SWORDSMEN;
          Plan.Favourites[2] := KIND_CAVALRY;
          Plan.Favourites[3] := KIND_SWORDSMEN;
        end;

      3:
        begin
          Players[0].Money := 300 * DOLLAR;
          Plan.Favourites[0] := KIND_CAVALRY;
          Plan.Favourites[1] := KIND_SWORDSMEN;
          Plan.Favourites[2] := KIND_CAVALRY;
          Plan.Favourites[3] := KIND_SPY;
          NewShip(0, 380, 0);
          CentreViewOn(Gac);
          NewShip(20, 420, 0);
        end;

      4:
        begin
          Players[0].Money := 340 * DOLLAR;
          Plan.Favourites[0] := KIND_CAVALRY;
          Plan.Favourites[1] := KIND_SPY;
          Plan.Favourites[2] := KIND_MONK;
          Plan.Favourites[3] := KIND_ELEPHANT;
          NewShip(0, 780, 0);
          CentreViewOn(Gac);
          NewShip(20, 800, 0);
        end;

      5:
        begin
          Plan.Spare2 := 5 * YEAR;
          Players[0].Money := 400 * DOLLAR;
          Plan.Favourites[0] := KIND_CAVALRY;
          Plan.Favourites[1] := KIND_SPY;
          Plan.Favourites[2] := KIND_ELEPHANT;
          Plan.Favourites[3] := KIND_NINJA;
          NewShip(20, 800, 0);
          CentreViewOn(Gac);
          NewShip(0, 820, 0);
          NewFountain(KIND_OIL, 3);
        end;

      6:
        begin
          Players[0].Money := 400 * DOLLAR;
          Plan.Favourites[0] := KIND_ELEPHANT;
          Plan.Favourites[1] := KIND_NINJA;
          Plan.Favourites[2] := KIND_CAVALRY;
          Plan.Favourites[3] := KIND_MONK;
          NewShip(20, 720, 0);
          CentreViewOn(Gac);
          NewShip(0, 740, 0);
          NewShip(8, 600, 0);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_OIL, 3);
        end;

      7:
        begin
          Players[0].Money := 400 * DOLLAR;
          Plan.Favourites[0] := KIND_ELEPHANT;
          Plan.Favourites[1] := KIND_NINJA;
          Plan.Favourites[2] := KIND_CAVALRY;
          Plan.Favourites[3] := KIND_RAM;
          NewShip(8, 380, 0);
          NewShip(20, 450, 0);
          NewShip(0, 420, 0);
          CentreViewOn(Gac);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_HEALING, 0);
        end;

      8:
        begin
          Players[0].Money := 450 * DOLLAR;
          Plan.Favourites[0] := KIND_ELEPHANT;
          Plan.Favourites[1] := KIND_NINJA;
          Plan.Favourites[2] := KIND_CAVALRY;
          Plan.Favourites[3] := KIND_RAM;
          NewShip(4, 500, 0);
          NewShip(20, 520, 0);
          CentreViewOn(Gac);
          NewShip(4, 540, 0);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_HEALING, 0);
        end;

      9:
        begin
          Players[0].Money := 500 * DOLLAR;
          Plan.Favourites[0] := KIND_ELEPHANT;
          Plan.Favourites[1] := KIND_NINJA;
          Plan.Favourites[2] := KIND_CAVALRY;
          Plan.Favourites[3] := KIND_NINJA;
          NewShip(0, 200, 0);
          CentreViewOn(Gac);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_OIL, 3);
          NewFountain(KIND_HEALING, 0);
          NewFountain(KIND_HEALING, 0);
        end;
    end;
  end;

  Players[1].Colour := Settings.PeopleFlag[EnemyPeople];
  ColourSide(1, Players[1].Colour);
  ColourDragon(1, 124, 88, 52, 177, 134, Players[1].Colour);

  ResetDragon(1);
  ResetDragon(0);
  SetTargetToHome;
  SetMapSkip;
end;

{ Does nothing. A test island calls it once its object table is ready. }
{ FUNCTION: ISLE 1000:06c0 TestSetup }
procedure TestSetup;
var
  Unused: Integer;
begin
end;

{ Fills in an object. A picture that each side has its own copy of is moved on to the owner's copy. }
{ FUNCTION: ISLE 1000:06d2 InitObject }
procedure InitObject(ObjNo, X, Y, FirstImage: Integer; Kind, Order: Byte; IsBuilding: Boolean;
  Owner, Hp, Strength: Integer);
var
  Obj: PObject;
begin
  Obj := @Objects[ObjNo];
  Obj^.X := X;
  Obj^.Y := Y;
  Obj^.Ii := FirstImage;
  Obj^.Ci := 0;

  if Obj^.Ii >= FIRST_SIDE_IMAGE then
    Obj^.Ii := Obj^.Ii + SIDE_IMAGES * Owner;

  Obj^.Kind := Kind;
  Obj^.Mode := MODE_BUZZER;
  Obj^.Order := Order;
  FillChar(Obj^.Resident, 12, 0);
  Obj^.IsBuilding := IsBuilding;
  Obj^.Follow := 0;     { this and the next were cleared just above }
  Obj^.Resident := 0;
  Obj^.Owner := Owner;
  Obj^.Facing := 0;
  Obj^.Hp := Hp;
  Obj^.Strength := Strength;
end;

{ Creates an object in the first free slot of the table, or in a new one, and leaves its number in Gac. The program
  ends if all 500 are in use. }
{ FUNCTION: ISLE 1000:07bf NewObject }
procedure NewObject(X, Y, FirstImage: Integer; Kind, Order: Byte; IsBuilding: Boolean;
  Owner, Hp, Strength: Integer);
var
  I: Integer;
begin
  I := 1;

  while (I <= Acn) and (Objects[I].Kind <> KIND_FREE) do
    Inc(I);

  if I > Acn then
    if Acn < 500 then
      Inc(Acn)
    else
      { logical 'טעות' }
      Quit('Error #3 '#$9A#$85#$92#$88, False);

  InitObject(I, X, Y, FirstImage, Kind, Order, IsBuilding, Owner, Hp, Strength);
  Objects[I].InitDamage := Hp;
  Gac := I;
end;

{ Creates a unit and counts it for its owner. A peasant can work in the fields for ten years. }
{ FUNCTION: ISLE 1000:0852 NewUnit }
procedure NewUnit(X, Y, FirstImage: Integer; Kind: ShortInt; Order, Owner: Byte);
begin
  NewObject(X, Y, FirstImage, Kind, Order, False, Owner, HitPointsOf[Kind], StrengthOf[0, Kind]);
  Inc(Sides[Owner].Count[Kind]);

  if Kind = KIND_PEASANT then
    Objects[Gac].WorkLeft := 10 * YEAR;

  Objects[Gac].Mode := MODE_READY;
end;

{ Completes a new building: puts it in the middle of its map cell, gives it what depends on its kind, counts it for
  its owner and marks its cells as taken. A castle or a fortress becomes a tower with more room and a longer reach. }
{ FUNCTION: ISLE 1000:08d3 SetUpBuilding }
procedure SetUpBuilding(ObjNo: Integer);
var
  TowerLevel: Integer;
begin
  with Objects[ObjNo] do
  begin
    TowerLevel := 0;
    Y := Y - Y mod 16 + 8;
    X := X - X mod 16 + 8;

    if (Kind = KIND_CASTLE) or (Kind = KIND_FORTRESS) then
    begin
      TowerLevel := Kind - KIND_CASTLE + 1;
      Kind := KIND_TOWER;
    end;

    if Kind = KIND_HOME then
      case Players[Owner].Level of
        1:
          begin
            Ii := HOME_IMAGE_1;
            Hp := HitPointsOf[KIND_HOME] * 2;
            InitDamage := Hp;
          end;

        2:
          begin
            Ii := HOME_IMAGE_2;
            Hp := HitPointsOf[KIND_HOME] * 3;
            InitDamage := Hp;
          end;
      end
    else if Kind = KIND_TOWER then
      case TowerLevel of
        0:
          begin
            Capacity := 2;
            Reach := 96;
          end;

        1:
          begin
            Capacity := 6;
            Reach := 144;
          end;

        2:
          begin
            Capacity := 6;
            Reach := 144;
          end;
      end;

    RealKind := Kind;
    Inc(Sides[Owner].Count[Kind]);

    if Kind = KIND_TOWER then
      Inc(Y, 2)
    else if Kind = KIND_STATUE then
      Dec(Y, 2);

    if Kind = KIND_HOME then
      AddHomeArea(X, Y)
    else
      AddBuildingArea(X, Y);
  end;
end;

{ Waits for a key or for a click of the left button. }
{ FUNCTION: ISLE 1000:0abc WaitKeyOrClick }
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

{ How many fighting units a side has: all but its peasants and monks. }
{ FUNCTION: ISLE 1000:0af9 ArmySize }
function ArmySize(Side: Integer): Integer;
begin
  with Sides[Side] do
    ArmySize := Count[KIND_SWORDSMEN] + Count[KIND_ARCHER] + Count[KIND_CAVALRY] + Count[KIND_SPY] +
      Count[KIND_NINJA] + Count[KIND_ELEPHANT] + Count[KIND_RAM];
end;

{ Creates a ship: two halves, of which the front one keeps the number of the rear one. The player's home moves to the
  shore beside it, whoever the owner is. }
{ FUNCTION: ISLE 1000:0b56 NewShip }
procedure NewShip(X, Y, Owner: Integer);
var
  Front: Integer;
begin
  X := X - 10;
  NewObject(X, Y, 31, KIND_SHIP, ORDER_NONE, False, Owner, 0, 0);
  Objects[Gac].Mode := MODE_SAIL_IN;
  Front := Gac;

  NewObject(X, Y + 2, 32, KIND_SHIP, ORDER_NONE, False, Owner, 0, 0);
  Objects[Gac].Mode := MODE_SHIP_REAR;
  Objects[Front].Follow := Gac;

  Sides[0].HomeY := Y + 20;
  Sides[0].HomeX := 40;
end;

{ Forgets the sound asked for: any other has a higher priority. }
{ FUNCTION: ISLE 1000:0bf5 ClearSoundRequest }
procedure ClearSoundRequest;
begin
  Pending.Priority := -1;
end;

{ Plays the sound asked for, unless it is too far away to be heard. Its priority is also its volume. }
{ FUNCTION: ISLE 1000:0c07 PlayPendingSound }
procedure PlayPendingSound;
begin
  if (Pending.Priority >= 64) and EffectsOn then
    PlayEffect(Pending.Sound, Pending.Priority);
end;

{ Asks for a sound at a point of the map. The nearer it is to the pointer, the higher its priority, and only a higher
  priority replaces the sound already asked for. }
{ FUNCTION: ISLE 1000:0c2e RequestSoundAt }
procedure RequestSoundAt(SoundNo, X, Y: Integer);
var
  Distance, Priority: Integer;
begin
  Distance := Abs(Y - PointerY) * 2;

  if Abs(X - PointerX) > Distance then
    Distance := Abs(X - PointerX);

  Distance := Distance div 16;
  Priority := 100 - Distance;

  if Priority < 32 then
    Priority := 32;

  if Priority > Pending.Priority then
  begin
    Pending.Priority := Priority;
    Pending.Sound := SoundNo;
  end;
end;

{ Asks for a sound, whatever was asked for before. }
{ FUNCTION: ISLE 1000:0ca8 RequestSound }
procedure RequestSound(SoundNo, Priority: Integer);
begin
  Pending.Priority := Priority;
  Pending.Sound := SoundNo;
end;

{ Deals the flags that the player did not choose to the enemy peoples: the last people always gets flag 4, the others
  the flags 0 to 3 without the player's, in random order. }
{ FUNCTION: ISLE 1000:0cc2 ShufflePeoples }
procedure ShufflePeoples;
var
  Flags: array[0..4] of Byte;
  Taken, I: Byte;
begin
  Taken := Players[0].Colour;

  for I := 0 to 3 do
    Flags[I] := I;

  Settings.PeopleFlag[4] := 4;

  for I := 0 to 2 do
  begin
    Flags[Taken] := Flags[3 - I];
    Taken := Random(3 - I);
    Settings.PeopleFlag[I + 1] := Flags[Taken];
  end;
end;

{ Draws the pointer. Its picture shows whether a unit is marked. }
{ FUNCTION: ISLE 1000:0d50 DrawPointer }
procedure DrawPointer;
begin
  DrawOnMap(PointerX, PointerY, Images[MarkKind + POINTER_IMAGES]);
end;

{ Shows the page just drawn and waits as long as the game's speed asks. }
{ FUNCTION: ISLE 1000:0d7e ShowFrame }
procedure ShowFrame;
begin
  ShowPage(DrawPageNo);
  WaitSpeed;
end;

{ Moves the player's dragon to an object and centres the view on it, as far as the edges of the map allow. ViewX
  counts 8 pixels, ViewY one. }
{ FUNCTION: ISLE 1000:0d98 CentreViewOn }
procedure CentreViewOn(ObjNo: Integer);
begin
  Dragons[0].X := Objects[ObjNo].X;
  Dragons[0].Y := Objects[ObjNo].Y;
  ViewX := (Objects[ObjNo].X - 160) div 8;
  ViewY := Objects[ObjNo].Y - 96;

  if ViewX < 0 then
    ViewX := 0;

  if ViewY < 0 then
    ViewY := 0;

  if ViewX + 40 > MapWidth * 2 then
    ViewX := MapWidth * 2 - 40;

  if ViewY > MapHeight * 16 - 192 then
    ViewY := MapHeight * 16 - 192;
end;

{ Turns an object into an unclaimed fountain at a random fertile place, away from the edges of the map. ImageCopy
  chooses the copy of its picture, by standing in for the owner. }
{ FUNCTION: ISLE 1000:0e3f MoveFountain }
procedure MoveFountain(ObjNo: Integer; Kind, ImageCopy: Byte);
var
  X, Y: Integer;
begin
  repeat
    X := Random(MapWidth - 20) + 10;
    Y := Random(MapHeight - 12) + 6;
  until Tiles[Map[X * MapHeight + Y]].Terrain > 3;

  X := X * 16 + Random(4) * 4;
  Y := Y * 16 + 12;
  InitObject(ObjNo, X, Y, FOUNTAIN_IMAGE, KIND_UNCLAIMED, ORDER_NONE, True, ImageCopy, 15, 0);
  Objects[ObjNo].InitDamage := Objects[ObjNo].Hp;
  Objects[ObjNo].Owner := NOBODY;
  Objects[ObjNo].RealKind := Kind;
  Objects[ObjNo].PostX := ImageCopy;
end;

{ The same with a new object. }
{ FUNCTION: ISLE 1000:0f34 NewFountain }
procedure NewFountain(Kind, ImageCopy: Byte);
var
  X, Y: Integer;
begin
  repeat
    X := Random(MapWidth - 20) + 10;
    Y := Random(MapHeight - 12) + 6;
  until Tiles[Map[X * MapHeight + Y]].Terrain > 3;

  X := X * 16 + Random(4) * 4;
  Y := Y * 16 + 12;
  NewObject(X, Y, FOUNTAIN_IMAGE, KIND_UNCLAIMED, ORDER_NONE, True, ImageCopy, 15, 0);
  Objects[Gac].InitDamage := Objects[Gac].Hp;
  Objects[Gac].Owner := NOBODY;
  Objects[Gac].RealKind := Kind;
  Objects[Gac].PostX := ImageCopy;
end;

{ Adds copies of the images First to Last to a table, each set right after the one before, to be recoloured. }
{ FUNCTION: ISLE 1000:102b CloneImages }
procedure CloneImages(var Table; First, Last, Copies: Integer);
var
  I, CopyNo, N: Integer;
begin
  for I := First to Last do
    for CopyNo := 1 to Copies do
    begin
      N := (Last - First + 1) * CopyNo + I;
      TImageTable(Table)[N] := TImageTable(Table)[I];
      GetMem(TImageTable(Table)[N].Data, TImageTable(Table)[I].W * TImageTable(Table)[I].H);
      Move(TImageTable(Table)[I].Data^, TImageTable(Table)[N].Data^,
        TImageTable(Table)[I].W * TImageTable(Table)[I].H);
    end;
end;

{ Draws an image centred on a point of the screen. }
{ FUNCTION: ISLE 1000:113c DrawCentredImage }
procedure DrawCentredImage(X, Y, ImageNo: Integer);
begin
  DrawImage(X - Images[ImageNo].W div 2, Y - Images[ImageNo].H div 2, Images[ImageNo]);
end;

{ The same for the second table of images. }
{ FUNCTION: ISLE 1000:1191 DrawCentredExtra }
procedure DrawCentredExtra(X, Y, ImageNo: Integer);
begin
  DrawImage(X - Extra[ImageNo].W div 2, Y - Extra[ImageNo].H div 2, Extra[ImageNo]);
end;

{ Draws a line for each point of strength that a unit has gained, in another colour once it is as strong as its kind
  can be. }
{ FUNCTION: ISLE 1000:11e6 DrawStrengthMarks }
procedure DrawStrengthMarks(X, Y, ObjNo: Integer);
var
  Marks, Colour: Integer;
begin
  Marks := Objects[ObjNo].Strength - StrengthOf[0, Objects[ObjNo].Kind];

  if Objects[ObjNo].Strength = StrengthOf[1, Objects[ObjNo].Kind] then
    Colour := 5
  else
    Colour := 3;

  while Marks > 0 do
  begin
    FillRect(X - 2, Y, X + 2, Y, Colour);
    Inc(Y, 2);
    Dec(Marks);
  end;
end;

{ Draws a picture in a box. The home is drawn as the player's level has it, and the statue by its fifth picture. }
{ FUNCTION: ISLE 1000:127f DrawPortrait }
procedure DrawPortrait(X, Y, ImageNo, Player: Integer);
begin
  DrawRoundBox(X, Y, 35, 34);

  if ImageNo = STATUE_IMAGE then
    ImageNo := ImageNo + 4;

  if ImageNo = HOME_IMAGE then
    if Players[Player].Level = 1 then
      ImageNo := HOME_IMAGE_1
    else if Players[Player].Level = 2 then
      ImageNo := HOME_IMAGE_2;

  DrawCentredImage(X + 17, Y + 16, ImageNo);
end;

{ Draws a button and makes it an area to click, which stands for Key. Style 0 does both, 2 only makes the area, and
  any other only draws, in the colour of a button that can't be used. }
{ FUNCTION: ISLE 1000:12f3 DrawButton }
procedure DrawButton(X1, Y1, X2, Y2: Integer; Style, Key: Byte);
begin
  if (Style = 0) or (Style = 2) then
    AddArea(X1 - 1, Y1 - 1, X2 + 1, Y2 + 1, Key);

  if Style = 2 then
    Exit;

  FillRect(X1 + 1, Y1 + 1, X2, Y2, $8E);
  FillRect(X1, Y1, X2 - 1, Y2 - 1, $E2);

  if Style = 0 then
    FillRect(X1 + 1, Y1 + 1, X2 - 1, Y2 - 1, $B8)
  else
    FillRect(X1 + 1, Y1 + 1, X2 - 1, Y2 - 1, $64);
end;

{ Draws the button that buys a unit or a building: its picture and its price. }
{ FUNCTION: ISLE 1000:13a6 DrawBuyButton }
procedure DrawBuyButton(X, Y: Integer; Kind: ShortInt; Key, Style: Byte);
var
  PriceText: string[5];
  ImageNo: Integer;
begin
  DrawButton(X, Y, X + 70, Y + 32, Style, Key);
  ImageNo := UnitPic[Kind];

  if ImageNo = STATUE_IMAGE then
    ImageNo := ImageNo + 4;

  if ImageNo = HOME_IMAGE then
    if Players[0].Level = 1 then
      ImageNo := HOME_IMAGE_1
    else if Players[0].Level = 2 then
      ImageNo := HOME_IMAGE_2;

  DrawCentredImage(X + 18, Y + 16, ImageNo);
  Str(Price[Kind]:3, PriceText);
  DrawText(X + 30, Y + 12, PriceText + '$');
end;

{ Draws a button as wide as its text. }
{ FUNCTION: ISLE 1000:147b DrawTextButton }
procedure DrawTextButton(X, Y, Style: Integer; Key: Byte; Text: string);
begin
  DrawButton(X, Y, X + Length(Text) * 8 + 5, Y + 8 + 3, Style, Key);
  DrawTextAligned(X + Length(Text) * 8 div 2 + 3, Y + 2, Text, 1);
end;

{ Draws a button of a given width, with its text in the middle. }
{ FUNCTION: ISLE 1000:14f7 DrawWideButton }
procedure DrawWideButton(X, Y, Width, Style: Integer; Key: Byte; Text: string);
begin
  DrawButton(X, Y, X + Width + 5, Y + 8 + 3, Style, Key);
  DrawTextAligned(X + Width div 2 + 3, Y + 2, Text, 1);
end;

{ Draws a bar filled in proportion to Value, which may be at most MaxValue. }
{ FUNCTION: ISLE 1000:1569 DrawGauge }
procedure DrawGauge(Value, MaxValue, X, Y, Width, Height: Integer);
begin
  if Value > MaxValue then
    Value := MaxValue;

  Value := Round(Value / MaxValue * Width);

  if Value > 0 then
  begin
    FillRect(X, Y, X + Value - 1, Y + Height - 1, $7C);
    FillRect(X, Y + 1, X + Value - 1, Y + Height - 2, $A0);
    FillRect(X, Y + 2, X + Value - 1, Y + Height - 3, $C4);
  end;

  if Value < Width then
    FillRect(X + Value, Y, X + Width - 1, Y + Height - 1, $10);
end;

{ Shows the window that was drawn and returns the key of the area that the player chooses. }
{ FUNCTION: ISLE 1000:1650 RunDialog }
function RunDialog: Byte;
begin
  UnrollWindow;
  Flush;
  Delay(200);
  RunDialog := ChooseArea(1 - DrawPageNo);
end;

{ 1 if a statue of this owner is near the point, else 0. }
{ FUNCTION: ISLE 1000:168d NearStatue }
function NearStatue(X, Y, Owner: Integer): Byte;
var
  I: Integer;
  Obj: PObject;
begin
  I := 1;
  Obj := @Objects[1];

  while (I <= Acn) and ((Obj^.Kind <> KIND_STATUE) or (Obj^.Owner <> Owner) or (Abs(Obj^.X - X) > 128) or
    (Abs(Obj^.Y - Y) > 64)) do
  begin
    Inc(I);
    Inc(Word(Obj), SizeOf(TObject));
  end;

  if I > Acn then
    NearStatue := 0
  else
    NearStatue := 1;
end;

{ Draws a player's flag with two lines beside it: the player's name and a text. In Hebrew the flag is on the right. }
{ FUNCTION: ISLE 1000:1718 DrawCaption }
procedure DrawCaption(X, Y, Player: Integer; Text: TCaption);
var
  NameNo: Byte;
begin
  if Player = 0 then
    NameNo := 0
  else
    NameNo := EnemyPeople;

  LineWidth := 94;

  if Language = HEBREW then
  begin
    DrawTextAligned(X, Y + 2, SideNames[NameNo], 0);
    DrawImage(X + 94 + 2, Y, Images[Players[Player].Colour + FLAG_IMAGES]);
    DrawTextAligned(X, Y + 12, Text, 0);
  end
  else
  begin
    DrawTextAligned(X + 38, Y + 2, SideNames[NameNo], 0);
    DrawImage(X, Y, Images[Players[Player].Colour + FLAG_IMAGES]);
    DrawTextAligned(X + 38, Y + 12, Text, 0);
  end;
end;

{ Draws a player's report: the people, and the income and expenses of the year. An oil fountain brings $4 a year, and
  a home counts for $4 of "potential". Income never includes the oil, so crops and totals show too little by that
  much. }
{ FUNCTION: ISLE 1000:194f DrawReport }
procedure DrawReport(Player: Byte);
var
  Text1, Text2, Text3, Text4: string[8];
  I: Integer;
  OilCount: LongInt;
begin
  with Players[Player], Sides[Player] do
  begin
    DrawPanel(122, 31, 148, 28);
    DrawCaption(130, 34, Player, Messages[Language, 4]^);
    OilCount := 0;

    for I := 1 to Acn do
      if Objects[I].Owner = Player then
        case Objects[I].Kind of
          KIND_OIL: Inc(OilCount);
        end;

    Str(ArmySize(Player):3, Text1);
    Str(Count[KIND_PEASANT]:3, Text2);
    Str(Count[KIND_MONK]:3, Text3);
    Str(Count[KIND_HOME] * 4:3, Text4);

    if Language = HEBREW then
    begin
      LineWidth := 134;
      { logical 'צבא      : ' }
      DrawTextAligned(130, 60, Text1 + ' :      '#$80#$81#$96, 0);
      { logical 'איכרים   : ' }
      DrawTextAligned(130, 70, Text2 + ' :   '#$8D#$89#$98#$8B#$89#$80, 0);
      { logical 'נזירים   : ' }
      DrawTextAligned(130, 80, Text3 + ' :   '#$8D#$89#$98#$89#$86#$90, 0);
      { logical 'כוח יצור :$' }
      DrawTextAligned(130, 90, Text4 + '$: '#$98#$85#$96#$89' '#$87#$85#$8B, 0);
    end
    else
    begin
      DrawText(130, 60, 'Army     :' + Text1);
      DrawText(130, 70, 'Peasants :' + Text2);
      DrawText(130, 80, 'Monks    :' + Text3);
      DrawText(130, 90, 'Potential:' + Text4 + '$');
    end;

    Str(Income - MillBonus - OilCount * 4:4, Text1);
    Str(MillBonus:4, Text2);
    Str(OilCount * 4:4, Text3);

    if Language = HEBREW then
    begin
      LineWidth := 0;
      { logical 'הכנסות והוצאות שנתיות ' }
      DrawTextAligned(290, 108, ' '#$9A#$85#$89#$9A#$90#$99' '#$9A#$85#$80#$96#$85#$84#$85' ' +
        #$9A#$85#$91#$90#$8B#$84, 0);
      { logical 'יבול : $' }
      DrawTextAligned(290, 118, Text1 + '$ : '#$8C#$85#$81#$89, 0);
      { logical 'טחנות: $' }
      DrawTextAligned(290, 128, Text2 + '$ :'#$9A#$85#$90#$87#$88, 0);
      { logical 'נפט  : $' }
      DrawTextAligned(290, 138, Text3 + '$ :  '#$88#$94#$90, 0);
    end
    else
    begin
      DrawText(30, 108, 'Yearly income and expenses:');
      DrawText(44, 118, 'Crops:' + Text1 + '$');
      DrawText(44, 128, 'Mills:' + Text2 + '$');
      DrawText(44, 138, 'Oil  :' + Text3 + '$');
    end;

    Str(Income:4, Text1);
    Str(Spending:4, Text2);
    Str(Income - Spending:4, Text3);

    if Language = HEBREW then
    begin
      { logical 'סה"כ הכנסות : $' }
      DrawTextAligned(190, 118, Text1 + '$ : '#$9A#$85#$91#$90#$8B#$84' '#$8B'"'#$84#$91, 0);
      { logical 'סה"כ הוצאות : $' }
      DrawTextAligned(190, 128, Text2 + '$ : '#$9A#$85#$80#$96#$85#$84' '#$8B'"'#$84#$91, 0);
      { logical 'רווח        : $' }
      DrawTextAligned(190, 138, Text3 + '$ :        '#$87#$85#$85#$98, 0);
    end
    else
    begin
      DrawText(144, 118, 'Total income:' + Text1 + '$');
      DrawText(144, 128, 'Expenses    :' + Text2 + '$');
      DrawText(144, 138, 'Profits     :' + Text3 + '$');
    end;
  end;
end;

{ May this kind of building stand on the cell under a point? A home needs fertile ground, any other building only firm
  ground, and the cell must be free. }
{ FUNCTION: ISLE 1000:1f2b CanBuildAt }
function CanBuildAt(X, Y: Integer; Kind: Byte): Boolean;
var
  Cell: Integer;
  Terrain: ShortInt;
  Unused1, Unused2: Integer;
begin
  Cell := X div 16 * MapHeight + Y div 16;

  if (Cell < 0) or (Cell >= MapCells) then
    Terrain := 0
  else
    Terrain := Tiles[Map[Cell]].Terrain;

  CanBuildAt := ((Kind = KIND_HOME) and (Terrain >= 4) and (BuildCount^[Cell] = 0)) or
    ((Kind <> KIND_HOME) and (Terrain >= 3) and (BlockCount^[Cell] = 0));
end;

{ Shows the window with the small map, the size of the island, both sides' share of the homes and the fountains, also
  those not found yet. It stops with a division by zero if neither side has a home. }
{ FUNCTION: ISLE 1000:203a ShowIslandMap }
procedure ShowIslandMap;
var
  Key: Byte;
  I, N, Homes, FreeCells, Size, Fertile: Integer;
  Text1, Text2, Text3: string[8];
begin
  OpenWindow(16, 21, 295, 165);
  DrawSmallMap(94, 96, 2, 2, True);

  Size := 0;
  FreeCells := 0;
  Fertile := 0;

  for N := 0 to MapWidth * MapHeight - 1 do
    if Tiles[Map[N]].Terrain >= 1 then
    begin
      Inc(Size);

      if Tiles[Map[N]].Terrain >= 4 then
      begin
        Inc(Fertile);

        if BuildCount^[N] = 0 then
          Inc(FreeCells);
      end;
    end;

  Homes := Sides[1].Count[KIND_HOME] + Sides[0].Count[KIND_HOME];
  Str(100 * Sides[1].Count[KIND_HOME] div Homes:3, Text1);
  DrawText(186, 98, Text1 + '%');
  DrawImage(224, 94, Images[Players[1].Colour + FLAG_IMAGES]);

  if Sides[0].Count[KIND_HOME] > 0 then
  begin
    Str(100 * Sides[0].Count[KIND_HOME] div Homes:3, Text1);
    DrawText(186, 114, Text1 + '%');
    DrawImage(224, 110, Images[Players[0].Colour + FLAG_IMAGES]);
  end;

  N := 186;

  for I := 1 to Acn do
    if (Objects[I].Kind = KIND_UNCLAIMED) or (Objects[I].Kind = KIND_OIL) or (Objects[I].Kind = KIND_HEALING) then
    begin
      DrawImage(N, 142, Images[Objects[I].Ii + 2]);
      Inc(N, 16);
    end;

  Str(Size, Text1);
  Str(Fertile, Text2);
  Str(FreeCells, Text3);
  DrawPanel(170, 32, 124, 16);

  if Language = ENGLISH then
  begin
    DrawText(178, 36, IslandNames[Island]);
    DrawText(178, 50, 'Size    :' + Text1);
    DrawText(178, 60, 'Fertile :' + Text2);
    DrawText(178, 70, 'Free    :' + Text3);
    DrawText(178, 84, 'Population:');
    DrawText(178, 132, 'Resources:');
  end
  else
  begin
    LineWidth := 116;
    DrawTextAligned(174, 36, IslandNamesHeb[Island], 0);
    { logical 'שטח      :' }
    DrawTextAligned(178, 50, Text1 + ':      '#$87#$88#$99, 0);
    { logical 'שטח פורה :' }
    DrawTextAligned(178, 60, Text2 + ': '#$84#$98#$85#$94' '#$87#$88#$99, 0);
    { logical 'שטח פנוי :' }
    DrawTextAligned(178, 70, Text3 + ': '#$89#$85#$90#$94' '#$87#$88#$99, 0);
    { logical 'אוכלוסיה :' }
    DrawTextAligned(162, 84, ': '#$84#$89#$91#$85#$8C#$8B#$85#$80, 0);
    { logical 'אוצרות טבע:' }
    DrawTextAligned(166, 132, ':'#$92#$81#$88' '#$9A#$85#$98#$96#$85#$80, 0);
  end;

  N := 94;   { has no effect }
  ClearAreas;
  Key := RunDialog;
end;

{ Shows where one may build: the cells where only a home can't stand are dimmed, those closed to every building are
  black. Player is not used. }
{ FUNCTION: ISLE 1000:244a ShowLandUse }
procedure ShowLandUse(Player: Integer);
var
  Col, Row, Mark, Blocked, Cell: Integer;
begin
  SetDrawPage(1 - ShownPageNo);
  DrawMap;

  for Col := ViewX div 2 to ViewX div 2 + 20 do
    for Row := ViewY div 16 to ViewY div 16 + 20 do
    begin
      Cell := Col * MapHeight + Row;

      if (Cell >= 0) and (Cell < MapCells) then
      begin
        Mark := BuildCount^[Cell];
        Blocked := BlockCount^[Cell];

        if Mark > 0 then
          Mark := 1;

        if Blocked > 0 then
          Mark := 2;

        if (Mark < 2) and (Tiles[Map[Cell]].Terrain < 2) then
          Mark := 2;

        if (Mark = 0) and (Tiles[Map[Cell]].Terrain < 4) then
          Mark := 1;

        if Mark > 0 then
          DrawOnMap(Col * 16, Row * 16, Images[Mark + 14 - 1]);
      end;
    end;

  DrawAll;
  ShowPage(DrawPageNo);
  WaitKeyOrClick;
end;

{ Shows a player's money in the bottom bar, on both pages: the amount, and a pile of up to three coins for each $40,
  eight piles at most. }
{ FUNCTION: ISLE 1000:25bd ShowMoney }
procedure ShowMoney(Player: Integer);
var
  Pass: Byte;
  Coin, LastCoin, Pile, Left: Integer;
  MoneyText: string[6];
begin
  MoneyShown := Players[Player].Money div DOLLAR;
  Str(MoneyShown:4, MoneyText);

  for Pass := 0 to 1 do
  begin
    SetDrawPage(1 - DrawPageNo);
    DrawSprite(279, 204, Extra[90].W div 4, Extra[90].H, Extra[90].Data);
    Pile := 1;
    Left := MoneyShown;

    while (Left > 0) and (Pile <= 8) do
    begin
      LastCoin := Left div 40;
      Coin := 0;

      if LastCoin > 2 then
        LastCoin := 2;

      while Coin <= LastCoin do
      begin
        DrawSprite(CoinCol[Pile] * 3 + 276 + 16, CoinRow[Pile] * 2 + 205 + 15 - Coin * 4, Extra[91].W div 4,
          Extra[91].H, Extra[91].Data);
        Inc(Coin);
      end;

      Dec(Left, 40);
      Inc(Pile);
    end;

    DrawText(278, 205, MoneyText + '$');
  end;
end;

{ Shows the years of the whole game in the bottom bar, on both pages. }
{ FUNCTION: ISLE 1000:2719 ShowYear }
procedure ShowYear;
var
  YearText: string[5];
  Pass: Byte;
begin
  Str(Settings.GameYears:4, YearText);

  for Pass := 0 to 1 do
  begin
    SetDrawPage(1 - DrawPageNo);
    FillRect(9, 213, 39, 219, 0);
    DrawText(8, 213, YearText);
  end;
end;

{ The number of the Nth object whose picture is at a point of the map, or 0. Buildings come first; a unit inside a
  building is not found. }
{ FUNCTION: ISLE 1000:278e ObjectAtPoint }
function ObjectAtPoint(X, Y, Nth: Integer): Integer;
var
  I, X1, Y1, X2, Y2, ImageNo: Integer;
  Searching: Boolean;
begin
  I := 0;
  Searching := True;

  while (I < Acn) and Searching do
  begin
    Inc(I);

    if (Objects[I].Kind > KIND_SITE) and Objects[I].IsBuilding then
    begin
      ImageNo := Objects[I].Ii + Objects[I].Ci;
      X1 := Objects[I].X + Images[ImageNo].Dx - 4;
      Y1 := Objects[I].Y + Images[ImageNo].Dy - 4;
      X2 := X1 + Images[ImageNo].W + 7;
      Y2 := Y1 + Images[ImageNo].H + 7;

      if (X >= X1) and (X <= X2) and (Y >= Y1) and (Y <= Y2) then
        if Nth = 1 then
          Searching := False
        else
          Dec(Nth);
    end;
  end;

  if not Searching then
    ObjectAtPoint := I
  else
  begin
    I := 0;
    Searching := True;

    while (I < Acn) and Searching do
    begin
      Inc(I);

      if (Objects[I].Kind > KIND_SITE - 1) and not Objects[I].IsBuilding and (Objects[I].Kind <= KIND_HEALING) and
        (Objects[I].Order <> ORDER_TRAIN) then
      begin
        ImageNo := Objects[I].Ii + Objects[I].Ci;
        X1 := Objects[I].X + Images[ImageNo].Dx - 2;
        Y1 := Objects[I].Y + Images[ImageNo].Dy - 2;
        X2 := X1 + Images[ImageNo].W + 3;
        Y2 := Y1 + Images[ImageNo].H + 3;

        if (X >= X1) and (X <= X2) and (Y >= Y1) and (Y <= Y2) then
          if Nth = 1 then
            Searching := False
          else
            Dec(Nth);
      end;
    end;

    if Searching then
      ObjectAtPoint := 0
    else
      ObjectAtPoint := I;
  end;
end;

{ The class of the ground under a point: 0 is water or off the map, 2 and more can be walked on, 4 is fertile. }
{ FUNCTION: ISLE 1000:29f1 GroundAt }
function GroundAt(X, Y: Integer): ShortInt;
var
  Cell: Integer;
begin
  Cell := X div 16 * MapHeight + Y div 16;

  if (Cell >= 0) and (Cell < MapCells) then
    GroundAt := Tiles[Map[X div 16 * MapHeight + Y div 16]].Terrain
  else
    GroundAt := 0;
end;

{ Is this a unit or a building, and not inside another? Owner is not used, so a target that changes sides stays one. }
{ FUNCTION: ISLE 1000:2a6b IsLiveTarget }
function IsLiveTarget(ObjNo, Owner: Integer): Boolean;
begin
  IsLiveTarget := (Objects[ObjNo].Kind >= KIND_PEASANT) and (Objects[ObjNo].Order <> ORDER_TRAIN);
end;

{ Is this a unit or a building? Owner is not used here either. }
{ FUNCTION: ISLE 1000:2aa9 IsTarget }
function IsTarget(ObjNo, Owner: Integer): Boolean;
begin
  IsTarget := Objects[ObjNo].Kind >= KIND_PEASANT;
end;

{ Finds the unit or building nearest to an object that has another owner and is not inside a building. Nearest gets
  its number (0: none) and NearestDist its distance; Touching and InRange get the number too if it is near enough. }
{ FUNCTION: ISLE 1000:2ad5 FindNearestEnemy }
procedure FindNearestEnemy(ObjNo: Integer);
var
  Unused, X, Y: Integer;
begin
  if Acn = 0 then
    Exit;

  asm
      xor ax,ax
      mov InRange,ax
      mov Nearest,0
      mov Touching,ax
      mov NearestDist,10000
      mov ax,type TObject
      mov bx,ObjNo
      mul bx
      add ax,offset Objects
      mov si,ax
      mov bx,[si].TObject.X
      mov X,bx
      mov bx,[si].TObject.Y
      mov Y,bx
      mov bl,[si].TObject.Owner
      mov dl,bl
      mov cx,Acn
      mov si,offset Objects + type TObject
    @Next:
      mov al,[si].TObject.Owner
      cmp al,dl
      je @Skip
      mov al,[si].TObject.Kind
      cmp al,KIND_PEASANT
      jb @Skip
      mov al,[si].TObject.Order
      cmp al,ORDER_TRAIN
      je @Skip
      mov ax,[si].TObject.X
      sub ax,X
      jns @DxDone
      neg ax
    @DxDone:
      mov bx,ax
      mov ax,[si].TObject.Y
      sub ax,Y
      jns @DyDone
      neg ax
    @DyDone:
      shl ax,1
      cmp ax,bx
      jge @Compare
      mov ax,bx
    @Compare:
      cmp ax,NearestDist
      jge @Skip
      mov NearestDist,ax
      mov Nearest,cx
    @Skip:
      add si,type TObject
      loop @Next
  end;

  { the loop counts down }
  if Nearest > 0 then
  begin
    Nearest := Acn - Nearest + 1;

    if NearestDist <= 8 then
      Touching := Nearest;

    if NearestDist <= 96 then
      InRange := Nearest;
  end;
end;

{ The same for what a monk may be sent to: a peasant or a peasants' home. Touching and InRange are only cleared. }
{ FUNCTION: ISLE 1000:2b9b FindPeasantOrHome }
procedure FindPeasantOrHome(ObjNo: Integer);
var
  Unused1, Unused2, Unused3, X, Y, Unused4, Unused5, Unused6: Integer;
begin
  if Acn = 0 then
    Exit;

  asm
      xor ax,ax
      mov InRange,ax
      mov Nearest,0
      mov Touching,ax
      mov NearestDist,10000
      mov ax,type TObject
      mov bx,ObjNo
      mul bx
      add ax,offset Objects
      mov si,ax
      mov bx,[si].TObject.X
      mov X,bx
      mov bx,[si].TObject.Y
      mov Y,bx
      mov bl,[si].TObject.Owner
      mov dl,bl
      mov cx,Acn
      mov si,offset Objects + type TObject
    @Next:
      mov al,[si].TObject.Owner
      cmp al,dl
      je @Skip
      mov al,[si].TObject.Kind
      cmp al,KIND_PEASANT
      je @Found
      cmp al,KIND_HOME
      jne @Skip
    @Found:
      mov ax,[si].TObject.X
      sub ax,X
      jns @DxDone
      neg ax
    @DxDone:
      mov bx,ax
      mov ax,[si].TObject.Y
      sub ax,Y
      jns @DyDone
      neg ax
    @DyDone:
      shl ax,1
      cmp ax,bx
      jge @Compare
      mov ax,bx
    @Compare:
      cmp ax,NearestDist
      jge @Skip
      mov NearestDist,ax
      mov Nearest,cx
    @Skip:
      add si,type TObject
      loop @Next
  end;

  if Nearest > 0 then
    Nearest := Acn - Nearest + 1;
end;

{ The same for units only, those inside buildings too. InRange gets the unit's number if the object can shoot that
  far: 48 pixels, or the reach of the tower that it is in. }
{ FUNCTION: ISLE 1000:2c44 FindEnemyInRange }
procedure FindEnemyInRange(ObjNo: Integer);
var
  Unused1, Unused2, Unused3, Unused4, X, Y, Unused5, Unused6, Range: Integer;
begin
  if Acn = 0 then
    Exit;

  asm
      xor ax,ax
      mov InRange,ax
      mov Nearest,0
      mov Touching,ax
      mov NearestDist,10000
      mov ax,type TObject
      mov bx,ObjNo
      mul bx
      add ax,offset Objects
      mov si,ax
      mov bx,[si].TObject.X
      mov X,bx
      mov bx,[si].TObject.Y
      mov Y,bx
      mov bl,[si].TObject.Owner
      mov dl,bl
      mov cx,Acn
      mov si,offset Objects + type TObject
    @Next:
      mov al,[si].TObject.Owner
      cmp al,dl
      je @Skip
      mov al,[si].TObject.Kind
      cmp al,KIND_PEASANT
      jb @Skip
      cmp al,KIND_SPY
      ja @Skip
      mov ax,[si].TObject.X
      sub ax,X
      jns @DxDone
      neg ax
    @DxDone:
      mov bx,ax
      mov ax,[si].TObject.Y
      sub ax,Y
      jns @DyDone
      neg ax
    @DyDone:
      shl ax,1
      cmp ax,bx
      jge @Compare
      mov ax,bx
    @Compare:
      cmp ax,NearestDist
      jge @Skip
      mov NearestDist,ax
      mov Nearest,cx
    @Skip:
      add si,type TObject
      loop @Next
  end;

  if Nearest > 0 then
  begin
    Nearest := Acn - Nearest + 1;

    if Objects[ObjNo].Order = ORDER_TRAIN then
      Range := Objects[Objects[ObjNo].Resident].Reach
    else
      Range := 48;

    if NearestDist <= Range then
      InRange := Nearest;
  end;
end;

{ Moves an object one step towards its destination. Before water it drops one direction of a diagonal step, or starts
  to go round the obstacle, by the left or by the right at random. }
procedure StepObject(ObjNo, SpeedX, SpeedY: Integer);
var
  Unused1, NewX, NewY, DirX, DirY, Tries, Unused2: Integer;
  Obj: PObject;

  { Turns a step by 90 degrees: to the left if Direction is 1, else to the right. }
  { FUNCTION: ISLE 1000:2d29 TurnStep }
  procedure TurnStep(var X, Y: Integer; Direction: Integer);
  var
    OldY: Integer;
  begin
    if Direction = 1 then
    begin
      OldY := Y;
      Y := -X;
      X := OldY;
    end
    else
    begin
      OldY := Y;
      Y := X;
      X := -OldY;
    end;
  end;

{ FUNCTION: ISLE 1000:2d85 StepObject }
begin
  Obj := @Objects[ObjNo];

  with Obj^ do
  begin
    if Mode = MODE_OBSTACLE then
    begin
      DirY := StepY;
      DirX := StepX;
      TurnStep(DirX, DirY, TurnDir);
      Tries := 4;

      while (Tries > 0) and (GroundAt(X + DirX * SpeedX, Y + DirY * SpeedY) < 2) do
      begin
        TurnStep(DirX, DirY, 1 - TurnDir);
        Dec(Tries);
      end;

      if Tries = 0 then
      begin
        StepX := 0;
        StepY := 0;
        Exit;
      end;

      NewX := X + DirX * SpeedX;
      NewY := Y + DirY * SpeedY;

      if (NewX = Dx) or (NewY = Dy) then
        Mode := MODE_DUCH;
    end
    else
    begin
      Tries := 1;

      if X > Dx + SpeedX - 1 then
        DirX := -1
      else if X < Dx - SpeedX + 1 then
        DirX := 1
      else
      begin
        X := Dx;
        DirX := 0;
      end;

      if Y > Dy + SpeedY - 1 then
        DirY := -1
      else if Y < Dy - SpeedY + 1 then
        DirY := 1
      else
      begin
        Y := Dy;
        DirY := 0;
      end;

      if (DirX = 0) and (DirY = 0) then
      begin
        Mode := MODE_ORDER_DONE;
        Exit;
      end;

      NewX := X + DirX * SpeedX;
      NewY := Y + DirY * SpeedY;

      if GroundAt(NewX, NewY) < 2 then
        if (DirX <> 0) and (DirY <> 0) then
        begin
          if GroundAt(X, NewY) < 2 then
          begin
            if GroundAt(NewX, Y) < 2 then
            begin
              if Random(2) = 0 then
                DirY := 0
              else
                DirX := 0;

              StepX := DirX;
              StepY := DirY;
              TurnDir := Random(2);
              TurnStep(StepX, StepY, 1 - TurnDir);
              Mode := MODE_OBSTACLE;
              DirX := 0;   { these two have no effect }
              DirY := 0;
              Exit;
            end
            else
            begin
              DirY := 0;
              NewY := Y;
            end;
          end
          else
          begin
            DirX := 0;
            NewX := X;
          end;
        end
        else
        begin
          StepX := DirX;
          StepY := DirY;
          TurnDir := Random(2);
          TurnStep(StepX, StepY, 1 - TurnDir);
          Mode := MODE_OBSTACLE;
          DirX := 0;   { nor do these }
          DirY := 0;
          Exit;
        end;
    end;

    if Tries > 0 then   { always so here }
    begin
      X := NewX;
      Y := NewY;
      StepX := DirX;
      StepY := DirY;
      Facing := 0;

      if DirX <> 0 then
      begin
        if Ci = 6 then
          Ci := 5
        else
          Ci := 6;

        if DirX < 0 then
          Facing := -1;
      end
      else if DirY > 0 then
      begin
        if Ci = 2 then
          Ci := 1
        else
          Ci := 2;
      end
      else if DirY < 0 then
        if Ci = 4 then
          Ci := 3
        else
          Ci := 4;
    end;
  end;
end;
