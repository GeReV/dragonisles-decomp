unit RtlSet;
{ The runtime set of Dragon Isles' game code: one procedure that reaches exactly the 43 runtime entries the game code
  calls (the System, Crt and Dos routines with a caller in the game), so a harness that uses this unit links a
  Dos/Crt/System that can be compared with the original's. The comment on each statement names the entry it reaches
  and a game routine that calls it. StackCheck needs the $S+ below; InitTurbo and HaltTurbo come with any program. }
{$S+,I+}
interface

procedure Runtime;

implementation

uses Dos, Crt;

type
  TRec = record A: array[1..10] of Byte; end;

var
  V: Pointer;
  P: ^TRec;
  X, Y: TRec;
  S, T: string;
  F: file;
  B: Byte;
  C: Char;
  W: Word;
  I: Integer;
  L, M: LongInt;
  Re: Real;
  Regs: Registers;
  Buf: array[1..64] of Byte;

procedure Runtime;
begin
  Delay(1);                         { Crt.Delay            1000:1650 }
  Intr($33, Regs);                  { Dos.Intr             242a:0000 }
  GetIntVec(9, V);                  { Dos.GetIntVec        242a:0069 }
  SetIntVec(9, V);                  { Dos.SetIntVec        24ad:0130 }
  New(P);                           { System.NewPtr        1000:102b }
  Dispose(P);                       { System.DisposePtr    1f50:2fcd }
  L := MemAvail;                    { System.GetFreMem     1000:7563 }
  X := Y;                           { System.BlockMove     1000:102b }
  L := L * M;                       { System.LongMul       1000:194f }
  L := L div M;                     { System.LongDiv       1000:25bd }
  S := S + T;                       { System.SLoad, SConcat, SStore  1000:13a6 }
  S := Copy(T, 1, 5);               { System.SCopy         1c2a:0000 }
  S := S + C;                       { System.SChar         1f50:3382 }
  if S = T then B := 1;             { System.SCompare      1000:5140 }
  if B in [1..5, 7, 200] then W := 1;   { System.ZBitMask  24ad:0000 }
  Re := W;                          { System.RFloat        1000:1569 }
  Re := Re * Re;                    { System.RMul          1000:1569 }
  Re := 1193180.0 / Re;             { System.RDiv          1000:1569 }
  W := Round(Re);                   { System.RRound        1000:1569 }
  I := Random(10);                  { System.RandInt       1000:0cc2 }
  Randomize;                        { System.InitRand      1f50:07c5 }
  Str(I, S);                        { System.StrInt        1000:13a6 }
  Assign(F, 'X.DAT');               { System.AssignFile    1000:4f50 }
  Reset(F, 1);                      { System.ResetFile, InOutCheck  1000:4f50 }
  Rewrite(F, 1);                    { System.RewriteFile   1000:5140 }
  BlockRead(F, Buf, 1);             { System.ReadBlock     1000:4f50 }
  BlockWrite(F, Buf, 1);            { System.WriteBlock    1000:5140 }
  Seek(F, 0);                       { System.SeekFile      1f50:2455 }
  {$I-} Close(F); {$I+}             { System.CloseFile     1000:4f50 }
  W := IOResult;                    { System.GetIORes      1000:4f50 }
  Move(Buf, X, 4);                  { System.MoveMem       1000:102b }
  FillChar(Buf, SizeOf(Buf), 0);    { System.FillMem       1000:00ea }
  WriteLn(S, C, I);                 { System.WriteStr, WriteChar, WriteInt, WriteLine  1f50:0915 }
  Halt;                             { System.HaltTurbo     1f50:0915 }
end;

end.
