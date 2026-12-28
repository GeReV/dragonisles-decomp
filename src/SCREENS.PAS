unit Screens;
{ Dragon Isles' full-screen scenes. The title, the credits, the ships at sea before an island, the
  ending, and the table of best scores (SCORE.DAT). All of them paint on the hidden page and let it run in over the
  shown one; video page 2 keeps a clean copy of the backdrop, from which moving pictures and fading texts are wiped. }
{$S+,X+}
interface

type
  TScore = record
    Points: LongInt;
    Name: string[12];
  end;

const
  { how far each part of the dragon is up or down; the ending has a copy of its own }
  { GLOBAL: ISLE 2690:007e TitleWave }
  TitleWave: array[0..7] of Integer = (3, 2, 0, -2, -3, -2, 0, 2);
  { GLOBAL: ISLE 2690:008e EndWave }
  EndWave: array[0..7] of Integer = (3, 2, 0, -2, -3, -2, 0, 2);

var
  { GLOBAL: ISLE 2690:2b12 Scores }
  Scores: array[1..10] of TScore;

procedure DrawStory(Y: Integer; var Text: string);
procedure DrawCloudScene;
procedure DrawSeaScene;
procedure ClearScreen;
procedure SailScene(Ships, TextNo: Byte; WaitFirst: Boolean);
procedure ShowCredits;
procedure ShowIslandIntro(Island: Byte; WaitFirst: Boolean);
procedure DrawWindow(X1, Y1, X2, Y2: Integer);
procedure LoadScores;
procedure ShowHistory;
procedure TitleScene;
procedure ShowEnding(TuneNo, TextNo: Integer);
procedure AddScore(Points: LongInt; Name: string);

implementation

uses Crt, Kbd, Vga, Engine, Sound, Lang;

const
  { pictures in Extra; those from 90 on are there only while the group at EXTRA_TITLE of IMAGE2.RSC is loaded }
  EXTRA_SHIP = 0; EXTRA_WINDOW_TOP = 1; EXTRA_WINDOW_BOTTOM = 2; EXTRA_CLOUD = 3; EXTRA_HEAD_RIGHT = 9;
  EXTRA_HEAD_LEFT = 10; EXTRA_SUN = 11; EXTRA_RIDER = 90; EXTRA_BODY = 91; EXTRA_TAIL = 92; EXTRA_FIGHT = 93;
  EXTRA_NAME = 94;

  EXTRA_TITLE = $4252;

  { page 2 is never shown }
  CLEAN_PAGE = 2;

type
  TDragonPart = record
    X, Y: Integer;
    Spare1, Spare2: Integer;
  end;

{ Prints a text in centred lines of 27 characters. Y is the middle of the block of lines. }
{ FUNCTION: ISLE 1c2a:0000 scr_DrawStory }
procedure DrawStory(Y: Integer; var Text: string);
var
  Position: Integer;
  Line: string[27];
begin
  Y := Y - Length(Text) div 27 * 6;
  Position := 1;

  while Length(Text) >= Position do
  begin
    Line := Copy(Text, Position, 27);
    DrawTextAligned(160, Y, Line, 1);
    Inc(Y, 12);
    Inc(Position, 27);
  end;
end;

{ Paints the sky on the upper 128 rows, in 64 shades. }
{ FUNCTION: ISLE 1c2a:008a scr_DrawSky }
procedure DrawSky;
var
  I: Integer;
begin
  for I := 0 to 63 do
    FillRect(0, I * 2, 319, I * 2 + 1, 63 - I + 16);
end;

{ The backdrop of the title: the sky above a sea of clouds, thick at the horizon and thinning out below it. }
{ FUNCTION: ISLE 1c2a:00cf scr_DrawCloudScene }
procedure DrawCloudScene;
var
  Unused1, X, Unused2, Kinds, Y, Count: Integer;
begin
  SetScreenPalette;
  DrawSky;
  FillRect(0, 126, 319, 239, 231);

  Y := 122;
  Kinds := 3;  { never read }

  while Y <= 224 do
  begin
    Count := (227 - Y) div 4 - 5;

    if Count < 1 then
      Count := 1;

    while Count > 0 do
    begin
      X := Random(310);

      with Extra[Random(3) + EXTRA_CLOUD] do
        DrawSprite(X, Y, W div 4, H, Data);

      Dec(Count);
    end;

    Inc(Y);
  end;
end;

