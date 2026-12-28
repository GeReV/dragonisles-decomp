unit Sound;
{ Dragon Isles' sound unit: segment 22ef, with the assembler module TIMER.OBJ (src/TIMER.ASM) that it links. Music and
  sound effects on an AdLib card (OPL2) or on the PC speaker, as Device says.

  TIMER.OBJ takes over the timer interrupt and calls MusicTick when TickCount runs out, as long as TickEnabled is
  not 0. On the AdLib, voices 0 to 7 play a track of a song file, a list of 5-byte events, and voice 8 is kept for
  the effects. On the speaker the music is one of the three tunes below, and an effect is a tone whose pitch slides. }
{$S-}
interface

const
  { sound devices (Device) }
  DEVICE_ADLIB = 0; DEVICE_SPEAKER = 2; DEVICE_NONE = 3;

type
  { an AdLib instrument: the values of its registers, in the order SetInstrument writes them }
  TInstrument = record
    Character1: Byte;
    Character2: Byte;
    Level1: Byte;
    Level2: Byte;
    Attack1: Byte;
    Attack2: Byte;
    Sustain1: Byte;
    Sustain2: Byte;
    Wave1: Byte;
    Wave2: Byte;
    Connection: Byte;
  end;

  { a note of a speaker tune; divisor 0 is a rest }
  TTuneStep = record
    Len: Word;
    Divisor: Word;
  end;

  TTuneSteps = array[0..999] of TTuneStep;

  { a track of a song: its events }
  TTrack = record
    Data: Pointer;
    Len: Word;
  end;

  TTracks = array[0..999] of TTrack;

  TSong = record
    Tracks: ^TTracks;
    Count: Word;
  end;

  { what an AdLib voice was last given }
  TVoice = record
    Level1: Byte;
    Level2: Byte;
    Connection: Byte;
    Volume: Byte;
    KeyReg: Byte;
  end;

