program Rtl0;
{ Step 0 of the rebuild: link exactly the game's runtime set (unit RtlSet), with the game's own runtime uses order
  (System, Dos, Crt). }
uses Dos, Crt, RtlSet;
begin
  Runtime;
end.