{ The backdrop of the ships: the sky with the sun, the sea with random waves, and the sun's glitter on it. }
{ FUNCTION: ISLE 1c2a:0196 scr_DrawSeaScene }
procedure DrawSeaScene;
var
  Unused1, Brightness, Y, I, Unused2, X1, X2: Integer;
begin
  DrawSky;
  DrawImage(58, 106, Extra[EXTRA_SUN]);

  for I := 128 to 239 do
    FillRect(0, I, 319, I, (I - 128) div 2 + 16 + 64);

  for Y := 128 to 239 do
    for I := 0 to 50 do
    begin
      X1 := Random(320);
      X2 := X1 + Random((Y - 128) div 10);

      if X2 >= 320 then
        X2 := 319;

      FillRect(X1, Y, X2, Y, (Y - 128) div 2 + 8 + 64 + 16);
    end;

  for Y := 136 to 239 do
    for I := 0 to (Y - 128) div 13 do
    begin
      X1 := Random((Y - 128) * 2 div 3 + 10) + 60 - (Y - 128) div 3;
      X2 := X1 + Random((Y - 128) div 20);

      if X2 >= 320 then
        X2 := 319;

      Brightness := (Y - 128) div 22 + Random(3);

      if Brightness >= 4 then
        Brightness := 4;

      FillRect(X1, Y, X2, Y, 148 - Brightness);
    end;
end;

{ Lets a black page run in over the shown one. }
{ FUNCTION: ISLE 1c2a:035f scr_ClearScreen }
procedure ClearScreen;
begin
  SetDrawPage(1 - ShownPageNo);
  FillRect(0, 0, 319, 239, 0);
  SetDrawPage(ShownPageNo);
  RevealPage;
end;

{ One step of the fading of the text in row 60: with Direction 1 from the colour of the sky (scheme 3) to red (10,
  then 0), with -1 back again, after which the text is wiped off both pages. Direction becomes 0 at the end. }
{ FUNCTION: ISLE 1c2a:03a1 scr_FadeTextStep }
procedure FadeTextStep(var Scheme, Direction: Integer);
begin
  if Direction <> 0 then
  begin
    SetColourScheme(Scheme);

    if Direction = 1 then
    begin
      if Scheme = 10 then
        Scheme := 0
      else if Scheme = 0 then
        Direction := 0
      else
        Inc(Scheme);
    end
    else if Scheme = 0 then
      Scheme := 10
    else if Scheme = 3 then
    begin
      Direction := 0;
      CopyRect(CLEAN_PAGE, DrawPageNo, 0, 60, 80, 8);
      CopyRect(CLEAN_PAGE, 1 - DrawPageNo, 0, 60, 80, 8);
    end
    else
      Dec(Scheme);
  end;
end;

{ Ships (12 at most) cross the sea from left to right. With TextNo 0 the four lines about the invasion fade in and out
  above them; otherwise story TextNo stands in the sky, with its own music. WaitFirst waits for the player before the
  picture changes. The scene ends when the last ship has gone, or at a key. }
{ FUNCTION: ISLE 1c2a:0465 scr_SailScene }
procedure SailScene(Ships, TextNo: Byte; WaitFirst: Boolean);
var
  I: Byte;
  ShipX: array[1..12] of Integer;
  Scheme, Direction, X, Frame, LineNo: Integer;
begin
  { the waves are random, so the page shown first differs from the clean one }
  SetDrawPage(1 - ShownPageNo);
  DrawSeaScene;
  CopyPage(DrawPageNo, CLEAN_PAGE);
  DrawSeaScene;
  SetDrawPage(ShownPageNo);

  if WaitFirst then
  begin
    WaitKeyOrClick;
    StopTune;
  end;

  RevealPage;
  SetColourScheme(0);
  CopyPage(CLEAN_PAGE, DrawPageNo);

  if TextNo > 0 then
  begin
    for I := 0 to 1 do
    begin
      DrawStory(64, Stories[Language, TextNo]^);
      SetDrawPage(1 - DrawPageNo);
    end;

    PlayTrack(3, False, True);
    PlayTune(2);
  end;

  X := 0;

  for I := 1 to Ships do
  begin
    ShipX[I] := X;
    X := X - 16 - Random(48);
  end;

  Flush;
  Direction := 0;
  Frame := 0;
  LineNo := 0;

  repeat
    if (TextNo = 0) and (LineNo < 4) then
    begin
      Inc(Frame);

      if Frame = 10 then
      begin
        SetColourScheme(3);
        Scheme := 3;
        Direction := 1;
        SetDrawPage(1 - DrawPageNo);
        DrawTextAligned(160, 60, Messages[Language, LineNo + 38]^, 1);
        SetDrawPage(1 - DrawPageNo);
        DrawTextAligned(160, 60, Messages[Language, LineNo + 38]^, 1);
      end
      else if Frame = 40 then
        Direction := -1
      else if Frame = 50 then
      begin
        Frame := 0;
        Inc(LineNo);
      end;
    end;

    SetDrawPage(1 - DrawPageNo);
    FadeTextStep(Scheme, Direction);
    CopyRect(CLEAN_PAGE, DrawPageNo, 0, 113, 80, 20);

    for I := 1 to Ships do
    begin
      DrawOnScreen(ShipX[I], 113, Extra[EXTRA_SHIP]);
      Inc(ShipX[I], 2);
    end;

    ShowPage(DrawPageNo);
    WaitTwoTicks;
  until (ShipX[Ships] >= 320) or KeyWaiting;

  if TextNo > 0 then
    StopTune;

  Flush;
end;

{ The credits: four lines fade in and out over the sea, one after the other. A key ends them. }
{ FUNCTION: ISLE 1c2a:071d scr_ShowCredits }
procedure ShowCredits;
var
  Frame, Scheme, Direction, LineNo: Integer;
begin
  SetDrawPage(1 - ShownPageNo);
  DrawSeaScene;
  CopyPage(DrawPageNo, CLEAN_PAGE);
  DrawSeaScene;
  SetDrawPage(ShownPageNo);
  RevealPage;
  SetColourScheme(0);
  CopyPage(CLEAN_PAGE, DrawPageNo);

  Flush;
  Direction := 0;
  LineNo := 0;
  Frame := 0;

  repeat
    Inc(Frame);

    if Frame = 20 then
    begin
      SetColourScheme(3);
      Scheme := 3;
      Direction := 1;
      SetDrawPage(1 - DrawPageNo);
      DrawTextAligned(160, 60, Messages[Language, LineNo + 42]^, 1);
      SetDrawPage(1 - DrawPageNo);
      DrawTextAligned(160, 60, Messages[Language, LineNo + 42]^, 1);
    end
    else if Frame = 50 then
      Direction := -1
    else if Frame = 60 then
    begin
      Frame := 19;
      Inc(LineNo);
    end;

    SetDrawPage(1 - DrawPageNo);
    FadeTextStep(Scheme, Direction);
    ShowPage(DrawPageNo);
    WaitSpeed;
  until (LineNo = 4) or KeyWaiting;

  Flush;
end;

{ The way to an island: one to three ships, more for the later islands, under the island's story. }
{ FUNCTION: ISLE 1c2a:088c scr_ShowIslandIntro }
procedure ShowIslandIntro(Island: Byte; WaitFirst: Boolean);
var
  Ships: Byte;
begin
  SetScreenPalette;

  if Island >= 6 then
    Ships := 3
  else if Island >= 3 then
    Ships := 2
  else
    Ships := 1;

  SailScene(Ships, Island + 3, WaitFirst);
end;

{ Draws a window: a box whose edges change colour towards the middle, with an ornament at each corner. }
{ FUNCTION: ISLE 1c2a:08d6 scr_DrawWindow }
procedure DrawWindow(X1, Y1, X2, Y2: Integer);
begin
  FillRect(X1, Y1, X2, Y2, 7);

  if X2 - X1 >= 64 then
  begin
    FillRect(X1 + 48, Y1, X2 - 48, Y1, 8);
    FillRect(X1 + 48 + 16, Y1, X2 - 48 - 16, Y1, 0);
    FillRect(X1 + 48, Y2, X2 - 48, Y2, 8);
    FillRect(X1 + 48 + 16, Y2, X2 - 48 - 16, Y2, 0);
  end;

  if Y2 - Y1 >= 64 then
  begin
    FillRect(X1, Y1 + 40, X1, Y2 - 40, 8);
    FillRect(X1, Y1 + 40 + 8, X1, Y2 - 40 - 8, 0);
    FillRect(X2, Y1 + 40, X2, Y2 - 36, 8);  { 36, where the left edge has 40 }
    FillRect(X2, Y1 + 40 + 8, X2, Y2 - 40 - 8, 0);
  end;

  DrawSprite(X1 - 4, Y1 - 4, Extra[EXTRA_WINDOW_TOP].W div 4, Extra[EXTRA_WINDOW_TOP].H,
    Extra[EXTRA_WINDOW_TOP].Data);
  DrawSpriteFlipped(X2 - 27, Y1 - 4, Extra[EXTRA_WINDOW_TOP].W div 4, Extra[EXTRA_WINDOW_TOP].H,
    Extra[EXTRA_WINDOW_TOP].Data);
  DrawSprite(X1 - 4, Y2 - 27, Extra[EXTRA_WINDOW_BOTTOM].W div 4, Extra[EXTRA_WINDOW_BOTTOM].H,
    Extra[EXTRA_WINDOW_BOTTOM].Data);
  DrawSpriteFlipped(X2 - 27, Y2 - 27, Extra[EXTRA_WINDOW_BOTTOM].W div 4, Extra[EXTRA_WINDOW_BOTTOM].H,
    Extra[EXTRA_WINDOW_BOTTOM].Data);
end;

{ Reads the table of best scores, or makes an empty one if there is no file. }
{ FUNCTION: ISLE 1c2a:0ab4 scr_LoadScores }
procedure LoadScores;
var
  F: file;
  I, NumRead: Integer;
begin
  Assign(F, 'score.dat');
  {$I-}
  Reset(F, 1);
  {$I+}

  if IOResult > 0 then
    for I := 1 to 10 do
    begin
      Scores[I].Name := Messages[Language, 15]^;
      Scores[I].Points := 0;
    end
  else
  begin
    BlockRead(F, Scores, SizeOf(Scores), NumRead);
    Close(F);
  end;
end;

{ Writes the table of best scores. A full disk goes unnoticed: NumWritten is not looked at. }
{ FUNCTION: ISLE 1c2a:0b83 scr_SaveScores }
procedure SaveScores;
var
  NumWritten: Integer;
  F: file;
begin
  Assign(F, 'score.dat');
  {$I-}
  Rewrite(F, 1);
  {$I+}

  if IOResult > 0 then
    { logical 'טעות' }
    Quit('Error #2 '#$9A#$85#$92#$88, False)
  else
  begin
    BlockWrite(F, Scores, SizeOf(Scores), NumWritten);
    Close(F);
  end;
end;

{ Shows the table of best scores, from the last line up, and waits for the player. }
{ FUNCTION: ISLE 1c2a:0bfb scr_ShowHistory }
procedure ShowHistory;
var
  I, Y: Integer;
  Number: string[6];
begin
  PlayTrack(4, False, True);
  PlayTune(3);

  SetDrawPage(1 - ShownPageNo);
  SetScreenPalette;
  DrawCloudScene;
  SetDrawPage(ShownPageNo);
  RevealPage;
  SetColourScheme(11);

  I := 10;
  Y := 172;
  LineWidth := 96;

  repeat
    DrawTextAligned(84, Y, Scores[I].Name, 0);
    Str(Scores[I].Points:6, Number);
    DrawText(188, Y, Number);
    Dec(I);
    Dec(Y, 16);
    WaitTick;
  until I = 0;

  WaitKeyOrClick;
  StopTune;
end;

{ The title: a dragon's head flies past far away, another one nearer, then a whole dragon with its rider rises, hovers
  and flies off, and the name of the game appears. A key skips the
  flights that are left, each after one picture; the title picture itself still waits. }
{ FUNCTION: ISLE 1c2a:0cd2 scr_TitleScene }
procedure TitleScene;
var
  Countdown, Unused, X, I: Integer;
  Parts: array[1..40] of TDragonPart;
begin
  SetDrawPage(1 - ShownPageNo);
  DrawCloudScene;
  CopyPage(DrawPageNo, CLEAN_PAGE);
  SetDrawPage(ShownPageNo);
  RevealPage;
  Flush;

  Unused := 0;
  X := 340;

  repeat
    SetDrawPage(1 - ShownPageNo);
    CopyRect(CLEAN_PAGE, DrawPageNo, 0, 144, 80, 36);
    DrawOnScreen(X + 2, 158, Extra[EXTRA_HEAD_LEFT]);
    ShowPage(DrawPageNo);
    WaitSpeed;
    Dec(X, 8);
  until (X < -120) or KeyWaiting;

  Unused := 0;
  X := -20;

  repeat
    SetDrawPage(1 - ShownPageNo);
    CopyRect(CLEAN_PAGE, DrawPageNo, 0, 184, 80, 34);
    DrawOnScreen(X, 194, Extra[EXTRA_HEAD_RIGHT]);
    ShowPage(DrawPageNo);
    WaitSpeed;
    Inc(X, 16);
  until (X > 600) or KeyWaiting;

  { part 1 is the head with the rider, 2 to 6 the body, 7 the tail }
  Parts[1].X := 130;
  Parts[1].Y := 240;
  Parts[2].X := Parts[1].X + 22;
  Parts[2].Y := Parts[1].Y + 48;

  for I := 3 to 7 do
  begin
    Parts[I].X := Parts[I - 1].X + 9;
    Parts[I].Y := Parts[I - 1].Y + 3;
  end;

  Countdown := 1000;

  repeat
    SetDrawPage(1 - ShownPageNo);
    CopyPage(CLEAN_PAGE, DrawPageNo);
    DrawOnScreen(Parts[7].X, Parts[7].Y + TitleWave[(Countdown + 1) mod 8], Extra[EXTRA_TAIL]);

    for I := 6 downto 2 do
      DrawOnScreen(Parts[I].X, Parts[I].Y + TitleWave[(Countdown + I) mod 8], Extra[EXTRA_BODY]);

    DrawOnScreen(Parts[1].X, Parts[1].Y + TitleWave[(Countdown + 1) mod 8], Extra[EXTRA_RIDER]);
    Dec(Countdown);

    for I := 1 to 7 do
      if Countdown >= 984 then
        Dec(Parts[I].Y, 8)
      else if Countdown >= 966 then
        { it hovers }
      else
      begin
        Dec(Parts[I].X, 20);
        Parts[I].Y := Parts[I].Y - 10;
      end;

    ShowPage(DrawPageNo);
    WaitSpeed;
  until (Parts[7].X < -50) or KeyWaiting;

  SetDrawPage(1 - ShownPageNo);
  CopyPage(CLEAN_PAGE, DrawPageNo);
  SetColourScheme(11);
  DrawImageCentred(152, 138, Extra[EXTRA_FIGHT]);
  DrawImageCentred(160, 40, Extra[EXTRA_NAME]);
  SetDrawPage(ShownPageNo);
  RevealPage;
  WaitKey(90);
end;

{ The ending: story TextNo over the clouds, and the dragon hovering before it until a key is pressed. }
{ FUNCTION: ISLE 1c2a:0fe5 scr_ShowEnding }
procedure ShowEnding(TuneNo, TextNo: Integer);
var
  Countdown, Unused1, Unused2, I: Integer;
  Parts: array[1..8] of TDragonPart;
begin
  if TuneNo = 3 then
    PlayTrack(4, False, True)
  else
    PlayTrack(3, False, True);

  PlayTune(TuneNo);
  LoadExtraImages(EXTRA_TITLE, 5);

  SetDrawPage(1 - ShownPageNo);
  DrawCloudScene;
  DrawStory(64, Stories[Language, TextNo]^);
  CopyPage(DrawPageNo, CLEAN_PAGE);
  SetDrawPage(ShownPageNo);
  SetScreenPalette;
  SetColourScheme(11);
  RevealPage;

  Parts[1].X := 130;
  Parts[1].Y := 108;
  Parts[2].X := Parts[1].X + 22;
  Parts[2].Y := Parts[1].Y + 48;

  for I := 3 to 7 do
  begin
    Parts[I].X := Parts[I - 1].X + 9;
    Parts[I].Y := Parts[I - 1].Y + 3;
  end;

  { Countdown is never set back. Below -1 it reads before EndWave, where TitleWave holds the same values. }
  Countdown := 1000;
  Flush;

  repeat
    SetDrawPage(1 - ShownPageNo);
    CopyPage(CLEAN_PAGE, DrawPageNo);
    DrawOnScreen(Parts[7].X, Parts[7].Y + EndWave[(Countdown + 1) mod 8], Extra[EXTRA_TAIL]);

    for I := 6 downto 2 do
      DrawOnScreen(Parts[I].X, Parts[I].Y + EndWave[(Countdown + I) mod 8], Extra[EXTRA_BODY]);

    DrawOnScreen(Parts[1].X, Parts[1].Y + EndWave[(Countdown + 1) mod 8], Extra[EXTRA_RIDER]);
    Dec(Countdown);
    ShowPage(DrawPageNo);
    WaitSpeed;
  until KeyWaiting;

  StopTune;
end;

{ Enters a result in the table of best scores, saves the table and shows it. A result that does not beat the tenth
  does nothing. The search has no upper end: a result that beats all ten goes on into the variables before Scores. }
{ FUNCTION: ISLE 1c2a:11d0 scr_AddScore }
procedure AddScore(Points: LongInt; Name: string);
var
  Place, I: Integer;
begin
  Place := 10;

  while Scores[Place].Points < Points do
    Dec(Place);

  if Place < 10 then
  begin
    Inc(Place);

    for I := 10 downto Place + 1 do
      Scores[I] := Scores[I - 1];

    Scores[Place].Name := Name;
    Scores[Place].Points := Points;
    SaveScores;
    ClearScreen;
    ShowHistory;
  end;
end;

end.
