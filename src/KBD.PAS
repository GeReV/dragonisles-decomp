unit Kbd;
{ Dragon Isles' keyboard unit: segment 24ad. The same authors' KBD unit (its name is known from Super Kof) in an
  older form: ReadKey also marks the key as up, and TakeKey is new here.

  An INT 9 handler keeps a down/up flag per scan code (Down[k] is scan code k) and a 16-entry ring of the keys
  pressed. Shift, Ctrl, Alt and the lock keys are tracked but never queued. }
{$S+}
interface

uses Dos;

const
  { scan codes (set 1); the arrows are the numeric keypad's }
  SC_ESC = 1; SC_ENTER = 28; SC_CTRL = 29; SC_LSHIFT = 42; SC_RSHIFT = 54; SC_ALT = 56; SC_SPACE = 57;
  SC_CAPS = 58; SC_NUM = 69; SC_SCROLL = 70; SC_UP = 72; SC_LEFT = 75; SC_RIGHT = 77; SC_DOWN = 80;

  { GLOBAL: ISLE 2690:28a8 kbd_NotQueued }
  NotQueued: set of Byte = [SC_CTRL, SC_LSHIFT, SC_RSHIFT, SC_ALT, SC_CAPS, SC_NUM, SC_SCROLL];
  { GLOBAL: ISLE 2690:28c8 kbd_ScanOfChar }
  ScanOfChar: array[#9..#126] of Byte = (15, 0, 0, 0, 28, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 57,
    2, 40, 4, 5, 6, 8, 40, 10, 11, 9, 13, 51, 12, 52, 53, 11, 2, 3, 4, 5, 6, 7,
    8, 9, 10, 39, 39, 51, 13, 52, 53, 3, 30, 48, 46, 32, 18, 33, 34, 35, 23,
    36, 37, 38, 50, 49, 24, 25, 16, 19, 31, 20, 22, 47, 17, 45, 21, 44, 26, 43,
    27, 7, 12, 41, 30, 48, 46, 32, 18, 33, 34, 35, 23, 36, 37, 38, 50, 49, 24,
    25, 16, 19, 31, 20, 22, 47, 17, 45, 21, 44, 26, 43, 27, 41);
  { GLOBAL: ISLE 2690:293e kbd_EnglishKeys }
  EnglishKeys: array[1..100] of Char = (
    #$1B, '1', '2', '3', '4', '5', '6', '7', '8', '9', '0', '-',
    '=', #$08, #$09, 'q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o',
    'p', '[', ']', #$0D, #$00, 'a', 's', 'd', 'f', 'g', 'h', 'j',
    'k', 'l', ';', '''', '`', #$00, '\', 'z', 'x', 'c', 'v', 'b',
    'n', 'm', ',', '.', '/', #$00, #$00, #$00, ' ', #$00, #$00, #$00,
    #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, '7', '8',
    '9', '-', '4', '5', '6', '+', '1', '2', '3', '0', #$00, #$00,
    #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00,
    #$00, #$00, #$00, #$00);
  { GLOBAL: ISLE 2690:29a2 kbd_HebrewKeys }
  HebrewKeys: array[1..100] of Char = (
    #$1B, '1', '2', '3', '4', '5', '6', '7', '8', '9', '0', '-',
    '=', #$08, #$09, '/', '''', #$97, #$98, #$80, #$88, #$85, #$8F, #$8D,
    #$94, '[', ']', #$0D, #$00, #$99, #$83, #$82, #$8B, #$92, #$89, #$87,
    #$8C, #$8A, #$93, ',', '`', #$00, '\', #$86, #$91, #$81, #$84, #$90,
    #$8E, #$96, #$9A, #$95, '.', #$00, #$00, #$00, ' ', #$00, #$00, #$00,
    #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, '7', '8',
    '9', '-', '4', '5', '6', '+', '1', '2', '3', '0', #$00, #$00,
    #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00, #$00,
    #$00, #$00, #$00, #$00);
var
  { GLOBAL: ISLE 2690:ce74 kbd_Down }
  Down: array[1..100] of Boolean;
  { GLOBAL: ISLE 2690:ced8 kbd_Queue }
  Queue: array[1..16] of Byte;
  { GLOBAL: ISLE 2690:cee8 kbd_ReadPos }
  ReadPos: Byte;
  { GLOBAL: ISLE 2690:cee9 kbd_WritePos }
  WritePos: Byte;
  { GLOBAL: ISLE 2690:ceea kbd_Ack }
  Ack: Byte;
  { GLOBAL: ISLE 2690:ceeb kbd_Code }
  Code: Byte;
  { GLOBAL: ISLE 2690:ceec kbd_Port61 }
  Port61: Byte;
  { GLOBAL: ISLE 2690:ceee kbd_OldInt9 }
  OldInt9: Pointer;
function KeyWaiting: Boolean;
procedure Flush;
function ReadKey: Byte;
procedure Install;
procedure Remove;
function TakeKey(ScanCode: Byte): Boolean;

implementation

{ FUNCTION: ISLE 24ad:0000 kbd_Int9Handler }
procedure Int9Handler; interrupt;
begin
  Code := Port[$60];

  Port61 := Port[$61];
  Ack := Port61 or $80;
  Port[$61] := Ack;
  Port[$61] := Port61;
  Port[$20] := $20;

  if (Code and $80) > 0 then
    Down[Code and $7F] := False
  else
  begin
    Down[Code] := True;

    if not (Code in NotQueued) then
    begin
      Queue[WritePos] := Code and $7F;
      Inc(WritePos);

      if WritePos > 16 then
        WritePos := 1;

      if WritePos = ReadPos then
      begin
        Inc(ReadPos);

        if ReadPos > 16 then
          ReadPos := 1;
      end;
    end;
  end;
end;

{ FUNCTION: ISLE 24ad:00aa kbd_KeyWaiting }
function KeyWaiting: Boolean;
begin
  if WritePos <> ReadPos then
    KeyWaiting := True
  else
    KeyWaiting := False;
end;

{ FUNCTION: ISLE 24ad:00d2 kbd_Flush }
procedure Flush;
begin
  WritePos := ReadPos;
end;

{ FUNCTION: ISLE 24ad:00e4 kbd_ReadKey }
function ReadKey: Byte;
var
  Key: Word;
begin
  repeat
  until WritePos <> ReadPos;

  Key := Queue[ReadPos];
  Down[Key] := False;
  ReadKey := Key;
  Inc(ReadPos);

  if ReadPos > 16 then
    ReadPos := 1;
end;

{ FUNCTION: ISLE 24ad:0130 kbd_Install }
procedure Install;
begin
  FillChar(Down, SizeOf(Down), 0);
  GetIntVec(9, OldInt9);
  SetIntVec(9, @Int9Handler);

  ReadPos := 1;
  WritePos := 1;
end;

{ FUNCTION: ISLE 24ad:0174 kbd_Remove }
procedure Remove;
begin
  SetIntVec(9, OldInt9);
end;

{ FUNCTION: ISLE 24ad:0190 kbd_TakeKey }
function TakeKey(ScanCode: Byte): Boolean;
begin
  if Down[ScanCode] then
  begin
    TakeKey := True;
    Down[ScanCode] := False;
  end
  else
    TakeKey := False;
end;

{ FUNCTION: ISLE 24ad:01cb kbd_Init }
begin
end.