const
  { the speaker tunes }
  { GLOBAL: ISLE 2690:1dbc snd_Tune1 }
  Tune1: array[0..211] of TTuneStep = (
    (Len: 12; Divisor: 3618), (Len: 12; Divisor: 0), (Len: 8; Divisor: 3618),
    (Len: 8; Divisor: 3043), (Len: 8; Divisor: 2711), (Len: 50; Divisor: 2279),
    (Len: 12; Divisor: 3618), (Len: 12; Divisor: 0), (Len: 8; Divisor: 3618),
    (Len: 8; Divisor: 3043), (Len: 8; Divisor: 2711), (Len: 25; Divisor: 2279),
    (Len: 8; Divisor: 2279), (Len: 8; Divisor: 2711), (Len: 8; Divisor: 3043),
    (Len: 8; Divisor: 2711), (Len: 8; Divisor: 2711), (Len: 8; Divisor: 2711),
    (Len: 8; Divisor: 2711), (Len: 8; Divisor: 2711), (Len: 8; Divisor: 2711),
    (Len: 8; Divisor: 3224), (Len: 8; Divisor: 3224), (Len: 8; Divisor: 3224),
    (Len: 8; Divisor: 3224), (Len: 8; Divisor: 3224), (Len: 8; Divisor: 3224),
    (Len: 8; Divisor: 3834), (Len: 8; Divisor: 3834), (Len: 8; Divisor: 3834),
    (Len: 8; Divisor: 3834), (Len: 8; Divisor: 3834), (Len: 8; Divisor: 3834),
    (Len: 8; Divisor: 4559), (Len: 8; Divisor: 4559), (Len: 8; Divisor: 4559),
    (Len: 8; Divisor: 4559), (Len: 8; Divisor: 4559), (Len: 8; Divisor: 4559),
    (Len: 12; Divisor: 3618), (Len: 12; Divisor: 0), (Len: 8; Divisor: 3618),
    (Len: 8; Divisor: 3043), (Len: 8; Divisor: 2711), (Len: 50; Divisor: 2279),
    (Len: 12; Divisor: 3618), (Len: 12; Divisor: 0), (Len: 8; Divisor: 3618),
    (Len: 8; Divisor: 3043), (Len: 8; Divisor: 2711), (Len: 25; Divisor: 2279),
    (Len: 8; Divisor: 2279), (Len: 8; Divisor: 2711), (Len: 8; Divisor: 3043),
    (Len: 8; Divisor: 1917), (Len: 8; Divisor: 1917), (Len: 8; Divisor: 1917),
    (Len: 8; Divisor: 1917), (Len: 8; Divisor: 1917), (Len: 8; Divisor: 1917),
    (Len: 8; Divisor: 2279), (Len: 8; Divisor: 2279), (Len: 8; Divisor: 2279),
    (Len: 8; Divisor: 2279), (Len: 8; Divisor: 2279), (Len: 8; Divisor: 2279),
    (Len: 8; Divisor: 2711), (Len: 8; Divisor: 2711), (Len: 8; Divisor: 2711),
    (Len: 8; Divisor: 2711), (Len: 8; Divisor: 2711), (Len: 8; Divisor: 2711),
    (Len: 8; Divisor: 3224), (Len: 8; Divisor: 3224), (Len: 8; Divisor: 3224),
    (Len: 8; Divisor: 3224), (Len: 8; Divisor: 3224), (Len: 8; Divisor: 3224),
    (Len: 8; Divisor: 3043), (Len: 8; Divisor: 0), (Len: 8; Divisor: 3043),
    (Len: 50; Divisor: 3224), (Len: 8; Divisor: 4830), (Len: 8; Divisor: 4061),
    (Len: 8; Divisor: 3224), (Len: 8; Divisor: 3043), (Len: 8; Divisor: 0),
    (Len: 8; Divisor: 3043), (Len: 50; Divisor: 3224),
    (Len: 25; Divisor: 3224), (Len: 8; Divisor: 2279), (Len: 8; Divisor: 0),
    (Len: 8; Divisor: 2279), (Len: 50; Divisor: 2415), (Len: 8; Divisor: 3618),
    (Len: 8; Divisor: 3043), (Len: 8; Divisor: 2415), (Len: 8; Divisor: 2279),
    (Len: 8; Divisor: 0), (Len: 8; Divisor: 2279), (Len: 50; Divisor: 2415),
    (Len: 25; Divisor: 2415), (Len: 63; Divisor: 2031),
    (Len: 6; Divisor: 2415), (Len: 6; Divisor: 2279), (Len: 12; Divisor: 2031),
    (Len: 12; Divisor: 1708), (Len: 12; Divisor: 1917),
    (Len: 12; Divisor: 2559), (Len: 25; Divisor: 3043),
    (Len: 12; Divisor: 1917), (Len: 12; Divisor: 2559),
    (Len: 25; Divisor: 3043), (Len: 63; Divisor: 1917),
    (Len: 6; Divisor: 2279), (Len: 6; Divisor: 2152), (Len: 12; Divisor: 1917),
    (Len: 12; Divisor: 1612), (Len: 12; Divisor: 1708),
    (Len: 12; Divisor: 2152), (Len: 25; Divisor: 2872),
    (Len: 12; Divisor: 1708), (Len: 12; Divisor: 2152),
    (Len: 25; Divisor: 2872), (Len: 63; Divisor: 1708),
    (Len: 6; Divisor: 2031), (Len: 6; Divisor: 1809), (Len: 12; Divisor: 1708),
    (Len: 12; Divisor: 2031), (Len: 12; Divisor: 1809),
    (Len: 12; Divisor: 2279), (Len: 25; Divisor: 2711),
    (Len: 12; Divisor: 1809), (Len: 12; Divisor: 2279),
    (Len: 25; Divisor: 3043), (Len: 12; Divisor: 2031),
    (Len: 12; Divisor: 2711), (Len: 25; Divisor: 3224),
    (Len: 12; Divisor: 2279), (Len: 12; Divisor: 2872),
    (Len: 25; Divisor: 3415), (Len: 12; Divisor: 2415),
    (Len: 12; Divisor: 2711), (Len: 25; Divisor: 3618),
    (Len: 12; Divisor: 2415), (Len: 12; Divisor: 2872),
    (Len: 25; Divisor: 3618), (Len: 50; Divisor: 2279),
    (Len: 25; Divisor: 1809), (Len: 25; Divisor: 2415),
    (Len: 50; Divisor: 2279), (Len: 25; Divisor: 1809),
    (Len: 25; Divisor: 2415), (Len: 52; Divisor: 2279),
    (Len: 25; Divisor: 1355), (Len: 23; Divisor: 1809),
    (Len: 52; Divisor: 1708), (Len: 25; Divisor: 1708),
    (Len: 25; Divisor: 2031), (Len: 88; Divisor: 1809),
    (Len: 12; Divisor: 2279), (Len: 50; Divisor: 2711),
    (Len: 25; Divisor: 2711), (Len: 25; Divisor: 2279),
    (Len: 101; Divisor: 1917), (Len: 50; Divisor: 2415),
    (Len: 48; Divisor: 2415), (Len: 52; Divisor: 2279),
    (Len: 25; Divisor: 1809), (Len: 23; Divisor: 2415),
    (Len: 52; Divisor: 2279), (Len: 25; Divisor: 1809),
    (Len: 23; Divisor: 2415), (Len: 52; Divisor: 2279),
    (Len: 25; Divisor: 1355), (Len: 23; Divisor: 1809),
    (Len: 52; Divisor: 1708), (Len: 25; Divisor: 1708),
    (Len: 25; Divisor: 2031), (Len: 76; Divisor: 1809),
    (Len: 12; Divisor: 1809), (Len: 12; Divisor: 2279),
    (Len: 50; Divisor: 2711), (Len: 25; Divisor: 2711),
    (Len: 25; Divisor: 2279), (Len: 101; Divisor: 1917),
    (Len: 50; Divisor: 2415), (Len: 48; Divisor: 2415),
    (Len: 50; Divisor: 2279), (Len: 2; Divisor: 0), (Len: 15; Divisor: 2711),
    (Len: 2; Divisor: 0), (Len: 15; Divisor: 2711), (Len: 2; Divisor: 0),
    (Len: 15; Divisor: 2415), (Len: 50; Divisor: 2279), (Len: 2; Divisor: 0),
    (Len: 15; Divisor: 2711), (Len: 2; Divisor: 0), (Len: 15; Divisor: 2711),
    (Len: 2; Divisor: 0), (Len: 15; Divisor: 2415), (Len: 50; Divisor: 2279),
    (Len: 2; Divisor: 0), (Len: 15; Divisor: 3415), (Len: 2; Divisor: 0),
    (Len: 15; Divisor: 3618), (Len: 2; Divisor: 0), (Len: 15; Divisor: 4559),
    (Len: 2; Divisor: 0), (Len: 149; Divisor: 3618), (Len: 0; Divisor: 3618));
  { GLOBAL: ISLE 2690:210c snd_Tune2 }
  Tune2: array[0..24] of TTuneStep = (
    (Len: 7; Divisor: 2711), (Len: 7; Divisor: 0), (Len: 7; Divisor: 2711),
    (Len: 7; Divisor: 2872), (Len: 30; Divisor: 2711), (Len: 7; Divisor: 2279),
    (Len: 7; Divisor: 2415), (Len: 15; Divisor: 2279), (Len: 7; Divisor: 2415),
    (Len: 7; Divisor: 2711), (Len: 7; Divisor: 2872), (Len: 7; Divisor: 2415),
    (Len: 7; Divisor: 2711), (Len: 7; Divisor: 0), (Len: 7; Divisor: 2711),
    (Len: 7; Divisor: 2872), (Len: 30; Divisor: 2711), (Len: 7; Divisor: 2279),
    (Len: 7; Divisor: 2415), (Len: 15; Divisor: 2279), (Len: 7; Divisor: 2872),
    (Len: 7; Divisor: 2711), (Len: 7; Divisor: 2415), (Len: 7; Divisor: 3618),
    (Len: 0; Divisor: 3618));
  { GLOBAL: ISLE 2690:2170 snd_Tune3 }
  Tune3: array[0..28] of TTuneStep = (
    (Len: 10; Divisor: 3618), (Len: 10; Divisor: 4061),
    (Len: 10; Divisor: 3618), (Len: 10; Divisor: 4559), (Len: 10; Divisor: 0),
    (Len: 10; Divisor: 6085), (Len: 20; Divisor: 0), (Len: 10; Divisor: 5744),
    (Len: 10; Divisor: 4559), (Len: 10; Divisor: 3834),
    (Len: 10; Divisor: 3043), (Len: 10; Divisor: 0), (Len: 10; Divisor: 3415),
    (Len: 20; Divisor: 0), (Len: 10; Divisor: 3618), (Len: 10; Divisor: 4061),
    (Len: 10; Divisor: 3618), (Len: 10; Divisor: 4559), (Len: 10; Divisor: 0),
    (Len: 10; Divisor: 6085), (Len: 20; Divisor: 0), (Len: 10; Divisor: 6830),
    (Len: 10; Divisor: 5744), (Len: 10; Divisor: 4559),
    (Len: 10; Divisor: 3834), (Len: 10; Divisor: 0), (Len: 10; Divisor: 4061),
    (Len: 20; Divisor: 0), (Len: 0; Divisor: 0));
  { the frequency registers of the twelve notes of an octave, with the key-on bit; the last five are a block higher }
  { GLOBAL: ISLE 2690:21e4 snd_NoteFreq }
  NoteFreq: array[0..11] of Word = (8882, 8923, 8966, 9012, 9061, 9113, 9167, 9733, 9763, 9796, 9831, 9867);
  { GLOBAL: ISLE 2690:21fc snd_Instruments }
  Instruments: array[0..151] of TInstrument = (
    (Character1: 36; Character2: 49; Level1: 79; Level2: 0; Attack1: 242; Attack2: 82;
     Sustain1: 11; Sustain2: 11; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 49; Character2: 34; Level1: 67; Level2: 5; Attack1: 110; Attack2: 139;
     Sustain1: 23; Sustain2: 12; Wave1: 1; Wave2: 2; Connection: 2),
    (Character1: 48; Character2: 163; Level1: 0; Level2: 0; Attack1: 255; Attack2: 101;
     Sustain1: 160; Sustain2: 11; Wave1: 3; Wave2: 2; Connection: 0),
    (Character1: 49; Character2: 22; Level1: 135; Level2: 128; Attack1: 161; Attack2: 125;
     Sustain1: 17; Sustain2: 67; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 1; Character2: 33; Level1: 21; Level2: 128; Attack1: 37; Attack2: 101;
     Sustain1: 47; Sustain2: 108; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 1; Character2: 1; Level1: 29; Level2: 0; Attack1: 242; Attack2: 245;
     Sustain1: 239; Sustain2: 120; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 192; Character2: 65; Level1: 109; Level2: 0; Attack1: 249; Attack2: 242;
     Sustain1: 1; Sustain2: 115; Wave1: 1; Wave2: 0; Connection: 14),
    (Character1: 48; Character2: 113; Level1: 200; Level2: 128; Attack1: 213; Attack2: 97;
     Sustain1: 25; Sustain2: 27; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 193; Character2: 224; Level1: 79; Level2: 0; Attack1: 177; Attack2: 18;
     Sustain1: 83; Sustain2: 116; Wave1: 3; Wave2: 3; Connection: 6),
    (Character1: 0; Character2: 0; Level1: 11; Level2: 0; Attack1: 168; Attack2: 214;
     Sustain1: 76; Sustain2: 79; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 100; Character2: 62; Level1: 219; Level2: 192; Attack1: 255; Attack2: 243;
     Sustain1: 1; Sustain2: 98; Wave1: 0; Wave2: 0; Connection: 4),
    (Character1: 7; Character2: 18; Level1: 79; Level2: 0; Attack1: 242; Attack2: 242;
     Sustain1: 96; Sustain2: 114; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 100; Character2: 62; Level1: 219; Level2: 192; Attack1: 255; Attack2: 245;
     Sustain1: 1; Sustain2: 243; Wave1: 0; Wave2: 0; Connection: 4),
    (Character1: 32; Character2: 33; Level1: 75; Level2: 0; Attack1: 123; Attack2: 245;
     Sustain1: 4; Sustain2: 114; Wave1: 1; Wave2: 0; Connection: 14),
    (Character1: 33; Character2: 33; Level1: 22; Level2: 0; Attack1: 113; Attack2: 129;
     Sustain1: 174; Sustain2: 158; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 48; Character2: 49; Level1: 197; Level2: 128; Attack1: 82; Attack2: 49;
     Sustain1: 17; Sustain2: 46; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 51; Character2: 20; Level1: 135; Level2: 128; Attack1: 1; Attack2: 125;
     Sustain1: 16; Sustain2: 51; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 50; Character2: 33; Level1: 22; Level2: 128; Attack1: 115; Attack2: 117;
     Sustain1: 36; Sustain2: 87; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 49; Character2: 96; Level1: 28; Level2: 128; Attack1: 65; Attack2: 66;
     Sustain1: 27; Sustain2: 59; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 50; Character2: 97; Level1: 154; Level2: 130; Attack1: 81; Attack2: 162;
     Sustain1: 27; Sustain2: 59; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 17; Character2: 21; Level1: 13; Level2: 13; Attack1: 242; Attack2: 242;
     Sustain1: 1; Sustain2: 177; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 0; Character2: 17; Level1: 2; Level2: 128; Attack1: 240; Attack2: 240;
     Sustain1: 255; Sustain2: 255; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 1; Character2: 0; Level1: 0; Level2: 0; Attack1: 245; Attack2: 214;
     Sustain1: 181; Sustain2: 79; Wave1: 0; Wave2: 0; Connection: 1),
    (Character1: 5; Character2: 1; Level1: 138; Level2: 128; Attack1: 240; Attack2: 244;
     Sustain1: 123; Sustain2: 123; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 1; Character2: 17; Level1: 73; Level2: 0; Attack1: 241; Attack2: 241;
     Sustain1: 83; Sustain2: 116; Wave1: 1; Wave2: 2; Connection: 6),
    (Character1: 224; Character2: 97; Level1: 109; Level2: 0; Attack1: 87; Attack2: 103;
     Sustain1: 4; Sustain2: 125; Wave1: 1; Wave2: 0; Connection: 14),
    (Character1: 19; Character2: 145; Level1: 151; Level2: 128; Attack1: 154; Attack2: 155;
     Sustain1: 18; Sustain2: 17; Wave1: 2; Wave2: 0; Connection: 14),
    (Character1: 241; Character2: 33; Level1: 1; Level2: 13; Attack1: 151; Attack2: 241;
     Sustain1: 23; Sustain2: 24; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 19; Character2: 17; Level1: 150; Level2: 128; Attack1: 255; Attack2: 255;
     Sustain1: 33; Sustain2: 3; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 7; Character2: 20; Level1: 143; Level2: 128; Attack1: 130; Attack2: 130;
     Sustain1: 125; Sustain2: 125; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 5; Character2: 1; Level1: 143; Level2: 128; Attack1: 218; Attack2: 249;
     Sustain1: 21; Sustain2: 20; Wave1: 0; Wave2: 2; Connection: 10),
    (Character1: 178; Character2: 177; Level1: 205; Level2: 128; Attack1: 145; Attack2: 145;
     Sustain1: 42; Sustain2: 42; Wave1: 2; Wave2: 1; Connection: 9),
    (Character1: 1; Character2: 1; Level1: 79; Level2: 4; Attack1: 241; Attack2: 210;
     Sustain1: 80; Sustain2: 124; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 2; Character2: 2; Level1: 34; Level2: 0; Attack1: 242; Attack2: 245;
     Sustain1: 19; Sustain2: 67; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 129; Character2: 1; Level1: 99; Level2: 128; Attack1: 243; Attack2: 242;
     Sustain1: 88; Sustain2: 88; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 7; Character2: 1; Level1: 31; Level2: 87; Attack1: 245; Attack2: 245;
     Sustain1: 250; Sustain2: 250; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 33; Character2: 162; Level1: 131; Level2: 141; Attack1: 116; Attack2: 101;
     Sustain1: 23; Sustain2: 23; Wave1: 0; Wave2: 0; Connection: 7),
    (Character1: 161; Character2: 161; Level1: 39; Level2: 128; Attack1: 116; Attack2: 101;
     Sustain1: 143; Sustain2: 42; Wave1: 0; Wave2: 0; Connection: 2),
    (Character1: 224; Character2: 97; Level1: 236; Level2: 0; Attack1: 110; Attack2: 101;
     Sustain1: 143; Sustain2: 42; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 33; Character2: 33; Level1: 159; Level2: 128; Attack1: 83; Attack2: 170;
     Sustain1: 90; Sustain2: 26; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 32; Character2: 33; Level1: 142; Level2: 0; Attack1: 165; Attack2: 54;
     Sustain1: 143; Sustain2: 61; Wave1: 2; Wave2: 0; Connection: 6),
    (Character1: 240; Character2: 224; Level1: 24; Level2: 128; Attack1: 85; Attack2: 135;
     Sustain1: 239; Sustain2: 30; Wave1: 2; Wave2: 3; Connection: 0),
    (Character1: 112; Character2: 224; Level1: 22; Level2: 128; Attack1: 85; Attack2: 135;
     Sustain1: 47; Sustain2: 30; Wave1: 2; Wave2: 3; Connection: 12),
    (Character1: 241; Character2: 37; Level1: 0; Level2: 13; Attack1: 151; Attack2: 241;
     Sustain1: 19; Sustain2: 24; Wave1: 0; Wave2: 1; Connection: 10),
    (Character1: 49; Character2: 50; Level1: 72; Level2: 0; Attack1: 241; Attack2: 242;
     Sustain1: 83; Sustain2: 39; Wave1: 0; Wave2: 2; Connection: 6),
    (Character1: 1; Character2: 1; Level1: 17; Level2: 0; Attack1: 242; Attack2: 245;
     Sustain1: 31; Sustain2: 136; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 2; Character2: 1; Level1: 41; Level2: 131; Attack1: 245; Attack2: 242;
     Sustain1: 117; Sustain2: 243; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 2; Character2: 1; Level1: 153; Level2: 128; Attack1: 245; Attack2: 246;
     Sustain1: 85; Sustain2: 83; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 2; Character2: 1; Level1: 87; Level2: 128; Attack1: 245; Attack2: 246;
     Sustain1: 86; Sustain2: 84; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 2; Character2: 1; Level1: 41; Level2: 3; Attack1: 245; Attack2: 242;
     Sustain1: 117; Sustain2: 243; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 50; Character2: 22; Level1: 135; Level2: 128; Attack1: 161; Attack2: 125;
     Sustain1: 16; Sustain2: 51; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 51; Character2: 21; Level1: 135; Level2: 128; Attack1: 161; Attack2: 125;
     Sustain1: 16; Sustain2: 67; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 53; Character2: 24; Level1: 132; Level2: 128; Attack1: 168; Attack2: 125;
     Sustain1: 16; Sustain2: 51; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 17; Character2: 21; Level1: 13; Level2: 13; Attack1: 242; Attack2: 242;
     Sustain1: 1; Sustain2: 177; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 54; Character2: 26; Level1: 135; Level2: 128; Attack1: 138; Attack2: 127;
     Sustain1: 0; Sustain2: 51; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 240; Character2: 226; Level1: 0; Level2: 192; Attack1: 30; Attack2: 17;
     Sustain1: 17; Sustain2: 17; Wave1: 1; Wave2: 1; Connection: 8),
    (Character1: 1; Character2: 174; Level1: 0; Level2: 0; Attack1: 247; Attack2: 16;
     Sustain1: 181; Sustain2: 0; Wave1: 0; Wave2: 0; Connection: 1),
    (Character1: 1; Character2: 2; Level1: 3; Level2: 29; Attack1: 218; Attack2: 194;
     Sustain1: 24; Sustain2: 17; Wave1: 0; Wave2: 0; Connection: 249),
    (Character1: 135; Character2: 148; Level1: 77; Level2: 0; Attack1: 120; Attack2: 133;
     Sustain1: 66; Sustain2: 84; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 3; Character2: 17; Level1: 94; Level2: 0; Attack1: 133; Attack2: 210;
     Sustain1: 81; Sustain2: 113; Wave1: 1; Wave2: 0; Connection: 14),
    (Character1: 0; Character2: 19; Level1: 80; Level2: 0; Attack1: 242; Attack2: 242;
     Sustain1: 112; Sustain2: 114; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 0; Character2: 17; Level1: 2; Level2: 128; Attack1: 240; Attack2: 242;
     Sustain1: 250; Sustain2: 250; Wave1: 1; Wave2: 1; Connection: 6),
    (Character1: 1; Character2: 20; Level1: 143; Level2: 128; Attack1: 242; Attack2: 130;
     Sustain1: 189; Sustain2: 189; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 1; Character2: 228; Level1: 0; Level2: 3; Attack1: 240; Attack2: 243;
     Sustain1: 240; Sustain2: 54; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 230; Character2: 80; Level1: 0; Level2: 0; Attack1: 37; Attack2: 240;
     Sustain1: 181; Sustain2: 64; Wave1: 0; Wave2: 0; Connection: 1),
    (Character1: 50; Character2: 17; Level1: 68; Level2: 0; Attack1: 248; Attack2: 245;
     Sustain1: 255; Sustain2: 127; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 5; Character2: 1; Level1: 78; Level2: 0; Attack1: 218; Attack2: 249;
     Sustain1: 37; Sustain2: 21; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 133; Character2: 129; Level1: 78; Level2: 128; Attack1: 218; Attack2: 249;
     Sustain1: 21; Sustain2: 19; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 48; Character2: 174; Level1: 0; Level2: 192; Attack1: 254; Attack2: 241;
     Sustain1: 17; Sustain2: 25; Wave1: 1; Wave2: 1; Connection: 8),
    (Character1: 12; Character2: 245; Level1: 0; Level2: 50; Attack1: 200; Attack2: 107;
     Sustain1: 182; Sustain2: 90; Wave1: 1; Wave2: 36; Connection: 3),
    (Character1: 32; Character2: 17; Level1: 144; Level2: 0; Attack1: 245; Attack2: 244;
     Sustain1: 158; Sustain2: 91; Wave1: 2; Wave2: 3; Connection: 12),
    (Character1: 14; Character2: 14; Level1: 64; Level2: 0; Attack1: 209; Attack2: 242;
     Sustain1: 83; Sustain2: 127; Wave1: 0; Wave2: 3; Connection: 14),
    (Character1: 177; Character2: 34; Level1: 197; Level2: 5; Attack1: 110; Attack2: 139;
     Sustain1: 23; Sustain2: 14; Wave1: 0; Wave2: 0; Connection: 2),
    (Character1: 101; Character2: 113; Level1: 210; Level2: 128; Attack1: 129; Attack2: 241;
     Sustain1: 3; Sustain2: 5; Wave1: 0; Wave2: 0; Connection: 2),
    (Character1: 36; Character2: 33; Level1: 128; Level2: 128; Attack1: 255; Attack2: 255;
     Sustain1: 15; Sustain2: 15; Wave1: 0; Wave2: 0; Connection: 1),
    (Character1: 3; Character2: 1; Level1: 91; Level2: 128; Attack1: 240; Attack2: 240;
     Sustain1: 31; Sustain2: 31; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 3; Character2: 1; Level1: 91; Level2: 141; Attack1: 240; Attack2: 240;
     Sustain1: 31; Sustain2: 19; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 3; Character2: 1; Level1: 91; Level2: 146; Attack1: 240; Attack2: 240;
     Sustain1: 31; Sustain2: 18; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 12; Character2: 0; Level1: 0; Level2: 0; Attack1: 248; Attack2: 214;
     Sustain1: 181; Sustain2: 79; Wave1: 0; Wave2: 0; Connection: 1),
    (Character1: 23; Character2: 18; Level1: 79; Level2: 8; Attack1: 242; Attack2: 241;
     Sustain1: 97; Sustain2: 178; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 23; Character2: 18; Level1: 79; Level2: 10; Attack1: 242; Attack2: 241;
     Sustain1: 97; Sustain2: 180; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 129; Character2: 1; Level1: 99; Level2: 128; Attack1: 243; Attack2: 242;
     Sustain1: 88; Sustain2: 88; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 7; Character2: 1; Level1: 31; Level2: 38; Attack1: 245; Attack2: 245;
     Sustain1: 250; Sustain2: 250; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 7; Character2: 1; Level1: 31; Level2: 87; Attack1: 245; Attack2: 245;
     Sustain1: 250; Sustain2: 250; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 3; Character2: 23; Level1: 79; Level2: 0; Attack1: 241; Attack2: 242;
     Sustain1: 83; Sustain2: 116; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 1; Character2: 17; Level1: 79; Level2: 0; Attack1: 241; Attack2: 210;
     Sustain1: 83; Sustain2: 116; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 65; Character2: 19; Level1: 157; Level2: 0; Attack1: 242; Attack2: 242;
     Sustain1: 81; Sustain2: 241; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 1; Character2: 1; Level1: 79; Level2: 4; Attack1: 241; Attack2: 210;
     Sustain1: 80; Sustain2: 124; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 1; Character2: 17; Level1: 77; Level2: 0; Attack1: 241; Attack2: 210;
     Sustain1: 96; Sustain2: 123; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 3; Character2: 23; Level1: 79; Level2: 3; Attack1: 241; Attack2: 242;
     Sustain1: 83; Sustain2: 116; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 1; Character2: 18; Level1: 207; Level2: 0; Attack1: 241; Attack2: 242;
     Sustain1: 83; Sustain2: 131; Wave1: 0; Wave2: 0; Connection: 2),
    (Character1: 16; Character2: 1; Level1: 0; Level2: 0; Attack1: 117; Attack2: 245;
     Sustain1: 147; Sustain2: 130; Wave1: 1; Wave2: 1; Connection: 0),
    (Character1: 12; Character2: 0; Level1: 0; Level2: 0; Attack1: 199; Attack2: 112;
     Sustain1: 180; Sustain2: 0; Wave1: 0; Wave2: 0; Connection: 113),
    (Character1: 1; Character2: 18; Level1: 79; Level2: 0; Attack1: 113; Attack2: 82;
     Sustain1: 83; Sustain2: 124; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 7; Character2: 0; Level1: 0; Level2: 0; Attack1: 240; Attack2: 92;
     Sustain1: 240; Sustain2: 220; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 7; Character2: 0; Level1: 0; Level2: 0; Attack1: 240; Attack2: 92;
     Sustain1: 240; Sustain2: 220; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 6; Character2: 0; Level1: 0; Level2: 0; Attack1: 240; Attack2: 246;
     Sustain1: 240; Sustain2: 180; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 228; Character2: 192; Level1: 14; Level2: 0; Attack1: 255; Attack2: 243;
     Sustain1: 63; Sustain2: 7; Wave1: 1; Wave2: 0; Connection: 0),
    (Character1: 1; Character2: 8; Level1: 64; Level2: 64; Attack1: 241; Attack2: 241;
     Sustain1: 83; Sustain2: 83; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 1; Character2: 8; Level1: 64; Level2: 64; Attack1: 241; Attack2: 241;
     Sustain1: 83; Sustain2: 83; Wave1: 0; Wave2: 1; Connection: 0),
    (Character1: 97; Character2: 113; Level1: 12; Level2: 128; Attack1: 129; Attack2: 97;
     Sustain1: 3; Sustain2: 12; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 12; Character2: 0; Level1: 0; Level2: 0; Attack1: 248; Attack2: 214;
     Sustain1: 181; Sustain2: 79; Wave1: 0; Wave2: 0; Connection: 1),
    (Character1: 6; Character2: 196; Level1: 0; Level2: 3; Attack1: 240; Attack2: 196;
     Sustain1: 240; Sustain2: 52; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 112; Character2: 32; Level1: 28; Level2: 0; Attack1: 81; Attack2: 84;
     Sustain1: 3; Sustain2: 103; Wave1: 2; Wave2: 2; Connection: 14),
    (Character1: 1; Character2: 97; Level1: 70; Level2: 3; Attack1: 241; Attack2: 49;
     Sustain1: 131; Sustain2: 134; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 1; Character2: 97; Level1: 71; Level2: 3; Attack1: 241; Attack2: 145;
     Sustain1: 131; Sustain2: 134; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 177; Character2: 97; Level1: 139; Level2: 64; Attack1: 113; Attack2: 66;
     Sustain1: 17; Sustain2: 21; Wave1: 0; Wave2: 1; Connection: 6),
    (Character1: 225; Character2: 33; Level1: 79; Level2: 0; Attack1: 177; Attack2: 18;
     Sustain1: 211; Sustain2: 116; Wave1: 3; Wave2: 1; Connection: 6),
    (Character1: 85; Character2: 18; Level1: 151; Level2: 128; Attack1: 42; Attack2: 66;
     Sustain1: 2; Sustain2: 243; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 19; Character2: 17; Level1: 151; Level2: 128; Attack1: 154; Attack2: 155;
     Sustain1: 18; Sustain2: 20; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 17; Character2: 1; Level1: 138; Level2: 64; Attack1: 241; Attack2: 241;
     Sustain1: 17; Sustain2: 179; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 33; Character2: 34; Level1: 13; Level2: 128; Attack1: 233; Attack2: 101;
     Sustain1: 58; Sustain2: 108; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 1; Character2: 25; Level1: 79; Level2: 0; Attack1: 113; Attack2: 82;
     Sustain1: 83; Sustain2: 124; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 36; Character2: 33; Level1: 15; Level2: 0; Attack1: 65; Attack2: 241;
     Sustain1: 126; Sustain2: 94; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 7; Character2: 1; Level1: 135; Level2: 128; Attack1: 240; Attack2: 240;
     Sustain1: 5; Sustain2: 5; Wave1: 0; Wave2: 0; Connection: 4),
    (Character1: 38; Character2: 30; Level1: 3; Level2: 0; Attack1: 224; Attack2: 255;
     Sustain1: 240; Sustain2: 49; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 40; Character2: 19; Level1: 3; Level2: 0; Attack1: 224; Attack2: 232;
     Sustain1: 240; Sustain2: 17; Wave1: 0; Wave2: 0; Connection: 4),
    (Character1: 48; Character2: 113; Level1: 136; Level2: 128; Attack1: 213; Attack2: 97;
     Sustain1: 25; Sustain2: 27; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 129; Character2: 17; Level1: 134; Level2: 0; Attack1: 101; Attack2: 50;
     Sustain1: 1; Sustain2: 116; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 129; Character2: 81; Level1: 131; Level2: 0; Attack1: 101; Attack2: 50;
     Sustain1: 5; Sustain2: 116; Wave1: 0; Wave2: 0; Connection: 10),
    (Character1: 6; Character2: 0; Level1: 0; Level2: 0; Attack1: 240; Attack2: 248;
     Sustain1: 240; Sustain2: 182; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 6; Character2: 0; Level1: 0; Level2: 0; Attack1: 240; Attack2: 246;
     Sustain1: 240; Sustain2: 180; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 143; Character2: 1; Level1: 129; Level2: 0; Attack1: 239; Attack2: 152;
     Sustain1: 1; Sustain2: 241; Wave1: 0; Wave2: 0; Connection: 4),
    (Character1: 4; Character2: 0; Level1: 0; Level2: 0; Attack1: 247; Attack2: 214;
     Sustain1: 181; Sustain2: 79; Wave1: 0; Wave2: 0; Connection: 1),
    (Character1: 2; Character2: 0; Level1: 0; Level2: 0; Attack1: 200; Attack2: 224;
     Sustain1: 151; Sustain2: 64; Wave1: 0; Wave2: 0; Connection: 1),
    (Character1: 23; Character2: 18; Level1: 79; Level2: 8; Attack1: 242; Attack2: 242;
     Sustain1: 97; Sustain2: 116; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 38; Character2: 30; Level1: 3; Level2: 0; Attack1: 224; Attack2: 255;
     Sustain1: 240; Sustain2: 49; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 177; Character2: 97; Level1: 28; Level2: 128; Attack1: 65; Attack2: 146;
     Sustain1: 31; Sustain2: 59; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 33; Character2: 97; Level1: 28; Level2: 128; Attack1: 83; Attack2: 82;
     Sustain1: 29; Sustain2: 59; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 49; Character2: 97; Level1: 28; Level2: 128; Attack1: 65; Attack2: 146;
     Sustain1: 11; Sustain2: 59; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 49; Character2: 97; Level1: 28; Level2: 128; Attack1: 35; Attack2: 82;
     Sustain1: 29; Sustain2: 59; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 49; Character2: 97; Level1: 28; Level2: 128; Attack1: 65; Attack2: 146;
     Sustain1: 1; Sustain2: 59; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 49; Character2: 97; Level1: 28; Level2: 128; Attack1: 65; Attack2: 146;
     Sustain1: 11; Sustain2: 59; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 33; Character2: 33; Level1: 25; Level2: 128; Attack1: 67; Attack2: 133;
     Sustain1: 140; Sustain2: 47; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 132; Character2: 160; Level1: 83; Level2: 128; Attack1: 245; Attack2: 253;
     Sustain1: 51; Sustain2: 37; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 6; Character2: 129; Level1: 115; Level2: 3; Attack1: 246; Attack2: 242;
     Sustain1: 84; Sustain2: 179; Wave1: 0; Wave2: 0; Connection: 0),
    (Character1: 147; Character2: 145; Level1: 151; Level2: 128; Attack1: 170; Attack2: 172;
     Sustain1: 18; Sustain2: 33; Wave1: 2; Wave2: 0; Connection: 14),
    (Character1: 49; Character2: 97; Level1: 28; Level2: 128; Attack1: 81; Attack2: 84;
     Sustain1: 3; Sustain2: 103; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 225; Character2: 34; Level1: 136; Level2: 128; Attack1: 98; Attack2: 83;
     Sustain1: 41; Sustain2: 44; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 225; Character2: 34; Level1: 136; Level2: 131; Attack1: 100; Attack2: 83;
     Sustain1: 41; Sustain2: 44; Wave1: 0; Wave2: 0; Connection: 6),
    (Character1: 49; Character2: 49; Level1: 156; Level2: 128; Attack1: 241; Attack2: 247;
     Sustain1: 249; Sustain2: 230; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 0; Character2: 20; Level1: 2; Level2: 128; Attack1: 0; Attack2: 27;
     Sustain1: 240; Sustain2: 162; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 17; Character2: 49; Level1: 45; Level2: 0; Attack1: 200; Attack2: 245;
     Sustain1: 47; Sustain2: 245; Wave1: 0; Wave2: 0; Connection: 12),
    (Character1: 46; Character2: 2; Level1: 0; Level2: 0; Attack1: 255; Attack2: 246;
     Sustain1: 15; Sustain2: 74; Wave1: 0; Wave2: 0; Connection: 15),
    (Character1: 6; Character2: 196; Level1: 0; Level2: 0; Attack1: 255; Attack2: 248;
     Sustain1: 240; Sustain2: 181; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 199; Character2: 194; Level1: 79; Level2: 0; Attack1: 242; Attack2: 245;
     Sustain1: 96; Sustain2: 116; Wave1: 0; Wave2: 0; Connection: 8),
    (Character1: 225; Character2: 225; Level1: 14; Level2: 128; Attack1: 116; Attack2: 101;
     Sustain1: 130; Sustain2: 34; Wave1: 0; Wave2: 0; Connection: 2),
    (Character1: 50; Character2: 17; Level1: 68; Level2: 0; Attack1: 248; Attack2: 245;
     Sustain1: 255; Sustain2: 127; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 14; Character2: 14; Level1: 64; Level2: 0; Attack1: 209; Attack2: 242;
     Sustain1: 83; Sustain2: 127; Wave1: 0; Wave2: 3; Connection: 14),
    (Character1: 6; Character2: 0; Level1: 0; Level2: 0; Attack1: 240; Attack2: 245;
     Sustain1: 240; Sustain2: 182; Wave1: 0; Wave2: 1; Connection: 14),
    (Character1: 7; Character2: 0; Level1: 0; Level2: 0; Attack1: 240; Attack2: 92;
     Sustain1: 240; Sustain2: 220; Wave1: 0; Wave2: 0; Connection: 14),
    (Character1: 16; Character2: 1; Level1: 0; Level2: 0; Attack1: 117; Attack2: 245;
     Sustain1: 147; Sustain2: 130; Wave1: 1; Wave2: 1; Connection: 0));
  { the register offsets of the two operators of each voice }
  { GLOBAL: ISLE 2690:2884 snd_Operators }
  Operators: array[0..8, 0..1] of Byte = (
    (0, 3), (1, 4), (2, 5), (8, 11), (9, 12), (10, 13), (16, 19), (17, 20),
    (18, 21));
  { the instrument of each sound effect; there are 11 effects, and the rest of the table is zero (17 or 18 entries:
    the EXE can't tell, as the next constant starts at an even address) }
  { GLOBAL: ISLE 2690:2896 snd_EffectInstrument }
  EffectInstrument: array[0..17] of Byte = (22, 29, 12, 114, 65, 120, 9, 11, 118, 96, 121, 0, 0, 0, 0, 0, 0, 0);

var
  Unused1: Byte;    { never used }
  { the speaker tune: whether it never ends, else how many times it is still to be played }
  { GLOBAL: ISLE 2690:cd3b snd_Forever }
  Forever: Boolean;
  { GLOBAL: ISLE 2690:cd3c snd_Repeats }
  Repeats: Byte;
  { GLOBAL: ISLE 2690:cd3e snd_Tune }
  Tune: ^TTuneSteps;
  { GLOBAL: ISLE 2690:cd42 snd_NoteLeft }
  NoteLeft: Integer;
  { GLOBAL: ISLE 2690:cd44 snd_NoteDivisor }
  NoteDivisor: Word;
  { GLOBAL: ISLE 2690:cd46 snd_TuneLast }
  TuneLast: Word;
  { GLOBAL: ISLE 2690:cd48 snd_TunePos }
  TunePos: Word;
  Unused2: Word;    { never used }
  { GLOBAL: ISLE 2690:cd4c snd_Vibrato }
  Vibrato: Integer;
  { GLOBAL: ISLE 2690:cd4e snd_VibratoStep }
  VibratoStep: Integer;
  Unused3: Word;    { never used }
  { the time since the track started, in ticks; nothing reads it }
  { GLOBAL: ISLE 2690:cd52 snd_Clock }
  Clock: Integer;
  { not 0 while something plays; TIMER.ASM reads it }
  { GLOBAL: ISLE 2690:cd54 TickEnabled }
  TickEnabled: Integer;
  Unused4: Word;    { never used }
  { GLOBAL: ISLE 2690:cd58 snd_Device }
  Device: Byte;
  { GLOBAL: ISLE 2690:cd59 snd_Silent }
  Silent: Boolean;
  { GLOBAL: ISLE 2690:cd5a EffectsOn }
  EffectsOn: Boolean;
  { GLOBAL: ISLE 2690:cd5b snd_MusicOn }
  MusicOn: Boolean;
  { the speaker's sliding tone: Change is added to the divisor at each step, and Growth to Change }
  { GLOBAL: ISLE 2690:cd5c snd_SweepDivisor }
  SweepDivisor: Integer;
  { GLOBAL: ISLE 2690:cd5e snd_SweepSteps }
  SweepSteps: Integer;
  { GLOBAL: ISLE 2690:cd60 snd_SweepChange }
  SweepChange: Integer;
  { GLOBAL: ISLE 2690:cd62 snd_SweepGrowth }
  SweepGrowth: Integer;
  { set once and never read }
  { GLOBAL: ISLE 2690:cd64 snd_Unused }
  Unused: Byte;
  { GLOBAL: ISLE 2690:cd65 snd_Sweeping }
  Sweeping: Boolean;
  { GLOBAL: ISLE 2690:cd66 snd_AdLibPort }
  AdLibPort: Word;
  { GLOBAL: ISLE 2690:cd68 snd_Voices }
  Voices: array[0..8] of TVoice;
  { the volume of the music; 128 is full }
  { GLOBAL: ISLE 2690:cd96 snd_Master }
  Master: Integer;
  { GLOBAL: ISLE 2690:cd98 snd_Songs }
  Songs: array[0..1] of TSong;
  { timer ticks to the next call of MusicTick; TIMER.ASM counts it down }
  { GLOBAL: ISLE 2690:cda4 TickCount }
  TickCount: Integer;
  { GLOBAL: ISLE 2690:cda6 snd_TrackSeg }
  TrackSeg: Word;
  { GLOBAL: ISLE 2690:cda8 snd_TrackStart }
  TrackStart: Word;
  { GLOBAL: ISLE 2690:cdaa snd_TrackPos }
  TrackPos: Word;
  { GLOBAL: ISLE 2690:cdac snd_FadeIn }
  FadeIn: Boolean;
  { GLOBAL: ISLE 2690:cdad snd_FadeOut }
  FadeOut: Boolean;
  { GLOBAL: ISLE 2690:cdae snd_Repeat }
  RepeatSong: Boolean;
  { GLOBAL: ISLE 2690:cdb0 snd_Loaded }
  Loaded: array[0..1] of Boolean;
  { GLOBAL: ISLE 2690:cdb2 snd_Transpose }
  Transpose: Byte;
  { GLOBAL: ISLE 2690:cdb4 snd_Track }
  Track: Integer;

procedure SetInstrument(Voice, Instrument: Byte);
procedure SetVolume(Volume: Integer);
procedure ResetAdLib;
procedure PlayNote(Voice, Note, Volume: Word);
procedure PlayEffect(Effect: Byte; Volume: Integer);
procedure NoteOff(Voice: Word);
procedure SetTimerRate(Rate: Word);
procedure StartSweep(Divisor, Change, Growth, Steps: Integer);
procedure LoadSong(SongNo: Byte; FileName: string; Offset: LongInt);
procedure StopMusic;
procedure PlaySong(SongNo, TrackNo: Byte; Again, Fade: Boolean);
procedure PlayTrack(TrackNo: Integer; Force, Again: Boolean);
procedure ToggleMusic;
procedure InitSound;
procedure CloseSound;
procedure PlayTune(TuneNo: Integer);
procedure StopTune;

implementation

uses Dos, Crt;

{ TIMER.OBJ (src/TIMER.ASM). SetPit takes its divisor in AX; it and Int8Handler are not called from Pascal. }
{ FUNCTION: ISLE 22ef:128a SetPit }
procedure SetPit; external;
{ FUNCTION: ISLE 22ef:1299 TimerSetRate }
procedure TimerSetRate(Divisor: Word); external;
{ FUNCTION: ISLE 22ef:12be TimerInstall }
procedure TimerInstall; external;
{ FUNCTION: ISLE 22ef:1302 TimerRemove }
procedure TimerRemove; external;
{ FUNCTION: ISLE 22ef:1315 Int8Handler }
procedure Int8Handler; external;
{$L TIMER.OBJ}

{ Closes the speaker's gate. }
{ FUNCTION: ISLE 22ef:0000 snd_SpeakerOff }
procedure SpeakerOff;
begin
  Port[$61] := Port[$61] and $FE;
end;

{ Connects the speaker to timer channel 2. }
{ FUNCTION: ISLE 22ef:000b snd_SpeakerOn }
procedure SpeakerOn;
begin
  Port[$61] := Port[$61] or 3;
end;

{ Sets the pitch of the speaker. }
{ FUNCTION: ISLE 22ef:0016 snd_SetSpeakerDivisor }
procedure SetSpeakerDivisor(Divisor: Word);
begin
  asm cli end;
  Port[$43] := $B6;
  Port[$42] := Lo(Divisor);
  Port[$42] := Hi(Divisor);
  asm sti end;
end;

{ Starts a speaker tune of Count notes, to be played Times times; 0 is for ever. }
{ FUNCTION: ISLE 22ef:002d snd_StartSpeakerTune }
procedure StartSpeakerTune(Notes: Pointer; Count: Word; Times: Byte);
begin
  Tune := Notes;
  TuneLast := Count - 1;
  TunePos := 0;

  if Times = 0 then
    Forever := True
  else
  begin
    Forever := False;
    Repeats := Times;
  end;

  NoteLeft := 1;
  Sweeping := False;
  Vibrato := 1;
  VibratoStep := 1;
  TickEnabled := 1;
end;

{ Stops the speaker, tune or tone. }
{ FUNCTION: ISLE 22ef:0082 snd_StopSpeaker }
procedure StopSpeaker;
begin
  TickEnabled := 0;
  asm cli end;
  Port[$61] := Port[$61] and $FE;
  asm sti end;
end;

{ Writes an AdLib register. The runs of port reads are the delays the card needs. AX and DX come back swapped. }
{ FUNCTION: ISLE 22ef:0094 snd_WriteAdLib }
procedure WriteAdLib(Reg, Value: Word);
begin
  inline(
    $50/                                    { push ax }
    $52/                                    { push dx }
    $8B/$16/AdLibPort/                      { mov  dx,AdLibPort }
    $8B/$46/<Reg/                           { mov  ax,Reg }
    $EE/                                    { out  dx,al }
    $EC/$EC/$EC/$EC/$EC/$EC/                { in   al,dx  (6 times) }
    $42/                                    { inc  dx }
    $8B/$46/<Value/                         { mov  ax,Value }
    $EE/                                    { out  dx,al }
    $4A/                                    { dec  dx }
    $0A/$EC/                                { a stray 0Ah makes the first IN an OR CH,AH }
    $EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/    { in al,dx  (39 times) }
    $EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/
    $EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/$EC/
    $58/                                    { pop  ax }
    $5A);                                   { pop  dx }
end;

{ Gives a voice an instrument. Voice $FF is voice 8, the one of the effects; 8 itself is refused on the AdLib, so that
  a song can't take it. }
{ FUNCTION: ISLE 22ef:00dc snd_SetInstrument }
procedure SetInstrument(Voice, Instrument: Byte);
var
  Op1, Op2: Byte;
begin
  if (Voice = 8) and (Device = DEVICE_ADLIB) then
    Exit;

  if Voice = $FF then
    Voice := 8;

  Op1 := Operators[Voice, 0];
  Op2 := Operators[Voice, 1];

  asm
        { registers 20h, 40h, 60h, 80h and E0h of both operators, then C0h of the voice }
        mov     si,OFFSET Instruments
        mov     al,Instrument
        xor     ah,ah
        mov     dx,11
        mul     dx
        add     si,ax
        mov     bl,Op1
        mov     bh,Op2
        xor     ah,ah
        cld
        mov     al,bl
        add     al,20h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,bh
        add     al,20h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,bl
        add     al,40h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,bh
        add     al,40h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,bl
        add     al,60h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,bh
        add     al,60h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,bl
        add     al,80h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,bh
        add     al,80h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,bl
        add     al,0E0h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,bh
        add     al,0E0h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
        mov     al,Voice
        add     al,0C0h
        push    ax
        lodsb
        push    ax
        call    WriteAdLib
  end;

  with Voices[Voice] do
  begin
    Level1 := Instruments[Instrument].Level1;
    Level2 := Instruments[Instrument].Level2;
    Connection := Instruments[Instrument].Connection;
    KeyReg := 0;
    Volume := $FF;
  end;
end;

{ Writes the level of a voice: its instrument's, scaled by the voice's volume and the music's. The first operator is
  heard, and so scaled, only when the connection bit is set. }
{ FUNCTION: ISLE 22ef:0216 snd_ApplyVolume }
procedure ApplyVolume(Voice: Byte);
var
  Op1, Op2, Level: Byte;
begin
  Op1 := Operators[Voice, 0];
  Op2 := Operators[Voice, 1];

  with Voices[Voice] do
  begin
    Level := 63 - ((63 - (Level2 and $3F)) * Volume div 128) * Master div 128;
    Level := (Level2 and $C0) or Level;
    WriteAdLib($40 + Op2, Level);

    Level := 63 - ((63 - (Level1 and $3F)) * Volume div 128) * Master div 128;
    Level := (Level1 and $C0) or Level;

    if Connection and 1 = 1 then
      WriteAdLib($40 + Op1, Level);
  end;
end;

{ Sets the volume of the music. }
{ FUNCTION: ISLE 22ef:0316 snd_SetVolume }
procedure SetVolume(Volume: Integer);
var
  Voice: Byte;
begin
  if not MusicOn then
    Volume := 0;

  Master := Volume;

  if Device <> DEVICE_SPEAKER then
    for Voice := 0 to 7 do
      ApplyVolume(Voice);
end;

{ Clears the AdLib card and lets it use its other wave forms. }
{ FUNCTION: ISLE 22ef:0351 snd_ResetAdLib }
procedure ResetAdLib;
var
  Reg: Word;
begin
  AdLibPort := $388;

  for Reg := 1 to $F5 do
    WriteAdLib(Reg, 0);

  WriteAdLib(4, 6);
  WriteAdLib(1, $20);
  Master := 128;
end;

{ Starts a note on a voice. }
{ FUNCTION: ISLE 22ef:0397 snd_NoteOn }
procedure NoteOn(Voice, Note: Word);
var
  Freq: Word;
  Key, Octave: Byte;
begin
  Freq := NoteFreq[Note mod 12];
  Octave := Note div 12;
  WriteAdLib($A0 + Voice, Lo(Freq));
  Key := Hi(Freq) + Octave shl 2;
  WriteAdLib($B0 + Voice, Key);
  Voices[Voice].KeyReg := Key;
end;

{ Plays a note of the music. }
{ FUNCTION: ISLE 22ef:040e snd_PlayNote }
procedure PlayNote(Voice, Note, Volume: Word);
begin
  if not MusicOn then
    Exit;

  if (Device <> DEVICE_SPEAKER) and (Voice < 8) then
  begin
    if Voices[Voice].Volume <> Volume then
    begin
      Voices[Voice].Volume := Volume;
      ApplyVolume(Voice);
    end;

    NoteOn(Voice, Note);
  end;
end;

{ Plays a note on the voice of the effects. The volume of the music has no part in it. }
{ FUNCTION: ISLE 22ef:0463 snd_PlayEffectNote }
procedure PlayEffectNote(Note, Volume: Byte);
var
  Level, Op1, Op2: Byte;
begin
  Op1 := Operators[8, 0];
  Op2 := Operators[8, 1];

  Level := 63 - (63 - (Voices[8].Level2 and $3F)) * Volume div 128;
  Level := (Voices[8].Level2 and $C0) or Level;
  WriteAdLib($40 + Op2, Level);

  Level := 63 - (63 - (Voices[8].Level1 and $3F)) * Volume div 128;
  Level := (Voices[8].Level1 and $C0) or Level;

  if Voices[8].Connection and 1 = 1 then
    WriteAdLib($40 + Op1, Level);

  NoteOn(8, Note);
end;

{ Ends the note of the effects' voice. }
{ FUNCTION: ISLE 22ef:0515 snd_EffectOff }
procedure EffectOff;
begin
  WriteAdLib($B8, Voices[8].KeyReg and $1F);
end;

{ Plays a sound effect. The speaker has no volume, so there an effect of 80 or less is not played at all. Device 1
  doesn't exist. }
{ FUNCTION: ISLE 22ef:0529 snd_PlayEffect }
procedure PlayEffect(Effect: Byte; Volume: Integer);
begin
  case Device of
    DEVICE_ADLIB, 1:
      begin
        EffectOff;
        SetInstrument($FF, EffectInstrument[Effect]);

        case Effect of
          0: PlayEffectNote(20, Volume);
          1: PlayEffectNote(20, Volume);
          2: PlayEffectNote(20, Volume);
          3: PlayEffectNote(20, Volume);
          4: PlayEffectNote(20, Volume);
          5: PlayEffectNote(20, Volume);
          6: PlayEffectNote(20, Volume);
          7: PlayEffectNote(20, Volume);
          8: PlayEffectNote(20, Volume);
          9: PlayEffectNote(20, Volume);
          10: PlayEffectNote(20, Volume);
        end;
      end;
    DEVICE_SPEAKER:
      if Volume > 80 then
        case Effect of
          0: StartSweep(4000, 160, 0, 6);
          1: StartSweep(4000, 10, -4, 30);
          2, 3: StartSweep(8000, 350, 0, 6);
          4: StartSweep(8000, 175, 1, 12);
          5: StartSweep(8000, 350, 0, 6);
          6: StartSweep(8000, 175, 1, 12);
          7, 8: StartSweep(3000, 10, 4, 15);
          9, 10: StartSweep(8000, 350, 4, 12);
        end;
  end;
end;

{ Ends the note of a voice of the music. }
{ FUNCTION: ISLE 22ef:06f7 snd_NoteOff }
procedure NoteOff(Voice: Word);
begin
  if (Device <> DEVICE_SPEAKER) and (Voice < 8) then
    WriteAdLib($B0 + Voice, Voices[Voice].KeyReg and $1F);
end;

{ Sets the rate of the timer interrupt, in Hz. }
{ FUNCTION: ISLE 22ef:0729 snd_SetTimerRate }
procedure SetTimerRate(Rate: Word);
begin
  TimerSetRate(Round(1193180 / Rate));
end;

{ Starts a sliding tone on the speaker. }
{ FUNCTION: ISLE 22ef:0757 snd_StartSweep }
procedure StartSweep(Divisor, Change, Growth, Steps: Integer);
begin
  TickEnabled := 0;
  SpeakerOff;
  SweepDivisor := Divisor;
  SweepChange := Change;
  SweepGrowth := Growth;
  SweepSteps := Steps;
  SpeakerOn;
  TickCount := 1;
  SetTimerRate(150);
  Sweeping := True;
  TickEnabled := 1;
end;

{ One step of what is playing. The timer interrupt calls it, and takes from AX the ticks to the next call: each path
  ends with assembler that leaves them there. Nothing sets FadeOut, so the music never fades out. }
{ FUNCTION: ISLE 22ef:079a MusicTick }
procedure MusicTick;
begin
  if Device = DEVICE_SPEAKER then
  begin
    if Sweeping then
    begin
      Inc(Clock);
      Inc(SweepDivisor, SweepChange);
      Inc(SweepChange, SweepGrowth);
      SetSpeakerDivisor(SweepDivisor);
      Dec(SweepSteps);

      if SweepSteps = 0 then
      begin
        TickEnabled := 0;
        SpeakerOff;
        TimerSetRate(0);
      end;

      asm
        mov     ax,2
      end;
    end
    else
    begin
      if TickEnabled = 1 then
      begin
        Dec(NoteLeft);

        if NoteLeft = 0 then
        begin
          if TunePos > TuneLast then
          begin
            Dec(Repeats);

            if Forever or (Repeats > 0) then
              TunePos := 0
            else
            begin
              TickEnabled := 0;
              Port[$61] := Port[$61] and $FE;
            end;
          end;

          if TickEnabled = 1 then
          begin
            NoteLeft := Tune^[TunePos].Len * 3 + 1;
            asm cli end;
            Port[$43] := $B6;
            NoteDivisor := Tune^[TunePos].Divisor;

            if NoteDivisor <> 0 then
            begin
              Port[$42] := Lo(NoteDivisor);
              Port[$42] := Hi(NoteDivisor);
              Port[$61] := Port[$61] or 3;
            end
            else
              Port[$61] := Port[$61] and $FE;

            Inc(TunePos);
          end;

          asm sti end;
        end
        else if NoteDivisor <> 0 then
        begin
          { the pitch wavers while the note lasts }
          Port[$42] := Lo(NoteDivisor + Vibrato);
          Port[$42] := Hi(NoteDivisor + Vibrato);
          Port[$61] := Port[$61] or 3;
          Inc(Vibrato, VibratoStep * 5);

          if (Vibrato > 40) or (Vibrato < -20) then
            VibratoStep := -VibratoStep;
        end;
      end;

      asm
        mov     ax,2
      end;
    end;
  end
  else
  begin
    if Master = 50 then
      FadeOut := False;

    if FadeOut then
      SetVolume(Master - 1);

    if FadeIn then
      if Master < 128 then
        SetVolume(Master + 1)
      else
        FadeIn := False;

    asm
        { an event: +0 ticks since the one before (word), +2 command and voice, +3 and +4 its data }
        mov     ax,TrackSeg
        mov     es,ax
        mov     si,TrackPos
        mov     al,es:[si+2]
        mov     bl,al
        and     bl,0Fh
        and     al,0F0h
        xor     ah,ah
        push    si
        push    es
        cmp     al,0
        jnz     @NotNote
        mov     al,bl
        push    ax
        mov     al,es:[si+3]
        add     al,Transpose
        push    ax
        mov     al,es:[si+4]
        push    ax
        call    PlayNote
        jmp     @Next
@NotNote:
        cmp     al,10h
        jnz     @NotOff
        mov     al,bl
        push    ax
        call    NoteOff
        jmp     @Next
@NotOff:
        cmp     al,20h
        jnz     @NotInstrument
        mov     al,bl
        push    ax
        mov     al,es:[si+3]
        push    ax
        call    SetInstrument
        jmp     @Next
@NotInstrument:
        cmp     al,30h                          { the end of the track }
        jnz     @Next
        pop     es
        pop     si
        cmp     RepeatSong,0
        jz      @Stop
        mov     si,TrackStart
        mov     TrackPos,si
        mov     ax,es:[si]
        jmp     @Exit
@Stop:
        xor     ax,ax
        mov     TickEnabled,ax
        mov     ax,0FFFh
        jmp     @Exit
@Next:
        pop     es
        pop     si
        add     si,5
        mov     ax,es:[si]
        add     Clock,ax
        mov     TrackPos,si
@Exit:
    end;
  end;
end;

{ Loads a song, all its tracks, from a place in a file, instead of the one the slot SongNo held. }
{ FUNCTION: ISLE 22ef:09b1 snd_LoadSong }
procedure LoadSong(SongNo: Byte; FileName: string; Offset: LongInt);
var
  F: file;
  I, Size: Word;
begin
  if Device = DEVICE_SPEAKER then
    Exit;

  with Songs[SongNo] do
  begin
    if Loaded[SongNo] then
    begin
      for I := 1 to Count do
        with Tracks^[I - 1] do
          FreeMem(Data, Len);

      FreeMem(Tracks, Count * SizeOf(TTrack));
    end;

    Assign(F, FileName);
    Reset(F, 1);
    Seek(F, Offset);

    { the file has the count as a byte }
    Count := 0;
    BlockRead(F, Count, 1);
    GetMem(Tracks, Count * SizeOf(TTrack));

    for I := 1 to Count do
      with Tracks^[I - 1] do
      begin
        BlockRead(F, Size, 2);
        GetMem(Data, Size);
        Len := Size;
        BlockRead(F, Data^, Size);
      end;

    Loaded[SongNo] := True;
    Close(F);
  end;
end;

{ Stops the music on the AdLib. }
{ FUNCTION: ISLE 22ef:0bd8 snd_StopMusic }
procedure StopMusic;
var
  I: Byte;
begin
  if Device = DEVICE_ADLIB then
  begin
    SetVolume(0);
    TickEnabled := 0;

    for I := 0 to 8 do
      NoteOff(I);

    { the quickest release for all operators }
    for I := $80 to $95 do
      WriteAdLib(I, 15);

    TimerSetRate(0);
  end;
end;

{ Starts a track of a loaded song on the AdLib. }
{ FUNCTION: ISLE 22ef:0c30 snd_PlaySong }
procedure PlaySong(SongNo, TrackNo: Byte; Again, Fade: Boolean);
begin
  if Device = DEVICE_SPEAKER then
    Exit;

  with Songs[SongNo] do
  begin
    StopMusic;
    TrackSeg := Seg(Tracks^[TrackNo].Data^);
    TrackStart := Ofs(Tracks^[TrackNo].Data^);
    TrackPos := TrackStart;
    TickCount := 1;
    Transpose := 0;
    RepeatSong := Again;
    Clock := 0;

    if Fade then
    begin
      SetVolume(51);
      FadeIn := True;
    end
    else
    begin
      FadeIn := False;
      SetVolume(128);
    end;

    FadeOut := False;
    SetTimerRate(96);
    TickEnabled := 1;
  end;
end;

{ Changes the music to a track of song 0. The track that is on already goes on, unless Force is set. }
{ FUNCTION: ISLE 22ef:0cee snd_PlayTrack }
procedure PlayTrack(TrackNo: Integer; Force, Again: Boolean);
begin
  if (TrackNo <> Track) or Force then
  begin
    if MusicOn then
      PlaySong(0, TrackNo, Again, False);

    Track := TrackNo;
  end;
end;

{ Switches the music on or off. }
{ FUNCTION: ISLE 22ef:0d23 snd_ToggleMusic }
procedure ToggleMusic;
begin
  MusicOn := not MusicOn;

  if Device <> DEVICE_SPEAKER then
    if MusicOn then
      PlayTrack(Track, True, False)
    else
      StopMusic;
end;

{ Prepares the device and takes over the timer interrupt. For the speaker it doesn't set MusicOn, which PlayTune
  tests, so whether there are tunes depends on what the memory held. }
{ FUNCTION: ISLE 22ef:0d57 snd_Init }
procedure InitSound;
var
  Unused: array[1..6] of Byte;    { never used }
begin
  if Device <> DEVICE_SPEAKER then
  begin
    ResetAdLib;
    TickEnabled := 0;
    TickCount := 400;
    RepeatSong := False;
    Transpose := 0;
    TimerInstall;
    Loaded[0] := False;
    Loaded[1] := False;
    MusicOn := True;
    EffectsOn := True;
    Track := -1;
  end
  else
  begin
    Sound.Unused := 0;
    TickEnabled := 0;
    TickCount := 400;
    Sweeping := True;
    TimerInstall;
    TimerSetRate(0);
  end;
end;

{ Gives the timer interrupt back and silences the device. }
{ FUNCTION: ISLE 22ef:0dbe snd_Close }
procedure CloseSound;
begin
  if Device = DEVICE_ADLIB then
  begin
    TimerRemove;
    StopMusic;
    ResetAdLib;
  end
  else if Device = DEVICE_SPEAKER then
  begin
    TimerSetRate(0);
    TickEnabled := 0;
    TimerRemove;
    SpeakerOff;
  end;
end;

{ Starts a tune on the speaker: 1 goes on for ever, 2 and 3 are played eight times. }
{ FUNCTION: ISLE 22ef:0def snd_PlayTune }
procedure PlayTune(TuneNo: Integer);
begin
  if (Device <> DEVICE_SPEAKER) or not MusicOn or Silent then
    Exit;

  SetTimerRate(300);

  case TuneNo of
    1: StartSpeakerTune(@Tune1, SizeOf(Tune1) div SizeOf(TTuneStep), 0);
    2: StartSpeakerTune(@Tune2, SizeOf(Tune2) div SizeOf(TTuneStep), 8);
    3: StartSpeakerTune(@Tune3, SizeOf(Tune3) div SizeOf(TTuneStep), 8);
  end;
end;

{ Stops the tune on the speaker. }
{ FUNCTION: ISLE 22ef:0e58 snd_StopTune }
procedure StopTune;
begin
  if Silent or (Device <> DEVICE_SPEAKER) then
    Exit;

  StopSpeaker;
end;

end.
