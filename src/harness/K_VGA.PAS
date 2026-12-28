program K_Vga;
{ Harness: unit Vga (1d56) with the units it uses. It takes the address of every routine, so that all are linked.
  Build as K_SND.
  Check: scripts/tpcmp build/K_VGA/K_VGA.EXE --src src/harness --only VGA --segment VGA --allow-dropped
  Pad stands for the typed constants of the main program and Screens, which come before Vga's: it puts Vga's at their
  original addresses. DrawMap has displacements in video memory that look like addresses of these constants, so
  tpcmp can't work out their place when it differs from the original's. }
uses Dos, Crt, RtlSet, Screens, Vga, Engine, Unit4, Lang, Sound, Mouse, Kbd;
const
  Pad: array[$0002..$009D] of Byte = (
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
var
  P: Pointer;
begin
  Runtime;
  P := @Pad;
  P := @InitModeX;
  P := @TextMode;
  P := @ShowPage;
  P := @SetDrawPage;
  P := @SetMapSkip;
  P := @DrawMap;
  P := @CopyRect;
  P := @CopyPage;
  P := @DrawSpriteClipped;
  P := @DrawSpriteMirrored;
  P := @DrawSprite;
  P := @DrawSpriteFlipped;
  P := @FillRect;
  P := @DrawRect;
  P := @ClearPages;
  P := @SetColour;
  P := @PutPixel;
  P := @SetColourScheme;
  P := @SetGamePalette;
  P := @SetScreenPalette;
  P := @LoadTile;
end.
