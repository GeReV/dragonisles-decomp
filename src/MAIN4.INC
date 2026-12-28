{ Included in ISLE.PAS, the last part of the main program: the computer's plan, the dragons, the course of an island
  and of a whole game, the new-game screen, the main menu and the opening. }

const
  { places of groups of extra pictures in IMAGE2.RSC }
  EXTRA_NEW_GAME = $358E; EXTRA_TITLE = $4252; EXTRA_ISLAND = $E10C;

{ The planning step of the computer player, once a turn: extra income, the next attack, and what to build or train.
  Money is kept in 64ths. }
procedure ComputerTurn;
var
  I, Profit, WholeMoney: Integer;

  { Sends a random farmer to find a place for a new home, unless one is on his way already. }
  { FUNCTION: ISLE 1000:a1b5 SendHomeBuilder }  { nested }
  procedure SendHomeBuilder;
  begin
    if Plan.BuilderOut then
      Exit;

    I := RandomFarmer(1);

    if I > 0 then
      FindHomeSite(@Objects[I]);
  end;

{ FUNCTION: ISLE 1000:a1f8 ComputerTurn }
begin
  if (Turn > 1) and not DebugMode then
  begin
    Players[1].Money := Players[1].Money + Settings.EnemyBonus;
    Players[1].Income := Players[1].Income + Settings.EnemyBonus;
    Profit := Players[1].Income - Players[1].Spending;

    if Profit < Settings.EnemyMinProfit then
    begin
      Players[1].Money := Players[1].Money + Settings.EnemyMinProfit - Profit;
      Profit := Settings.EnemyMinProfit;
    end;

    if Turn < Plan.PoorUntil then
      Players[1].Money := 31990;  { just under the 500 that it needs to build }

    WholeMoney := Players[1].Money div 64;
    Plan.WantBuilding := 0;
    Dec(Plan.NextAttack);

    if Plan.NextAttack = 0 then
    begin
      Plan.NextAttack := (Random(9) + 2) * 64;

      if Plan.NextAttack > 256 then
        PlayTrack(Settings.Song2, False, False);

      if (Random(2) = 0) or (Turn div 64 <= 15) then
      begin
        ChooseBuildingToAttack(I, 1);
        AttackWithReserve(I, 1);

        if (Island > 1) and (Random(3) = 0) then
        begin
          Target.X := Objects[I].X;
          Target.Y := Objects[I].Y;

          if ((Island = 8) and (Random(5) = 0)) or ((Island = 9) and (Random(2) = 0)) then
            FireAtTarget := True;
        end;
      end
      else
      begin
        RaidPeasants(1);

        if (Island > 1) and (Random(3) = 0) then
          Target.Fixed := False;
      end;
    end;

    if (Sides[1].Count[KIND_HOME] * 4 + Settings.EnemyBonus < Players[1].Spending + 4) and not Plan.BuilderOut then
    begin
      Players[1].Money := 34560;
      SendHomeBuilder;
    end
    else if (WholeMoney >= 500) and (Profit >= 4) then
      if Sides[1].Count[KIND_HOME] < 6 then
        SendHomeBuilder
      else if EnemyBuilds and (Sides[1].Count[Trainer[Plan.Favourites[0]]] = 0) then
        Plan.WantBuilding := Trainer[Plan.Favourites[0]]
      else if EnemyBuilds and (Sides[1].Count[KIND_ARCHERS] = 0) then
        Plan.WantBuilding := KIND_ARCHERS
      else if EnemyBuilds and (Sides[1].Count[Trainer[Plan.Favourites[1]]] = 0) then
        Plan.WantBuilding := Trainer[Plan.Favourites[1]]
      else if EnemyBuilds and (Sides[1].Count[Trainer[Plan.Favourites[2]]] = 0) then
        Plan.WantBuilding := Trainer[Plan.Favourites[2]]
      else if EnemyBuilds and (Sides[1].Count[Trainer[Plan.Favourites[3]]] = 0) then
        Plan.WantBuilding := Trainer[Plan.Favourites[3]]
      else
        case Random(13) of
          10, 11, 12:
            Plan.WantUnit := KIND_ARCHER;

          0, 1, 2, 3:
            Plan.WantUnit := Plan.Favourites[0];

          4, 5, 6:
            Plan.WantUnit := Plan.Favourites[1];

          7, 8:
            Plan.WantUnit := Plan.Favourites[2];

          9:
            Plan.WantUnit := Plan.Favourites[3];
        end;
  end;

  Players[0].Income := 0;
  Players[0].Spending := 0;
  Players[1].Income := 0;
  Players[1].Spending := 0;
  Plan.BuilderOut := False;
