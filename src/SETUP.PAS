program Setup;
{ SETUP.EXE, Dragon Isles' setup program: asks for the language and the kind of sound, and writes the two answers to
  setup.dat, which ISLE.EXE requires (docs/formats/SAVES.md). It always speaks Hebrew. The text is in visual order,
  last letter first, in the CP862 character set, and Print aligns it with the right edge; the comments give it in
  reading order. }
{$S+,I+}
uses Crt;

const
  ESC = #27;

var
  Settings: record
    Hebrew: Boolean;
    Sound: Byte;    { 1 AdLib, 2 PC speaker, 3 none }
  end;
  Choice: Char;
  F: file;

{ FUNCTION: SETUP 1000:0000 Print }
procedure Print(Text: string);
begin
  GotoXY(81 - Length(Text), WhereY);
  Write(Text);
end;

{ Asks for a number from 1 to Count. Esc ends the program without writing the file. }
{ FUNCTION: SETUP 1000:007b Ask }
procedure Ask(Count: Integer);
begin
  { logical 'בחירתך (1..Count) ?' }
  Print('? (1..' + Chr(Count + Ord('0')) + ') '#$8A#$9A#$98#$89#$87#$81);

  repeat
    Choice := ReadKey;

    if Choice = ESC then
    begin
      { logical 'אתחול בוטל.' }
      Print('.'#$8C#$88#$85#$81' '#$8C#$85#$87#$9A#$80);
      Halt;
    end;
  until (Choice >= '1') and (Choice <= Chr(Count + Ord('0')));
end;

{ FUNCTION: SETUP 1000:0220 entry }
begin
  ClrScr;

  { logical 'בחר שפה: 1. עברית' }
  Print(' '#$9A#$89#$98#$81#$92' .1 :'#$84#$94#$99' '#$98#$87#$81);
  { logical '2. אנגלית' }
  Print(#$9A#$89#$8C#$82#$90#$80' .2         ');
  Ask(2);
  Settings.Hebrew := Choice = '1';
  WriteLn;

  { logical 'קולות:   1. כרטיס SoundBlaster או Adlib' }
  Print('Adlib '#$85#$80' SoundBlaster '#$91#$89#$88#$98#$8B' .1   :'#$9A#$85#$8C#$85#$97);
  { logical '2. רמקול פנימי' }
  Print('                '#$89#$8E#$89#$90#$94' '#$8C#$85#$97#$8E#$98' .2         ');
  { logical '3. ללא קולות' }
  Print('                  '#$9A#$85#$8C#$85#$97' '#$80#$8C#$8C' .3         ');
  Ask(3);
  Settings.Sound := Ord(Choice) - Ord('0');

  Assign(F, 'setup.dat');
  {$I-}
  Rewrite(F, 1);
  {$I+}

  if IOResult > 0 then
    { logical '*** שגיאה בגישה לקובץ ***' }
    WriteLn('*** '#$95#$81#$85#$97#$8C' '#$84#$99#$89#$82#$81' '#$84#$80#$89#$82#$99' ***')
  else
  begin
    BlockWrite(F, Settings, SizeOf(Settings));
    Close(F);
    WriteLn;
    { logical 'איי הדרקון אותחל ל:' }
    Print(':'#$8C' '#$8C#$87#$9A#$85#$80' '#$8F#$85#$97#$98#$83#$84' '#$89#$89#$80);

    if Settings.Hebrew then
      { logical 'שפה:   עברית' }
      Print(#$9A#$89#$98#$81#$92'   :'#$84#$94#$99)
    else
      { logical 'שפה:   אנגלית' }
      Print(#$9A#$89#$8C#$82#$90#$80'   :'#$84#$94#$99);

    case Settings.Sound of
      1:
        { logical 'קולות: Adlib או SoundBlaster' }
        Print('SoundBlaster '#$85#$80' Adlib :'#$9A#$85#$8C#$85#$97);

      2:
        { logical 'קולות: רמקול פנימי' }
        Print(#$89#$8E#$89#$90#$94' '#$8C#$85#$97#$8E#$98' :'#$9A#$85#$8C#$85#$97);

      3:
        { logical 'ללא קולות' }
        Print(#$9A#$85#$8C#$85#$97' '#$80#$8C#$8C);
    end;
  end;
end.
