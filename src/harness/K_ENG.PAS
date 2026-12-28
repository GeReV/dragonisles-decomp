program K_Eng;
{ Harness: unit Engine (1f50) with the units it uses. It takes the address of every routine, so that all are linked.
  Build as K_SND.
  Check: scripts/tpcmp build/K_ENG/K_ENG.EXE --src src/harness --only ENGINE --segment ENGINE --allow-dropped

  Pad moves the variables of all units to their original addresses. Quit's only reference to a variable of System is
  to Output, and tpcmp learns where a unit's variables lie only from two or more, so that one address must be equal.
  The variables of RtlSet would take more room than there is, so SystemRest stands in for it. }
uses Dos, Crt, Screens, Vga, Engine, Unit4, Lang, Sound, Mouse, Kbd;
var
  Pad: array[1..$020C] of Byte;
  P: Pointer;

{ Reaches the routines of System that the game calls and Engine does not, so that System's offsets are the game's. }
procedure SystemRest;
var
  L, M: LongInt;
  R: Real;
  W: Word;
  B: Byte;
  S, T: string[10];
begin
  L := MemAvail;
  L := L * M;
  L := L div M;
  R := W;
  R := R * R;
  R := 1193180.0 / R;
  W := Round(R);

  if S = T then
    B := 1;

  if B in [1..5, 7, 200] then
    W := 1;

  Move(S, T, 4);
end;

begin
  SystemRest;
  Pad[1] := 0;  { without a reference to it the linker would drop Pad }
  P := @HeapFunc;
  P := @DrawOnMap;
  P := @DrawImage;
  P := @DrawImageCentred;
  P := @DrawOnScreen;
  P := @DrawOnMapDir;
  P := @WaitSpeed;
  P := @WaitTwoTicks;
  P := @WaitTick;
  P := @SetSideColours;
  P := @StartUp;
  P := @Quit;
  P := @GrowCrops;
  P := @AnimateTiles;
  P := @DrawObject;
  P := @DrawAll;
  P := @OpenWindow;
  P := @UnrollWindow;
  P := @RevealPage;
  P := @DrawRoundBox;
  P := @DrawPanel;
  P := @DrawSmallMap;
  P := @IncArea;
  P := @AddBuildingArea;
  P := @RemoveBuildingArea;
  P := @AddHomeArea;
  P := @RemoveHomeArea;
  P := @LoadTiles;
  P := @LoadIsland;
  P := @ClearAreaMaps;
  P := @RebuildAreaMaps;
  P := @SaveLevelObjects;
  P := @LoadLevelObjects;
  P := @DrawBottomBar;
  P := @ColourSide;
  P := @ColourDragon;
  P := @ColourVariants;
  P := @ShiftSideColours;
  P := @LoadImages;
  P := @LoadExtraImages;
  P := @FreeExtraImages;
  P := @OpenFile;
  P := @LoadFont;
  P := @DrawText;
  P := @DrawTextAligned;
  P := @EditString;
  P := @WaitKey;
  P := @WaitKeyOrClick;
end.
