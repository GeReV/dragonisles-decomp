program K_Lng;
{ Harness: unit Lang (22df). Check:
  scripts/tpcmp build/K_LNG/K_LNG.EXE --src src/harness --only LANG --segment LANG }
uses Dos, Crt, RtlSet, Lang;
begin
  Runtime;
  SetLanguage(1);

  if (Messages[Language, 1] = nil) or (Stories[Language, 1] = nil) then
    SetLanguage(0);
end.