end;

{ Pays both players for their wind mills: 10 each, but at most a third of the income of the turn. }
{ FUNCTION: ISLE 1000:a52c PayMillBonus }
procedure PayMillBonus;
var
  Player, Mills: Integer;
begin
  for Player := 0 to 1 do
  begin
    Mills := Sides[Player].Count[KIND_WIND_MILL];

    with Players[Player] do
    begin
      MillBonus := 0;

      if Mills > 0 then
      begin
        if 30 * Mills < Income then
          MillBonus := 10 * Mills
        else
          MillBonus := Income div 3;

        Income := Income + MillBonus;
        Money := Money + MillBonus;
      end;
    end;
  end;
end;

{ One line of the score: prints Text and counts the number after it (before it in Hebrew) up to ToValue. A key goes
  straight to the end. }
{ FUNCTION: ISLE 1000:a5e6 CountUpLine }
procedure CountUpLine(Y: Integer; FromValue, ToValue: LongInt; Text: TCaption);
var
  TextX, NumberX: Integer;
  Value, Step: LongInt;
  Number: string[6];
begin
  LineWidth := 0;

  if Language = 0 then
    TextX := 200
  else
    TextX := 136;

  SetDrawPage(0);
  DrawTextAligned(TextX, Y, Text, 2);
  SetDrawPage(1);
  DrawTextAligned(TextX, Y, Text, 2);
  SetDrawPage(ShownPageNo);

  if Language = 0 then
    NumberX := TextX + 8
  else
    NumberX := TextX - 8 - 48;

  Value := FromValue;
  Step := (ToValue - FromValue) div 54;

  if Step = 0 then
    Step := 1;

  repeat
    Value := Value + Step;

    if Value > ToValue then
      Value := ToValue;

    if KeyWaiting then
    begin
      Flush;
      Value := ToValue;
    end;

    SetDrawPage(1 - DrawPageNo);
    Str(Value:5, Number);
    FillRect(NumberX, Y, NumberX + 48, Y + 7, 7);
    DrawText(NumberX, Y, Number);
    ShowPage(DrawPageNo);
    WaitTick;
  until Value = ToValue;

  { and on the other page }
  SetDrawPage(1 - DrawPageNo);
  FillRect(NumberX, Y, NumberX + 48, Y + 7, 7);
  DrawText(NumberX, Y, Number);
end;

