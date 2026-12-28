program K_Kbd;
{ Harness: unit Kbd (24ad) linked with the game's runtime set (RtlSet), so calls into Dos/System compare as
  equal SEG:offset. It calls every routine. Check:
  scripts/tpcmp build/K_KBD/K_KBD.EXE --src src/harness --only KBD }
uses Dos, Kbd, Crt, RtlSet;
begin
  Runtime;
  Install;
  if KeyWaiting then
    Flush;
  if (Kbd.ReadKey = 1) or TakeKey(1) then
    Remove;
end.
