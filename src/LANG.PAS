unit Lang;
{ Dragon Isles' texts in English and Hebrew. Hebrew is stored in visual order, last letter first, in the CP862
  character set; the comments give it in reading order.

  Messages[Language, n] is message n; Stories[Language, n] is a story text, in rows of 27 characters without line
  ends. Some texts have a longer maximum length than they need, and the gaps between them come from that. }
{$S+}
interface

type
  PString = ^string;

const
  ENGLISH = 0; HEBREW = 1;

  { GLOBAL: ISLE 2690:09d6 lng_Language }
  Language: ShortInt = HEBREW;
  { GLOBAL: ISLE 2690:09d8 lng_Msg01En }
  Msg01En: string[10] = 'destroyed.';
  { GLOBAL: ISLE 2690:09e4 lng_Msg02En }
  Msg02En: string[21] = 'You cannot build here';
  { GLOBAL: ISLE 2690:09fa lng_Msg03En }
  Msg03En: string[42] = 'Money is running out. People are starving.';
  { GLOBAL: ISLE 2690:0a26 lng_Msg04En }
  Msg04En: string[6] = 'Report';
  { GLOBAL: ISLE 2690:0a2e lng_Msg05En }
  Msg05En: string[4] = 'Exit';
  { GLOBAL: ISLE 2690:0a34 lng_Msg06En }
  Msg06En: string[4] = 'Next';
  { GLOBAL: ISLE 2690:0a3a lng_Msg07En }
  Msg07En: string[9] = 'Load game';
  { GLOBAL: ISLE 2690:0a44 lng_Msg08En }
  Msg08En: string[9] = 'Save game';
  { GLOBAL: ISLE 2690:0a4e lng_Msg09En }
  Msg09En: string[4] = 'Ruin';
  { GLOBAL: ISLE 2690:0a54 lng_Msg10En }
  Msg10En: string[4] = 'Quit';
  { GLOBAL: ISLE 2690:0a5a lng_Msg11En }
  Msg11En: string[15] = 'healed.';
  { GLOBAL: ISLE 2690:0a6a lng_Msg12En }
  Msg12En: string[36] = 'Your men have found an oil fountain.';
  { GLOBAL: ISLE 2690:0a90 lng_Msg13En }
  Msg13En: string[39] = 'Your men have found a healing fountain.';
  { GLOBAL: ISLE 2690:0ab8 lng_Msg14En }
  Msg14En: string[23] = 'Enter game description:';
  { GLOBAL: ISLE 2690:0ad0 lng_Msg15En }
  Msg15En: string[9] = '- Empty -';
  { GLOBAL: ISLE 2690:0ada lng_Msg16En }
  Msg16En: string[5] = 'Pick:';
  { GLOBAL: ISLE 2690:0ae0 lng_Msg17En }
  Msg17En: string[19] = 'Disk write error.';
  { GLOBAL: ISLE 2690:0af4 lng_Msg18En }
  Msg18En: string[16] = 'Disk read error.';
  { GLOBAL: ISLE 2690:0b06 lng_Msg19En }
  Msg19En: string[3] = 'Yes';
  { GLOBAL: ISLE 2690:0b0a lng_Msg20En }
  Msg20En: string[3] = 'No ';
  { GLOBAL: ISLE 2690:0b0e lng_Msg21En }
  Msg21En: string[16] = 'Quit ? So soon ?';
  { GLOBAL: ISLE 2690:0b20 lng_Msg22En }
  Msg22En: string[8] = 'Land use';
  { GLOBAL: ISLE 2690:0b2a lng_Msg23En }
  Msg23En: string[7] = 'Options';
  { GLOBAL: ISLE 2690:0b32 lng_Msg24En }
  Msg24En: string[3] = 'Map';
  { GLOBAL: ISLE 2690:0b36 lng_Msg25En }
  Msg25En: string[12] = 'Time bonus: ';
  { GLOBAL: ISLE 2690:0b44 lng_Msg26En }
  Msg26En: string[16] = 'Sworplay skill: ';
  { GLOBAL: ISLE 2690:0b56 lng_Msg27En }
  Msg27En: string[16] = 'Humanity bonus: ';
  { GLOBAL: ISLE 2690:0b68 lng_Msg28En }
  Msg28En: string[14] = 'Score so far: ';
  { GLOBAL: ISLE 2690:0b78 lng_Msg29En }
  Msg29En: string[18] = 'You won the battle';
  { GLOBAL: ISLE 2690:0b8c lng_Msg30En }
  Msg30En: string[19] = 'The island is yours';
  { GLOBAL: ISLE 2690:0ba0 lng_Msg31En }
  Msg31En: string[18] = 'The battle is lost';
  { GLOBAL: ISLE 2690:0bb4 lng_Msg32En }
  Msg32En: string[15] = 'You have failed';
  { GLOBAL: ISLE 2690:0bc4 lng_Msg33En }
  Msg33En: string[8] = 'New game';
  { GLOBAL: ISLE 2690:0bce lng_Msg34En }
  Msg34En: string[16] = 'Enter your name:';
  { GLOBAL: ISLE 2690:0be0 lng_Msg35En }
  Msg35En: string[15] = 'Pick your flag:';
  { GLOBAL: ISLE 2690:0bf0 lng_Msg36En }
  Msg36En: string[10] = 'Pick race:';
  { GLOBAL: ISLE 2690:0bfc lng_Msg37En }
  Msg37En: string[20] = 'Level of difficulty:';
  { GLOBAL: ISLE 2690:0c12 lng_Msg38En }
  Msg38En: string[16] = 'In the 35th year';
  { GLOBAL: ISLE 2690:0c24 lng_Msg39En }
  Msg39En: string[39] = 'of the last emperor of the Dragon Isles';
  { GLOBAL: ISLE 2690:0c4c lng_Msg40En }
  Msg40En: string[30] = 'Huge armies came from the west';
  { GLOBAL: ISLE 2690:0c6c lng_Msg41En }
  Msg41En: string[21] = 'and invaded the Isles';
  { GLOBAL: ISLE 2690:0c82 lng_Msg42En }
  Msg42En: string[11] = 'Udi Aharoni';
  { GLOBAL: ISLE 2690:0c8e lng_Msg43En }
  Msg43En: string[13] = 'Yuval Aharoni';
  { GLOBAL: ISLE 2690:0c9c lng_Msg44En }
  Msg44En: string[28] = 'original music: Roy Bar-Haim';
  { GLOBAL: ISLE 2690:0cba lng_Msg45En }
  Msg45En: string[10] = 'Israel ''93';
  { GLOBAL: ISLE 2690:0cc6 lng_Msg46En }
  Msg46En: string[7] = 'History';
  { GLOBAL: ISLE 2690:0cce lng_Msg47En }
  Msg47En: string[13] = 'Sounds On/Off';
  { GLOBAL: ISLE 2690:0cdc lng_Msg48En }
  Msg48En: string[12] = 'Music On/Off';
  { GLOBAL: ISLE 2690:0cea lng_Msg49En }
  Msg49En: string[12] = 'Fast scrolls';
  { GLOBAL: ISLE 2690:0cf8 lng_Msg50En }
  Msg50En: string[12] = 'Slow scrolls';
  { GLOBAL: ISLE 2690:0d06 lng_Msg51En }
  Msg51En: string[10] = 'Turbo time';
  { GLOBAL: ISLE 2690:0d12 lng_Msg52En }
  Msg52En: string[13] = 'Normal time';
  { GLOBAL: ISLE 2690:0d20 lng_Msg53En }
  Msg53En: string[7] = 'The end';
  { GLOBAL: ISLE 2690:0d28 lng_Msg54En }
  Msg54En: string[9] = '$ looted.';
  { GLOBAL: ISLE 2690:0d32 lng_Msg55En }
  Msg55En: string[31] = 'The enemy is about to attack...';
  { GLOBAL: ISLE 2690:0d52 lng_Msg56En }
  Msg56En: string[44] = 'The battle has lasted more than 400 years...';
  { GLOBAL: ISLE 2690:0d80 lng_Msg01Heb }
  { logical 'נהרס.' }
  Msg01Heb: string[5] = '.'#$91#$98#$84#$90;
  { GLOBAL: ISLE 2690:0d86 lng_Msg02Heb }
  { logical 'אסור לבנות כאן.' }
  Msg02Heb: string[15] = '.'#$8F#$80#$8B' '#$9A#$85#$90#$81#$8C' '#$98#$85#$91#$80;
  { GLOBAL: ISLE 2690:0d96 lng_Msg03Heb }
  { logical 'הכסף אזל.' }
  Msg03Heb: string[9] = '.'#$8C#$86#$80' '#$93#$91#$8B#$84;
  { GLOBAL: ISLE 2690:0da0 lng_Msg04Heb }
  { logical 'דו"ח מצב' }
  Msg04Heb: string[8] = #$81#$96#$8E' '#$87'"'#$85#$83;
  { GLOBAL: ISLE 2690:0daa lng_Msg05Heb }
  { logical 'סוף' }
  Msg05Heb: string[4] = ' '#$93#$85#$91;
  { GLOBAL: ISLE 2690:0db0 lng_Msg06Heb }
  { logical 'הלאה' }
  Msg06Heb: string[4] = #$84#$80#$8C#$84;
  { GLOBAL: ISLE 2690:0db6 lng_Msg07Heb }
  { logical 'טעינת משחק' }
  Msg07Heb: string[10] = #$97#$87#$99#$8E' '#$9A#$90#$89#$92#$88;
  { GLOBAL: ISLE 2690:0dc2 lng_Msg08Heb }
  { logical 'שמירת משחק' }
  Msg08Heb: string[10] = #$97#$87#$99#$8E' '#$9A#$98#$89#$8E#$99;
  { GLOBAL: ISLE 2690:0dce lng_Msg09Heb }
  { logical 'הרוס' }
  Msg09Heb: string[9] = #$91#$85#$98#$84;
  { GLOBAL: ISLE 2690:0dd8 lng_Msg10Heb }
  { logical 'יציאה מהמשחק' }
  Msg10Heb: string[12] = #$97#$87#$99#$8E#$84#$8E' '#$84#$80#$89#$96#$89;
  { GLOBAL: ISLE 2690:0de6 lng_Msg11Heb }
  { logical 'התרפא' }
  Msg11Heb: string[15] = #$80#$94#$98#$9A#$84;
  { GLOBAL: ISLE 2690:0df6 lng_Msg12Heb }
  { logical 'התגלה מעיין נפט.' }
  Msg12Heb: string[16] = '.'#$88#$94#$90' '#$8F#$89#$89#$92#$8E' '#$84#$8C#$82#$9A#$84;
  { GLOBAL: ISLE 2690:0e08 lng_Msg13Heb }
  { logical 'התגלה מעיין מרפא.' }
  Msg13Heb: string[17] = '.'#$80#$94#$98#$8E' '#$8F#$89#$89#$92#$8E' '#$84#$8C#$82#$9A#$84;
  { GLOBAL: ISLE 2690:0e1a lng_Msg14Heb }
  { logical 'תאור המשחק:' }
  Msg14Heb: string[11] = ':'#$97#$87#$99#$8E#$84' '#$98#$85#$80#$9A;
  { GLOBAL: ISLE 2690:0e26 lng_Msg15Heb }
  { logical '- ריק -' }
  Msg15Heb: string[7] = '- '#$97#$89#$98' -';
  { GLOBAL: ISLE 2690:0e2e lng_Msg16Heb }
  { logical 'בחר:' }
  Msg16Heb: string[4] = ':'#$98#$87#$81;
  { GLOBAL: ISLE 2690:0e34 lng_Msg17Heb }
  { logical 'תקלה בגישה לכונן.' }
  Msg17Heb: string[17] = '.'#$8F#$90#$85#$8B#$8C' '#$84#$99#$89#$82#$81' '#$84#$8C#$97#$9A;
  { GLOBAL: ISLE 2690:0e46 lng_Msg19Heb }
  { logical 'כן' }
  Msg19Heb: string[2] = #$8F#$8B;
  { GLOBAL: ISLE 2690:0e4a lng_Msg20Heb }
  { logical 'לא' }
  Msg20Heb: string[2] = #$80#$8C;
  { GLOBAL: ISLE 2690:0e4e lng_Msg21Heb }
  { logical 'יציאה מהמשחק ? בטוח ?' }
  Msg21Heb: string[21] = '? '#$87#$85#$88#$81' ? '#$97#$87#$99#$8E#$84#$8E' '#$84#$80#$89#$96#$89;
  { GLOBAL: ISLE 2690:0e64 lng_Msg22Heb }
  { logical 'אדמה' }
  Msg22Heb: string[4] = #$84#$8E#$83#$80;
  { GLOBAL: ISLE 2690:0e6a lng_Msg23Heb }
  { logical 'תפריט' }
  Msg23Heb: string[5] = #$88#$89#$98#$94#$9A;
  { GLOBAL: ISLE 2690:0e70 lng_Msg24Heb }
  { logical 'מפה' }
  Msg24Heb: string[3] = #$84#$94#$8E;
  { GLOBAL: ISLE 2690:0e74 lng_Msg25Heb }
  { logical 'בונוס זמן:' }
  Msg25Heb: string[11] = ' :'#$8F#$8E#$86' '#$91#$85#$90#$85#$81;
  { GLOBAL: ISLE 2690:0e80 lng_Msg26Heb }
  { logical 'כושר קרבי:' }
  Msg26Heb: string[11] = ' :'#$89#$81#$98#$97' '#$98#$99#$85#$8B;
  { GLOBAL: ISLE 2690:0e8c lng_Msg27Heb }
  { logical 'בונוס הומניות:' }
  Msg27Heb: string[15] = ' :'#$9A#$85#$89#$90#$8E#$85#$84' '#$91#$85#$90#$85#$81;
  { GLOBAL: ISLE 2690:0e9c lng_Msg28Heb }
  { logical 'סה"כ נקודות:' }
  Msg28Heb: string[13] = ' :'#$9A#$85#$83#$85#$97#$90' '#$8B'"'#$84#$91;
  { GLOBAL: ISLE 2690:0eaa lng_Msg29Heb }
  { logical 'ניצחת בקרב !' }
  Msg29Heb: string[12] = '! '#$81#$98#$97#$81' '#$9A#$87#$96#$89#$90;
  { GLOBAL: ISLE 2690:0eb8 lng_Msg30Heb }
  { logical 'האי בידיך.' }
  Msg30Heb: string[10] = '.'#$8A#$89#$83#$89#$81' '#$89#$80#$84;
  { GLOBAL: ISLE 2690:0ec4 lng_Msg31Heb }
  { logical 'הפסדת בקרב' }
  Msg31Heb: string[10] = #$81#$98#$97#$81' '#$9A#$83#$91#$94#$84;
  { GLOBAL: ISLE 2690:0ed0 lng_Msg32Heb }
  { logical 'נכשלת במשימתך' }
  Msg32Heb: string[13] = #$8A#$9A#$8E#$89#$99#$8E#$81' '#$9A#$8C#$99#$8B#$90;
  { GLOBAL: ISLE 2690:0ede lng_Msg33Heb }
  { logical 'משחק חדש' }
  Msg33Heb: string[8] = #$99#$83#$87' '#$97#$87#$99#$8E;
  { GLOBAL: ISLE 2690:0ee8 lng_Msg34Heb }
  { logical 'שמך:' }
  Msg34Heb: string[4] = ':'#$8A#$8E#$99;
  { GLOBAL: ISLE 2690:0eee lng_Msg35Heb }
  { logical 'בחר דגל:' }
  Msg35Heb: string[8] = ':'#$8C#$82#$83' '#$98#$87#$81;
  { GLOBAL: ISLE 2690:0ef8 lng_Msg36Heb }
  { logical 'בחר גזע:' }
  Msg36Heb: string[8] = ':'#$92#$86#$82' '#$98#$87#$81;
  { GLOBAL: ISLE 2690:0f02 lng_Msg37Heb }
  { logical 'רמת קושי:' }
  Msg37Heb: string[9] = ':'#$89#$99#$85#$97' '#$9A#$8E#$98;
  { GLOBAL: ISLE 2690:0f0c lng_Msg38Heb }
  { logical 'בשנה ה-35 לקיסר האחרון של איי הדרקון' }
  Msg38Heb: string[36] = #$8F#$85#$97#$98#$83#$84' '#$89#$89#$80' '#$8C#$99' '#$8F#$85#$98#$87#$80 +
    #$84' '#$98#$91#$89#$97#$8C' 35-'#$84' '#$84#$90#$99#$81;
  { GLOBAL: ISLE 2690:0f32 lng_Msg39Heb }
  { logical 'יצאו צבאות מהמערב' }
  Msg39Heb: string[17] = #$81#$98#$92#$8E#$84#$8E' '#$9A#$85#$80#$81#$96' '#$85#$80#$96#$89;
  { GLOBAL: ISLE 2690:0f44 lng_Msg40Heb }
  { logical 'חצו את האוקינוס' }
  Msg40Heb: string[15] = #$91#$85#$90#$89#$97#$85#$80#$84' '#$9A#$80' '#$85#$96#$87;
  { GLOBAL: ISLE 2690:0f54 lng_Msg41Heb }
  { logical 'והגיעו לאיי הדרקון' }
  Msg41Heb: string[18] = #$8F#$85#$97#$98#$83#$84' '#$89#$89#$80#$8C' '#$85#$92#$89#$82#$84#$85;
  { GLOBAL: ISLE 2690:0f68 lng_Msg42Heb }
  { logical 'אודי אהרוני' }
  Msg42Heb: string[11] = #$89#$90#$85#$98#$84#$80' '#$89#$83#$85#$80;
  { GLOBAL: ISLE 2690:0f74 lng_Msg43Heb }
  { logical 'יובל אהרוני' }
  Msg43Heb: string[11] = #$89#$90#$85#$98#$84#$80' '#$8C#$81#$85#$89;
  { GLOBAL: ISLE 2690:0f80 lng_Msg44Heb }
  { logical 'מוזיקה מקורית: רועי בר-חיים' }
  Msg44Heb: string[27] = #$8D#$89#$89#$87'-'#$98#$81' '#$89#$92#$85#$98' :'#$9A#$89#$98#$85#$97#$8E +
    ' '#$84#$97#$89#$86#$85#$8E;
  { GLOBAL: ISLE 2690:0f9c lng_Msg45Heb }
  { logical 'ישראל 93'' }
  Msg45Heb: string[9] = '''93 '#$8C#$80#$98#$99#$89;
  { GLOBAL: ISLE 2690:0fa6 lng_Msg46Heb }
  { logical 'היסטוריה' }
  Msg46Heb: string[8] = #$84#$89#$98#$85#$88#$91#$89#$84;
  { GLOBAL: ISLE 2690:0fb0 lng_Msg47Heb }
  { logical 'קולות' }
  Msg47Heb: string[5] = #$9A#$85#$8C#$85#$97;
  { GLOBAL: ISLE 2690:0fb6 lng_Msg48Heb }
  { logical 'מוזיקה' }
  Msg48Heb: string[6] = #$84#$97#$89#$86#$85#$8E;
  { GLOBAL: ISLE 2690:0fbe lng_Msg49Heb }
  { logical 'מגילות מהירות' }
  Msg49Heb: string[13] = #$9A#$85#$98#$89#$84#$8E' '#$9A#$85#$8C#$89#$82#$8E;
  { GLOBAL: ISLE 2690:0fcc lng_Msg50Heb }
  { logical 'מגילות איטיות' }
  Msg50Heb: string[13] = #$9A#$85#$89#$88#$89#$80' '#$9A#$85#$8C#$89#$82#$8E;
  { GLOBAL: ISLE 2690:0fda lng_Msg51Heb }
  { logical 'זמן טורבו' }
  Msg51Heb: string[9] = #$85#$81#$98#$85#$88' '#$8F#$8E#$86;
  { GLOBAL: ISLE 2690:0fe4 lng_Msg52Heb }
  { logical 'זמן רגיל' }
  Msg52Heb: string[8] = #$8C#$89#$82#$98' '#$8F#$8E#$86;
  { GLOBAL: ISLE 2690:0fee lng_Msg53Heb }
  { logical '- סוף -' }
  Msg53Heb: string[7] = '- '#$93#$85#$91' -';
  { GLOBAL: ISLE 2690:0ff6 lng_Msg54Heb }
  { logical 'שלל מהטירה: $' }
  Msg54Heb: string[13] = '$ :'#$84#$98#$89#$88#$84#$8E' '#$8C#$8C#$99;
  { GLOBAL: ISLE 2690:1004 lng_Msg55Heb }
  { logical 'האויב עומד להתקיף...' }
  Msg55Heb: string[20] = '...'#$93#$89#$97#$9A#$84#$8C' '#$83#$8E#$85#$92' '#$81#$89#$85#$80#$84;
  { GLOBAL: ISLE 2690:101a lng_Msg56Heb }
  { logical 'הקרב כבר נמשך 400 שנה...' }
  Msg56Heb: string[24] = '...'#$84#$90#$99' 400 '#$8A#$99#$8E#$90' '#$98#$81#$8B' '#$81#$98#$97#$84;
  { GLOBAL: ISLE 2690:1034 lng_Messages }
  Messages: array[0..1, 1..56] of PString = (
    (@Msg01En, @Msg02En, @Msg03En, @Msg04En, @Msg05En, @Msg06En,
     @Msg07En, @Msg08En, @Msg09En, @Msg10En, @Msg11En, @Msg12En,
     @Msg13En, @Msg14En, @Msg15En, @Msg16En, @Msg17En, @Msg18En,
     @Msg19En, @Msg20En, @Msg21En, @Msg22En, @Msg23En, @Msg24En,
     @Msg25En, @Msg26En, @Msg27En, @Msg28En, @Msg29En, @Msg30En,
     @Msg31En, @Msg32En, @Msg33En, @Msg34En, @Msg35En, @Msg36En,
     @Msg37En, @Msg38En, @Msg39En, @Msg40En, @Msg41En, @Msg42En,
     @Msg43En, @Msg44En, @Msg45En, @Msg46En, @Msg47En, @Msg48En,
     @Msg49En, @Msg50En, @Msg51En, @Msg52En, @Msg53En, @Msg54En,
     @Msg55En, @Msg56En),
    (@Msg01Heb, @Msg02Heb, @Msg03Heb, @Msg04Heb, @Msg05Heb, @Msg06Heb,
     @Msg07Heb, @Msg08Heb, @Msg09Heb, @Msg10Heb, @Msg11Heb, @Msg12Heb,
     @Msg13Heb, @Msg14Heb, @Msg15Heb, @Msg16Heb, @Msg17Heb, @Msg17Heb,
     @Msg19Heb, @Msg20Heb, @Msg21Heb, @Msg22Heb, @Msg23Heb, @Msg24Heb,
     @Msg25Heb, @Msg26Heb, @Msg27Heb, @Msg28Heb, @Msg29Heb, @Msg30Heb,
     @Msg31Heb, @Msg32Heb, @Msg33Heb, @Msg34Heb, @Msg35Heb, @Msg36Heb,
     @Msg37Heb, @Msg38Heb, @Msg39Heb, @Msg40Heb, @Msg41Heb, @Msg42Heb,
     @Msg43Heb, @Msg44Heb, @Msg45Heb, @Msg46Heb, @Msg47Heb, @Msg48Heb,
     @Msg49Heb, @Msg50Heb, @Msg51Heb, @Msg52Heb, @Msg53Heb, @Msg54Heb,
     @Msg55Heb, @Msg56Heb));
  { GLOBAL: ISLE 2690:11f4 lng_Story01En }
  Story01En: string[189] =
    '      One by one the Dragon' +
    'Isles fell and  an  ancient' +
    'and  peaceful  nation   has' +
    'disappeared    without    a' +
    'trace. Almost. A handful of' +
    'survivors managed to  reach' +
    'the mainland...            ';
  { GLOBAL: ISLE 2690:12b2 lng_Story01Heb }
  Story01Heb: string[108] =
    { logical '...הצבאות הפולשים מחקו' }
    #$85#$97#$87#$8E' '#$8D#$89#$99#$8C#$85#$94#$84' '#$9A#$85#$80#$81#$96#$84 +
    '...     ' +
    { logical 'אומה שלמה מעל פני האדמה...' }
    ' ...'#$84#$8E#$83#$80#$84' '#$89#$90#$94' '#$8C#$92#$8E' '#$84#$8E#$8C +
    #$99' '#$84#$8E#$85#$80 +
    { logical '...כמעט. קומץ ניצולים הצליח' }
    #$87#$89#$8C#$96#$84' '#$8D#$89#$8C#$85#$96#$89#$90' '#$95#$8E#$85#$97' .' +
    #$88#$92#$8E#$8B'...' +
    { logical 'לברוח ליבשת...' }
    '             ...'#$9A#$99#$81#$89#$8C' '#$87#$85#$98#$81#$8C;
  { GLOBAL: ISLE 2690:1320 lng_Story02En }
  Story02En: string[162] =
    '   ...The defeat  gave  the' +
    'enemy time to rearrange his' +
    'forces   and   his   armies' +
    'stormed through your realm.' +
    'This time, without leaving ' +
    'a trace.                   ';
  { GLOBAL: ISLE 2690:13c4 lng_Story02Heb }
  Story02Heb: string[108] =
    { logical '...התבוסה העניקה לאויב זמן' }
    #$8F#$8E#$86' '#$81#$89#$85#$80#$8C' '#$84#$97#$89#$90#$92#$84' '#$84#$91 +
    #$85#$81#$9A#$84'... ' +
    { logical 'לרכז את כוחו וצבאותיו  שטפו' }
    #$85#$94#$88#$99'  '#$85#$89#$9A#$85#$80#$81#$96#$85' '#$85#$87#$85#$8B' ' +
    #$9A#$80' '#$86#$8B#$98#$8C +
    { logical 'את ממלכתך. הפעם, בלי להותיר' }
    #$98#$89#$9A#$85#$84#$8C' '#$89#$8C#$81' ,'#$8D#$92#$94#$84' .'#$8A#$9A +
    #$8B#$8C#$8E#$8E' '#$9A#$80 +
    { logical 'שריד ופליט.' }
    '                .'#$88#$89#$8C#$94#$85' '#$83#$89#$98#$99;
  { GLOBAL: ISLE 2690:1432 lng_Story03En }
  Story03En: string[54] =
    '  ...They stormed the Isles' +
    'and layed waste the land...';
  { GLOBAL: ISLE 2690:146a lng_Story03Heb }
  Story03Heb: string[54] =
    { logical 'הם הסתערו על האיים והשאירו' }
    #$85#$98#$89#$80#$99#$84#$85' '#$8D#$89#$89#$80#$84' '#$8C#$92' '#$85#$98 +
    #$92#$9A#$91#$84' '#$8D#$84' ' +
    { logical 'רק חורבן והרס אחריהם...' }
    '    ...'#$8D#$84#$89#$98#$87#$80' '#$91#$98#$84#$85' '#$8F#$81#$98#$85 +
    #$87' '#$97#$98;
  { GLOBAL: ISLE 2690:14a2 lng_Story04En }
  Story04En: string[189] =
    '  ...Until one day a leader' +
    'emerged among the survivors' +
    'and set sail with all  that' +
    'was left of the once  great' +
    'people. On the dawn of  the' +
    '30th day they have  reached' +
    'Comodo island...           ';
  { GLOBAL: ISLE 2690:1560 lng_Story04Heb }
  Story04Heb: string[135] =
    { logical '...עד שיום אחד קם מנהיג' }
    #$82#$89#$84#$90#$8E' '#$8D#$97' '#$83#$87#$80' '#$8D#$85#$89#$99' '#$83 +
    #$92'...    ' +
    { logical 'מבין הניצולים, אסף את שארית' }
    #$9A#$89#$98#$80#$99' '#$9A#$80' '#$93#$91#$80' ,'#$8D#$89#$8C#$85#$96#$89 +
    #$90#$84' '#$8F#$89#$81#$8E +
    { logical 'הפליטה והפליג חזרה לעבר איי' }
    #$89#$89#$80' '#$98#$81#$92#$8C' '#$84#$98#$86#$87' '#$82#$89#$8C#$94#$84 +
    #$85' '#$84#$88#$89#$8C#$94#$84 +
    { logical 'הדרקון. עם שחר היום השלושים' }
    #$8D#$89#$99#$85#$8C#$99#$84' '#$8D#$85#$89#$84' '#$98#$87#$99' '#$8D#$92 +
    ' .'#$8F#$85#$97#$98#$83#$84 +
    { logical 'הם נחתו באי קומודו...' }
    '      ...'#$85#$83#$85#$8E#$85#$97' '#$89#$80#$81' '#$85#$9A#$87#$90' ' +
    #$8D#$84;
  { GLOBAL: ISLE 2690:15e8 lng_Story05En }
  Story05En: string[162] =
    '   ...You have taken Comodo' +
    'Island but this is only the' +
    'beginning.  Word   of   the' +
    'rebellion  has  spread  far' +
    'and wide and the  enemy  is' +
    'now well prepared for you..';
  { GLOBAL: ISLE 2690:168c lng_Story05Heb }
  Story05Heb: string[108] =
    { logical '...האי קומודו נכבש אך זוהי' }
    #$89#$84#$85#$86' '#$8A#$80' '#$99#$81#$8B#$90' '#$85#$83#$85#$8E#$85#$97 +
    ' '#$89#$80#$84'... ' +
    { logical 'רק ההתחלה. הידיעות על  המרד' }
    #$83#$98#$8E#$84'  '#$8C#$92' '#$9A#$85#$92#$89#$83#$89#$84' .'#$84#$8C +
    #$87#$9A#$84#$84' '#$97#$98 +
    { logical 'כבר התפשטו ועמי הסביבה  כבר' }
    #$98#$81#$8B'  '#$84#$81#$89#$81#$91#$84' '#$89#$8E#$92#$85' '#$85#$88#$99 +
    #$94#$9A#$84' '#$98#$81#$8B +
    { logical 'הכינו עצמם לקראת בואך...' }
    '   ...'#$8A#$80#$85#$81' '#$9A#$80#$98#$97#$8C' '#$8D#$8E#$96#$92' '#$85 +
    #$90#$89#$8B#$84;
  { GLOBAL: ISLE 2690:16fa lng_Story06En }
  Story06En: string[108] =
    '...Another island is  yours' +
    'and your power grows strong' +
    'but the  enemy  grows  even' +
    'stronger...                ';
  { GLOBAL: ISLE 2690:1768 lng_Story06Heb }
  Story06Heb: string[81] =
    { logical '...עוד אי נפל לידיך וכוחך' }
    #$8A#$87#$85#$8B#$85' '#$8A#$89#$83#$89#$8C' '#$8C#$94#$90' '#$89#$80' ' +
    #$83#$85#$92'...  ' +
    { logical 'גדל אך האויב מתעצם עוד יותר' }
    #$98#$9A#$85#$89' '#$83#$85#$92' '#$8D#$96#$92#$9A#$8E' '#$81#$89#$85#$80 +
    #$84' '#$8A#$80' '#$8C#$83#$82 +
    { logical 'והזמן הולך ואוזל...' }
    '        ...'#$8C#$86#$85#$80#$85' '#$8A#$8C#$85#$84' '#$8F#$8E#$86#$84 +
    #$85;
  { GLOBAL: ISLE 2690:17ba lng_Story07En }
  Story07En: string[81] =
    '...You have gone far. You  ' +
    'have reached the Hirkani   ' +
    'capital island...          ';
  { GLOBAL: ISLE 2690:180c lng_Story07Heb }
  Story07Heb: string[81] =
    { logical '...כיבושיך הרחיקו לכת.' }
    '.'#$9A#$8B#$8C' '#$85#$97#$89#$87#$98#$84' '#$8A#$89#$99#$85#$81#$89#$8B +
    '...     ' +
    { logical 'הגעת  לבירת  העם   ההיירקני' }
    #$89#$90#$97#$98#$89#$89#$84#$84'   '#$8D#$92#$84'  '#$9A#$98#$89#$81#$8C +
    '  '#$9A#$92#$82#$84 +
    { logical 'ומעוזם האחרון...' }
    '           ...'#$8F#$85#$98#$87#$80#$84' '#$8D#$86#$85#$92#$8E#$85;
  { GLOBAL: ISLE 2690:185e lng_Story08En }
  Story08En: string[108] =
    '...The Hirkani  capital  is' +
    'in ruins. Only the Simmerni' +
    'and Gayana now hold against' +
    'you...                     ';
  { GLOBAL: ISLE 2690:18cc lng_Story08Heb }
  Story08Heb: string[81] =
    { logical '...בירת ההירקניים הוחרבה.' }
    '.'#$84#$81#$98#$87#$85#$84' '#$8D#$89#$89#$90#$97#$98#$89#$84#$84' '#$9A +
    #$98#$89#$81'...  ' +
    { logical 'רק הסימרניים וגאיאנה עומדים' }
    #$8D#$89#$83#$8E#$85#$92' '#$84#$90#$80#$89#$80#$82#$85' '#$8D#$89#$89#$90 +
    #$98#$8E#$89#$91#$84' '#$97#$98 +
    { logical 'בדרכך כעת...' }
    '               ...'#$9A#$92#$8B' '#$8A#$8B#$98#$83#$81;
  { GLOBAL: ISLE 2690:191e lng_Story09En }
  Story09En: string[108] =
    ' ...Your power  grows  ever' +
    'strong and your realm grows' +
    'larger.  What  a  pity   it' +
    'Would be, to end it all now';
  { GLOBAL: ISLE 2690:198c lng_Story09Heb }
  Story09Heb: string[108] =
    { logical '...כוחך ממשיך לגדול ככל' }
    #$8C#$8B#$8B' '#$8C#$85#$83#$82#$8C' '#$8A#$89#$99#$8E#$8E' '#$8A#$87#$85 +
    #$8B'...    ' +
    { logical 'שממלכתך ממשיכה להתרחב.  כמה' }
    #$84#$8E#$8B'  .'#$81#$87#$98#$9A#$84#$8C' '#$84#$8B#$89#$99#$8E#$8E' ' +
    #$8A#$9A#$8B#$8C#$8E#$8E#$99 +
    { logical 'חבל זה יהיה,  לאבד  את  הכל' }
    #$8C#$8B#$84'  '#$9A#$80'  '#$83#$81#$80#$8C'  ,'#$84#$89#$84#$89' '#$84 +
    #$86' '#$8C#$81#$87 +
    { logical 'עכשיו...' }
    '                   ...'#$85#$89#$99#$8B#$92;
  { GLOBAL: ISLE 2690:19fa lng_Story10En }
  Story10En: string[108] =
    '...The Simmerni  people  is' +
    'destroyed. The  only  enemy' +
    'left  is  the  Gayana.  And' +
    'what an enemy it is...     ';
  { GLOBAL: ISLE 2690:1a68 lng_Story10Heb }
  Story10Heb: string[81] =
    { logical '...העם הסימרני גורש. רק' }
    #$97#$98' .'#$99#$98#$85#$82' '#$89#$90#$98#$8E#$89#$91#$84' '#$8D#$92#$84 +
    '...    ' +
    { logical 'בני  הגאיאנה  נותרו   להשיב' }
    #$81#$89#$99#$84#$8C'   '#$85#$98#$9A#$85#$90'  '#$84#$90#$80#$89#$80#$82 +
    #$84'  '#$89#$90#$81 +
    { logical 'מלחמה...' }
    '                   ...'#$84#$8E#$87#$8C#$8E;
  { GLOBAL: ISLE 2690:1aba lng_Story11En }
  Story11En: string[108] =
    '         ...Your skills are' +
    'formidable indeed  to  have' +
    'come so far. But  the  real' +
    'battle is still ahead...   ';
  { GLOBAL: ISLE 2690:1b28 lng_Story11Heb }
  Story11Heb: string[81] =
    { logical '...כושרך כמנהיג מרשים בהחלט' }
    #$88#$8C#$87#$84#$81' '#$8D#$89#$99#$98#$8E' '#$82#$89#$84#$90#$8E#$8B' ' +
    #$8A#$98#$99#$85#$8B'...' +
    { logical 'אם הגעת עד  הלום.  אך  הקרב' }
    #$81#$98#$97#$84'  '#$8A#$80'  .'#$8D#$85#$8C#$84'  '#$83#$92' '#$9A#$92 +
    #$82#$84' '#$8D#$80 +
    { logical 'האמיתי רק מתחיל...' }
    '         ...'#$8C#$89#$87#$9A#$8E' '#$97#$98' '#$89#$9A#$89#$8E#$80#$84;
  { GLOBAL: ISLE 2690:1b7a lng_Story12En }
  Story12En: string[108] =
    ' ...The  final  battle  has' +
    'come. All you have  against' +
    'all you want  will  be  the' +
    'stakes...                  ';
  { GLOBAL: ISLE 2690:1be8 lng_Story12Heb }
  Story12Heb: string[81] =
    { logical '...הקרב האחרון הגיע.' }
    '.'#$92#$89#$82#$84' '#$8F#$85#$98#$87#$80#$84' '#$81#$98#$97#$84 +
    '...       ' +
    { logical 'הכל או כלום  -  שעת  ההכרעה' }
    #$84#$92#$98#$8B#$84#$84'  '#$9A#$92#$99'  -  '#$8D#$85#$8C#$8B' '#$85#$80 +
    ' '#$8C#$8B#$84 +
    { logical 'הגיעה...' }
    '                   ...'#$84#$92#$89#$82#$84;
  { GLOBAL: ISLE 2690:1c3a lng_Story13En }
  Story13En: string[162] =
    ' ...The Isles are yours and' +
    'your   name   shall    live' +
    'forever,  Emperor  of   the' +
    'Dragon Isles.              ' +
    '                           ' +
    '          THE END          ';
  { GLOBAL: ISLE 2690:1cde lng_Story13Heb }
  Story13Heb: string[108] =
    { logical '....האיים שלך, ושמך יזכר' }
    #$98#$8B#$86#$89' '#$8A#$8E#$99#$85' ,'#$8A#$8C#$99' '#$8D#$89#$89#$80#$84 +
    '....   ' +
    { logical 'לנצח, קיסר איי הדרקון.' }
    '     .'#$8F#$85#$97#$98#$83#$84' '#$89#$89#$80' '#$98#$91#$89#$97' ,'#$87 +
    #$96#$90#$8C +
    '                           ' +
    { logical 'סוף' }
    '            '#$93#$85#$91'            ';
  { GLOBAL: ISLE 2690:1d4c lng_Stories }
  Stories: array[0..1, 1..14] of PString = (
    (@Story01En, @Story02En, @Story03En, @Story04En, @Story05En, @Story06En,
     @Story07En, @Story08En, @Story09En, @Story10En, @Story11En, @Story12En,
     @Story13En, @Story04En),
    (@Story01Heb, @Story02Heb, @Story03Heb, @Story04Heb, @Story05Heb, @Story06Heb,
     @Story07Heb, @Story08Heb, @Story09Heb, @Story10Heb, @Story11Heb, @Story12Heb,
     @Story13Heb, @Story04Heb));

var
  { [0] is the player's name, [1..4] the enemy peoples }
  { GLOBAL: ISLE 2690:cce4 lng_SideNames }
  SideNames: array[0..4] of string[16];

procedure SetLanguage(NewLanguage: ShortInt);

implementation

{ Chooses the language, and names the enemy peoples in it. The name of the player is cleared. }
{ FUNCTION: ISLE 22df:003d lng_SetLanguage }
procedure SetLanguage(NewLanguage: ShortInt);
begin
  Language := NewLanguage;
  SideNames[0] := '';

  if Language = HEBREW then
  begin
    SideNames[1] := #$89#$90#$80#$89#$8C#$89#$80;  { logical 'איליאני' }
    SideNames[2] := #$89#$90#$97#$98#$89#$89#$84;  { logical 'היירקני' }
    SideNames[3] := #$89#$90#$98#$8E#$89#$91;  { logical 'סימרני' }
    SideNames[4] := #$84#$90#$80#$89#$80#$82;  { logical 'גאיאנה' }
  end
  else
  begin
    SideNames[1] := 'Iliani';
    SideNames[2] := 'Hirkani';
    SideNames[3] := 'Simmerni';
    SideNames[4] := 'Gayana';
  end;
end;

end.
