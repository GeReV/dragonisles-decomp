program K_Snd;
{ Harness: unit Sound (22ef, with TIMER.OBJ) and the units it is linked with. It takes the address of every routine of
  the interface; the others are linked through them. Build: scripts/asmbuild src/TIMER.ASM --out build/obj, then
  scripts/pasbuild src/harness/K_SND.PAS --units src --units build/obj.
  Check: scripts/tpcmp build/K_SND/K_SND.EXE --src src/harness --only SOUND --segment SOUND --allow-dropped }
uses Dos, Crt, RtlSet, Screens, Vga, Engine, Unit4, Lang, Sound, Mouse, Kbd;
var
  P: Pointer;
begin
  Runtime;
  P := @SetInstrument;
  P := @SetVolume;
  P := @ResetAdLib;
  P := @PlayNote;
  P := @PlayEffect;
  P := @NoteOff;
  P := @SetTimerRate;
  P := @StartSweep;
  P := @LoadSong;
  P := @StopMusic;
  P := @PlaySong;
  P := @PlayTrack;
  P := @ToggleMusic;
  P := @InitSound;
  P := @CloseSound;
  P := @PlayTune;
  P := @StopTune;
end.
