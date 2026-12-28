program K_Scr;
{ Harness: unit Screens (1c2a) with the units it uses. It takes the address of every routine of the interface; the
  others are called by those. The game's program has 124 bytes of typed constants and 202 of variables before those of
  Screens; the harness has as many, and links the constants of the other units, so that TitleWave, EndWave and Scores
  have the addresses they have in the game. Build as K_SND.
  Check: scripts/tpcmp build/K_SCR/K_SCR.EXE --src src/harness
  --only SCREENS --segment SCREENS --allow-dropped }
uses Dos, Crt, RtlSet, Screens, Vga, Engine, Unit4, Lang, Sound, Mouse, Kbd;
const
  GameConstants: array[1..62] of Word = (
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
var
  P: Pointer;
  GameVariables: array[1..198] of Byte;
begin
  Runtime;
  P := @GameConstants;
  P := @CrtcMode;
  P := @ColourSchemes;
  P := @IslandPos;
  P := @Messages;
  P := @Tune1;
  P := @NotQueued;

  P := @DrawStory;
  P := @DrawCloudScene;
  P := @DrawSeaScene;
  P := @ClearScreen;
  P := @SailScene;
  P := @ShowCredits;
  P := @ShowIslandIntro;
  P := @DrawWindow;
  P := @LoadScores;
  P := @ShowHistory;
  P := @TitleScene;
  P := @ShowEnding;
  P := @AddScore;
end.
