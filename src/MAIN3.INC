{ Included in ISLE.PAS, the third part of the main program: the orders of units, the control window of an object,
  shots and explosions, and the turn that every object on the map gets in each round of the game.

  An object with ORDER_TRAIN is inside the building that its Resident names. }

const
  FIRST_TARGET = 16;       { kinds below it can't be fought: free slots, ruins, dying units, missiles, effects }
  LONG_BOW_STRENGTH = 5;   { of a new one; otherwise it is an archer }

{ Turns a finished building into a site that nobody builds on, so that it falls down by itself. }
{ FUNCTION: ISLE 1000:6155 RuinBuilding }
procedure RuinBuilding(ObjNo: Integer);
begin
  if Objects[ObjNo].Kind = KIND_WIND_MILL then
    Objects[ObjNo].Ii := 68;  { the first picture of its site }

  Objects[ObjNo].Kind := KIND_SITE;
  Objects[ObjNo].SiteTimer := 0;
  Objects[ObjNo].NextStage := 5;
end;

{ Takes a unit out of the building it is in and puts it beside the door. }
{ FUNCTION: ISLE 1000:61a9 LeaveBuilding }
procedure LeaveBuilding(ObjNo: Integer);
begin
  Dec(Objects[Objects[ObjNo].Resident].Occupants);
  Objects[ObjNo].Y := Objects[ObjNo].Y + 2 + Random(4);
  Objects[ObjNo].X := Objects[ObjNo].X - 4 + Random(5) * 2;

  if Objects[ObjNo].Order = ORDER_TRAIN then
    Objects[ObjNo].Order := ORDER_DEFEND;

  if (Objects[ObjNo].Order = ORDER_DEFEND) or (Objects[ObjNo].Order = ORDER_WAIT_ATTACK) then
  begin
    Objects[ObjNo].PostX := Objects[ObjNo].X;
    Objects[ObjNo].PostY := Objects[ObjNo].Y;
  end;

  Objects[ObjNo].Resident := 0;
  Objects[ObjNo].Ci := 0;
end;

{ Orders a unit to hold the place where it stands. }
{ FUNCTION: ISLE 1000:62b5 OrderDefend }
procedure OrderDefend(ObjNo: Integer);
begin
  Objects[ObjNo].Order := ORDER_DEFEND;
  Objects[ObjNo].PostX := Objects[ObjNo].X;
  Objects[ObjNo].PostY := Objects[ObjNo].Y;
  Objects[ObjNo].Mode := MODE_READY;
  Objects[ObjNo].Follow := 0;
end;

{ Gives a unit the order it has when nobody told it anything: to hold its place. The computer's units wait there
  until they are called to an attack. }
{ FUNCTION: ISLE 1000:631b OrderDefault }
procedure OrderDefault(ObjNo: Integer);
begin
  if Objects[ObjNo].Owner = 0 then
    Objects[ObjNo].Order := ORDER_DEFEND
  else
    Objects[ObjNo].Order := ORDER_WAIT_ATTACK;

  Objects[ObjNo].PostX := Objects[ObjNo].X;
  Objects[ObjNo].PostY := Objects[ObjNo].Y;
  Objects[ObjNo].Mode := MODE_READY;
  Objects[ObjNo].Follow := 0;
end;

{ Sends a unit to a point on the map: to the first object there that it can deal with, or else to the point itself,
  or with Spread to a random place in the same map cell. }
{ FUNCTION: ISLE 1000:639f OrderUnitTo }
procedure OrderUnitTo(ObjNo, X, Y: Integer; Spread: Boolean);
var
  Nth, Found: Integer;
  WasInside: Boolean;
begin
  Nth := 1;
  WasInside := Objects[ObjNo].Order = ORDER_TRAIN;

  repeat
    Found := ObjectAtPoint(X, Y, Nth);
    Inc(Nth);

    if Found = 0 then
    begin
      if Spread then
      begin
        X := X - X mod 16 + Random(8) * 2;
        Y := Y - Y mod 16 + Random(16);
      end;

      WalkTo(@Objects[ObjNo], X, Y);
      Objects[ObjNo].Order := ORDER_GO;
    end
    else if Objects[Found].Owner = Objects[ObjNo].Owner then
    begin
      { a temple or a healing fountain; a tower; a unit that a trained monk can heal }
      if (Objects[Found].Kind = KIND_TEMPLE) or
        ((Objects[ObjNo].Kind >= KIND_MONK) and (Objects[Found].Kind = KIND_TOWER)) or
        ((Objects[ObjNo].Kind = KIND_MONK) and (Objects[ObjNo].Strength = 2) and
        (Objects[Found].Kind >= KIND_PEASANT) and (Objects[Found].Kind <= KIND_SPY)) or
        (Objects[Found].Kind = KIND_HEALING) then
      begin
        OrderGo(Objects[ObjNo], Found);
        Found := 0;
      end;
    end
    else if ((Objects[ObjNo].Kind >= KIND_SWORDSMEN) and (Objects[ObjNo].Kind <= KIND_ELEPHANT)) or
      ((Objects[ObjNo].Kind = KIND_RAM) and Objects[Found].IsBuilding) or
      (Objects[ObjNo].Kind = KIND_SPY) or
      ((Objects[ObjNo].Kind = KIND_MONK) and (Objects[Found].Kind = KIND_PEASANT)) or
      ((Objects[ObjNo].Kind = KIND_MONK) and (Objects[Found].Kind = KIND_HOME)) then
    begin
      OrderGo(Objects[ObjNo], Found);
      Found := 0;
    end;
  until Found = 0;

  if WasInside and (Objects[ObjNo].Order <> ORDER_TRAIN) then
    LeaveBuilding(ObjNo);
end;

{ The control window of the object at a point of the map. It shows what the object is and in what state, and takes
  one order for it. Next goes on to the object below it. An object of the other side shows only its name, unless
  the game is in debug mode. }
{ FUNCTION: ISLE 1000:6693 ControlObject }
procedure ControlObject(X, Y: Integer; Player: Byte);
const
  SC_2 = 3; SC_6 = 7; SC_R = 19;
var
  SlotX, ObjNo, K, J: Integer;
  Unused1: Integer;
  Unused2, Nth, Key: Byte;
  OrderNo: ShortInt;
  Allowed: array[ORDER_BUILD..ORDER_WAIT_ATTACK] of Boolean;
  Inside: array[1..6] of Integer;
  Building: ShortInt;
  S: string[20];
  CantBuy1, CantBuy2: Boolean;
  Unit1, Unit2: ShortInt;
  Search: Boolean;
begin
  Nth := 1;
  Search := True;
  ShowMoney(0);

  repeat
    ClearAreas;

    if Search then
    begin
      ObjNo := ObjectAtPoint(X, Y, Nth);
      Inc(Nth);
    end
    else
      Nth := 100;

    Search := True;

    if ObjNo = 0 then
      Exit;

    if Objects[ObjNo].Kind < KIND_PEASANT then
      Exit;

    if (Objects[ObjNo].Owner <> Player) and not DebugMode then
    begin
      OpenWindow(56, 72, 263, 119);
      DrawPanel(102, 81, 156, 28);
      DrawCaption(106, 84, Objects[ObjNo].Owner, ObjectName(ObjNo));
      DrawPortrait(64, 80, Objects[ObjNo].Ii, Objects[ObjNo].Owner);
      Key := RunDialog;
    end
    else
    begin
      OpenWindow(56, 34, 263, 161);
      DrawPanel(102, 39, 156, 28);
      DrawCaption(106, 42, Objects[ObjNo].Owner, ObjectName(ObjNo));
      DrawPortrait(64, 38, Objects[ObjNo].Ii, Objects[ObjNo].Owner);

      if not Objects[ObjNo].IsBuilding then
      begin
        Allowed[ORDER_BUILD] := Objects[ObjNo].Kind = KIND_PEASANT;
        Allowed[ORDER_WORK] := Allowed[ORDER_BUILD];
        Allowed[ORDER_ATTACK] := (Objects[ObjNo].Kind >= KIND_SWORDSMEN) and (Objects[ObjNo].Kind <= KIND_SPY) and
          (Objects[ObjNo].Kind <> KIND_RAM);
        Allowed[ORDER_DEFEND] := Allowed[ORDER_ATTACK];
        Allowed[ORDER_FOLLOW] := Objects[ObjNo].Kind <> KIND_PEASANT;
        Allowed[ORDER_GO] := True;
        K := 0;

        if Language = HEBREW then
        begin
          LineWidth := 190;
          { logical 'נזק   :' }
          DrawTextAligned(64, 76, ':   '#$97#$86#$90, 0);
          DrawGauge(Objects[ObjNo].InitDamage - Objects[ObjNo].Hp, Objects[ObjNo].InitDamage, 96, 76, 100, 8);
          { logical 'שריון :' }
          DrawTextAligned(64, 86, ': '#$8F#$85#$89#$98#$99, 0);
          DrawGauge(Objects[ObjNo].InitDamage, HitPointsOf[KIND_ELEPHANT], 96, 86, 100, 8);
          { logical 'כוח   :' }
          DrawTextAligned(64, 96, ':   '#$87#$85#$8B, 0);
          DrawGauge(Objects[ObjNo].Strength, StrengthOf[0, KIND_RAM] + 2, 96, 96, 100, 8);

          if Objects[ObjNo].Kind >= KIND_MONK then
          begin
            Str(Objects[ObjNo].Strength - StrengthOf[0, Objects[ObjNo].Kind]:4, S);
            { logical 'רמה   :' }
            DrawTextAligned(64, 106, S + ':   '#$84#$8E#$98, 0);
          end;

          if (Objects[ObjNo].Order = ORDER_TRAIN) and (Objects[ObjNo].Kind = KIND_ARCHER) then
            { logical 'פקודה : עמדת ירי' }
            DrawTextAligned(64, 116, #$89#$98#$89' '#$9A#$83#$8E#$92' : '#$84#$83#$85#$97#$94, 0)
          else
            { logical 'פקודה : ' }
            DrawTextAligned(64, 116, OrderNames[HEBREW, Objects[ObjNo].Order] + ' : '#$84#$83#$85#$97#$94, 0);

          for OrderNo := ORDER_BUILD to ORDER_GO do
            if Allowed[OrderNo] then
            begin
              if (OrderNo = ORDER_FOLLOW) and (Objects[ObjNo].Resident = -1) then
                { logical 'שחרר' }
                DrawTextButton(K * 48 + 64, 127, 0, ScanOfChar[OrderNames[ENGLISH, OrderNo][1]], #$98#$98#$87#$99)
              else
                DrawTextButton(K * 48 + 64, 127, 0, ScanOfChar[OrderNames[ENGLISH, OrderNo][1]],
                  OrderNames[HEBREW, OrderNo]);

              Inc(K);
            end;
        end
        else
        begin
          DrawText(64, 76, 'Damage  :');
          DrawGauge(Objects[ObjNo].InitDamage - Objects[ObjNo].Hp, Objects[ObjNo].InitDamage, 140, 76, 100, 8);
          DrawText(64, 86, 'Armor   :');
          DrawGauge(Objects[ObjNo].InitDamage, HitPointsOf[KIND_ELEPHANT], 140, 86, 100, 8);
          DrawText(64, 96, 'Strength:');
          DrawGauge(Objects[ObjNo].Strength, StrengthOf[0, KIND_RAM] + 2, 140, 96, 100, 8);

          if Objects[ObjNo].Kind >= KIND_MONK then
          begin
            Str(Objects[ObjNo].Strength - StrengthOf[0, Objects[ObjNo].Kind]:4, S);
            DrawText(64, 106, 'Level   : ' + S);
          end;

          if (Objects[ObjNo].Order = ORDER_TRAIN) and (Objects[ObjNo].Kind = KIND_ARCHER) then
            DrawText(64, 116, 'Order: defend castle')
          else
            DrawText(64, 116, 'Order: ' + OrderNames[ENGLISH, Objects[ObjNo].Order]);

          for OrderNo := ORDER_BUILD to ORDER_GO do
            if Allowed[OrderNo] then
            begin
              if (OrderNo = ORDER_FOLLOW) and (Objects[ObjNo].Resident = -1) then
                DrawTextButton(K * 60 + 64, 127, 0, ScanOfChar[OrderNames[ENGLISH, OrderNo][1]], 'Let go')
              else
                DrawTextButton(K * 60 + 64, 127, 0, ScanOfChar[OrderNames[ENGLISH, OrderNo][1]],
                  OrderNames[ENGLISH, OrderNo]);

              Inc(K);
            end;
        end;

        DrawTextButton(224, 142, 0, SC_ESC, Messages[Language, 5]^);
        DrawTextButton(64, 142, 0, SC_SPACE, Messages[Language, 6]^);

        OrderNo := Objects[ObjNo].Order;
        Key := RunDialog;

        { the first letters of the English names of the orders }
        case Key of
          SC_B:
            if Allowed[ORDER_BUILD] then
              if CanBuildAt(Objects[ObjNo].X, Objects[ObjNo].Y, KIND_MONASTERY) then
              begin
                Building := ChooseBuilding(ObjNo, CanBuildAt(Objects[ObjNo].X, Objects[ObjNo].Y, KIND_HOME));

                if Building > 0 then
                  StartBuilding(ObjNo, Building);
              end
              else
                AddMessage(Messages[Language, 2]^);

          SC_A:
            if Allowed[ORDER_ATTACK] then
            begin
              Objects[ObjNo].Order := ORDER_ATTACK;
              Objects[ObjNo].Follow := 0;
              Objects[ObjNo].PostX := 0;
            end;

          SC_D:
            if Allowed[ORDER_DEFEND] then
              OrderDefend(ObjNo);

          SC_F:
            { a unit whose Resident is -1 follows the group commands }
            if Allowed[ORDER_FOLLOW] then
              if Objects[ObjNo].Resident = -1 then
                Objects[ObjNo].Resident := 0
              else
              begin
                if Objects[ObjNo].Order = ORDER_TRAIN then
                  LeaveBuilding(ObjNo);

                OrderNo := ORDER_DEFEND;
                Objects[ObjNo].Resident := -1;
              end;

          SC_W:
            if Allowed[ORDER_WORK] then
              OrderWork(@Objects[ObjNo]);

          SC_G:
            if Allowed[ORDER_GO] then
            begin
              MarkUnit(ObjNo);
              Objects[ObjNo].PostX := 0;
            end;
        end;

        with Objects[ObjNo] do
          if (Order <> OrderNo) and (OrderNo = ORDER_TRAIN) then
            LeaveBuilding(ObjNo);
      end
      else
      begin
        Unit1 := KIND_FREE;
        Unit2 := KIND_FREE;
        Str(Upkeep[Objects[ObjNo].Kind], S);

        if Language = ENGLISH then
        begin
          DrawText(64, 83, 'Damage  :');
          DrawGauge(Objects[ObjNo].InitDamage - Objects[ObjNo].Hp, Objects[ObjNo].InitDamage, 140, 83, 100, 8);
          DrawText(64, 93, 'Defense :');
          DrawGauge(Objects[ObjNo].InitDamage, HitPointsOf[KIND_CASTLE], 140, 93, 100, 8);
          DrawText(64, 103, 'Maint.  : ' + S + '$');
        end
        else
        begin
          LineWidth := 190;
          { logical 'נזק   :' }
          DrawTextAligned(64, 83, ':   '#$97#$86#$90, 0);
          DrawGauge(Objects[ObjNo].InitDamage - Objects[ObjNo].Hp, Objects[ObjNo].InitDamage, 96, 83, 100, 8);
          { logical 'מיגון :' }
          DrawTextAligned(64, 93, ': '#$8F#$85#$82#$89#$8E, 0);
          DrawGauge(Objects[ObjNo].InitDamage, HitPointsOf[KIND_CASTLE], 96, 93, 100, 8);
          { logical 'תחזוקה: $' }
          DrawTextAligned(64, 103, S + '$ :'#$84#$97#$85#$86#$87#$9A, 0);
        end;

        FillChar(Inside, SizeOf(Inside), 0);

        case Objects[ObjNo].Kind of
          KIND_TOWER:
            begin
              { a button for each place in the tower, with the unit that is there }
              K := 1;
              J := 1;
              SlotX := 140 - Objects[ObjNo].Capacity * 8;

              while K <= Objects[ObjNo].Capacity do
              begin
                while (J <= Acn) and ((Objects[J].Order <> ORDER_TRAIN) or (Objects[J].Resident <> ObjNo)) do
                  Inc(J);

                DrawButton((K - 1) * 16 + SlotX, 122, (K - 1) * 16 + SlotX + 14, 149, Ord(J > Acn), K + 1);

                if J <= Acn then
                begin
                  DrawCentredImage((K - 1) * 16 + SlotX + 7, 136, Objects[J].Ii);

                  if Objects[J].Kind <> KIND_ARCHER then
                    DrawStrengthMarks((K - 1) * 16 + SlotX + 7, 152, J);

                  Inside[K] := J;
                end;

                Inc(J);
                Inc(K);
              end;
            end;

          KIND_MONASTERY..KIND_STABLES:
            begin
              { the units it trains; the second one comes with the later islands }
              case Objects[ObjNo].Kind of
                KIND_MONASTERY:
                  Unit1 := KIND_MONK;

                KIND_KNIGHTS:
                  begin
                    Unit1 := KIND_SWORDSMEN;

                    if Settings.Level >= 6 then
                      Unit2 := KIND_RAM;
                  end;

                KIND_ARCHERS:
                  begin
                    Unit1 := KIND_ARCHER;

                    if Settings.Level >= 7 then
                      Unit2 := KIND_LONG_BOW;
                  end;

                KIND_STABLES:
                  begin
                    Unit1 := KIND_CAVALRY;

                    if Settings.Level >= 5 then
                      Unit2 := KIND_ELEPHANT;
                  end;

                KIND_SECRET:
                  begin
                    Unit1 := KIND_SPY;

                    if Settings.Level >= 7 then
                      Unit2 := KIND_NINJA;
                  end;
              end;

              CantBuy2 := ArmySize(0) >= 25;
              CantBuy1 := (Price[Unit1] * DOLLAR > Players[Objects[ObjNo].Owner].Money) or CantBuy2;
              CantBuy2 := CantBuy2 or (Unit2 <> KIND_FREE) and
                (Price[Unit2] * DOLLAR > Players[Objects[ObjNo].Owner].Money);

              DrawBuyButton(64, 120, Unit1, SC_1, Ord(CantBuy1));

              if Unit2 <> KIND_FREE then
                DrawBuyButton(144, 120, Unit2, SC_2, Ord(CantBuy2));

              if CantBuy2 then
                Unit2 := KIND_FREE;

              if CantBuy1 then
                Unit1 := KIND_FREE;
            end;
        end;

        DrawTextButton(224, 117, Ord(Objects[ObjNo].Kind >= KIND_OIL), SC_R, Messages[Language, 9]^);
        DrawTextButton(224, 131, 0, SC_SPACE, Messages[Language, 6]^);
        DrawTextButton(224, 145, 0, SC_ESC, Messages[Language, 5]^);

        Key := RunDialog;

        { a unit in the tower: its own window comes next }
        if (Key >= SC_1) and (Key <= SC_6) and (Inside[Key - 1] > 0) then
        begin
          ObjNo := Inside[Key - 1];
          Search := False;
          Key := SC_SPACE;
        end;

        if (Key = SC_R) and (Objects[ObjNo].Kind < KIND_OIL) then
        begin
          RuinBuilding(ObjNo);
          Exit;
        end
        else if (Key = SC_1) and (Unit1 <> KIND_FREE) then
        begin
          Objects[ObjNo].ToTrain := Unit1;
          Dec(Players[Objects[ObjNo].Owner].Money, Price[Unit1] * DOLLAR);
          ShowMoney(0);
        end
        else if (Key = SC_2) and (Unit2 <> KIND_FREE) then
        begin
          Objects[ObjNo].ToTrain := Unit2;
          Dec(Players[Objects[ObjNo].Owner].Money, Price[Unit2] * DOLLAR);
          ShowMoney(0);
        end;
      end;
    end;
  until Key <> SC_SPACE;
end;

{ A window for debugging: the fields of the objects at a point, one object at a time. Player is not used. }
{ FUNCTION: ISLE 1000:7563 ShowObjectDebug }
procedure ShowObjectDebug(X, Y: Integer; Player: Byte);
var
  S: string[20];
  Nth, ObjNo, Key: Integer;
begin
  Nth := 1;

  repeat
    ObjNo := ObjectAtPoint(X, Y, Nth);
    Inc(Nth);

    if ObjNo = 0 then
      Exit;

    OpenWindow(32, 18, 288, 169);

    Str(Players[Objects[ObjNo].Owner].Money div DOLLAR, S);
    DrawText(69, 20, 'money:' + S);
    Str(Sides[Objects[ObjNo].Owner].Count[KIND_PEASANT], S);
    DrawText(69, 30, 'totpeasant:' + S);
    DrawText(68, 40, KindNames[Objects[ObjNo].Kind] + ':' + OrderNames[ENGLISH, Objects[ObjNo].Order]);

    case Objects[ObjNo].Mode of
      MODE_OBSTACLE:
        S := 'Obstacle';

      MODE_DUCH:
        S := 'Duch';

      MODE_BUZZER:
        S := 'Buzzer';

      MODE_ORDER_DONE:
        S := 'Order done';

      MODE_READY:
        S := 'Ready';
      else
        S := 'other';
    end;

    DrawText(68, 50, 'Mode:' + S);
    Str(Objects[ObjNo].Dx, S);
    DrawText(68, 60, 'dx:' + S);
    Str(Objects[ObjNo].Dy, S);
    DrawText(128, 60, 'dy:' + S);
    Str(Objects[ObjNo].X, S);
    DrawText(68, 70, 'x:' + S);
    Str(Objects[ObjNo].Y, S);
    DrawText(128, 70, 'y:' + S);
    Str(ObjNo, S);
    DrawText(68, 80, 'i:' + S);
    Str(Objects[ObjNo].InitDamage, S);
    DrawText(128, 80, 'init damage:' + S);
    Str(Objects[ObjNo].Follow, S);
    DrawText(68, 90, 'follow:' + S);
    Str(Objects[ObjNo].NextStage, S);
    DrawText(68, 100, 'nextstage:' + S);
    Str(Objects[ObjNo].Resident, S);
    DrawText(128, 110, 'resident:' + S);
    Str(MemAvail, S);
    DrawText(69, 120, 'Memory:' + S);
    Str(Sides[Objects[ObjNo].Owner].Count[Objects[ObjNo].Kind], S);
    DrawText(69, 130, 'tot:' + S);

    ClearAreas;
    Key := RunDialog;
  until Key <> SC_SPACE;
end;

{ Shoots a missile from (X, Y) at an object. The picture of the shooter (Pose) gives the direction. The missile
  belongs to side 0 whoever shoots it, so ObjectTurn always looks at the race of side 1 when it may miss. }
{ FUNCTION: ISLE 1000:7ab2 Shoot }
procedure Shoot(Target, X, Y, FirstImage, Strength, Pose, Facing: Integer);
var
  DistanceX, DistanceY: Integer;
begin
  RequestSoundAt(0, X, Y);
  NewObject(X, Y, FirstImage, KIND_MISSILE, ORDER_NONE, False, 0, 10, Strength);

  Objects[Gac].Mode := MODE_SHOOTING;
  Objects[Gac].Resident := Target;
  DistanceX := Objects[Target].X - X;
  DistanceY := Objects[Target].Y - Y;
  Objects[Gac].Facing := 0;

  case Pose of
    9:
      begin
        Objects[Gac].Ci := 0;
        Objects[Gac].StepY := 8;
        Objects[Gac].StepX := 0;
      end;

    11:
      begin
        Objects[Gac].Ci := 4;
        Objects[Gac].StepY := -8;
        Objects[Gac].StepX := 0;
      end;

    13:
      begin
        if Abs(DistanceY) * 2 < Abs(DistanceX) then
        begin
          Objects[Gac].Ci := 2;
          Objects[Gac].StepY := 0;
        end
        else if DistanceY < 0 then
        begin
          Objects[Gac].StepY := -8;
          Objects[Gac].Ci := 3;
        end
        else
        begin
          Objects[Gac].StepY := 8;
          Objects[Gac].Ci := 1;
        end;

        Objects[Gac].Facing := Facing;

        if Facing < 0 then
          Objects[Gac].StepX := -26
        else
          Objects[Gac].StepX := 26;
      end;
  end;
end;

{ Returns a peasant of Owner who has an enemy near, or 0. A peasant's Resident is the distance to the nearest enemy;
  a random part below Spread is added to it. The last object is never looked at. }
{ FUNCTION: ISLE 1000:7c68 ThreatenedPeasant }
function ThreatenedPeasant(Owner, Spread: Byte): Integer;
var
  Best, I, BestScore, Score: Integer;
begin
  I := 1;
  BestScore := 5000;
  Best := 0;

  while I < Acn do
  begin
    Score := Objects[I].Resident + Random(Spread);

    if (Objects[I].Kind = KIND_PEASANT) and (Objects[I].Owner = Owner) and (Score < BestScore) then
    begin
      Best := I;
      BestScore := Score;
    end;

    Inc(I);
  end;

  ThreatenedPeasant := Best;
end;

{ Returns the tower of Owner with the fewest units in it among those with room, or 0. The last object is never
  looked at. }
{ FUNCTION: ISLE 1000:7cfb EmptiestTower }
function EmptiestTower(Owner: Byte): Integer;
var
  Best, I, Fewest: Integer;
begin
  I := 1;
  Fewest := 500;
  Best := 0;

  while I < Acn do
  begin
    if (Objects[I].Kind = KIND_TOWER) and (Objects[I].Owner = Owner) and
      (Objects[I].Occupants < Objects[I].Capacity) and (Objects[I].Occupants < Fewest) then
    begin
      Best := I;
      Fewest := Objects[I].Occupants;
    end;

    Inc(I);
  end;

  EmptiestTower := Best;
end;

{ Returns one of the first twenty farming peasants of Owner, or 0. The last object is never looked at. }
{ FUNCTION: ISLE 1000:7d97 RandomFarmer }
function RandomFarmer(Owner: Byte): Integer;
var
  Farmers: array[1..20] of Integer;
  I, Count: Integer;
begin
  Count := 0;
  I := 1;

  while (I < Acn) and (Count < 20) do
  begin
    if (Objects[I].Kind = KIND_PEASANT) and (Objects[I].Owner = Owner) and (Objects[I].Order = ORDER_WORK) then
    begin
      Inc(Count);
      Farmers[Count] := I;
    end;

    Inc(I);
  end;

  if Count >= 1 then
    RandomFarmer := Farmers[Random(Count) + 1]
  else
    RandomFarmer := 0;
end;

{ Gives a new unit of the computer its first order. An archer goes into a tower with room; the others guard the
  peasants while there are free posts, and wait for an attack after that. }
{ FUNCTION: ISLE 1000:7e29 FirstOrder }
procedure FirstOrder(ObjNo: Integer);
var
  Found: Integer;
begin
  if Objects[ObjNo].Kind = KIND_MONK then
  begin
    Objects[ObjNo].Order := ORDER_WAIT_ATTACK;
    Exit;
  end;

  if (Objects[ObjNo].Kind = KIND_ARCHER) and (Sides[Objects[ObjNo].Owner].Count[KIND_TOWER] > 0) then
  begin
    Found := EmptiestTower(Objects[ObjNo].Owner);

    if Found > 0 then
    begin
      OrderGo(Objects[ObjNo], Found);
      Exit;
    end;
  end;

  Found := ThreatenedPeasant(Objects[ObjNo].Owner, 200);

  if Found > 0 then
  begin
    Objects[ObjNo].PostX := Objects[Found].X + Random(8) - 4;
    Objects[ObjNo].PostY := Objects[Found].Y + 3 + Random(3);

    if Plan.FreePosts > 0 then
    begin
      Objects[ObjNo].Order := ORDER_DEFEND;
      Dec(Plan.FreePosts);
    end
    else
      Objects[ObjNo].Order := ORDER_WAIT_ATTACK;

    Objects[ObjNo].Mode := MODE_READY;
  end
  else
    OrderDefault(ObjNo);
end;

{ An explosion: everything within 64 points loses hit points, more when it is nearer, and the dragons in the air are
  thrown aside, however far away they are. }
{ FUNCTION: ISLE 1000:7f77 ExplodeAt }
procedure ExplodeAt(X, Y: Integer);
var
  Distance, DistanceY, I: Integer;
  Obj: PObject;
begin
  I := 1;
  Obj := @Objects[1];
  RequestSoundAt(9, X, Y);

  while I <= Acn do
  begin
    if (Obj^.Kind >= FIRST_TARGET) and (Obj^.Order <> ORDER_TRAIN) then
    begin
      Distance := Abs(Obj^.X - X);
      DistanceY := Abs(Obj^.Y - Y) * 2;

      if Distance < DistanceY then
        Distance := DistanceY;

      if Distance < 64 then
        if 64 - Distance < Obj^.Hp then
          Obj^.Hp := Obj^.Hp - 64 + Distance
        else
          Obj^.Hp := 0;
    end;

    Inc(I);
    Inc(Word(Obj), SizeOf(TObject));
  end;

  for I := 0 to 1 do
    if (Dragons[I].State = DRAGON_FLYING) or (Dragons[I].State = DRAGON_FIGHTING) or
      (Dragons[I].State = DRAGON_THROWN) then
    begin
      if Dragons[I].X >= X then
        Dragons[I].DirX := 1
      else
        Dragons[I].DirX := -1;

      if Dragons[I].Y >= Y then
        Dragons[I].DirY := 1
      else
        Dragons[I].DirY := -1;

      Dragons[I].SpeedX := 12;
      Dragons[I].SpeedY := 12;
      Dragons[I].State := DRAGON_THROWN;
      Dragons[I].Counter := 0;
    end;
end;

{ Lands the people of a ship at (X, Y): the island sets how many there are of each kind. They spread out inland; on
  the last island they attack at once. ShipExtra is not used. }
{ FUNCTION: ISLE 1000:8103 LandCrew }
procedure LandCrew(X: Integer; Y, Side, ShipExtra: Word);
var
  Crew: array[KIND_PEASANT..KIND_SPY] of Byte;
  Kind: ShortInt;
  I, LongBows: Integer;
begin
  FillChar(Crew, SizeOf(Crew), 0);
  Sides[Side].HomeX := X;

  if Island < 10 then
    Crew[KIND_PEASANT] := 2;

  LongBows := 0;

  case Island of
    1:
      Crew[KIND_SWORDSMEN] := 2;

    2:
      begin
        Crew[KIND_SWORDSMEN] := 3;
        Crew[KIND_ARCHER] := 3;
        Crew[KIND_PEASANT] := 3;
      end;

    3, 4:
      begin
        Crew[KIND_SWORDSMEN] := 1;
        Crew[KIND_CAVALRY] := 2;
        Crew[KIND_ARCHER] := 2;
      end;

    5:
      begin
        Crew[KIND_CAVALRY] := 3;
        Crew[KIND_ARCHER] := 2;
      end;

    6, 7:
      begin
        Crew[KIND_CAVALRY] := 1;
        Crew[KIND_ELEPHANT] := 1;
        Crew[KIND_ARCHER] := 2;
      end;

    8, 9:
      begin
        Crew[KIND_CAVALRY] := 1;
        Crew[KIND_ELEPHANT] := 1;
        LongBows := 2;
      end;

    10:
      begin
        Crew[KIND_CAVALRY] := 1;
        Crew[KIND_ELEPHANT] := 1;
        Crew[KIND_NINJA] := 1;
      end;
  end;

  for Kind := KIND_PEASANT to KIND_SPY do
    for I := 1 to Crew[Kind] do
    begin
      NewUnit(X, Y, UnitPic[Kind], Kind, ORDER_GO, Side);
      Objects[Gac].Dx := X + 16 + Random(40) * 2;
      Objects[Gac].Dy := Random(32) + Y - 16;

      if Players[0].Race = 1 then
        Objects[Gac].Strength := (StrengthOf[1, Objects[Gac].Kind] + StrengthOf[0, Objects[Gac].Kind]) div 2;

      if Island = 10 then
      begin
        Objects[Gac].Order := ORDER_ATTACK;
        Objects[Gac].Follow := 0;
      end;
    end;

  for I := 1 to LongBows do
  begin
    NewUnit(X, Y, UnitPic[KIND_LONG_BOW], KIND_ARCHER, ORDER_GO, Side);
    Objects[Gac].Strength := LONG_BOW_STRENGTH;
    Objects[Gac].Dx := X + 16 + Random(32) * 2;
    Objects[Gac].Dy := Random(32) + Y - 16;

    if Island = 10 then
    begin
      Objects[Gac].Order := ORDER_ATTACK;
      Objects[Gac].Follow := 0;
    end;
  end;
end;

{ One step of a unit on its way to an object (its Follow). When it is there: a temple or a healing fountain heals it,
  a tower takes it in if there is room, and at a building of the enemy it starts to strike or to look for a fight.
  A trained monk heals the unit that he reaches. }
{ FUNCTION: ISLE 1000:839b GoToObject }
procedure GoToObject(ObjNo: Integer);
var
  Goal: PObject;
begin
  with Objects[ObjNo] do
  begin
    Goal := @Objects[Follow];

    if Goal^.IsBuilding then
    begin
      if Goal^.Kind < FIRST_TARGET then
        Order := ORDER_NONE
      else
      begin
        Dx := Goal^.X;
        Dy := Goal^.Y;

        if (Mode = MODE_READY) or (Mode = MODE_ORDER_DONE) then
          Mode := MODE_DUCH;

        if (X = Dx) and (Y = Dy) then
          if Goal^.Owner = Owner then
            case Goal^.Kind of
              KIND_HEALING, KIND_TEMPLE:
                begin
                  Hp := InitDamage;
                  AddKindMessage(Kind, Messages[Language, 11]^);
                  RequestSoundAt(1, X, Y);

                  Order := ORDER_NONE;
                  Y := Goal^.Y + 1 + Random(4);
                  X := Goal^.X - (Random(3) + 1) * 2;
                  Mode := MODE_READY;

                  if Owner = 1 then
                  begin
                    Order := ORDER_DEFEND;
                    Follow := 0;
                    Mode := MODE_READY;
                  end;
                end;

              KIND_TOWER:
                if Goal^.Occupants < Goal^.Capacity then
                begin
                  Mode := MODE_INSIDE;
                  Order := ORDER_TRAIN;
                  Inc(Goal^.Occupants);
                  Resident := Follow;
                  WorkLeft := 0;
                end
                else
                begin
                  Order := ORDER_NONE;
                  Y := Goal^.Y + 3;
                  Mode := MODE_READY;
                end;
            end
          else if (Kind = KIND_RAM) and Goal^.IsBuilding then
          begin
            Order := ORDER_NONE;
            Mode := MODE_STRIKING;
            X := Goal^.X - 4;
            Y := Goal^.Y + 1;
            Facing := 0;
            Opponent := Follow;
            StepX := NearStatue(X, Y, Owner);
          end
          else if Owner <> 0 then
            Order := ORDER_ATTACK
          else
            Order := ORDER_NONE;
      end;
    end
    else if Goal^.Kind = KIND_DYING then
      Order := ORDER_NONE
    else
    begin
      Dx := Goal^.X;
      Dy := Goal^.Y;

      if (Mode = MODE_READY) or (Mode = MODE_ORDER_DONE) then
        Mode := MODE_DUCH;

      if (Kind = KIND_MONK) and (Abs(X - Dx) < 8) and (Abs(Y - Dy) < 4) and (Goal^.Owner = Owner) and
        (Strength = 2) then
      begin
        Goal^.Hp := Goal^.InitDamage;
        Order := ORDER_NONE;
        Mode := MODE_READY;
        RequestSoundAt(1, X, Y);
      end;
    end;
  end;
end;

{ A ninja breaks into a tower and dies there with one of the units in it, or with two if he is of the best strength.
  In a tower of the castle form a small animation shows it. }
{ FUNCTION: ISLE 1000:870a NinjaRaid }
procedure NinjaRaid(ObjNo, Building: Integer);
var
  I, Victims: Integer;
begin
  I := 1;

  if Objects[ObjNo].Strength = StrengthOf[1, KIND_NINJA] then
    Victims := 2
  else
    Victims := 1;

  while (I <= Acn) and (Victims > 0) do
  begin
    if (Objects[I].Order = ORDER_TRAIN) and (Objects[I].Resident = Building) then
    begin
      Objects[I].Hp := 0;
      Dec(Victims);
    end;

    Inc(I);
  end;

  Objects[ObjNo].Hp := 0;
  Objects[ObjNo].Order := ORDER_TRAIN;

  if Objects[Building].Ii = CASTLE_IMAGE then
  begin
    NewObject(Objects[Building].X - 4 + Random(3) * 4, Objects[ObjNo].Y + 1,
      Objects[ObjNo].Owner * SIDE_IMAGES + 141, KIND_PARTICLE, ORDER_NONE, False, 0, 0, 0);
    Objects[Gac].Mode := MODE_DUCH;
    Objects[Gac].Ci := 6;
    Objects[Gac].Follow := 4;
  end;
end;

{ Carries out the command that the player gave to all units that follow him, for one of them. The commands are
  numbered as the orders are; 9 lets the unit go, and 6 sends it to where the player's dragon is. }
{ FUNCTION: ISLE 1000:8846 ObeyGroupCommand }
procedure ObeyGroupCommand(ObjNo: Integer);
begin
  if GroupCommand <> 0 then
    with Objects[ObjNo] do
    begin
      if GroupCommand = COMMAND_RELEASE then
        Resident := 0;

      if GroupCommand = ORDER_GO then
        OrderUnitTo(ObjNo, Dragons[0].X, Dragons[0].Y, True)
      else if (GroupCommand = ORDER_ATTACK) and (Kind <> KIND_RAM) then
      begin
        Order := ORDER_ATTACK;
        Follow := 0;
      end;

      if GroupCommand = ORDER_DEFEND then
        OrderDefend(ObjNo);
    end;
end;

{ Trains a unit in a castle: 128 turns inside make it stronger by one. At the best strength of its kind it leaves. }
{ FUNCTION: ISLE 1000:88cc TrainUnit }
procedure TrainUnit(ObjNo: Integer);
begin
  with Objects[ObjNo] do
    if (Objects[Resident].Ii = CASTLE_IMAGE) and (Strength < StrengthOf[1, Kind]) then
    begin
      Inc(WorkLeft);

      if WorkLeft >= 128 then
      begin
        WorkLeft := 0;
        Inc(Strength);

        if Strength = StrengthOf[1, Kind] then
          LeaveBuilding(ObjNo);
      end;
    end;
end;

{ One turn of a soldier, a ninja or a spy: it heals or tires, goes on with its fight or its order, and starts a fight
  when an enemy is in reach. An enemy monk may win it over to the other side instead. }
{ FUNCTION: ISLE 1000:895f SoldierTurn }
procedure SoldierTurn(ObjNo, SpeedX, SpeedY: Integer);
var
  Enemy: Integer;
  Obj: PObject;
  Unused: Integer;
begin
  Obj := @Objects[ObjNo];

  with Objects[ObjNo] do
  begin
    if TurnMod24 = 0 then
      if (Mode = MODE_DUCH) or (Mode = MODE_OBSTACLE) then
      begin
        if Hp > 0 then
          Dec(Hp);
      end
      else if Hp < InitDamage then
        Inc(Hp);

    if Hp <= 0 then
    begin
      KillUnit(ObjNo, 13);
      Exit;
    end;

    if (Mode = MODE_FIGHTING) or (Mode = MODE_STRIKING) then
    begin
      if (Kind = KIND_CAVALRY) and (Facing = -1) then
        FightTurn(ObjNo, 10)
      else
        FightTurn(ObjNo, 7);

      Exit;
    end;

    if Order = ORDER_TRAIN then
    begin
      if Objects[Resident].Kind = KIND_SITE then
      begin
        Mode := MODE_READY;
        OrderDefault(ObjNo);
      end
      else if Objects[Resident].Kind < FIRST_TARGET then
        KillUnit(ObjNo, 13)
      else
        TrainUnit(ObjNo);

      Exit;
    end;

    if Order = ORDER_NONE then
      OrderDefault(ObjNo);

    if Resident = -1 then
      ObeyGroupCommand(ObjNo);

    FindNearestEnemy(ObjNo);

    if Order = ORDER_GO then
    begin
      if Mode = MODE_ORDER_DONE then
        Order := ORDER_NONE
      else if Mode = MODE_READY then
        Mode := MODE_DUCH;
    end
    else if Order = ORDER_GO_TO then
      GoToObject(ObjNo)
    else if Order = ORDER_ATTACK then
      PursueUnit(Obj)
    else if (Order = ORDER_DEFEND) or (Order = ORDER_WAIT_ATTACK) then
      HoldPost(ObjNo)
    else
      Follow := 0;

    Enemy := Touching;

    if (Enemy > 0) and ((Follow = 0) or (Follow = Enemy)) then
    begin
      if (Objects[Enemy].Kind = KIND_MONK) and
        (Random(5 - Objects[Enemy].Strength + Sides[Owner].Count[KIND_TEMPLE] * 3) = 0) then
      begin
        { converted: the unit gets the colours of the other side, whose pictures are a second set }
        RequestSoundAt(1, X, Y);
        Dec(Sides[Owner].Count[Kind]);
        Inc(Sides[1 - Owner].Count[Kind]);
        Ii := Ii + (1 - Owner * 2) * SIDE_IMAGES;
        Owner := 1 - Owner;
      end
      else
      begin
        if Objects[Enemy].IsBuilding then
        begin
          if (Kind = KIND_NINJA) and (Objects[Enemy].Kind = KIND_TOWER) and (Objects[Enemy].Occupants > 0) then
            NinjaRaid(ObjNo, Enemy)
          else
          begin
            Mode := MODE_STRIKING;
            Y := Objects[Enemy].Y + 1;
            X := Objects[Enemy].X;

            if Random(2) = 0 then
              Facing := 0
            else
              Facing := -1;
          end;
        end
        else
        begin
          { an enemy who fights somebody else already keeps his place, unless that is a peasant, a monk, an archer
            or a ram }
          if (Objects[Enemy].Mode = MODE_FIGHTING) and
            (Objects[Objects[Enemy].Opponent].Kind <> KIND_PEASANT) and
            (Objects[Objects[Enemy].Opponent].Kind <> KIND_MONK) and
            (Objects[Objects[Enemy].Opponent].Kind <> KIND_ARCHER) and
            (Objects[Objects[Enemy].Opponent].Kind <> KIND_RAM) then
          begin
            X := Objects[Enemy].X;

            if Objects[Enemy].Facing < 0 then
              Facing := 0
            else
              Facing := -1;
          end
          else
          begin
            Objects[Enemy].X := (Objects[Enemy].X + X) div 2 and $FFFE;
            X := Objects[Enemy].X;
            Objects[Enemy].Facing := -1;
            Objects[Enemy].Opponent := ObjNo;
            Objects[Enemy].Mode := MODE_FIGHTING;
            Facing := 0;
          end;

          Mode := MODE_FIGHTING;
          Y := Objects[Enemy].Y;
          Objects[Enemy].StepX := NearStatue(Objects[Enemy].X, Objects[Enemy].Y, Objects[Enemy].Owner);
        end;

        Opponent := Enemy;
        Objects[Enemy].Mode := MODE_FIGHTING;
        StepX := NearStatue(X, Y, Owner);
      end;
    end
    else if (Mode = MODE_DUCH) or (Mode = MODE_OBSTACLE) then
      StepObject(ObjNo, SpeedX, SpeedY);

    if (Mode = MODE_ORDER_DONE) or (Mode = MODE_READY) then
      Ci := 0;
  end;
end;

{ One turn of one object, whatever it is: a unit, a building, a site, a ship, a missile or an effect. }
{ FUNCTION: ISLE 1000:8ec1 ObjectTurn }
procedure ObjectTurn(ObjNo: Integer);
var
  Cost: Integer;
  Obj: PObject;
begin
  Obj := @Objects[ObjNo];

  with Obj^ do
  begin
    if Kind = KIND_FREE then
      Exit;

    if Owner = 1 then
      EnemyAlive := True;

    if Order = ORDER_WAIT_ATTACK then
      AnyReserve := True;

    if (Kind >= KIND_HOME) and (Kind <= KIND_WIND_MILL) then
    begin
      Cost := Upkeep[Kind];

      { an owner who cannot pay loses the building, and is left with a dollar }
      if Players[Owner].Money >= Cost then
        PayUpkeep(Owner, Cost)
      else
      begin
        RuinBuilding(ObjNo);
        Players[Owner].Money := DOLLAR;
        AddMessage(Messages[Language, 3]^);
      end;

      if (TurnMod24 = 0) and (Hp < InitDamage) then
        Inc(Hp);
    end;

    if (Kind >= KIND_PEASANT) and (Kind <= KIND_SPY) then
      ShowWounds(ObjNo);

    case Kind of
      KIND_HOME:
        if BuildingStands(ObjNo) then
          if Sides[Owner].GrowLimit < NextStage then
          begin
            { a new peasant, who goes farming at once }
            NewUnit(X, Y + 1, 118, KIND_PEASANT, ORDER_NONE, Owner);
            OrderWork(@Objects[Gac]);
            NextStage := 0;
          end
          else
            Inc(NextStage);

      KIND_GONE, KIND_RUBBLE:
        if Resident = 0 then
          Kind := KIND_FREE
        else
          Dec(Resident);

      KIND_TOWER, KIND_TEMPLE, KIND_STATUE:
        BuildingStands(ObjNo);

      KIND_PARTICLE:
        if Mode = MODE_PUFF then
        begin
          Follow := Follow - 1;

          if Follow = 0 then
            Kind := KIND_FREE;
        end
        else if Mode = MODE_DUCH then
        begin
          if Ci = 0 then
            Kind := KIND_FREE
          else
            Dec(Ci);
        end
        else
        begin
          X := X + StepX;
          Height := Height - StepY;
          Inc(StepY, 2);

          if StepY > 8 then
            Kind := KIND_FREE;
        end;

      KIND_MOVING:
        if Ci < 3 then
        begin
          if Mode = MODE_BUZZER then
            Mode := MODE_DUCH
          else
            Inc(Ci);

          X := X + StepX;
          Y := Y + StepY;
        end
        else
          Kind := KIND_FREE;

      KIND_SHIP:
        { a ship is two objects; Follow is the rear half }
        if Mode = MODE_SHIP_REAR then
          Ci := 1 - Ci
        else if Mode = MODE_SAIL_IN then
        begin
          if GroundAt(X + 48 + 2, Y) > 2 then
          begin
            Mode := MODE_LANDING;
            Resident := 20;
            LandCrew(X + 48, Y, Owner, WorkLeft);
            Objects[Follow].Kind := KIND_HIDDEN;
          end
          else
          begin
            X := X + 2;
            Inc(Objects[Follow].X, 2);
          end;
        end
        else if Mode = MODE_LANDING then
        begin
          Dec(Resident);

          if Resident = 0 then
          begin
            Mode := MODE_SAIL_OUT;
            Objects[Follow].Kind := KIND_SHIP;
            Objects[Follow].Facing := -1;
            Dec(X, 20);
            Inc(Objects[Follow].X, 6);
            Facing := -1;
          end;
        end
        else if Mode = MODE_SAIL_OUT then
          if X < 0 then
          begin
            Objects[Follow].Kind := KIND_FREE;
            Kind := KIND_FREE;
          end
          else
          begin
            X := X - 2;
            Dec(Objects[Follow].X, 2);
          end;

      KIND_BLAST:
        begin
          if (Ci = 0) and (Mode <> MODE_BUZZER) then
            ExplodeAt(X, Y);

          Inc(Ci);

          if Ci = 5 then
            Kind := KIND_FREE;
        end;

      KIND_UNCLAIMED:
        begin
          { a fountain belongs to the first who comes to it }
          FindNearestEnemy(ObjNo);

          if Touching > 0 then
          begin
            Kind := RealKind;
            Owner := Objects[Touching].Owner;

            if Owner = 0 then
              if Kind = KIND_OIL then
                AddMessage(Messages[Language, 12]^)
              else
                AddMessage(Messages[Language, 13]^);

            Ci := 0;
          end;
        end;

      KIND_HEALING, KIND_OIL:
        if Hp = 0 then
        begin
          BurstObject(Kind, X, Y);
          MoveFountain(ObjNo, Resident, PostX);
        end
        else
        begin
          if Ci < 2 then
            Inc(Ci)
          else
            Ci := (Ci - 1) mod 3 + 2;

          if Kind = KIND_OIL then
            Inc(Players[Owner].Money, 4);
        end;

      KIND_TIMED:
        begin
          Dec(Hp);

          if Hp = 0 then
            Kind := KIND_FREE;
        end;

      KIND_FIRE_BALL:
        begin
          Inc(StepY);
          Dec(Height, StepY);

          if Height < 0 then
          begin
            Kind := KIND_BLAST;
            Ii := 23;
            Ci := 0;
            Hp := 3;
            Mode := MODE_FIGHTING;
          end;
        end;

      KIND_MISSILE:
        { Hp is the time it has left, Resident its target }
        if Ci = 5 then
          Ci := 6
        else if Ci = 6 then
          Ci := 7
        else if Ci = 7 then
          Kind := KIND_FREE
        else
        begin
          if Objects[Resident].Kind < FIRST_TARGET then
            Mode := MODE_BUZZER;

          if Mode <> MODE_BUZZER then
            if Abs(X - Objects[Resident].X) <= 26 then
              if Abs(Y - Objects[Resident].Y) <= 8 then
                { a spy or a ninja often gets away; when side 1 is of race 2, one shot in three misses anyway }
                if ((Objects[Resident].Kind = KIND_SPY) and (Random(4) > 0)) or
                  ((Objects[Resident].Kind = KIND_NINJA) and (Random(6) > 0)) or
                  ((Players[1 - Owner].Race = 2) and (Random(3) = 0)) then
                  Mode := MODE_BUZZER
                else
                begin
                  DamageObject(Resident, Strength);
                  X := Objects[Resident].X;
                  Y := Objects[Resident].Y + 1;
                  Ii := 105;
                  Ci := 5;
                  StepX := 0;
                  StepY := 0;
                end
              else
              begin
                X := Objects[Resident].X;
                StepX := 0;

                if Objects[Resident].Y < Y then
                  StepY := -8
                else
                  StepY := 8;
              end
            else
            begin
              if Abs(Y - Objects[Resident].Y) <= 8 then
              begin
                Y := Objects[Resident].Y;
                StepY := 0;
              end
              else
                StepY := (Objects[Resident].Y - Y) div Hp * 2;

              StepX := (Objects[Resident].X - X) div Hp * 2;
            end;

          X := X + StepX;
          Y := Y + StepY;
          Dec(Hp);

          if Hp = 0 then
            Kind := KIND_FREE;
        end;

      KIND_MONASTERY..KIND_STABLES:
        if BuildingStands(ObjNo) then
        begin
          { the computer pays here; the player paid in the control window }
          if (Owner = 1) and (Plan.WantUnit <> 0) and (Trainer[Plan.WantUnit] = Kind) then
          begin
            if (Plan.WantUnit = KIND_ARCHER) and (Island >= 7) then
              Plan.WantUnit := KIND_LONG_BOW;

            ToTrain := Plan.WantUnit;
            Dec(Players[1].Money, Price[Plan.WantUnit] * DOLLAR);
            Plan.WantUnit := 0;
          end;

          if ToTrain <> 0 then
          begin
            if ToTrain = KIND_LONG_BOW then
            begin
              NewUnit(X, Y + 1, UnitPic[KIND_LONG_BOW], KIND_ARCHER, ORDER_NONE, Owner);
              Objects[Gac].Strength := LONG_BOW_STRENGTH;
            end
            else
              NewUnit(X, Y + 1, UnitPic[ToTrain], ToTrain, ORDER_NONE, Owner);

            ToTrain := 0;

            { this also takes the extra strength of a long bow away again }
            if (Owner = 0) and (Players[0].Race = 1) then
              Objects[Gac].Strength := (StrengthOf[1, Objects[Gac].Kind] + StrengthOf[0, Objects[Gac].Kind]) div 2
            else if Owner = 1 then
            begin
              if Island >= 8 then
                Objects[Gac].Strength := StrengthOf[1, Objects[Gac].Kind]
              else if Island >= 5 then
                Objects[Gac].Strength := (StrengthOf[1, Objects[Gac].Kind] + StrengthOf[0, Objects[Gac].Kind]) div 2;

              FirstOrder(Gac);
            end;
          end;
        end;

      KIND_WIND_MILL:
        if BuildingStands(ObjNo) then
          Ci := (Ci + 1) mod 3;

      KIND_SITE:
        if BuildingStands(ObjNo) then
        begin
          { the site falls down a stage when the time runs out; a builder drives the time up, to the next stage }
          Dec(SiteTimer);

          if SiteTimer = -1 then
          begin
            SiteTimer := NextStage - 1;

            if Ci = 3 then
              Hp := 0
            else
              Inc(Ci);
          end;

          if SiteTimer >= NextStage then
          begin
            SiteTimer := 0;
            Dec(Ci);

            if Ci = 0 then
            begin
              NextStage := 0;
              Kind := RealKind;

              if Kind = KIND_WIND_MILL then
                Ii := Ii - 2;
            end;
          end;
        end;

      KIND_DYING:
        begin
          Dec(Resident);
          Inc(Ci);

          if Resident = 0 then
            Kind := KIND_FREE;
        end;

      KIND_MONK:
        if Hp = 0 then
          KillUnit(ObjNo, 8)
        else if Mode = MODE_FIGHTING then
          StandInFight(ObjNo, 7)
        else if Order = ORDER_TRAIN then
        begin
          if Objects[Resident].Kind = KIND_SITE then
          begin
            Order := ORDER_NONE;
            Mode := MODE_READY;
          end
          else if Objects[Resident].Kind < FIRST_TARGET then
            KillUnit(ObjNo, 8)
          else
            TrainUnit(ObjNo);
        end
        else
        begin
          if Resident = -1 then
            ObeyGroupCommand(ObjNo);

          if Order = ORDER_GO then
          begin
            if Mode = MODE_ORDER_DONE then
              Order := ORDER_NONE
            else if Mode = MODE_READY then
              Mode := MODE_DUCH;
          end
          else if Order = ORDER_GO_TO then
            GoToObject(ObjNo)
          else if Owner = 1 then
          begin
            FindPeasantOrHome(ObjNo);

            if Nearest > 0 then
            begin
              Order := ORDER_GO_TO;
              Follow := Nearest;
              Mode := MODE_DUCH;
              PostX := 2;
            end;
          end;

          MoveOrHarvest(ObjNo, 2, 1);
        end;

      KIND_RAM:
        if Hp = 0 then
          KillUnit(ObjNo, 11)
        else if Mode = MODE_FIGHTING then
          StandInFight(ObjNo, 10)
        else if Mode = MODE_STRIKING then
          FightTurn(ObjNo, 7)
        else
        begin
          if Order = ORDER_NONE then
            OrderDefault(ObjNo);

          if Resident = -1 then
            ObeyGroupCommand(ObjNo);

          if Order = ORDER_GO then
          begin
            if Mode = MODE_ORDER_DONE then
              Order := ORDER_NONE
            else if Mode = MODE_READY then
              Mode := MODE_DUCH;
          end
          else if Order = ORDER_GO_TO then
            GoToObject(ObjNo);

          MoveOrHarvest(ObjNo, 2, 1);
        end;

      KIND_ARCHER:
        if Hp = 0 then
          KillUnit(ObjNo, 13)
        else if Mode = MODE_FIGHTING then
          StandInFight(ObjNo, 7)
        else if Mode = MODE_SHOOTING then
        begin
          Inc(Ci);

          if Ci mod 2 = 0 then
          begin
            Mode := MODE_READY;
            Ci := Ci - 9;
          end
          else if Strength = StrengthOf[0, KIND_ARCHER] then
            Shoot(SiteOrShot, X, Y, 105, Strength, Ci, Facing)
          else
            Shoot(SiteOrShot, X, Y, 113, Strength, Ci, Facing);
        end
        else
        begin
          if TurnMod24 = 0 then
            if (Mode = MODE_DUCH) or (Mode = MODE_OBSTACLE) then
            begin
              if Hp > 0 then
                Dec(Hp);
            end
            else if Hp < InitDamage then
              Inc(Hp);

          FindEnemyInRange(ObjNo);

          if Order = ORDER_NONE then
            OrderDefault(ObjNo);

          if Resident = -1 then
            ObeyGroupCommand(ObjNo);

          if Order = ORDER_GO then
          begin
            if Mode = MODE_ORDER_DONE then
              Order := ORDER_NONE
            else if Mode = MODE_READY then
              Mode := MODE_DUCH;
          end
          else if Order = ORDER_GO_TO then
            GoToObject(ObjNo)
          else if (Order = ORDER_DEFEND) or (Order = ORDER_WAIT_ATTACK) then
            HoldPost(ObjNo)
          else if Order = ORDER_TRAIN then
          begin
            if Objects[Resident].Kind = KIND_SITE then
            begin
              Mode := MODE_READY;
              OrderDefault(ObjNo);
            end
            else if Objects[Resident].Kind < FIRST_TARGET then
              KillUnit(ObjNo, 13);
          end
          else if Order = ORDER_ATTACK then
            PursueBuilding(Obj);

          MoveArcher(ObjNo, 2, 1);
        end;

      KIND_SWORDSMEN:
        SoldierTurn(ObjNo, 2, 1);

      KIND_NINJA, KIND_SPY:
        SoldierTurn(ObjNo, 4, 2);

      KIND_ELEPHANT:
        SoldierTurn(ObjNo, 2, 1);

      KIND_CAVALRY:
        SoldierTurn(ObjNo, 6, 3);

      KIND_PEASANT:
        if Hp = 0 then
          KillUnit(ObjNo, 19)
        else if Mode = MODE_FIGHTING then
          StandInFight(ObjNo, 18)
        else if Mode = MODE_BUILDING then
        begin
          if Objects[SiteOrShot].Kind < FIRST_TARGET then
          begin
            Mode := MODE_READY;
            SiteOrShot := 0;
            Order := ORDER_NONE;
            OrderWork(Obj);
          end
          else if Objects[SiteOrShot].Kind <> KIND_SITE then
          begin
            Mode := MODE_READY;
            Order := ORDER_NONE;
            OrderWork(Obj);
          end
          else
          begin
            if Ci = 17 then
              Ci := 18
            else
              Ci := 17;

            Inc(Objects[SiteOrShot].SiteTimer, 2);
          end;
        end
        else
        begin
          { a peasant's Resident tells the computer how near the enemy is }
          FindNearestEnemy(ObjNo);
          Resident := NearestDist;

          if Order = ORDER_WORK then
          begin
            if WorkLeft > 0 then
            begin
              Dec(WorkLeft);

              if WorkLeft = 0 then
                Hp := 0;
            end;

            if Mode <> MODE_HARVEST then
              StrollNearPost(Obj);

            { the computer builds where one of its farmers happens to be }
            if (Owner = 1) and (Plan.WantBuilding > KIND_HOME) and (Players[1].Money > 500 * DOLLAR) and
              CanBuildAt(X, Y, Plan.WantBuilding) then
            begin
              StartBuilding(ObjNo, Plan.WantBuilding);
              Plan.WantBuilding := 0;
              Exit;
            end;

            Inc(Players[Owner].Money, 4);
            Inc(Players[Owner].Income, 4);
          end
          else if Order = ORDER_BUILD then
          begin
            Mode := MODE_BUILDING;
            X := Objects[SiteOrShot].X;
            Y := Objects[SiteOrShot].Y + 1;
          end
          else if Order = ORDER_GO then
          begin
            if Mode = MODE_ORDER_DONE then
              Order := ORDER_NONE
            else if Mode = MODE_READY then
              Mode := MODE_DUCH;
          end
          else if Order = ORDER_GO_SETTLE then
          begin
            Plan.BuilderOut := True;

            if CanBuildAt(X, Y, KIND_HOME) then
              StartBuilding(ObjNo, KIND_HOME)
            else if Mode = MODE_ORDER_DONE then
              OrderWork(Obj);

            if Mode = MODE_READY then
              Mode := MODE_DUCH;
          end
          else if Order = ORDER_GO_TO then
            GoToObject(ObjNo)
          else if (Owner = 1) and not DebugMode then
            OrderWork(Obj);

          MoveOrHarvest(ObjNo, 2, 1);

          if (Order = ORDER_WORK) and (Mode <> MODE_HARVEST) then
            FarmStep(ObjNo);
        end;
    end;
  end;
end;