{ The end of an island, won or lost: the result over a small map; then the story of the defeat, or the bonuses and the
  way to the next island. Island is the next island's number already. }
{ FUNCTION: ISLE 1000:a7be EndOfIsland }
procedure EndOfIsland;
var
  MessageNo: ShortInt;
  FightBonus, HumanityBonus, TimeBonus, OldScore: LongInt;
  Divisor: Integer;
begin
  if IslandResult = RESULT_LOST then
    MessageNo := 31
  else
    MessageNo := 29;

  OpenWindow(80, 32, 239, 159);
  DrawSmallMap(160, 96, 1, 1, True);
  DrawTextAligned(160, 40, Messages[Language, MessageNo]^, 1);
  DrawTextAligned(160, 140, Messages[Language, MessageNo + 1]^, 1);
  ClearAreas;
  MessageNo := RunDialog;  { the answer is not used }

  SetDrawPage(1 - ShownPageNo);
  FillRect(0, 0, 319, 239, 0);

  if IslandResult = RESULT_LOST then
  begin
    DrawWindow(40, 60, 280, 180);
    DrawStory(120, Stories[Language, 2]^);
    SetDrawPage(ShownPageNo);
    SetGamePalette;
    SetColourScheme(2);
    RevealPage;
    WaitKeyOrClick;
  end
  else
  begin
    PlayTrack(4, False, True);
    PlayTune(3);
    DrawWindow(42, 60, 278, 180);
    SetDrawPage(ShownPageNo);
    SetGamePalette;
    RevealPage;
    SetColourScheme(2);

    Divisor := 3 - Settings.Difficulty;

    if Settings.IslandYears <= 150 then
      TimeBonus := 5000 div Divisor
    else
      TimeBonus := 750000 div Settings.IslandYears div Divisor;

    { 2500 times the fights is a 16-bit product: from 14 fights won on the bonus is wrong }
    if Settings.FightsWon + Settings.FightsLost = 0 then
      FightBonus := 0
    else
      FightBonus := 2500 * Settings.FightsWon div (Settings.FightsWon + Settings.FightsLost) div Divisor;

    { nothing in the game raises Humanity, so this bonus is always 0 }
    if Settings.Humanity < 0 then
      Settings.Humanity := 0;

    HumanityBonus := 1000 * Settings.Humanity div Divisor;

    CountUpLine(84, 0, TimeBonus, Messages[Language, 25]^);
    CountUpLine(100, 0, FightBonus, Messages[Language, 26]^);
    CountUpLine(116, 0, HumanityBonus, Messages[Language, 27]^);
    OldScore := Settings.Score;
    Settings.Score := Settings.Score + FightBonus + HumanityBonus + TimeBonus;
    CountUpLine(140, OldScore, Settings.Score, Messages[Language, 28]^);

    ShowIslandIntro(Island, True);
    ClearScreen;
    SetGamePalette;
  end;
end;

{ Moves both dragons by one step and scrolls the view after the player's.

  In a fight, Counter is the stage of the rider's blow: 4 ready; 5, 6 and 7 the strike, which is settled at 7; 8 and 9
  a strike that was parried; 10, 11 and 12 the guard. }
{ FUNCTION: ISLE 1000:aaa9 MoveDragons }
procedure MoveDragons;
var
  Unused, OldDir, I: Integer;
begin
  { close together: a fight starts, the left dragon facing right and the other one left }
  if (Dragons[0].State = DRAGON_FLYING) and (Dragons[1].State = DRAGON_FLYING) and
    (Abs(Dragons[0].X - Dragons[1].X) <= 16) and (Abs(Dragons[0].Y - Dragons[1].Y) <= 8) then
  begin
    Dragons[0].State := DRAGON_FIGHTING;
    Dragons[1].State := DRAGON_FIGHTING;
    Dragons[0].Y := (Dragons[0].Y + Dragons[1].Y) div 2;
    Dragons[1].Y := Dragons[0].Y;

    if Dragons[0].X < Dragons[1].X then
      I := 0
    else
      I := 1;

    Dragons[I].X := (Dragons[0].X + Dragons[1].X) div 2 - 10;
    Dragons[1 - I].X := Dragons[I].X + 20;
    Dragons[I].Facing := 0;
    Dragons[1 - I].Facing := -1;
    Dragons[0].Counter := 0;
    Dragons[1].Counter := 0;
    Dragons[1].Phase := Dragons[0].Phase;
    DragonsMet := False;  { never read }
  end;

  if KeyControl then
  begin
    PointerX := Dragons[0].X;
    PointerY := Dragons[0].Y;
  end;

  { the view, in units of 8 pixels across: it moves until the dragon is in the middle }
  if ViewChasing then
  begin
    if Dragons[0].X div 8 > ViewX + 40 then
      ViewX := Dragons[0].X div 8 - 40;

    if Dragons[0].X div 8 < ViewX then
      ViewX := Dragons[0].X div 8;

    if Dragons[0].X div 8 > ViewX + 20 then
      Inc(ViewX)
    else if Dragons[0].X div 8 < ViewX + 20 then
      Dec(ViewX)
    else
      ViewChasing := False;
  end
  else if (Dragons[0].X div 8 > ViewX + 25) or (Dragons[0].X div 8 < ViewX + 15) then
    ViewChasing := True;

  ViewY := Dragons[0].Y - Dragons[0].Height div 2 - 96;

  if ViewY < 0 then
    ViewY := 0;

  if ViewX < 0 then
    ViewX := 0;

  if ViewX + 39 >= MapWidth * 2 then
    ViewX := MapWidth * 2 - 40;

  if ViewY + 192 > MapHeight * 16 then
    ViewY := MapHeight * 16 - 192;

  { the computer's dragon flies to the player's, or to a fixed target until the player's comes near;
    the second test of Target.Fixed is always true }
  if Dragons[1].State = DRAGON_FLYING then
  begin
    if not Target.Fixed then
    begin
      Target.X := Dragons[0].X;
      Target.Y := Dragons[0].Y;

      if Dragons[0].State = DRAGON_BEATEN then
        SetTargetToHome;
    end
    else if (Target.Fixed = True) and (Abs(Dragons[0].X - Dragons[1].X) < 140) and
      (Abs(Dragons[0].Y - Dragons[1].Y) < 80) and (Dragons[0].State = DRAGON_FLYING) then
      Target.Fixed := False;

    if Dragons[1].X < Target.X then
      Dragons[1].DirX := 1
    else if Dragons[1].X > Target.X then
      Dragons[1].DirX := -1
    else
      Dragons[1].DirX := 0;

    if Dragons[1].Y < Target.Y then
      Dragons[1].DirY := 1
    else if Dragons[1].Y > Target.Y then
      Dragons[1].DirY := -1
    else
      Dragons[1].DirY := 0;

    if (Dragons[1].DirX = 0) and (Dragons[1].DirY = 0) and FireAtTarget then
    begin
      Dragons[1].State := DRAGON_SPITTING;
      Dragons[1].Counter := 15;
      FireAtTarget := False;
    end;
  end;

  for I := 0 to 1 do
    with Dragons[I] do
    begin
      OldDir := Trail[TrailPos];
      TrailPos := (TrailPos + 1) mod 8;

      if State = DRAGON_SPITTING then
      begin
        Trail[TrailPos] := 4;

        if Counter < 18 then
          Inc(Counter)
        else
        begin
          SpitFire(I);
          Counter := 0;
          State := DRAGON_FLYING;
        end;
      end
      else if State = DRAGON_FIGHTING then
      begin
        if Counter = 5 then
        begin
          Counter := 6;
          Wait := Settings.DragonWait * I + 2;
        end
        else if Counter = 6 then
        begin
          if Wait > 0 then
            Dec(Wait)
          else
            Counter := 7;
        end
        else if Counter = 7 then
          Counter := 4
        else if Counter = 9 then
          Counter := 4
        else if Counter = 12 then
        begin
          if (I = 0) or (Random(2) = 0) then
            Counter := 4
          else
            Counter := 5;
        end
        else if (Counter = 4) and (I = 1) and (Random(8) = 0) then
          Counter := 5
        else if Counter <> 4 then
          Inc(Counter);

        Phase := (Phase + 1) mod 18;
        Trail[TrailPos] := 6;
      end
      else if State = DRAGON_THROWN then
      begin
        Counter := 0;
        Trail[TrailPos] := (OldDir + 1) mod 8;

        if SpeedX > 0 then
          Dec(SpeedX);

        if SpeedY > 0 then
          Dec(SpeedY);

        X := X + DirX * SpeedX;
        Y := Y + DirY * SpeedY;

        if SpeedX = 0 then
          State := DRAGON_FLYING;
      end
      else if State = DRAGON_FLYING then
      begin
        Counter := 0;
        Phase := (Phase + 1) mod 18;

        if (DirX <> 0) or (DirY <> 0) then
        begin
          Trail[TrailPos] := DirectionOf[DirX, DirY];

          if DirX = LastDirX then
            Inc(SpeedX)
          else
            SpeedX := 1;

          if DirY = LastDirY then
            Inc(SpeedY)
          else
            SpeedY := 1;
        end
        else
        begin
          Trail[TrailPos] := OldDir;
          SpeedX := 0;
          SpeedY := 0;
        end;

        LastDirX := DirX;
        LastDirY := DirY;

        if SpeedX > 8 then
          SpeedX := 8;

        if SpeedY > 8 then
          SpeedY := 8;

        if (I = 0) and not KeyControl then
        begin
          { with the mouse it flies to the pointer }
          if DirX > 0 then
          begin
            if X + 8 > PointerX then
              X := PointerX
            else
              X := X + 8;
          end
          else if DirX < 0 then
            if X - 8 < PointerX then
              X := PointerX
            else
              X := X - 8;

          if DirY > 0 then
          begin
            if Y + 8 > PointerY then
              Y := PointerY
            else
              Y := Y + 8;
          end
          else if DirY < 0 then
            if Y - 8 < PointerY then
              Y := PointerY
            else
              Y := Y - 8;
        end
        else
        begin
          X := X + DirX * SpeedX;
          Y := Y + DirY * SpeedY;
        end;

        if I = 0 then
        begin
          if X < 0 then
            X := 0;

          if X >= MapWidth * 16 then
            X := MapWidth * 16 - 1;

          if Y < 0 then
            Y := 0;

          if Y >= MapHeight * 16 then
            Y := MapHeight * 16 - 1;
        end;
      end
      else if State = DRAGON_RESTING then
      begin
        Inc(Wait);

        if Wait = 90 then
        begin
          State := DRAGON_RISING;
          Phase := 0;
        end;

        Trail[TrailPos] := OldDir;
      end
      else if State = DRAGON_WON then
      begin
        Counter := 0;
        Phase := (Phase + 1) mod 18;

        if Dragons[1 - I].State <> DRAGON_BEATEN then
          State := DRAGON_FLYING;
      end
      else if State = DRAGON_RISING then
      begin
        Trail[TrailPos] := OldDir;
        Height := RiseTab[Phase];
        Inc(Phase);

        if Phase = 9 then
        begin
          Height := 40;
          Phase := 0;
          State := DRAGON_FLYING;
        end;
      end
      else
      begin
        { beaten: it spins and falls, faster and faster (DirX is the speed), and goes home }
        Dec(Height, DirX);
        Inc(DirX);
        Trail[TrailPos] := (OldDir + 1) mod 8;

        if Height <= 0 then
        begin
          Y := Sides[I].HomeY;
          X := Sides[I].HomeX;
          Height := 0;
          Wait := 0;
          Phase := 0;

          if I = 0 then
            State := DRAGON_RISING
          else
          begin
            State := DRAGON_RESTING;
            SetTargetToHome;
          end;
        end;
      end;
    end;

  { the strikes }
  if Dragons[1].Counter > 0 then
    for I := 1 downto 0 do
      with Dragons[I] do
        if (Dragons[1 - I].Counter >= 5) and (Dragons[1 - I].Counter <= 7) and (Counter = 12) then
        begin
          Counter := 11;
          Dragons[1 - I].Wait := 0;
        end
        else if Counter = 7 then
          if (Dragons[1 - I].Counter >= 10) and (Dragons[1 - I].Counter <= 12) then
          begin
            Counter := 8;
            RequestSound(5, 100);
            Dragons[1 - I].Counter := 11;
          end
          else
          begin
            Centre;
            RequestSound(4, 100);
            SetTargetToHome;

            if I = 0 then
              Inc(Settings.FightsWon)
            else
              Inc(Settings.FightsLost);

            Dragons[I].State := DRAGON_WON;
            Dragons[1 - I].State := DRAGON_BEATEN;
            Dragons[1 - I].Counter := 0;
            Dragons[1 - I].DirX := 0;
          end;
end;

{ Plays the island, one pass of the loop a turn, until IslandResult says how it ended. Loaded: the island comes from a
  saved game and is set up already. }
{ FUNCTION: ISLE 1000:b564 PlayIsland }
procedure PlayIsland(Loaded: Boolean);
var
  I: Integer;
begin
  if not Loaded then
  begin
    StartIsland(Island, StartX[Island], StartY[Island], 0);
    Settings.IslandYears := 0;
    Turn := 0;

    if Settings.Level >= 7 then
      Players[0].Level := 2
    else if Settings.Level >= 3 then
      Players[0].Level := 1
    else
      Players[0].Level := 0;
  end;

  IslandResult := 0;
  Blink := False;
  TurnMod4 := 0;
  Centre;
  MarkKind := 0;
  ClearSoundRequest;
  SetSideColours(0, Players[0].Race);
  SetSideColours(1, Players[1].Race);

  SetDrawPage(1 - ShownPageNo);
  DrawBottomBar;
  MoveDragons;
  DrawMap;
  DrawAll;
  SetDrawPage(ShownPageNo);
  RevealPage;
  ShowIslandMap;
  EnemyBuilds := True;
  PlayTrack(Settings.Song1, False, False);

  repeat
    Blink := not Blink;
    TurnMod24 := Turn mod 24;
    TurnMod4 := Turn mod 4;

    { the song has ended }
    if TickEnabled = 0 then
      PlayTrack(Settings.Song1, True, False);

    SetDrawPage(1 - ShownPageNo);
    PlayerInput;
    DrawMap;
    DrawAll;
    DrawPointer;
    PlayPendingSound;
    ShowFrame;
    ClearSoundRequest;
    AnimateTiles(ViewX div 2, ViewY div 16);

    if DebugMode and AnyReserve then
      DrawText(0, 0, 'waitattack');

    { the right Shift key halts the game }
    if not Down[SC_RSHIFT] then
    begin
      GrowCrops;
      ComputerTurn;
      EnemyAlive := False;
      AnyReserve := False;

      for I := 1 to Acn do
        ObjectTurn(I);

      MoveDragons;
      PayMillBonus;

      if not EnemyAlive then
        IslandResult := RESULT_WON;

      if not DebugMode and (Turn > 384) and (Sides[0].Count[KIND_HOME] + Sides[0].Count[KIND_PEASANT] = 0) then
        IslandResult := RESULT_LOST;

      if (Turn mod 16 = 0) and (Players[0].Money div 64 <> MoneyShown) then
        ShowMoney(0);

      { a year has 64 turns }
      if Turn mod 64 = 0 then
      begin
        Inc(Settings.IslandYears);

        if Turn = 1920 then
        begin
          AddMessage(Messages[Language, 55]^);
          RequestSound(7, 100);
        end;

        if Turn = 25600 then
        begin
          EnemyBuilds := False;
          AddMessage(Messages[Language, 56]^);
          RequestSound(7, 100);
        end;

        { the second test can't be reached with an island above 4, so the bonus never rises by 24 }
        if Turn mod 6400 = 0 then
          if Island >= 3 then
            Inc(Settings.EnemyBonus, 8)
          else if Island >= 5 then
            Inc(Settings.EnemyBonus, 24);

        ShowYear;
        Inc(Settings.GameYears);
      end;

      Inc(Turn);
    end;
  until IslandResult <> 0;
end;

{ Asks a new player for a name, a flag, a race and the level of difficulty. The last answer is not kept, so the game
  is the same at every level. }
{ FUNCTION: ISLE 1000:b82f NewGameScreen }
procedure NewGameScreen;
var
  I: Integer;
begin
  PlayTrack(2, True, True);
  ClearScreen;
  SetGamePalette;
  LoadExtraImages(EXTRA_NEW_GAME, 6);

  SetDrawPage(1 - ShownPageNo);
  FillRect(0, 0, 319, 239, 0);

  for I := 1 to 200 do
    PutPixel(Random(320), Random(240), StarColours[Random(3)]);

  SetDrawPage(ShownPageNo);
  RevealPage;
  SetColourScheme(0);

  DrawTextAligned(160, 20, Messages[Language, 34]^, 1);
  Settings.PlayerName := '';
  EditString(112, 30, 12, Settings.PlayerName);
  SideNames[0] := Settings.PlayerName;

  DrawTextAligned(160, 60, Messages[Language, 35]^, 1);
  ClearAreas;

  for I := 0 to 3 do
    with Images[I + 17] do
    begin
      DrawButton(I * 48 + 64 - 4, 76, I * 48 + 64 + 34, 104, 2, I + 2);
      DrawSprite(I * 48 + 64, 80, W div 4, H, Data);
    end;

  { 6 would be a fifth flag, which has no button }
  repeat
    I := ChooseArea(1 - DrawPageNo);
  until (I >= 2) and (I <= 6);

  Players[0].Colour := I - 2;

  DrawTextAligned(160, 120, Messages[Language, 36]^, 1);
  ClearAreas;
  DrawWindow(76, 132, 244, 176);

  for I := 0 to 2 do
  begin
    DrawButton(I * 48 + 96 - 4, 136, I * 48 + 96 + 34, 172, 2, I + 2);
    DrawCentredExtra(I * 48 + 96 + 16, 154, I + 93);
  end;

  repeat
    I := ChooseArea(1 - DrawPageNo);
  until (I >= 2) and (I <= 4);

  Players[0].Race := I - 2;
  SetSideColours(0, Players[0].Race);

  DrawTextAligned(160, 180, Messages[Language, 37]^, 1);
  ClearAreas;

  for I := 0 to 2 do
  begin
    DrawButton(I * 48 + 88 - 4, 196, I * 48 + 88 + 34, 224, 0, I + 2);
    DrawCentredExtra(I * 48 + 88 + 16, 210, I + 90);
  end;

  repeat
    I := ChooseArea(1 - DrawPageNo);
  until (I >= 2) and (I <= 4);
end;

{ Plays a whole game, a new one or (FromFile) a saved one, island after island, and enters its score in the table. }
{ FUNCTION: ISLE 1000:bb85 PlayGame }
procedure PlayGame(FromFile: Boolean);
var
  Loaded: Boolean;
begin
  ClearMessages;

  if FromFile then
  begin
    if not LoadGame(True) then
    begin
      IslandResult := RESULT_QUIT;
      Exit;
    end;

    Loaded := True;
  end
  else
  begin
    NewGameScreen;
    ShufflePeoples;
    Settings.GameYears := 0;
    Settings.Difficulty := 0;
    Settings.Score := 0;
    Loaded := False;
    Island := 1;
    ColourSide(0, Players[0].Colour);
    ColourDragon(0, 21, 20, 19, 177, 134, Players[0].Colour);
  end;

  LoadExtraImages(EXTRA_ISLAND, 3);

  if not FromFile then
  begin
    ClearScreen;
    ShowIslandIntro(Island, False);
  end;

  ClearScreen;
  SetGamePalette;

  repeat
    LoadTiles('tera.rsc', 0);
    PlayIsland(Loaded);
    Loaded := False;
    Inc(Island);

    if (IslandResult = RESULT_WON) and (Island = 10) then
    begin
      ClearScreen;
      ShowEnding(3, 13);
      AddScore(Settings.Score, Settings.PlayerName);
      Exit;
    end;

    if IslandResult = RESULT_QUIT then
    begin
      AddScore(Settings.Score, Settings.PlayerName);
      Exit;
    end;

    if (IslandResult = RESULT_WON) or (IslandResult = RESULT_LOST) then
      EndOfIsland;

    if IslandResult = RESULT_LOST then
    begin
      AddScore(Settings.Score, Settings.PlayerName);
      Exit;
    end;
  until False;
end;

{ The main menu; it returns when the player chooses the end. }
{ FUNCTION: ISLE 1000:bcd8 MainMenu }
procedure MainMenu;
var
  Choice: Byte;
begin
  repeat
    ClearScreen;
    PlayTrack(0, False, True);
    LoadExtraImages(EXTRA_TITLE, 5);
    SetGamePalette;
    SetScreenPalette;

    SetDrawPage(1 - ShownPageNo);
    FillRect(0, 0, 319, 239, 0);
    DrawCloudScene;
    DrawImageCentred(160, 170, Extra[93]);
    DrawImageCentred(160, 4, Extra[94]);
    SetColourScheme(0);
    ClearAreas;
    DrawWideButton(100, 108, 120, 2, 2, Messages[Language, 33]^);
    DrawWideButton(100, 124, 120, 2, 3, Messages[Language, 7]^);
    DrawWideButton(100, 140, 120, 2, 4, Messages[Language, 46]^);
    DrawWideButton(100, 156, 120, 2, 5, Messages[Language, 53]^);
    SetDrawPage(ShownPageNo);
    RevealPage;

    repeat
      Choice := ChooseArea(1 - DrawPageNo);

      if Choice = 5 then
        Exit
      else if Choice = 4 then
        ShowHistory
      else if Choice = 2 then
        PlayGame(False)
      else if Choice = 3 then
        PlayGame(True);
    until (Choice >= 2) and (Choice <= 5);
  until False;
end;

{ The opening: the credits, the title, the fleet, then its landing, played by the game itself on island 10, and the
  first page of the story. }
{ FUNCTION: ISLE 1000:be7d Intro }
procedure Intro;
var
  I: Integer;
  Unused: array[1..6] of Integer;
begin
  LoadExtraImages(EXTRA_TITLE, 5);
  SetScreenPalette;
  ShowCredits;
  ClearScreen;
  PlayTune(1);
  PlayTrack(0, True, True);
  TitleScene;
  SailScene(4, 0, False);
  ClearScreen;

  SetGamePalette;
  Island := 10;
  ColourSide(0, 4);
  ColourSide(1, 3);
  ColourDragon(0, 21, 20, 19, 177, 134, 4);
  SetSideColours(0, 0);
  SetSideColours(1, 1);
  ClearAreaMaps;
  LoadIsland(9, True);
  RebuildAreaMaps;
  NewShip(-70, 200, 0);
  NewShip(0, 210, 0);
  NewShip(-40, 230, 0);
  NewShip(-20, 250, 0);
  Flush;

  { the dragons are kept off the map }
  Dragons[0].X := 4000;
  Dragons[1].X := 4000;
  ViewX := 0;
  ViewY := 140;
  Island := 10;
  Turn := 0;
  LoadTiles('tera.rsc', 0);
  FillChar(Players, SizeOf(Players), 0);
  FillChar(Plan, SizeOf(Plan), 0);

  SetDrawPage(1 - ShownPageNo);
  DrawStory(216, Stories[Language, 3]^);
  DrawMap;
  DrawAll;
  SetDrawPage(ShownPageNo);
  RevealPage;
  ClearMessages;

  repeat
    Players[1].Money := 5000;
    Players[0].Money := 5000;
    Inc(Turn);
    Blink := not Blink;
    TurnMod24 := Turn mod 24;
    TurnMod4 := Turn mod 4;

    SetDrawPage(1 - ShownPageNo);
    DrawMap;
    GrowCrops;
    AnimateTiles(ViewX div 2, ViewY div 16);
    DrawAll;

    for I := 1 to Acn do
      ObjectTurn(I);

    ShowPage(DrawPageNo);
    WaitSpeed;

    if Turn > 60 then
    begin
      Inc(ViewX);

      if ViewX > 32 then
        ViewX := 32;
    end;
  until KeyWaiting or (Turn > 350);

  SetDrawPage(1 - ShownPageNo);
  FillRect(0, 0, 319, 239, 0);
  DrawWindow(40, 60, 280, 180);
  DrawStory(120, Stories[Language, 1]^);
  SetDrawPage(ShownPageNo);
  SetColourScheme(2);
  RevealPage;
  WaitKey(90);
  StopTune;
end;
