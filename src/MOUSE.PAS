unit Mouse;
{ Dragon Isles' mouse unit: segment 242a. The mouse driver (INT 33h), and the choice of one of the areas on the
  screen: with the mouse, whose pointer it draws itself, or from the keyboard. }
{$S+}
interface

type
  { a rectangle that can be clicked, and the key it stands for }
  TArea = record
    X, Y, W, H: Integer;
    Key: Byte;
  end;

var
  { GLOBAL: ISLE 2690:cdb6 mou_PressX }
  PressX: Integer;
  { GLOBAL: ISLE 2690:cdb8 mou_PressY }
  PressY: Integer;
  { GLOBAL: ISLE 2690:cdba mou_Areas }
  Areas: array[1..20] of TArea;
  { GLOBAL: ISLE 2690:ce6e mou_AreaCount }
  AreaCount: Integer;
  { the key that the right button stands for; never set, so it is whatever the memory held }
  { GLOBAL: ISLE 2690:ce70 mou_RightKey }
  RightKey: Byte;
  { GLOBAL: ISLE 2690:ce71 mou_Missing }
  Missing: Boolean;
  { GLOBAL: ISLE 2690:ce72 mou_KeyControl }
  KeyControl: Boolean;

procedure Detect;
procedure ClearAreas;
procedure AddArea(X1, Y1, X2, Y2, KeyCode: Integer);
procedure Centre;
procedure ReadMotion(var Dx, Dy: Integer);
procedure GetPos(var X, Y: Integer);
function ButtonDown(Mask: Integer): Boolean;
function ButtonPressed(Button: Integer): Boolean;
function ChooseArea(Page: Byte): Byte;

implementation

uses Dos, Kbd, Vga, Engine;

type
  TWords = array[0..1] of Word;

{ FUNCTION: ISLE 242a:0000 mou_CallDriver }
procedure CallDriver(var RegAX, RegBX, RegCX, RegDX: Integer);
var
  Regs: Registers;
begin
  Regs.AX := RegAX;
  Regs.BX := RegBX;
  Regs.CX := RegCX;
  Regs.DX := RegDX;

  Intr($33, Regs);

  RegAX := Regs.AX;
  RegBX := Regs.BX;
  RegCX := Regs.CX;
  RegDX := Regs.DX;
end;

{ FUNCTION: ISLE 242a:0069 mou_Detect }
procedure Detect;
var
  Vector: Pointer;
  A, B, C, D: Integer;
begin
  GetIntVec($33, Vector);

  { no handler, or one that is a bare IRET }
  if (Vector = nil) or (Mem[TWords(Vector)[0]:TWords(Vector)[1]] = $CF) then
  begin
    Missing := True;
    KeyControl := True;
    Exit;
  end;

  Missing := False;
  A := 0;
  CallDriver(A, B, C, D);

  if A = 0 then
    Missing := True;

  KeyControl := Missing;

  if Missing then
    Exit;
end;

{ FUNCTION: ISLE 242a:00e5 mou_ClearAreas }
procedure ClearAreas;
begin
  AreaCount := 0;
end;

{ FUNCTION: ISLE 242a:00f6 mou_AddArea }
procedure AddArea(X1, Y1, X2, Y2, KeyCode: Integer);
begin
  Inc(AreaCount);

  with Areas[AreaCount] do
  begin
    X := X1;
    Y := Y1;
    W := X2 - X1 + 1;
    H := Y2 - Y1 + 1;
    Key := KeyCode;
  end;
end;

{ FUNCTION: ISLE 242a:015a mou_Centre }
procedure Centre;
var
  A, B, C, D: Integer;
begin
  C := 320;
  D := 96;
  A := 4;
  B := 0;
  CallDriver(A, B, C, D);
end;

{ FUNCTION: ISLE 242a:0197 mou_ReadMotion }
procedure ReadMotion(var Dx, Dy: Integer);
var
  A, B, C, D: Integer;
begin
  A := 3;
  B := 0;
  CallDriver(A, B, Dx, Dy);
  Dx := Dx - 320;
  Dy := Dy - 96;

  C := 320;
  D := 96;
  A := 4;
  CallDriver(A, B, C, D);
end;

{ FUNCTION: ISLE 242a:0210 mou_GetPos }
procedure GetPos(var X, Y: Integer);
var
  A, B: Integer;
begin
  if KeyControl then
    Exit;

  A := 3;
  B := 0;
  CallDriver(A, B, X, Y);
  X := X div 2;
  Y := Y * 6 div 5;

  if Y > 236 then
    Y := 236;

  if Y < 4 then
    Y := 4;

  if X < 4 then
    X := 4;

  if X >= 315 then
    X := 314;
end;

{ FUNCTION: ISLE 242a:02c1 mou_ButtonDown }
function ButtonDown(Mask: Integer): Boolean;
var
  A, B, C: Integer;
begin
  if KeyControl then
    Exit;  { without a result }

  A := 3;
  B := 0;
  CallDriver(A, B, C, C);
  ButtonDown := B and Mask <> 0;
