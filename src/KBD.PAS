unit Kbd;
{ Dragon Isles' keyboard unit. An INT 9 handler keeps a flag for each key that is down, by scan code, and puts
  the keys pressed into a ring. Shift, Ctrl, Alt and the lock keys have a flag but do not go into the ring. }
{$S+}
interface

uses Dos;

const
  { scan codes (set 1); the arrows are the numeric keypad's }
  SC_ESC = 1; SC_ENTER = 28; SC_CTRL = 29; SC_LSHIFT = 42; SC_RSHIFT = 54; SC_ALT = 56; SC_SPACE = 57;
  SC_CAPS = 58; SC_NUM = 69; SC_SCROLL = 70; SC_UP = 72; SC_LEFT = 75; SC_RIGHT = 77; SC_DOWN = 80;

  QUEUE_SIZE = 16;

  { keys that have a flag only }
  { GLOBAL: ISLE 2690:28a8 kbd_NotQueued }
  NotQueued: set of Byte = [SC_CTRL, SC_LSHIFT, SC_RSHIFT, SC_ALT, SC_CAPS, SC_NUM, SC_SCROLL];
  { the key that types each character, from Tab on; 0 = none }
  { GLOBAL: ISLE 2690:28c8 kbd_ScanOfChar }
  ScanOfChar: array[#9..#126] of Byte = (15, 0, 0, 0, 28, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 57,
    2, 40, 4, 5, 6, 8, 40, 10, 11, 9, 13, 51, 12, 52, 53, 11, 2, 3, 4, 5, 6, 7,
    8, 9, 10, 39, 39, 51, 13, 52, 53, 3, 30, 48, 46, 32, 18, 33, 34, 35, 23,
    36, 37, 38, 50, 49, 24, 25, 16, 19, 31, 20, 22, 47, 17, 45, 21, 44, 26, 43,
    27, 7, 12, 41, 30, 48, 46, 32, 18, 33, 34, 35, 23, 36, 37, 38, 50, 49, 24,
    25, 16, 19, 31, 20, 22, 47, 17, 45, 21, 44, 26, 43, 27, 41);
  { what each key types, by scan code }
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
  Queue: array[1..QUEUE_SIZE] of Byte;
  { the next key to be read, and the next free place; equal when the ring is empty }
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

{ Handles the keyboard interrupt: answers the keyboard, sets or clears the flag of the key, and puts a key that went
  down into the ring. When the ring is full, the oldest key is lost. }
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

      if WritePos > QUEUE_SIZE then
        WritePos := 1;

      if WritePos = ReadPos then
      begin
        Inc(ReadPos);

        if ReadPos > QUEUE_SIZE then
          ReadPos := 1;
      end;
    end;
  end;
end;

{ Tells whether there is a key to be read. }
{ FUNCTION: ISLE 24ad:00aa kbd_KeyWaiting }
function KeyWaiting: Boolean;
begin
  if WritePos <> ReadPos then
    KeyWaiting := True
  else
    KeyWaiting := False;
end;

{ Forgets the keys that wait to be read. }
{ FUNCTION: ISLE 24ad:00d2 kbd_Flush }
procedure Flush;
begin
  WritePos := ReadPos;
end;

{ Waits for a key and returns its scan code. The key then counts as up, until it repeats. }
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

  if ReadPos > QUEUE_SIZE then
    ReadPos := 1;
end;

{ Takes over the keyboard interrupt, with no key down and none waiting. }
{ FUNCTION: ISLE 24ad:0130 kbd_Install }
procedure Install;
begin
  FillChar(Down, SizeOf(Down), 0);
  GetIntVec(9, OldInt9);
  SetIntVec(9, @Int9Handler);

  ReadPos := 1;
  WritePos := 1;
end;

{ Gives the keyboard interrupt back. }
{ FUNCTION: ISLE 24ad:0174 kbd_Remove }
procedure Remove;
begin
  SetIntVec(9, OldInt9);
end;

{ Tells whether a key is down, and marks it as up, so that it counts once. }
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
