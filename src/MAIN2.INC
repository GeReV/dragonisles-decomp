{ Included in ISLE.PAS, the second part of the main program: orders for the units, their moves and fights, farming,
  the message area, buildings that fall or are started, the player's dragon, saved games, the options and report
  windows, the attacks of the computer, and the player's input. }

type
  TDescription = string[20];          { of a saved game }

const
  { scan codes of the letter keys and others that KBD does not name }
  SC_1 = 2; SC_7 = 8; SC_8 = 9; SC_TAB = 15; SC_W = 17; SC_E = 18; SC_T = 20; SC_Y = 21; SC_U = 22; SC_I = 23;
  SC_O = 24; SC_P = 25; SC_A = 30; SC_S = 31; SC_D = 32; SC_F = 33; SC_G = 34; SC_H = 35; SC_K = 37; SC_L = 38;
  SC_B = 48; SC_N = 49; SC_M = 50; SC_F2 = 60; SC_HOME = 71; SC_PGUP = 73; SC_GREY_PLUS = 78; SC_END = 79;
  SC_PGDN = 81;

  RIPE = 3;                      { a ripe field is this much above its CropCell }
  CASTLE_IMAGE = 62;             { a castle is a tower with this picture }
  FIRE_PRICE = 320 * DOLLAR;     { of a ball of fire }
  COMMAND_RELEASE = 9;           { a GroupCommand that is not an order: go free }
  EMPTY_SLOT = #1;               { the description of a slot without a saved game }

  { the message area: MessageLines }
  MESSAGE_LINES = 4; MESSAGE_WIDTH = 25;

{ these three stand in the next part }
procedure OrderUnitTo(ObjNo, X, Y: Integer; Spread: Boolean); forward;
procedure ControlObject(X, Y: Integer; Player: Byte); forward;
procedure ShowObjectDebug(X, Y: Integer; Player: Byte); forward;

{ Sends an object walking to a point, unless the ground there can't be walked on. }
{ FUNCTION: ISLE 1000:314a WalkTo }
procedure WalkTo(Obj: PObject; X, Y: Integer);
begin
  if GroundAt(X, Y) < 2 then
    Exit;

  Obj^.Dx := X;
  Obj^.Dy := Y;
  Obj^.Mode := MODE_DUCH;
end;

{ Orders a unit to go to another object. }
{ FUNCTION: ISLE 1000:3183 OrderGo }
procedure OrderGo(var Obj: TObject; Target: Integer);
begin
  Obj.Follow := Target;
  Obj.Order := ORDER_GO_TO;
  Obj.Mode := MODE_DUCH;
end;

{ Orders a unit to attack another object. }
{ FUNCTION: ISLE 1000:31ab OrderAttack }
procedure OrderAttack(var Obj: TObject; Target: Integer);
begin
  Obj.Follow := Target;
  Obj.Order := ORDER_ATTACK;
  Obj.Mode := MODE_DUCH;
end;

{ Lets a unit stroll about its post; one that is too far away goes back to it. }
{ FUNCTION: ISLE 1000:31d3 StrollNearPost }
procedure StrollNearPost(Obj: PObject);
begin
  with Obj^ do
    if (Abs(X - PostX) > 80) or (Abs(Y - PostY) > 40) then
      WalkTo(Obj, PostX, PostY)
    else if (Mode = MODE_ORDER_DONE) or (Mode = MODE_READY) or (Random(30) = 0) then
      WalkTo(Obj, Integer(Random(60)) * 2 + X - 60, Integer(Random(80)) + Y - 40);
end;

{ Keeps a unit after the enemy unit it follows, or after the nearest one if that is gone. }
{ FUNCTION: ISLE 1000:328b PursueUnit }
procedure PursueUnit(Obj: PObject);
begin
  with Obj^ do
    if (Follow = 0) or not IsLiveTarget(Follow, Owner) then
    begin
      Follow := Nearest;

      if Follow > 0 then
        WalkTo(Obj, Objects[Follow].X, Objects[Follow].Y)
      else
        Mode := MODE_READY;
    end
    else
    begin
      Dx := Objects[Follow].X;
      Dy := Objects[Follow].Y;

      if Mode <> MODE_OBSTACLE then
        Mode := MODE_DUCH;
    end;
end;

{ The same for a target that may be a building, or inside one. }
{ FUNCTION: ISLE 1000:3353 PursueBuilding }
procedure PursueBuilding(Obj: PObject);
begin
  with Obj^ do
    if (Follow = 0) or not IsTarget(Follow, Owner) then
    begin
      Follow := Nearest;

      if Follow > 0 then
        WalkTo(Obj, Objects[Follow].X, Objects[Follow].Y)
      else
        Mode := MODE_READY;
    end
    else if Mode <> MODE_OBSTACLE then
      WalkTo(Obj, Objects[Follow].X, Objects[Follow].Y);
end;

{ The temple of a side that is nearest to a point, or 0. }
{ FUNCTION: ISLE 1000:340e NearestTemple }
function NearestTemple(X, Y, Owner: Integer): Integer;
var
  I, Distance, DistanceY, BestDistance, Best: Integer;
begin
  I := 1;
  BestDistance := 10000;
  Best := 0;

  while I <= Acn do
  begin
    if (Objects[I].Kind = KIND_TEMPLE) and (Objects[I].Owner = Owner) then
    begin
      Distance := Abs(Objects[I].X - X);
      DistanceY := Abs(Objects[I].Y - Y) * 2;

      if Distance < DistanceY then
        Distance := DistanceY;

      if Distance < BestDistance then
      begin
        BestDistance := Distance;
        Best := I;
      end;
    end;

    Inc(I);
  end;

  NearestTemple := Best;
end;

{ A unit that holds a post: an enemy in range draws it out, otherwise it goes back. A badly hurt unit of the computer
  leaves its post for a temple. }
{ FUNCTION: ISLE 1000:34bd HoldPost }
procedure HoldPost(ObjNo: Integer);
var
  Enemy: Integer;
begin
  with Objects[ObjNo] do
  begin
    Enemy := InRange;

    if Enemy > 0 then
      WalkTo(@Objects[ObjNo], Objects[Enemy].X, Objects[Enemy].Y)
    else if (X = PostX) and (Y = PostY) then
    begin
      Ci := 0;

      if (Sides[1].Count[KIND_TEMPLE] > 0) and (Owner = 1) and (InitDamage div 4 > Hp) then
      begin
        Order := ORDER_GO_TO;
        Follow := NearestTemple(X, Y, Owner);
        Mode := MODE_DUCH;
      end;
    end
    else
      WalkTo(@Objects[ObjNo], PostX, PostY);
  end;
end;

{ Makes a puff at a badly hurt unit. How often depends on its wounds and on the level of detail. }
{ FUNCTION: ISLE 1000:35bc ShowWounds }
procedure ShowWounds(ObjNo: Integer);
var
  Unused, PuffX: Integer;
begin
  if (Objects[ObjNo].Hp > Objects[ObjNo].InitDamage div 2) or (DetailLevel = 0) or
    (Objects[ObjNo].Order = ORDER_TRAIN) then
    Exit;

  if (DetailLevel = 3) and (Objects[ObjNo].Ci = 0) then
    PuffX := Objects[ObjNo].X
  else if Objects[ObjNo].Mode = MODE_FIGHTING then
  begin
    if Objects[ObjNo].Facing >= 0 then
      PuffX := Objects[ObjNo].X - 5
    else
      PuffX := Objects[ObjNo].X + 7;
  end
  else
    Exit;

  if (Objects[ObjNo].Hp >= Objects[ObjNo].InitDamage div 4) and not Blink then
    Exit;

  NewObject(PuffX - 1 + Random(3), Objects[ObjNo].Y + 1, Random(2) + 28, KIND_PARTICLE, ORDER_NONE, False, 0, 0, 0);
  Objects[Gac].StepX := -1 + Random(3);
  Objects[Gac].Follow := Random(3) + 5;
  Objects[Gac].Mode := MODE_PUFF;
end;

{ Takes hit points from an object, down to 0. }
{ FUNCTION: ISLE 1000:373d DamageObject }
procedure DamageObject(ObjNo, Damage: Integer);
begin
  if Objects[ObjNo].Hp <= Damage then
    Objects[ObjNo].Hp := 0
  else
    Dec(Objects[ObjNo].Hp, Damage);
end;

{ Kills a unit. One inside a building is gone at once, any other is shown dying first. }
{ FUNCTION: ISLE 1000:377b KillUnit }
procedure KillUnit(ObjNo, FirstFrame: Integer);
begin
  if (MarkKind = 1) and (MarkedUnit = ObjNo) then
    MarkKind := 0;

  Dec(Sides[Objects[ObjNo].Owner].Count[Objects[ObjNo].Kind]);

  if (Objects[ObjNo].Order = ORDER_DEFEND) and (Objects[ObjNo].Owner = 1) then
    Inc(Plan.FreePosts);

  if Objects[ObjNo].Order = ORDER_TRAIN then
  begin
    Dec(Objects[Objects[ObjNo].Resident].Occupants);
    Objects[ObjNo].Kind := KIND_FREE;
  end
  else
  begin
    Objects[ObjNo].Kind := KIND_DYING;
    Objects[ObjNo].Ci := FirstFrame;
    Objects[ObjNo].Resident := 3;
    Objects[ObjNo].Facing := 0;
  end;
end;

{ One turn of a unit in a fight. The second picture of a stroke is the blow. Cavalry and battering rams have one
  stroke, the others two. Between strokes a unit pauses at random, but not near a statue (StepX is 1) or near the
  dragon of its side. }
{ FUNCTION: ISLE 1000:3855 FightTurn }
procedure FightTurn(ObjNo, FirstFrame: Integer);
begin
  with Objects[ObjNo] do
  begin
    if TurnMod24 = 0 then
      if Hp > 3 then
        Dec(Hp, 3)
      else
        Hp := 0;

    if (Kind = KIND_CAVALRY) or (Kind = KIND_RAM) then
    begin
      if (Ci = FirstFrame) and ((StepX = 1) or (Random(2) = 0) or
        ((Abs(Dragons[Owner].X - X) < 128) and (Abs(Dragons[Owner].Y - Y) < 64))) then
        Inc(Ci)
      else if Ci = FirstFrame + 1 then
      begin
        Inc(Ci);
        DamageObject(Opponent, Strength);

        if Objects[Opponent].IsBuilding then
          RequestSoundAt(6, X, Y)
        else
          RequestSoundAt(5, X, Y);
      end
      else
        Ci := FirstFrame;
    end
    else
    begin
      if ((Ci = FirstFrame) or (Ci = FirstFrame + 3)) and ((StepX = 1) or (Random(2) = 0) or
        ((Abs(Dragons[Owner].X - X) < 128) and (Abs(Dragons[Owner].Y - Y) < 64))) then
        Inc(Ci)
      else if (Ci = FirstFrame + 1) or (Ci = FirstFrame + 4) then
      begin
        Inc(Ci);
        DamageObject(Opponent, Strength);

        if Objects[Opponent].IsBuilding then
          RequestSoundAt(6, X, Y)
        else
          RequestSoundAt(5, X, Y);
      end
      else
        Ci := FirstFrame + Random(2) * 3;
    end;

    if (Objects[Opponent].Kind < KIND_PEASANT) or (Objects[Opponent].Mode <> MODE_FIGHTING) or
      (Objects[Opponent].Owner = Owner) then
    begin
      Mode := MODE_READY;
      StepX := 0;
      StepY := 0;
      Facing := 0;

      if Kind = KIND_RAM then
        Dec(X, 8);
    end;
  end;
end;

{ Charges a player and records the spending. The caller has checked that the money is enough. }
{ FUNCTION: ISLE 1000:3b26 PayUpkeep }
procedure PayUpkeep(Player, Amount: Integer);
begin
  Dec(Players[Player].Money, Amount);
  Inc(Players[Player].Spending, Amount);
end;

{ A peasant's work on the field where it stands: it begins to harvest a ripe field, sows its crop on a free one, or
  tends one that grows. Follow is its crop, or the time left to harvest. }
{ FUNCTION: ISLE 1000:3b5b FarmStep }
procedure FarmStep(ObjNo: Integer);
var
  Unused1, Tile, Cell, Unused2: Integer;
begin
  with Objects[ObjNo] do
  begin
    if (CropCell[0] <> Follow) and (CropCell[1] <> Follow) and (CropCell[2] <> Follow) then
      Follow := CropCell[Random(3)];

    Cell := X div 16 * MapHeight + Y div 16;
    Tile := Map[Cell];

    if (Tile = CropCell[0] + RIPE) or (Tile = CropCell[1] + RIPE) or (Tile = CropCell[2] + RIPE) then
    begin
      Mode := MODE_HARVEST;
      Follow := 10;
      Exit;
    end
    else if (BlockCount^[Cell] = 0) and ((Tile = 2) or (Tile = Follow)) and ((Ci = 6) or (Ci = 7)) then
    begin
      Map[Cell] := Follow;

      if Facing >= 0 then
        Ci := X mod 8 div 2 + 9
      else
        Ci := 12 - X mod 8 div 2;
    end
    else if (Tile >= CropCell[0]) and ((Ci = 6) or (Ci = 7)) then
      if Facing >= 0 then
        Ci := X mod 8 div 2 + 13
      else
        Ci := 16 - X mod 8 div 2;
  end;
end;

{ One turn of a unit that harvests, walks or stands. A field that has been harvested gets its next picture. }
{ FUNCTION: ISLE 1000:3d2b MoveOrHarvest }
procedure MoveOrHarvest(ObjNo, SpeedX, SpeedY: Integer);
var
  Cell: Integer;
begin
  with Objects[ObjNo] do
    if Mode = MODE_HARVEST then
    begin
      Cell := X div 16 * MapHeight + Y div 16;

      if (Map[Cell] = CropCell[0] + RIPE) or (Map[Cell] = CropCell[1] + RIPE) or
        (Map[Cell] = CropCell[2] + RIPE) then
        if Follow > 0 then
        begin
          if Ci = 7 then
            Ci := 8
          else
            Ci := 7;

          Dec(Follow);
        end
        else
        begin
          Follow := Map[Cell] - RIPE;
          Mode := MODE_READY;
          Inc(Map[Cell]);
        end
      else
      begin
        Follow := CropCell[Random(3)];
        Mode := MODE_READY;
      end;
    end
    else if (Mode = MODE_DUCH) or (Mode = MODE_OBSTACLE) then
      StepObject(ObjNo, SpeedX, SpeedY)
    else if (Mode = MODE_ORDER_DONE) or (Mode = MODE_READY) then
      Ci := 0;
end;

{ One turn of an archer: with an enemy in range it turns to him and shoots, every other time; otherwise it walks on. }
{ FUNCTION: ISLE 1000:3e7d MoveArcher }
procedure MoveArcher(ObjNo, SpeedX, SpeedY: Integer);
var
  Enemy, Unused, DistanceX, DistanceY: Integer;
  Obj: PObject;
begin
  Obj := @Objects[ObjNo];

  with Obj^ do
  begin
    Enemy := InRange;
    Facing := 0;

    if (Enemy > 0) and (Random(2) = 0) then
    begin
      SiteOrShot := Enemy;
      Mode := MODE_SHOOTING;
      DistanceX := Objects[SiteOrShot].X - X;
      DistanceY := Objects[SiteOrShot].Y - Y;

      if Abs(DistanceX) * 4 < Abs(DistanceY) then
        if DistanceY < 0 then
          Ci := 10
        else
          Ci := 8
      else if DistanceX > 0 then
        Ci := 12
      else
      begin
        Ci := 12;
        Facing := -1;
      end;
    end;

    if (Order <> ORDER_TRAIN) and ((Mode = MODE_DUCH) or (Mode = MODE_OBSTACLE)) then
      StepObject(ObjNo, SpeedX, SpeedY);

    if (Mode = MODE_ORDER_DONE) or (Mode = MODE_READY) then
      Ci := 0;
  end;
end;

{ Sets a peasant to farm the field where it stands, with a crop chosen at random. }
{ FUNCTION: ISLE 1000:3fb9 OrderWork }
procedure OrderWork(Obj: PObject);
begin
  Obj^.Order := ORDER_WORK;
  Obj^.PostX := Obj^.X;
  Obj^.PostY := Obj^.Y;
  Obj^.Mode := MODE_READY;
  Obj^.PostX := Obj^.PostX - Obj^.PostX mod 16;
  Obj^.PostY := Obj^.PostY - Obj^.PostY mod 16 + 8;
  Obj^.Dx := Obj^.PostX;
  Obj^.Dy := Obj^.PostY;
  Obj^.Follow := CropCell[Random(3)];
end;

{ Looks for a place for a peasant's home round a unit, in three rings of map cells, each wider than the one before,
  and sends the unit to the first one. If there is none, the unit farms. }
procedure FindHomeSite(Obj: PObject);
var
  Side, StepsX, StepsY, X, Y, HalfWidth, HalfHeight: Integer;

  { FUNCTION: ISLE 1000:4069 OrderGoSettle }
  procedure OrderGoSettle(SiteX: Integer);
  begin
    Obj^.Dx := SiteX;
    Obj^.Dy := Y;
    Obj^.Order := ORDER_GO_SETTLE;
    Obj^.Mode := MODE_DUCH;
  end;

{ FUNCTION: ISLE 1000:40af FindHomeSite }
begin
  Side := Obj^.Owner;  { never used }
  HalfWidth := 5;
  HalfHeight := 4;
  X := Obj^.X - HalfWidth * 16;
  Y := Obj^.Y - HalfHeight * 16;
  X := X - X mod 16 + 8;
  Y := Y - Y mod 16 + 7;

  while HalfWidth < 10 do
  begin
    StepsX := HalfWidth * 2 - 1;

    while StepsX > 0 do
    begin
      if CanBuildAt(X, Y, KIND_HOME) then
      begin
        OrderGoSettle(X);
        Exit;
      end;

      Dec(StepsX);
      Inc(X, 16);
    end;

    StepsY := HalfHeight * 2;

    while StepsY > 0 do
    begin
      if CanBuildAt(X, Y, KIND_HOME) then
      begin
        OrderGoSettle(X);
        Exit;
      end;

      if CanBuildAt(X + 16, Y, KIND_HOME) then
      begin
        OrderGoSettle(X + 16);
        Exit;
      end;

      Dec(StepsY);
      Inc(Y, 16);
    end;

    StepsX := HalfWidth * 2 - 1;

    while StepsX > 0 do
    begin
      if CanBuildAt(X, Y, KIND_HOME) then
      begin
        OrderGoSettle(X);
        Exit;
      end;

      Dec(StepsX);
      Dec(X, 16);
    end;

    StepsY := HalfHeight * 2;

    while StepsY > 0 do
    begin
      if CanBuildAt(X, Y, KIND_HOME) then
      begin
        OrderGoSettle(X);
        Exit;
      end;

      if CanBuildAt(X - 16, Y, KIND_HOME) then
      begin
        OrderGoSettle(X - 16);
        Exit;
      end;

      Dec(StepsY);
      Dec(Y, 16);
    end;

    Dec(X, 32);
    Dec(Y, 16);
    Inc(HalfWidth, 2);
    Inc(HalfHeight);
  end;

  OrderWork(Obj);
end;

{ Bursts a building or a fountain into debris: one piece for each row of its picture, each a pixel higher than the
  one before. }
{ FUNCTION: ISLE 1000:425b BurstObject }
procedure BurstObject(Kind: ShortInt; X, Y: Integer);
var
  I, ImageNo, Pieces, Height: Integer;
begin
  ImageNo := DebrisTab[Kind, 0];
  Pieces := DebrisTab[Kind, 1];
  Height := Images[UnitPic[Kind]].H;
  Pieces := Pieces * 2;  { never used: the height took its place }

  for I := 1 to Height do
  begin
    NewObject(X + Random(9) - 4, Y, ImageNo, KIND_PARTICLE, ORDER_NONE, False, 0, 0, 0);
    Objects[Gac].Ci := Random(2);
    Objects[Gac].StepX := Random(16) - 8;
    Objects[Gac].StepY := -6 - Random(2);
    Objects[Gac].Mode := MODE_BUZZER;
    Objects[Gac].Follow := I;
  end;
end;

{ Draws the four message lines on both pages, the oldest first. }
{ FUNCTION: ISLE 1000:4387 DrawMessages }
procedure DrawMessages;
var
  Page, Line, Y: Byte;
begin
  LineWidth := 200;

  for Page := 0 to 1 do
  begin
    SetDrawPage(1 - DrawPageNo);
    FillRect(59, 204, 258, 235, 45);
    Y := 204;
    Line := MessageTop;

    while Y < 236 do
    begin
      DrawTextAligned(59, Y, MessageLines[Line], 0);
      Inc(Y, 8);
      Inc(Line);

      if Line = MESSAGE_LINES then
        Line := 0;
    end;
  end;
end;

{ Adds a message to the message area, broken into lines of 25 characters at the spaces. A longer word would overrun
  Piece; no message has one. }
{ FUNCTION: ISLE 1000:4421 AddMessage }
procedure AddMessage(Text: string);
var
  I, J, Len: Integer;
  Piece: string[MESSAGE_WIDTH];
begin
  I := 1;
  MessageLines[MessageTop] := '';

  while I <= Length(Text) do
  begin
    Piece := '';

    while (I <= Length(Text)) and (Text[I] <> ' ') do
    begin
      Inc(Piece[0]);
      Piece[Length(Piece)] := Text[I];
      Inc(I);
    end;

    Len := Length(MessageLines[MessageTop]);

    if Length(Piece) + Len > MESSAGE_WIDTH then
    begin
      Inc(MessageTop);

      if MessageTop = MESSAGE_LINES then
        MessageTop := 0;

      MessageLines[MessageTop] := '';
      Len := 0;
    end;

    for J := 1 to Length(Piece) do
      MessageLines[MessageTop][Len + J] := Piece[J];

    MessageLines[MessageTop][0] := Chr(Length(Piece) + Len);

    while (I <= Length(Text)) and (Text[I] = ' ') do
    begin
      Inc(I);

      if Length(MessageLines[MessageTop]) = MESSAGE_WIDTH then
      begin
        Inc(MessageTop);

        if MessageTop = MESSAGE_LINES then
          MessageTop := 0;

        MessageLines[MessageTop] := ' ';
      end
      else
        MessageLines[MessageTop] := MessageLines[MessageTop] + ' ';
    end;
  end;

  Inc(MessageTop);

  if MessageTop = MESSAGE_LINES then
    MessageTop := 0;

  DrawMessages;
end;

{ The name of an object in the player's language. A building site has the name of what is being built. }
{ FUNCTION: ISLE 1000:4603 ObjectName }
function ObjectName(ObjNo: Integer): TCaption;
var
  Kind: ShortInt;
begin
  if Objects[ObjNo].IsBuilding then
    Kind := Objects[ObjNo].RealKind
  else
    Kind := Objects[ObjNo].Kind;

  if (Kind = KIND_TOWER) and (Objects[ObjNo].Ii = CASTLE_IMAGE) then
    Kind := KIND_CASTLE;

  if Language = HEBREW then
    ObjectName := KindNamesHeb[Kind]
  else
    ObjectName := KindNames[Kind];
end;

{ Adds a message about a kind of object. Hebrew is stored in the order of the screen, so there the text comes first. }
{ FUNCTION: ISLE 1000:46a8 AddKindMessage }
procedure AddKindMessage(Kind: ShortInt; Text: TCaption);
begin
  if Language = HEBREW then
    AddMessage(Text + ' ' + KindNamesHeb[Kind])
  else
    AddMessage(KindNames[Kind] + ' ' + Text);
end;

{ True while a building or a site has hit points. At 0 it falls: it leaves its owner's count and the maps, and a
  building bursts and leaves rubble. The enemy's castle gives the player 50 to 499 $. }
{ FUNCTION: ISLE 1000:473f BuildingStands }
function BuildingStands(ObjNo: Integer): Boolean;
var
  Cell, Loot: Integer;
  Obj: PObject;
  Number: string[5];
begin
  Obj := @Objects[ObjNo];

  if Obj^.Hp = 0 then
  begin
    if (Obj^.Owner = 1) and (Obj^.Kind = KIND_TOWER) and (Obj^.Ii = CASTLE_IMAGE) and (Island < 10) then
    begin
      Loot := Random(450) + 50;
      Str(Loot, Number);
      AddMessage(Number + Messages[Language, 54]^);
      Players[0].Money := Players[0].Money + Loot * DOLLAR;
      ShowMoney(0);
    end;

    Dec(Sides[Obj^.Owner].Count[Obj^.RealKind]);

    if (MarkKind = 1) and (MarkedUnit = ObjNo) then
      MarkKind := 0;

    if Obj^.Owner = 0 then
      AddKindMessage(Obj^.RealKind, Messages[Language, 1]^);

    { from here on Resident is the time that the remains stay; it lies over RealKind }
    if Obj^.Kind <> KIND_SITE then
    begin
      RequestSoundAt(10, Obj^.X, Obj^.Y);
      BurstObject(Obj^.Kind, Obj^.X, Obj^.Y);
      Cell := Obj^.X div 16 * MapHeight + Obj^.Y div 16;  { never used }
      NewObject(Obj^.X, Obj^.Y, 23, KIND_BLAST, ORDER_NONE, False, 0, 3, 0);
      Objects[Gac].Ci := -1;
      Objects[Gac].Mode := MODE_BUZZER;
      Obj^.Kind := KIND_RUBBLE;

      if Obj^.RealKind = KIND_WIND_MILL then
        Inc(Obj^.Ii, 2);

      Obj^.Ci := 3;

      if Island = 10 then
        Obj^.Resident := 255
      else
        Obj^.Resident := 18;
    end
    else
    begin
      Obj^.Kind := KIND_GONE;
      Obj^.Resident := 3;
    end;

    BuildingStands := False;

    { the pictures of the three peasants' homes }
    if (Obj^.Ii = HOME_IMAGE_1) or (Obj^.Ii = HOME_IMAGE) or (Obj^.Ii = HOME_IMAGE_2) then
      RemoveHomeArea(Obj^.X, Obj^.Y)
    else
      RemoveBuildingArea(Obj^.X, Obj^.Y);
  end
  else
    BuildingStands := True;
end;

{ Shows a picture of a unit in a fight, and lets it stand again when its opponent is dead or fights another. }
{ FUNCTION: ISLE 1000:49ab StandInFight }
procedure StandInFight(ObjNo, FirstFrame: Integer);
begin
  with Objects[ObjNo] do
  begin
    Ci := FirstFrame;

    if (Objects[Opponent].Hp = 0) or (Objects[Opponent].Opponent <> ObjNo) then
    begin
      Mode := MODE_READY;
      Facing := 0;
    end;
  end;
end;

{ Takes money from a player, down to 0. }
{ FUNCTION: ISLE 1000:4a13 TakeMoney }
procedure TakeMoney(Player, Amount: Integer);
begin
  if Players[Player].Money < Amount then
    Players[Player].Money := 0
  else
    Dec(Players[Player].Money, Amount);
end;

{ A builder starts a building where he stands: its owner pays, and the new object is turned into a building site. }
{ FUNCTION: ISLE 1000:4a6f StartBuilding }
procedure StartBuilding(ObjNo: Integer; BuildingKind: ShortInt);
var
  Unused: Integer;
begin
  with Objects[ObjNo] do
  begin
    TakeMoney(Objects[ObjNo].Owner, Price[BuildingKind] * DOLLAR);
    ShowMoney(0);
    NewObject(X, Y, UnitPic[BuildingKind], BuildingKind, ORDER_NONE, True, Owner, HitPointsOf[BuildingKind], 0);
    SetUpBuilding(Gac);

    if (BuildingKind = KIND_CASTLE) or (BuildingKind = KIND_FORTRESS) then
      BuildingKind := KIND_TOWER;

    X := Objects[Gac].X;
    Y := Objects[Gac].Y + 1;
    Objects[Gac].NextStage := BuildTime[BuildingKind];
    Objects[Gac].SiteTimer := 2;
    Objects[Gac].Ci := 3;
    Objects[Gac].Kind := KIND_SITE;
    SiteOrShot := Gac;
    Facing := 0;
    Mode := MODE_BUILDING;
    Order := ORDER_BUILD;
  end;
end;

{ The menu of the buildings that the level offers, three in a row. Those that cost too much are grey, and so is the
  home when the site is not free. Returns the kind chosen, or 0. }
{ FUNCTION: ISLE 1000:4ba5 ChooseBuilding }
function ChooseBuilding(ObjNo: Integer; SiteFree: Boolean): ShortInt;
var
  Choice: Byte;
  Money, I, Count, Top: Integer;
  PriceText: string[4];
begin
  Count := MenuSize[Settings.Level];
  Top := (Count + 2) div 3 * 34 div 2;
  OpenWindow(16, 96 - Top - 8, 303, Top + 96 + 8);
  Money := Players[Objects[ObjNo].Owner].Money div DOLLAR;
  Top := 96 - Top;
  Str(Price[MenuKinds[1]]:4, PriceText);  { never used }
  ClearAreas;
  DrawBuyButton(36, Top, MenuKinds[1], 2, Ord((Price[MenuKinds[1]] > Money) or not SiteFree));

  for I := 2 to Count do
    DrawBuyButton((I - 1) mod 3 * 90 + 36, (I - 1) div 3 * 34 + Top, MenuKinds[I], I + 1,
      Ord(Price[MenuKinds[I]] > Money));

  UnrollWindow;
  Flush;
  Delay(200);
  Choice := ChooseArea(1 - DrawPageNo);

  if (Choice >= 2) and (Choice <= Count + 1) then
  begin
    Dec(Choice);
    ChooseBuilding := MenuKinds[Choice];
  end
  else
    ChooseBuilding := 0;
end;

{ Steers the player's dragon while it flies: with the numeric keypad, or with the mouse, whose pointer it follows and
  which can't leave its surroundings. }
{ FUNCTION: ISLE 1000:4d4e SteerDragon }
procedure SteerDragon;
var
  MoveX, MoveY: Integer;
begin
  if Dragons[0].State = DRAGON_FLYING then
    if KeyControl then
    begin
      Dragons[0].DirX := 0;
      Dragons[0].DirY := 0;

      if Down[SC_LEFT] or Down[SC_HOME] or Down[SC_END] then
        Dragons[0].DirX := -1
      else if Down[SC_PGUP] or Down[SC_RIGHT] or Down[SC_PGDN] then
        Dragons[0].DirX := 1;

      if Down[SC_HOME] or Down[SC_UP] or Down[SC_PGUP] then
        Dragons[0].DirY := -1
      else if Down[SC_END] or Down[SC_DOWN] or Down[SC_PGDN] then
        Dragons[0].DirY := 1;
    end
    else
    begin
      ReadMotion(MoveX, MoveY);
      PointerX := PointerX + MoveX;
      PointerY := PointerY + MoveY;

      if Dragons[0].X + 100 < PointerX then
        PointerX := Dragons[0].X + 100
      else if Dragons[0].X - 100 > PointerX then
        PointerX := Dragons[0].X - 100;

      if Dragons[0].Y + 64 < PointerY then
        PointerY := Dragons[0].Y + 64
      else if Dragons[0].Y - 64 > PointerY then
        PointerY := Dragons[0].Y - 64;

      if Dragons[0].X < PointerX then
        Dragons[0].DirX := 1
      else if Dragons[0].X > PointerX then
        Dragons[0].DirX := -1
      else
        Dragons[0].DirX := 0;

      if Dragons[0].Y < PointerY then
        Dragons[0].DirY := 1
      else if Dragons[0].Y > PointerY then
        Dragons[0].DirY := -1
      else
        Dragons[0].DirY := 0;
    end;
end;

{ Asks for a text of up to 20 characters in a window. Esc gives an empty one. }
{ FUNCTION: ISLE 1000:4eb8 AskString }
procedure AskString(var Answer: TDescription; Prompt: TCaption);
begin
  OpenWindow(60, 72, 251, 127);
  DrawTextAligned(160, 84, Prompt, 1);
  UnrollWindow;
  EditString(80, 100, 20, Answer);
end;

{ The name of the file of a saved game. }
{ FUNCTION: ISLE 1000:4f24 SlotFileName }
function SlotFileName(Slot: Integer): TCaption;
begin
  SlotFile[5] := Chr(Slot + Ord('0'));
  SlotFileName := SlotFile;
end;

{ The menu of the five saved games. Returns the slot with its description (EMPTY_SLOT if it has no game), or -1. }
{ FUNCTION: ISLE 1000:4f50 ChooseSlot }
function ChooseSlot(var Description: TDescription; FromTitle: Boolean): Integer;
var
  Descriptions: array[1..5] of TDescription;
  Empty: array[1..5] of Boolean;
  Choice, I: Integer;
  F: file;
begin
  if FromTitle then
    DrawWindow(68, 36, 251, 155)
  else
    OpenWindow(68, 36, 251, 155);

  ClearAreas;
  DrawTextAligned(160, 46, Messages[Language, 16]^, 1);

  for I := 1 to 5 do
  begin
    Assign(F, SlotFileName(I));
    {$I-} Reset(F, 1); {$I+}

    if IOResult = 0 then
    begin
      Empty[I] := False;
      BlockRead(F, Descriptions[I], SizeOf(TDescription));
      Close(F);
    end
    else
    begin
      Descriptions[I] := Messages[Language, 15]^;
      Empty[I] := True;
    end;

    DrawWideButton(80, I * 14 + 50, 160, 0, I + 1, Descriptions[I]);
  end;

  DrawTextButton(140, 138, 0, SC_ESC, Messages[Language, 5]^);

  if FromTitle then
    Choice := ChooseArea(1 - DrawPageNo)
  else
    Choice := RunDialog;

  if (Choice <= 6) and (Choice >= 2) then
  begin
    ChooseSlot := Choice - 1;

    if Empty[Choice - 1] then
      Description := EMPTY_SLOT
    else
      Description := Descriptions[Choice - 1];
  end
  else
    ChooseSlot := -1;
end;

{ Saves the game in a slot, under a description that the player gives. The dragons are not saved. A disk that is full
  stops the program: only the creation of the file is checked. }
{ FUNCTION: ISLE 1000:5140 SaveGame }
procedure SaveGame;
var
  Description: TDescription;
  Slot: Integer;
  F: file;
begin
  Slot := ChooseSlot(Description, False);

  if Slot <> -1 then
  begin
    if Description = EMPTY_SLOT then
      Description := '';

    AskString(Description, Messages[Language, 14]^);

    if Description <> '' then
    begin
      Assign(F, SlotFileName(Slot));
      {$I-} Rewrite(F, 1); {$I+}

      if IOResult > 0 then
        AddMessage(Messages[Language, 17]^)
      else
      begin
        BlockWrite(F, Description, SizeOf(Description));
        BlockWrite(F, Island, SizeOf(Island));
        BlockWrite(F, Acn, SizeOf(Acn));
        BlockWrite(F, Objects[1], SizeOf(TObject) * Acn);
        BlockWrite(F, Sides, SizeOf(Sides));
        BlockWrite(F, Plan, SizeOf(Plan));
        BlockWrite(F, Players, SizeOf(Players));
        BlockWrite(F, Settings, SizeOf(Settings));
        BlockWrite(F, Turn, SizeOf(Turn));
        Close(F);
      end;
    end;
  end;
end;

{ Loads a saved game. The island is set up afresh first, then the saved state is read over it. False if no game was
  loaded. }
{ FUNCTION: ISLE 1000:5302 LoadGame }
function LoadGame(FromTitle: Boolean): Boolean;
var
  Slot: Integer;
  Description: TDescription;
  F: file;
begin
  Slot := ChooseSlot(Description, FromTitle);

  if (Slot < 0) or (Description = EMPTY_SLOT) then
    LoadGame := False
  else
  begin
    Assign(F, SlotFileName(Slot));
    {$I-} Reset(F, 1); {$I+}

    if IOResult > 0 then
    begin
      LoadGame := False;

      if not FromTitle then
        AddMessage(Messages[Language, 18]^);
    end
    else
    begin
      BlockRead(F, Description, SizeOf(Description));
      BlockRead(F, Island, SizeOf(Island));
      StartIsland(Island, 0, 0, 0);
      BlockRead(F, Acn, SizeOf(Acn));
      BlockRead(F, Objects[1], SizeOf(TObject) * Acn);
      BlockRead(F, Sides, SizeOf(Sides));
      BlockRead(F, Plan, SizeOf(Plan));
      BlockRead(F, Players, SizeOf(Players));
      BlockRead(F, Settings, SizeOf(Settings));
      BlockRead(F, Turn, SizeOf(Turn));
      Close(F);

      ColourSide(1, Players[1].Colour);
      ColourDragon(1, 124, 88, 52, 177, 134, Players[1].Colour);
      ColourSide(0, Players[0].Colour);
      ColourDragon(0, 21, 20, 19, 177, 134, Players[0].Colour);

      MarkKind := 0;
      ResetDragon(0);
      ResetDragon(1);
      SetTargetToHome;
      RebuildAreaMaps;
      SideNames[0] := Settings.PlayerName;
      LoadGame := True;
    end;
  end;
end;

{ Asks a question; true for yes. SC_F is the first letter of the Hebrew yes, but no button here has that key. }
{ FUNCTION: ISLE 1000:554f AskYesNo }
function AskYesNo(Prompt: TCaption): Boolean;
var
  Choice: Byte;
begin
  OpenWindow(60, 72, 251, 127);
  ClearAreas;
  DrawTextAligned(160, 84, Prompt, 1);
  DrawTextButton(112, 100, 0, SC_Y, Messages[Language, 19]^);
  DrawTextButton(172, 100, 0, SC_N, Messages[Language, 20]^);
  Choice := RunDialog;
  AskYesNo := (Choice = SC_Y) or (Choice = SC_F);
end;

{ The options menu. }
{ FUNCTION: ISLE 1000:5607 OptionsMenu }
procedure OptionsMenu;
var
  Choice: Byte;
begin
  LineWidth := 100;
  OpenWindow(84, 24, 235, 169);
  ClearAreas;
  DrawWideButton(96, 30, 128, 0, 2, Messages[Language, 7]^);
  DrawWideButton(96, 48, 128, 0, 3, Messages[Language, 8]^);
  DrawWideButton(96, 66, 128, 0, 4, Messages[Language, 47]^);
  DrawWideButton(96, 84, 128, 0, 5, Messages[Language, 48]^);
  { what the button would change to: fast or slow scrolls, turbo or normal time }
  DrawWideButton(96, 102, 128, 0, 6, Messages[Language, FastScrolls + 49]^);
  DrawWideButton(96, 120, 128, 0, 7, Messages[Language, 52 - GameSpeed]^);
  DrawWideButton(96, 138, 128, 0, 8, Messages[Language, 10]^);
  DrawWideButton(96, 156, 128, 0, 9, Messages[Language, 5]^);
  Choice := RunDialog;

  case Choice of
    2:
      begin
        LoadGame(False);
        ShowYear;
      end;

    3:
      SaveGame;

    4:
      EffectsOn := not EffectsOn;

    5:
      ToggleMusic;

    6:
      FastScrolls := Ord(FastScrolls = 0);

    7:
      GameSpeed := Ord(GameSpeed = 0);

    8:
      if AskYesNo(Messages[Language, 21]^) then
        IslandResult := RESULT_QUIT;
  end;
end;

{ The report on a player, with buttons for land use, options and the map of the island. }
{ FUNCTION: ISLE 1000:5811 ReportScreen }
procedure ReportScreen(Player: Integer);
var
  Unused, Choice: Byte;
begin
  OpenWindow(24, 24, 295, 167);
  DrawSmallMap(68, 63, 1, 1, True);
  DrawReport(Player);
  ClearAreas;
  DrawTextButton(24, 150, 0, SC_L, Messages[Language, 22]^);
  DrawTextButton(102, 150, 0, SC_O, Messages[Language, 23]^);
  DrawTextButton(180, 150, 0, SC_M, Messages[Language, 24]^);
  DrawTextButton(258, 150, 0, SC_ESC, Messages[Language, 5]^);
  Choice := RunDialog;

  case Choice of
    SC_M: ShowIslandMap;
    SC_L: ShowLandUse(Player);
    SC_O: OptionsMenu;
  end;
end;

{ Empties the four message lines. }
{ FUNCTION: ISLE 1000:590b ClearMessages }
procedure ClearMessages;
begin
  MessageTop := 0;

  while MessageTop < MESSAGE_LINES do
  begin
    MessageLines[MessageTop] := '';
    Inc(MessageTop);
  end;

  MessageTop := 0;
end;

{ Chooses the building of side 0 that a player should attack: the nearest to his home, with some chance in it. Towers
  and fountains are preferred, homes are not. 0 if there is none. }
{ FUNCTION: ISLE 1000:593c ChooseBuildingToAttack }
procedure ChooseBuildingToAttack(var Target: Integer; Player: Byte);
var
  I, BestScore, Score, DistanceY: Integer;
begin
  I := 1;
  Target := 0;
  BestScore := 10000;

  while I <= Acn do
  begin
    if (Objects[I].Kind >= KIND_HOME) and (Objects[I].Owner = 0) then
    begin
      Score := Abs(Objects[I].X - Sides[Player].HomeX);
      DistanceY := Abs(Objects[I].Y - Sides[Player].HomeY) * 2;

      if Score < DistanceY then
        Score := DistanceY;

      if Objects[I].Kind = KIND_TOWER then
        Dec(Score, 50);

      if Objects[I].Kind = KIND_HOME then
        Score := Score + 20;

      if Objects[I].Kind >= KIND_OIL then
        Dec(Score, 70);

      Score := Score + Random(150);

      if Score < BestScore then
      begin
        BestScore := Score;
        Target := I;
      end;
    end;

    Inc(I);
  end;
end;

{ Sends all fighting units in reserve of a side against an object. }
{ FUNCTION: ISLE 1000:5a63 AttackWithReserve }
procedure AttackWithReserve(Target, Side: Integer);
var
  I: Integer;
begin
  for I := 1 to Acn do
    if (Objects[I].Kind >= KIND_SWORDSMEN) and (Objects[I].Kind <= KIND_SPY) and
      (Objects[I].Order = ORDER_WAIT_ATTACK) and (Objects[I].Owner = Side) and
      (Objects[I].Mode <> MODE_FIGHTING) then
      OrderAttack(Objects[I], Target);
end;

{ Sends the reserve of a side against the farming peasants of the other. All get the same victim, because Victim does
  not move on after an attack. A monk gets no victim: he looks for one himself. }
{ FUNCTION: ISLE 1000:5af8 RaidPeasants }
procedure RaidPeasants(Side: Integer);
var
  I, Victim: Integer;
begin
  Victim := 1;

  for I := 1 to Acn do
    if (Objects[I].Kind >= KIND_MONK) and (Objects[I].Kind <= KIND_SPY) and (Objects[I].Kind <> KIND_RAM) and
      (Objects[I].Order = ORDER_WAIT_ATTACK) and (Objects[I].Owner = Side) and
      (Objects[I].Mode <> MODE_FIGHTING) then
      if Objects[I].Kind = KIND_MONK then
        Objects[I].Order := ORDER_ATTACK
      else
      begin
        while (Victim <= Acn) and ((Objects[Victim].Kind <> KIND_PEASANT) or (Objects[Victim].Order <> ORDER_WORK) or
          (Objects[Victim].Owner = Side)) do
          Inc(Victim);

        if Victim <= Acn then
          OrderAttack(Objects[I], Victim);
      end;
end;

{ Counts the buildings and sites on the area maps again. The two statements that assign I to itself do nothing. }
{ FUNCTION: ISLE 1000:5c1c RebuildAreaMaps }
procedure RebuildAreaMaps;
var
  I: Integer;
begin
  ClearAreaMaps;

  for I := 1 to Acn do
  begin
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

{ Marks a unit: the next click sends it. }
{ FUNCTION: ISLE 1000:5ce5 MarkUnit }
procedure MarkUnit(ObjNo: Integer);
begin
  MarkKind := 1;
  MarkedUnit := ObjNo;
end;

{ A dragon spits a ball of fire, which falls from the height of its head. }
{ FUNCTION: ISLE 1000:5cfe SpitFire }
procedure SpitFire(DragonNo: Integer);
begin
  with Dragons[DragonNo] do
  begin
    NewObject(X, Y, 30, KIND_FIRE_BALL, ORDER_NONE, False, 0, 10, 0);
    Objects[Gac].Follow := BobTab[Phase] + Height - 6;
    Objects[Gac].StepY := 4;
  end;
end;

{ Marks the first unit of a player at a point. }
{ FUNCTION: ISLE 1000:5d83 MarkUnitAt }
procedure MarkUnitAt(X, Y: Integer; Owner: Byte);
var
  ObjNo, Nth: Integer;
begin
  Nth := 1;

  repeat
    ObjNo := ObjectAtPoint(X, Y, Nth);
    Inc(Nth);

    if ObjNo = 0 then
      Exit;
  until not Objects[ObjNo].IsBuilding and (Objects[ObjNo].Owner = Owner);

  MarkUnit(ObjNo);
end;

{ The player's keys and mouse buttons for one turn, and the steering of the dragon, which some windows and an order to
  a unit skip. At cheat level 2, which is what CheatLevel starts with, the cheat keys work; level 0 waits for G, E and
  M to be held down together, and level 1 for U, D and I. }
{ FUNCTION: ISLE 1000:5ddc PlayerInput }
procedure PlayerInput;
var
  Unused1, Unused2: Integer;
begin
  if CheatLevel = 2 then
  begin
    if TakeKey(SC_TAB) then
      if Language = HEBREW then
        Language := ENGLISH
      else
        Language := HEBREW;

    if TakeKey(SC_W) then
      DebugMode := True;

    if TakeKey(SC_7) then
      IslandResult := RESULT_SKIPPED;

    if TakeKey(SC_8) then
      IslandResult := RESULT_WON;

    if TakeKey(SC_F2) and DebugMode and Down[SC_CTRL] then
      SaveLevelObjects;

    if TakeKey(SC_P) then
    begin
      ShowObjectDebug(Dragons[0].X, Dragons[0].Y, 0);
      Exit;
    end;

    if TakeKey(SC_1) then
      ReportScreen(1);

    if TakeKey(SC_GREY_PLUS) then
      if Down[SC_LSHIFT] then
        Settings.Level := 9
      else
        Players[0].Money := 5000 * DOLLAR;
  end
  else if CheatLevel = 1 then
  begin
    if Down[SC_U] and Down[SC_D] and Down[SC_I] and not Down[SC_O] and not Down[SC_Y] then
      CheatLevel := 2;
  end
  else if CheatLevel = 0 then
    if Down[SC_G] and Down[SC_E] and Down[SC_M] and not Down[SC_N] and not Down[SC_H] then
      CheatLevel := 1;

  GroupCommand := 0;

  if TakeKey(SC_ESC) then
    MarkKind := 0;

  { in a fight of the dragons this is a blow, and the enemy may parry it }
  if TakeKey(SC_SPACE) or ButtonPressed(0) then
    if Dragons[0].Counter = 4 then
    begin
      Inc(Dragons[0].Counter);

      if (Dragons[1].Counter = 4) and (Random(Settings.DragonParry) > 0) then
        Dragons[1].Counter := 10;
    end
    else if Dragons[0].State = DRAGON_FLYING then
      if MarkKind = 0 then
      begin
        ControlObject(PointerX, PointerY, 0);
        Exit;
      end
      else
      begin
        MarkKind := 0;
        OrderUnitTo(MarkedUnit, PointerX, PointerY, False);
        Exit;
      end;

  if TakeKey(SC_G) then
    MarkUnitAt(PointerX, PointerY, 0);

  if TakeKey(SC_B) and (Dragons[0].State = DRAGON_FLYING) and (Players[0].Money >= FIRE_PRICE) then
  begin
    Dragons[0].State := DRAGON_SPITTING;
    Dragons[0].Counter := 16;
    Dragons[0].Trail[Dragons[0].TrailPos] := 4;
    Dec(Players[0].Money, FIRE_PRICE);
    ShowMoney(0);
    Dragons[0].Facing := 0;
  end;

  if Down[SC_CTRL] and TakeKey(SC_K) and not Missing then
    KeyControl := not KeyControl;

  { in a fight of the dragons this is a parry }
  if TakeKey(SC_ENTER) or ButtonPressed(1) then
    if Dragons[0].Counter = 4 then
      Dragons[0].Counter := 10
    else if Dragons[0].State = DRAGON_FLYING then
    begin
      ReportScreen(0);
      Exit;
    end;

  if TakeKey(SC_L) then
    ShowLandUse(0);

  if TakeKey(SC_O) then
    OptionsMenu;

  if TakeKey(SC_T) and Down[SC_CTRL] then
    GameSpeed := Ord(GameSpeed = 0);

  if TakeKey(SC_Y) and Down[SC_CTRL] then
    FastScrolls := Ord(FastScrolls = 0);

  if TakeKey(SC_M) then
  begin
    ShowIslandMap;
    Exit;
  end;

  { commands to the units on command: come to the dragon, hold the position (with Ctrl the key steps the level of
    detail instead), go free, attack }
  if TakeKey(SC_F) then
    GroupCommand := ORDER_GO
  else if TakeKey(SC_D) then
  begin
    if Down[SC_CTRL] then
      DetailLevel := DetailLevel mod 3 + 1
    else
      GroupCommand := ORDER_DEFEND;
  end
  else if TakeKey(SC_S) then
    GroupCommand := COMMAND_RELEASE
  else if TakeKey(SC_A) then
    GroupCommand := ORDER_ATTACK;

  SteerDragon;
end;
