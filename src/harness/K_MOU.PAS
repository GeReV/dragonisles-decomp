program K_Mou;
{ Harness: unit Mouse (242a) with the units it uses. It takes the address of every routine, so that all are linked.
  Build as K_SND.
  Check: scripts/tpcmp build/K_MOU/K_MOU.EXE --src src/harness --only MOUSE --segment MOUSE --allow-dropped }
uses Dos, Crt, RtlSet, Screens, Vga, Engine, Unit4, Lang, Sound, Mouse, Kbd;
var
  P: Pointer;
begin
  Runtime;
  P := @Detect;
  P := @ClearAreas;
  P := @AddArea;
  P := @Centre;
  P := @ReadMotion;
  P := @GetPos;
  P := @ButtonDown;
  P := @ButtonPressed;
  P := @ChooseArea;
end.