end;

{ FUNCTION: ISLE 242a:0312 mou_ButtonPressed }
function ButtonPressed(Button: Integer): Boolean;
var
  A, C, D: Integer;
begin
  if KeyControl then
  begin
    ButtonPressed := False;
    Exit;
  end;

  A := 5;
  CallDriver(A, Button, C, D);

  if Button = 0 then
  begin
    ButtonPressed := False;
    Exit;
  end;

  ButtonPressed := True;
  PressX := C div 2;

  if D > 191 then
    PressY := 191
  else
    PressY := D;
end;

function ChooseArea(Page: Byte): Byte;
var
  Current, I, Hit, MouseX, MouseY, DrawnX, DrawnY, Key: Integer;
  ChosenKey: Byte;
  Done: Boolean;

  { FUNCTION: ISLE 242a:0383 HighlightArea }
  procedure HighlightArea(AreaNo: Integer);
  begin
    with Areas[AreaNo] do
    begin
      DrawRect(X, Y, X + W - 1, Y + H - 1, 9);
      DrawRect(X - 1, Y - 1, X + W, Y + H, 10);
    end;
  end;

  { The nearest area above (Direction -1) or below (1); one in another column counts as 200 further. }
  { FUNCTION: ISLE 242a:0413 NearestVertical }
  function NearestVertical(Current, Direction: Integer): Integer;
  var
    Distance, I, StartX, StartY, Best, BestDistance: Integer;
  begin
    Best := Current;
    BestDistance := 10000;
    StartY := Areas[Current].Y;
    StartX := Areas[Current].X;

    for I := 1 to AreaCount do
      if I <> Current then
      begin
        Distance := (Areas[I].Y - StartY) * Direction;

        if (Distance > 0) and (Areas[I].X <> StartX) then
          Inc(Distance, 200);

        if (Distance > 0) and (Distance < BestDistance) then
        begin
          Best := I;
          BestDistance := Distance;
        end;
      end;

    NearestVertical := Best;
  end;

{ FUNCTION: ISLE 242a:04ca mou_ChooseArea }
begin
  DrawnX := 160;
  DrawnY := 96;
  Current := 0;
  Done := False;
  CopyPage(1 - Page, Page);
  SetDrawPage(1 - Page);

  if KeyControl then
    if AreaCount = 0 then
    begin
      Flush;
      Key := ReadKey;
      Exit;  { without a result }
    end
    else
    begin
      Current := 1;
      Done := False;

      repeat
        HighlightArea(Current);

        repeat
        until KeyWaiting;

        with Areas[Current] do
          CopyRect(Page, 1 - Page, (X - 2) div 4, Y - 2, W div 4 + 4, H + 4);

        Key := ReadKey;

        case Key of
          SC_RIGHT:
            if Current < AreaCount then
              Inc(Current);

          SC_LEFT:
            if Current > 1 then
              Dec(Current);

          SC_UP:
            Current := NearestVertical(Current, -1);

          SC_DOWN:
            Current := NearestVertical(Current, 1);

          SC_SPACE, SC_ENTER:
            begin
              ChooseArea := Areas[Current].Key;
              Done := True;
            end;

          SC_ESC:
            begin
              ChooseArea := Key;
              Done := True;
            end;
        end;
      until Done;

      Exit;
    end;

  repeat
    GetPos(MouseX, MouseY);

    if (MouseX <> DrawnX) or (MouseY <> DrawnY) then
    begin
      CopyRect(Page, 1 - Page, (DrawnX - 4) div 4, DrawnY - 4, 4, 11);
      DrawSprite(MouseX - 4, MouseY - 4, Images[0].W div 4, Images[0].H, Images[0].Data);
      DrawnX := MouseX;
      DrawnY := MouseY;
    end;

    if KeyWaiting then
    begin
      Key := ReadKey;

      if (Key = SC_ESC) or (Key = SC_SPACE) then
      begin
        Done := True;
        ChosenKey := Key;
      end;
    end;

    if ButtonDown(1) then
    begin
      Hit := 0;

      for I := 1 to AreaCount do
        with Areas[I] do
          if (DrawnX - X >= 0) and (DrawnX - X <= W) and (DrawnY - Y >= 0) and (DrawnY - Y <= H) then
            Hit := I;

      if Hit <> 0 then
      begin
        HighlightArea(Hit);

        while ButtonDown(1) do;

        ChosenKey := Areas[Hit].Key;
        Done := True;
      end;
    end;

    if ButtonPressed(1) then
    begin
      ChosenKey := RightKey;
      Done := True;
    end;
  until Done;

  CopyRect(Page, 1 - Page, (DrawnX - 4) div 4, DrawnY - 4, 4, 11);
  ChooseArea := ChosenKey;

  while ButtonPressed(0) or ButtonPressed(1) do;

  Centre;
end;

{ FUNCTION: ISLE 242a:0822 mou_Init }
begin
end.
