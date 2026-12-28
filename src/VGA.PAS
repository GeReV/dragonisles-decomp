unit Vga;
{ Dragon Isles' graphics unit: segment 1d56. The VGA in 320x240 with 256 colours, unchained ("Mode X"): a byte of
  video memory is four pixels, one in each plane. Two pages of $4B00 bytes are shown in turn; behind them, from
  $9600, lie the tiles of the map. The unit draws the map, sprites and rectangles, and sets the palette. }
{$S+}
interface

const
  { CRTC registers: the number in the low byte, the value in the high one }
  { GLOBAL: ISLE 2690:009e vga_CrtcMode }
  CrtcMode: array[0..9] of Word = ($0D06, $3E07, $4109, $EA10, $AC11, $DF12, $0014, $E715, $0616, $E317);
  { cells from the end of a column of the view to the top of the next; see SetMapSkip }
  { GLOBAL: ISLE 2690:00b2 vga_MapSkip }
  MapSkip: Integer = 0;
  { four shades of red, green and blue each, from light to dark; 4 to 10 are the steps in which text fades }
  { GLOBAL: ISLE 2690:00b4 vga_ColourSchemes }
  ColourSchemes: array[0..11, 0..3, 0..2] of Byte = (
    ((63, 32, 32), (63, 0, 0), (50, 0, 0), (40, 0, 0)),
    ((32, 32, 63), (0, 0, 63), (0, 0, 50), (0, 0, 40)),
    ((63, 63, 32), (63, 63, 0), (50, 50, 0), (0, 0, 0)),
    ((0, 42, 63), (0, 42, 63), (0, 42, 63), (0, 42, 63)),
    ((8, 41, 59), (8, 37, 56), (6, 37, 56), (5, 37, 56)),
    ((16, 40, 55), (16, 32, 48), (12, 32, 48), (10, 32, 48)),
    ((24, 38, 51), (24, 26, 40), (18, 26, 40), (15, 26, 40)),
    ((32, 37, 47), (32, 21, 32), (25, 21, 32), (20, 21, 32)),
    ((40, 36, 43), (40, 15, 24), (31, 15, 24), (25, 15, 24)),
    ((48, 35, 39), (48, 10, 16), (38, 10, 16), (30, 10, 16)),
    ((56, 34, 35), (56, 5, 8), (44, 5, 8), (35, 5, 8)),
    ((63, 63, 48), (63, 63, 0), (63, 32, 0), (48, 0, 0)));
  { GLOBAL: ISLE 2690:0144 vga_CubeLevels }
  CubeLevels: array[0..5] of Byte = (0, 15, 27, 39, 51, 63);

var
  { GLOBAL: ISLE 2690:2bbc vga_DrawPageNo }
  DrawPageNo: Byte;
  { GLOBAL: ISLE 2690:2bbd vga_ShownPageNo }
  ShownPageNo: Byte;
  { where the draw page starts in video memory }
  { GLOBAL: ISLE 2690:2bbe vga_DrawOfs }
  DrawOfs: Word;

procedure InitModeX;
procedure TextMode;
procedure ShowPage(Page: Byte);
procedure SetDrawPage(Page: Byte);
procedure SetMapSkip;
procedure DrawMap;
procedure CopyRect(SrcPage, DstPage: Byte; Col, Y: Integer; Width, Height: Byte);
procedure CopyPage(SrcPage, DstPage: Byte);
procedure DrawSpriteClipped(X, Y: Integer; Width, Height, CutTop, CutBottom, CutLeft, CutRight: Byte;
  Pixels: Pointer);
procedure DrawSpriteMirrored(X, Y: Integer; Width, Height, CutTop, CutBottom, CutLeft, CutRight: Byte;
  Pixels: Pointer);
procedure DrawSprite(X: Word; Y: Integer; Width, Height: Byte; Pixels: Pointer);
procedure DrawSpriteFlipped(X, Y: Integer; Width, Height: Byte; Pixels: Pointer);
procedure FillRect(X1, Y1, X2, Y2: Integer; Colour: Byte);
procedure DrawRect(X1, Y1, X2, Y2: Integer; Colour: Byte);
procedure ClearPages(Colour: Byte);
procedure SetColour(Index, Red, Green, Blue: Byte);
procedure PutPixel(X, Y: Integer; Colour: Byte);
procedure SetColourScheme(Scheme: Byte);
procedure SetGamePalette;
procedure SetScreenPalette;
procedure LoadTile(var Pixels: Byte; TileNo: Byte);

implementation

uses Engine;

type
  { one 16x16 tile, split by plane }
  TTile = array[0..3, 0..63] of Byte;

{ FUNCTION: ISLE 1d56:0000 vga_InitModeX }
procedure InitModeX;
{ Sets 320x240 in 256 colours, unchained: from the BIOS mode 13h, by the clock and the CRTC registers. }
begin
  asm
      mov ax,$13
      int $10
      mov dx,$3C4
      mov ax,$604
      out dx,ax
      mov ax,$100
      out dx,ax
      mov dx,$3C2
      mov al,$E3
      out dx,al
      mov dx,$3C4
      mov ax,$300
      out dx,ax
      mov dx,$3D4
      mov al,$11
      out dx,al
      inc dx
      in al,dx
      and al,$7F
      out dx,al
      dec dx
      cld
      mov si,offset CrtcMode
      mov cx,10
    @Next:
      lodsw
      out dx,ax
      loop @Next
      mov dx,$3C4
      mov ax,$F02
      out dx,ax
  end;

  DrawOfs := 0;
  DrawPageNo := 0;
  ShownPageNo := 0;
end;

{ FUNCTION: ISLE 1d56:0056 vga_TextMode }
procedure TextMode;
{ Goes back to the 80x25 text mode. }
begin
  asm
      mov ax,3
      int $10
  end;
end;

{ FUNCTION: ISLE 1d56:0067 vga_ShowPage }
procedure ShowPage(Page: Byte);
{ Puts a page on the screen. A page is $4B00 bytes, so the low byte of its address is always 0. }
var
  StartHigh: Byte;
begin
  StartHigh := Page * 75;
  ShownPageNo := Page;

  asm
      mov dx,$3D4
      mov ax,$D
      out dx,ax
      mov al,$C
      mov ah,StartHigh
      out dx,ax
  end;
end;

{ FUNCTION: ISLE 1d56:009b vga_SetDrawPage }
procedure SetDrawPage(Page: Byte);
{ Chooses the page that the drawing routines write to. }
var
  StartHigh: Byte;
begin
  StartHigh := Page * 75;
  DrawPageNo := Page;

  asm
      xor ax,ax
      mov ah,StartHigh
      mov DrawOfs,ax
  end;
end;

{ FUNCTION: ISLE 1d56:00ca vga_SetMapSkip }
procedure SetMapSkip;
{ The map is stored by columns and the view is 12 tiles high: this is the step from the end of one column of the view
  to the top of the next. }
begin
  MapSkip := MapHeight - 12;
end;

{ FUNCTION: ISLE 1d56:00df vga_DrawMap }
procedure DrawMap;
{ Draws the view of the map: 20 tiles wide and 192 lines high, its left edge at ViewX (in half tiles) and its top at
  ViewY (in pixels). The tiles lie in video memory at $9600, 64 bytes each, and are copied through the latches, four
  pixels to a byte.

  The copy of a tile is unrolled, and every line of it is padded with NOPs to the same code size (28 bytes, or 14 for
  half a tile), so that a jump to line * size starts in the middle of the tile. The top tile of a column runs down
  from its first visible line; the bottom one runs up from its last visible line. }
var
  Dest, Cell, TopWhole, TopHalf, BottomWhole, BottomHalf: Word;
  Columns, Tiles: Byte;
begin
  { write mode 1: copy the latches }
  Port[$3CE] := 5;
  Port[$3CF] := (Port[$3CF] or 1) and $FD;

  asm
      mov dx,$3C4
      mov ax,$F02
      out dx,ax
      mov bx,MapHeight
      mov ax,ViewX
      shr ax,1
      mul bx
      mov bx,ViewY
      mov cl,4
      shr bx,cl
      add ax,bx
      mov Cell,ax
      mov ax,ViewY
      and ax,$F
      mov cx,ax
      mov bx,28
      mul bx
      mov TopWhole,ax
      shr ax,1
      mov TopHalf,ax
      mov ax,cx
      neg ax
      and ax,$F
      mul bx
      mov BottomWhole,ax
      mov ax,cx
      neg ax
      and ax,$F
      shr bx,1
      mul bx
      mov BottomHalf,ax
      mov ax,cx
      mov bx,80
      mul bx
      neg ax
      mov Dest,ax
      mov ax,DrawOfs
      add Dest,ax
      mov Columns,20
      mov dx,MapSkip
      mov ax,ViewX
      shr ax,1
      jc @LeftHalf
      jmp @Column
    @LeftHalf:
      mov Tiles,12
      mov bx,offset Map
      add bx,Cell
      mov al,[bx]
      mov cl,6
      mov ah,0
      shl ax,cl
      add ax,$9600
      mov si,ax
      mov di,Dest
      mov bx,TopHalf
      add bx,offset @LeftRows
      push ds
      mov ax,$A000
      mov ds,ax
      jmp bx
    @LeftNext:
      push ds
      mov ax,$A000
      mov ds,ax
    @LeftRows:
      mov al,[si+2]; mov [di],al; mov al,[si+3]; mov [di+1],al
      nop; nop; nop
      mov al,[si+6]; mov [di+$50],al; mov al,[si+7]; mov [di+$51],al
      nop; nop
      mov al,[si+$A]; mov [di+$A0],al; mov al,[si+$B]; mov [di+$A1],al
      mov al,[si+$E]; mov [di+$F0],al; mov al,[si+$F]; mov [di+$F1],al
      mov al,[si+$12]; mov [di+$140],al; mov al,[si+$13]; mov [di+$141],al
      mov al,[si+$16]; mov [di+$190],al; mov al,[si+$17]; mov [di+$191],al
      mov al,[si+$1A]; mov [di+$1E0],al; mov al,[si+$1B]; mov [di+$1E1],al
      mov al,[si+$1E]; mov [di+$230],al; mov al,[si+$1F]; mov [di+$231],al
      mov al,[si+$22]; mov [di+$280],al; mov al,[si+$23]; mov [di+$281],al
      mov al,[si+$26]; mov [di+$2D0],al; mov al,[si+$27]; mov [di+$2D1],al
      mov al,[si+$2A]; mov [di+$320],al; mov al,[si+$2B]; mov [di+$321],al
      mov al,[si+$2E]; mov [di+$370],al; mov al,[si+$2F]; mov [di+$371],al
      mov al,[si+$32]; mov [di+$3C0],al; mov al,[si+$33]; mov [di+$3C1],al
      mov al,[si+$36]; mov [di+$410],al; mov al,[si+$37]; mov [di+$411],al
      mov al,[si+$3A]; mov [di+$460],al; mov al,[si+$3B]; mov [di+$461],al
      mov al,[si+$3E]; mov [di+$4B0],al; mov al,[si+$3F]; mov [di+$4B1],al
      pop ds
      add di,$500
      inc Cell
      mov bx,offset Map
      add bx,Cell
      mov al,[bx]
      xor ah,ah
      shl ax,cl
      add ax,$9600
      mov si,ax
      dec Tiles
      jz @LeftBottom
      jmp @LeftNext
    @LeftBottom:
      mov bx,BottomHalf
      or bx,bx
      jnz @LeftJump
      jmp @LeftDone
    @LeftJump:
      add bx,offset @LeftUp
      push ds
      mov ax,$A000
      mov ds,ax
      jmp bx
    @LeftUp:
      mov al,[si+$3E]; mov [di+$4B0],al; mov al,[si+$3F]; mov [di+$4B1],al
      mov al,[si+$3A]; mov [di+$460],al; mov al,[si+$3B]; mov [di+$461],al
      mov al,[si+$36]; mov [di+$410],al; mov al,[si+$37]; mov [di+$411],al
      mov al,[si+$32]; mov [di+$3C0],al; mov al,[si+$33]; mov [di+$3C1],al
      mov al,[si+$2E]; mov [di+$370],al; mov al,[si+$2F]; mov [di+$371],al
      mov al,[si+$2A]; mov [di+$320],al; mov al,[si+$2B]; mov [di+$321],al
      mov al,[si+$26]; mov [di+$2D0],al; mov al,[si+$27]; mov [di+$2D1],al
      mov al,[si+$22]; mov [di+$280],al; mov al,[si+$23]; mov [di+$281],al
      mov al,[si+$1E]; mov [di+$230],al; mov al,[si+$1F]; mov [di+$231],al
      mov al,[si+$1A]; mov [di+$1E0],al; mov al,[si+$1B]; mov [di+$1E1],al
      mov al,[si+$16]; mov [di+$190],al; mov al,[si+$17]; mov [di+$191],al
      mov al,[si+$12]; mov [di+$140],al; mov al,[si+$13]; mov [di+$141],al
      mov al,[si+$E]; mov [di+$F0],al; mov al,[si+$F]; mov [di+$F1],al
      mov al,[si+$A]; mov [di+$A0],al; mov al,[si+$B]; mov [di+$A1],al
      mov al,[si+6]; mov [di+$50],al; mov al,[si+7]; mov [di+$51],al
      nop; nop
      mov al,[si+2]; mov [di],al; mov al,[si+3]; mov [di+1],al
      nop; nop; nop; nop
      pop ds
    @LeftDone:
      add Dest,2
      add Cell,dx
      dec Columns
    @Column:
      mov Tiles,12
      mov bx,offset Map
      add bx,Cell
      mov al,[bx]
      mov cl,6
      mov ah,0
      shl ax,cl
      add ax,$9600
      mov si,ax
      mov di,Dest
      mov bx,TopWhole
      add bx,offset @Rows
      push ds
      mov ax,$A000
      mov ds,ax
      jmp bx
    @Next:
      push ds
      mov ax,$A000
      mov ds,ax
    @Rows:
      mov al,[si]; mov [di],al; mov al,[si+1]; mov [di+1],al
      mov al,[si+2]; mov [di+2],al; mov al,[si+3]; mov [di+3],al
      nop; nop; nop; nop; nop; nop
      mov al,[si+4]; mov [di+$50],al; mov al,[si+5]; mov [di+$51],al
      mov al,[si+6]; mov [di+$52],al; mov al,[si+7]; mov [di+$53],al
      nop; nop; nop; nop
      mov al,[si+8]; mov [di+$A0],al; mov al,[si+9]; mov [di+$A1],al
      mov al,[si+$A]; mov [di+$A2],al; mov al,[si+$B]; mov [di+$A3],al
      mov al,[si+$C]; mov [di+$F0],al; mov al,[si+$D]; mov [di+$F1],al
      mov al,[si+$E]; mov [di+$F2],al; mov al,[si+$F]; mov [di+$F3],al
      mov al,[si+$10]; mov [di+$140],al; mov al,[si+$11]; mov [di+$141],al
      mov al,[si+$12]; mov [di+$142],al; mov al,[si+$13]; mov [di+$143],al
      mov al,[si+$14]; mov [di+$190],al; mov al,[si+$15]; mov [di+$191],al
      mov al,[si+$16]; mov [di+$192],al; mov al,[si+$17]; mov [di+$193],al
      mov al,[si+$18]; mov [di+$1E0],al; mov al,[si+$19]; mov [di+$1E1],al
      mov al,[si+$1A]; mov [di+$1E2],al; mov al,[si+$1B]; mov [di+$1E3],al
      mov al,[si+$1C]; mov [di+$230],al; mov al,[si+$1D]; mov [di+$231],al
      mov al,[si+$1E]; mov [di+$232],al; mov al,[si+$1F]; mov [di+$233],al
      mov al,[si+$20]; mov [di+$280],al; mov al,[si+$21]; mov [di+$281],al
      mov al,[si+$22]; mov [di+$282],al; mov al,[si+$23]; mov [di+$283],al
      mov al,[si+$24]; mov [di+$2D0],al; mov al,[si+$25]; mov [di+$2D1],al
      mov al,[si+$26]; mov [di+$2D2],al; mov al,[si+$27]; mov [di+$2D3],al
      mov al,[si+$28]; mov [di+$320],al; mov al,[si+$29]; mov [di+$321],al
      mov al,[si+$2A]; mov [di+$322],al; mov al,[si+$2B]; mov [di+$323],al
      mov al,[si+$2C]; mov [di+$370],al; mov al,[si+$2D]; mov [di+$371],al
      mov al,[si+$2E]; mov [di+$372],al; mov al,[si+$2F]; mov [di+$373],al
      mov al,[si+$30]; mov [di+$3C0],al; mov al,[si+$31]; mov [di+$3C1],al
      mov al,[si+$32]; mov [di+$3C2],al; mov al,[si+$33]; mov [di+$3C3],al
      mov al,[si+$34]; mov [di+$410],al; mov al,[si+$35]; mov [di+$411],al
      mov al,[si+$36]; mov [di+$412],al; mov al,[si+$37]; mov [di+$413],al
      mov al,[si+$38]; mov [di+$460],al; mov al,[si+$39]; mov [di+$461],al
      mov al,[si+$3A]; mov [di+$462],al; mov al,[si+$3B]; mov [di+$463],al
      mov al,[si+$3C]; mov [di+$4B0],al; mov al,[si+$3D]; mov [di+$4B1],al
      mov al,[si+$3E]; mov [di+$4B2],al; mov al,[si+$3F]; mov [di+$4B3],al
      pop ds
      add di,$500
      inc Cell
      mov bx,offset Map
      add bx,Cell
      mov al,[bx]
      xor ah,ah
      shl ax,cl
      add ax,$9600
      mov si,ax
      dec Tiles
      jz @Bottom
      jmp @Next
    @Bottom:
      mov bx,BottomWhole
      or bx,bx
      jnz @Jump
      jmp @ColumnDone
    @Jump:
      add bx,offset @Up
      push ds
      mov ax,$A000
      mov ds,ax
      jmp bx
    @Up:
      mov al,[si+$3C]; mov [di+$4B0],al; mov al,[si+$3D]; mov [di+$4B1],al
      mov al,[si+$3E]; mov [di+$4B2],al; mov al,[si+$3F]; mov [di+$4B3],al
      mov al,[si+$38]; mov [di+$460],al; mov al,[si+$39]; mov [di+$461],al
      mov al,[si+$3A]; mov [di+$462],al; mov al,[si+$3B]; mov [di+$463],al
      mov al,[si+$34]; mov [di+$410],al; mov al,[si+$35]; mov [di+$411],al
      mov al,[si+$36]; mov [di+$412],al; mov al,[si+$37]; mov [di+$413],al
      mov al,[si+$30]; mov [di+$3C0],al; mov al,[si+$31]; mov [di+$3C1],al
      mov al,[si+$32]; mov [di+$3C2],al; mov al,[si+$33]; mov [di+$3C3],al
      mov al,[si+$2C]; mov [di+$370],al; mov al,[si+$2D]; mov [di+$371],al
      mov al,[si+$2E]; mov [di+$372],al; mov al,[si+$2F]; mov [di+$373],al
      mov al,[si+$28]; mov [di+$320],al; mov al,[si+$29]; mov [di+$321],al
      mov al,[si+$2A]; mov [di+$322],al; mov al,[si+$2B]; mov [di+$323],al
      mov al,[si+$24]; mov [di+$2D0],al; mov al,[si+$25]; mov [di+$2D1],al
      mov al,[si+$26]; mov [di+$2D2],al; mov al,[si+$27]; mov [di+$2D3],al
      mov al,[si+$20]; mov [di+$280],al; mov al,[si+$21]; mov [di+$281],al
      mov al,[si+$22]; mov [di+$282],al; mov al,[si+$23]; mov [di+$283],al
      mov al,[si+$1C]; mov [di+$230],al; mov al,[si+$1D]; mov [di+$231],al
      mov al,[si+$1E]; mov [di+$232],al; mov al,[si+$1F]; mov [di+$233],al
      mov al,[si+$18]; mov [di+$1E0],al; mov al,[si+$19]; mov [di+$1E1],al
      mov al,[si+$1A]; mov [di+$1E2],al; mov al,[si+$1B]; mov [di+$1E3],al
      mov al,[si+$14]; mov [di+$190],al; mov al,[si+$15]; mov [di+$191],al
      mov al,[si+$16]; mov [di+$192],al; mov al,[si+$17]; mov [di+$193],al
      mov al,[si+$10]; mov [di+$140],al; mov al,[si+$11]; mov [di+$141],al
      mov al,[si+$12]; mov [di+$142],al; mov al,[si+$13]; mov [di+$143],al
      mov al,[si+$C]; mov [di+$F0],al; mov al,[si+$D]; mov [di+$F1],al
      mov al,[si+$E]; mov [di+$F2],al; mov al,[si+$F]; mov [di+$F3],al
      mov al,[si+8]; mov [di+$A0],al; mov al,[si+9]; mov [di+$A1],al
      mov al,[si+$A]; mov [di+$A2],al; mov al,[si+$B]; mov [di+$A3],al
      mov al,[si+4]; mov [di+$50],al; mov al,[si+5]; mov [di+$51],al
      mov al,[si+6]; mov [di+$52],al; mov al,[si+7]; mov [di+$53],al
      nop; nop; nop; nop
      mov al,[si]; mov [di],al; mov al,[si+1]; mov [di+1],al
      mov al,[si+2]; mov [di+2],al; mov al,[si+3]; mov [di+3],al
      nop; nop; nop; nop; nop; nop
      pop ds
    @ColumnDone:
      add Dest,4
      add Cell,dx
      dec Columns
      jz @RightEdge
      jmp @Column
    @RightEdge:
      mov ax,ViewX
      shr ax,1
      jc @RightHalf
      jmp @Done
    @RightHalf:
      mov Tiles,12
      mov bx,offset Map
      add bx,Cell
      mov al,[bx]
      mov cl,6
      mov ah,0
      shl ax,cl
      add ax,$9600
      mov si,ax
      mov di,Dest
      mov bx,TopHalf
      add bx,offset @RightRows
      push ds
      mov ax,$A000
      mov ds,ax
      jmp bx
    @RightNext:
      push ds
      mov ax,$A000
      mov ds,ax
    @RightRows:
      mov al,[si]; mov [di],al; mov al,[si+1]; mov [di+1],al
      nop; nop; nop; nop
      mov al,[si+4]; mov [di+$50],al; mov al,[si+5]; mov [di+$51],al
      nop; nop
      mov al,[si+8]; mov [di+$A0],al; mov al,[si+9]; mov [di+$A1],al
      mov al,[si+$C]; mov [di+$F0],al; mov al,[si+$D]; mov [di+$F1],al
      mov al,[si+$10]; mov [di+$140],al; mov al,[si+$11]; mov [di+$141],al
      mov al,[si+$14]; mov [di+$190],al; mov al,[si+$15]; mov [di+$191],al
      mov al,[si+$18]; mov [di+$1E0],al; mov al,[si+$19]; mov [di+$1E1],al
      mov al,[si+$1C]; mov [di+$230],al; mov al,[si+$1D]; mov [di+$231],al
      mov al,[si+$20]; mov [di+$280],al; mov al,[si+$21]; mov [di+$281],al
      mov al,[si+$24]; mov [di+$2D0],al; mov al,[si+$25]; mov [di+$2D1],al
      mov al,[si+$28]; mov [di+$320],al; mov al,[si+$29]; mov [di+$321],al
      mov al,[si+$2C]; mov [di+$370],al; mov al,[si+$2D]; mov [di+$371],al
      mov al,[si+$30]; mov [di+$3C0],al; mov al,[si+$31]; mov [di+$3C1],al
      mov al,[si+$34]; mov [di+$410],al; mov al,[si+$35]; mov [di+$411],al
      mov al,[si+$38]; mov [di+$460],al; mov al,[si+$39]; mov [di+$461],al
      mov al,[si+$3C]; mov [di+$4B0],al; mov al,[si+$3D]; mov [di+$4B1],al
      pop ds
      add di,$500
      inc Cell
      mov bx,offset Map
      add bx,Cell
      mov al,[bx]
      xor ah,ah
      shl ax,cl
      add ax,$9600
      mov si,ax
      dec Tiles
      jz @RightBottom
      jmp @RightNext
    @RightBottom:
      mov bx,BottomHalf
      or bx,bx
      jnz @RightJump
      jmp @Done
    @RightJump:
      add bx,offset @RightUp
      push ds
      mov ax,$A000
      mov ds,ax
      jmp bx
    @RightUp:
      mov al,[si+$3C]; mov [di+$4B0],al; mov al,[si+$3D]; mov [di+$4B1],al
      mov al,[si+$38]; mov [di+$460],al; mov al,[si+$39]; mov [di+$461],al
      mov al,[si+$34]; mov [di+$410],al; mov al,[si+$35]; mov [di+$411],al
      mov al,[si+$30]; mov [di+$3C0],al; mov al,[si+$31]; mov [di+$3C1],al
      mov al,[si+$2C]; mov [di+$370],al; mov al,[si+$2D]; mov [di+$371],al
      mov al,[si+$28]; mov [di+$320],al; mov al,[si+$29]; mov [di+$321],al
      mov al,[si+$24]; mov [di+$2D0],al; mov al,[si+$25]; mov [di+$2D1],al
      mov al,[si+$20]; mov [di+$280],al; mov al,[si+$21]; mov [di+$281],al
      mov al,[si+$1C]; mov [di+$230],al; mov al,[si+$1D]; mov [di+$231],al
      mov al,[si+$18]; mov [di+$1E0],al; mov al,[si+$19]; mov [di+$1E1],al
      mov al,[si+$14]; mov [di+$190],al; mov al,[si+$15]; mov [di+$191],al
      mov al,[si+$10]; mov [di+$140],al; mov al,[si+$11]; mov [di+$141],al
      mov al,[si+$C]; mov [di+$F0],al; mov al,[si+$D]; mov [di+$F1],al
      mov al,[si+8]; mov [di+$A0],al; mov al,[si+9]; mov [di+$A1],al
      mov al,[si+4]; mov [di+$50],al; mov al,[si+5]; mov [di+$51],al
      nop; nop
      mov al,[si]; mov [di],al; mov al,[si+1]; mov [di+1],al
      nop; nop; nop; nop
      pop ds
    @Done:
  end;

  { write mode 0 again }
  Port[$3CE] := 5;
  Port[$3CF] := Port[$3CF] and $FC;
end;

{ FUNCTION: ISLE 1d56:09de vga_CopyRect }
procedure CopyRect(SrcPage, DstPage: Byte; Col, Y: Integer; Width, Height: Byte);
{ Copies a rectangle to the same place on another page. Col and Width are in bytes, that is, in four pixels. }
begin
  Port[$3CE] := 5;
  Port[$3CF] := (Port[$3CF] or 1) and $FD;

  asm
      mov dx,$3C4
      mov ax,$F02
      out dx,ax
      push si
      push di
      mov bx,80
      mov ax,Y
      mul bx
      add ax,Col
      mov si,ax
      mov di,ax
      mov al,SrcPage
      xor ah,ah
      mov bx,$4B00
      mul bx
      add si,ax
      mov al,DstPage
      xor ah,ah
      mul bx
      add di,ax
      mov bl,Width
      xor bh,bh
      mov dx,80
      sub dx,bx
      mov bh,Height
      xor cx,cx
      cld
      push ds
      mov ax,$A000
      mov ds,ax
      mov es,ax
    @Row:
      mov cl,bl
      rep movsb
      add si,dx
      add di,dx
      dec bh
      jnz @Row
      pop ds
      pop di
      pop si
  end;

  Port[$3CE] := 5;
  Port[$3CF] := Port[$3CF] and $FC;
end;

{ FUNCTION: ISLE 1d56:0a62 vga_CopyPage }
procedure CopyPage(SrcPage, DstPage: Byte);
{ Copies a whole page. Page 2 is free video memory, which the map tiles share. }
begin
  Port[$3CE] := 5;
  Port[$3CF] := (Port[$3CF] or 1) and $FD;

  asm
      mov dx,$3C4
      mov ax,$F02
      out dx,ax
      push si
      push di
      mov al,SrcPage
      xor ah,ah
      mov bx,$4B00
      mul bx
      mov si,ax
      mov al,DstPage
      xor ah,ah
      mul bx
      mov di,ax
      cld
      push ds
      mov ax,$A000
      mov ds,ax
      mov es,ax
      mov cx,$4B00
      rep movsb
      pop ds
      pop di
      pop si
  end;

  Port[$3CE] := 5;
  Port[$3CF] := Port[$3CF] and $FC;
end;

{ FUNCTION: ISLE 1d56:0ac1 vga_DrawSpriteClipped }
procedure DrawSpriteClipped(X, Y: Integer; Width, Height, CutTop, CutBottom, CutLeft, CutRight: Byte;
  Pixels: Pointer);
{ Draws a sprite without the lines and the pixels that are cut off at its edges. The image is four planes, each of
  Width * Height bytes (Width is in four pixels); colour 0 is transparent. The cuts at the left and the right are in
  pixels, so each plane has its own. Y is the first line that shows. SI runs on from one plane to the next: the later
  passes load the pointer only for its segment. }
var
  Shift: Byte;
  Dest, SkipTop, SkipBottom, Left0, Left1, Left2, Left3, Right0, Right1, Right2, Right3: Word;
begin
  asm
      cld
      xor ah,ah
      mov al,CutLeft
      mov ch,al
      mov cl,2
      add al,3
      shr al,cl
      mov Left0,ax
      mov al,ch
      add al,2
      shr al,cl
      mov Left1,ax
      mov al,ch
      add al,1
      shr al,cl
      mov Left2,ax
      mov al,ch
      shr al,cl
      mov Left3,ax
      mov al,CutRight
      mov ch,al
      add al,3
      shr al,cl
      mov Right3,ax
      mov al,ch
      add al,2
      shr al,cl
      mov Right2,ax
      mov al,ch
      add al,1
      shr al,cl
      mov Right1,ax
      mov al,ch
      shr al,cl
      mov Right0,ax
      mov ax,X
      and ax,3
      mov Shift,al
      mov ax,X
      sar ax,1
      sar ax,1
      mov cx,ax
      mov ax,Y
      mov bx,80
      mul bx
      add ax,cx
      add ax,DrawOfs
      mov Dest,ax
      mov ax,$A000
      mov es,ax
      mov bl,Width
      xor bh,bh
      xor ah,ah
      mov al,CutTop
      mul bx
      mov SkipTop,ax
      xor ah,ah
      mov al,CutBottom
      mul bx
      mov SkipBottom,ax
      mov ah,1
      mov cl,Shift
      shl ah,cl
      mov al,2
      mov dx,$3C4
      out dx,ax
      mov di,Dest
      add di,Left0
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      sub bl,CutTop
      sub bl,CutBottom
      push ds
      mov cl,Width
      sub cl,byte ptr Left0
      sub cl,byte ptr Right0
      xor ch,ch
      lds si,Pixels
      add si,SkipTop
      mov bh,cl
    @Row0:
      add si,Left0
      or cl,cl
      jz @RowEnd0
    @Pixel0:
      mov al,[si]
      or al,al
      jz @Clear0
      mov es:[di],al
    @Clear0:
      inc si
      inc di
      loop @Pixel0
    @RowEnd0:
      add si,Right0
      add di,dx
      add di,Left0
      add di,Right0
      dec bl
      or bl,bl
      mov cl,bh
      jnz @Row0
      add si,SkipTop
      add si,SkipBottom
      pop ds
      mov ah,2
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask1
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask1:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      add di,Left1
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      sub bl,CutTop
      sub bl,CutBottom
      push ds
      mov cl,Width
      sub cl,byte ptr Left1
      sub cl,byte ptr Right1
      lds ax,Pixels
      mov bh,cl
    @Row1:
      add si,Left1
      or cl,cl
      jz @RowEnd1
    @Pixel1:
      mov al,[si]
      or al,al
      jz @Clear1
      mov es:[di],al
    @Clear1:
      inc si
      inc di
      loop @Pixel1
    @RowEnd1:
      add si,Right1
      add di,dx
      add di,Left1
      add di,Right1
      dec bl
      or bl,bl
      mov cl,bh
      jnz @Row1
      add si,SkipTop
      add si,SkipBottom
      pop ds
      mov ah,4
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask2
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask2:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      add di,Left2
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      sub bl,CutTop
      sub bl,CutBottom
      push ds
      mov cl,Width
      sub cl,byte ptr Left2
      sub cl,byte ptr Right2
      lds ax,Pixels
      mov bh,cl
    @Row2:
      add si,Left2
      or cl,cl
      jz @RowEnd2
    @Pixel2:
      mov al,[si]
      or al,al
      jz @Clear2
      mov es:[di],al
    @Clear2:
      inc si
      inc di
      loop @Pixel2
    @RowEnd2:
      add si,Right2
      add di,dx
      add di,Left2
      add di,Right2
      dec bl
      or bl,bl
      mov cl,bh
      jnz @Row2
      add si,SkipTop
      add si,SkipBottom
      pop ds
      mov ah,8
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask3
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask3:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      add di,Left3
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      sub bl,CutTop
      sub bl,CutBottom
      push ds
      mov cl,Width
      sub cl,byte ptr Left3
      sub cl,byte ptr Right3
      lds ax,Pixels
      mov bh,cl
    @Row3:
      add si,Left3
      or cl,cl
      jz @RowEnd3
    @Pixel3:
      mov al,[si]
      or al,al
      jz @Clear3
      mov es:[di],al
    @Clear3:
      inc si
      inc di
      loop @Pixel3
    @RowEnd3:
      add si,Right3
      add di,dx
      add di,Left3
      add di,Right3
      dec bl
      or bl,bl
      mov cl,bh
      jnz @Row3
      pop ds
  end;
end;

{ FUNCTION: ISLE 1d56:0d25 vga_DrawSpriteMirrored }
procedure DrawSpriteMirrored(X, Y: Integer; Width, Height, CutTop, CutBottom, CutLeft, CutRight: Byte;
  Pixels: Pointer);
{ DrawSpriteClipped, mirrored left to right: every line is read backwards, and the planes go to the screen in the
  opposite order. CutLeft and CutRight are the sides on the screen. }
var
  Shift: Byte;
  Dest, SkipTop, SkipBottom, Left0, Left1, Left2, Left3, Right0, Right1, Right2, Right3, RowBytes: Word;
begin
  asm
      cld
      xor ah,ah
      mov al,Width
      mov RowBytes,ax
      mov al,CutLeft
      mov ch,al
      mov cl,2
      add al,3
      shr al,cl
      mov Left0,ax
      mov al,ch
      add al,2
      shr al,cl
      mov Left1,ax
      mov al,ch
      add al,1
      shr al,cl
      mov Left2,ax
      mov al,ch
      shr al,cl
      mov Left3,ax
      mov al,CutRight
      mov ch,al
      add al,3
      shr al,cl
      mov Right3,ax
      mov al,ch
      add al,2
      shr al,cl
      mov Right2,ax
      mov al,ch
      add al,1
      shr al,cl
      mov Right1,ax
      mov al,ch
      shr al,cl
      mov Right0,ax
      mov ax,X
      and ax,3
      mov Shift,al
      mov ax,X
      sar ax,1
      sar ax,1
      mov cx,ax
      mov ax,Y
      mov bx,80
      mul bx
      add ax,cx
      add ax,DrawOfs
      mov Dest,ax
      mov ax,$A000
      mov es,ax
      mov bl,Width
      xor bh,bh
      xor ah,ah
      mov al,CutTop
      mul bx
      mov SkipTop,ax
      xor ah,ah
      mov al,CutBottom
      mul bx
      mov SkipBottom,ax
      mov ah,8
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask0
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask0:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      add di,Left3
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      sub bl,CutTop
      sub bl,CutBottom
      push ds
      mov cl,Width
      sub cl,byte ptr Left3
      sub cl,byte ptr Right3
      xor ch,ch
      lds si,Pixels
      add si,SkipTop
      mov bh,cl
      sub si,RowBytes
      dec si
    @Row0:
      sub si,Left3
      add si,RowBytes
      add si,RowBytes
      or cl,cl
      jz @RowEnd0
    @Pixel0:
      mov al,[si]
      or al,al
      jz @Clear0
      mov es:[di],al
    @Clear0:
      dec si
      inc di
      loop @Pixel0
    @RowEnd0:
      sub si,Right3
      add di,dx
      add di,Left3
      add di,Right3
      dec bl
      or bl,bl
      mov cl,bh
      jnz @Row0
      add si,SkipTop
      add si,SkipBottom
      pop ds
      mov ah,4
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask1
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask1:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      add di,Left2
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      sub bl,CutTop
      sub bl,CutBottom
      push ds
      mov cl,Width
      sub cl,byte ptr Left2
      sub cl,byte ptr Right2
      lds ax,Pixels
      mov bh,cl
    @Row1:
      sub si,Left2
      add si,RowBytes
      add si,RowBytes
      or cl,cl
      jz @RowEnd1
    @Pixel1:
      mov al,[si]
      or al,al
      jz @Clear1
      mov es:[di],al
    @Clear1:
      dec si
      inc di
      loop @Pixel1
    @RowEnd1:
      sub si,Right2
      add di,dx
      add di,Left2
      add di,Right2
      dec bl
      or bl,bl
      mov cl,bh
      jnz @Row1
      add si,SkipTop
      add si,SkipBottom
      pop ds
      mov ah,2
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask2
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask2:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      add di,Left1
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      sub bl,CutTop
      sub bl,CutBottom
      push ds
      mov cl,Width
      sub cl,byte ptr Left1
      sub cl,byte ptr Right1
      lds ax,Pixels
      mov bh,cl
    @Row2:
      sub si,Left1
      add si,RowBytes
      add si,RowBytes
      or cl,cl
      jz @RowEnd2
    @Pixel2:
      mov al,[si]
      or al,al
      jz @Clear2
      mov es:[di],al
    @Clear2:
      dec si
      inc di
      loop @Pixel2
    @RowEnd2:
      sub si,Right1
      add di,dx
      add di,Left1
      add di,Right1
      dec bl
      or bl,bl
      mov cl,bh
      jnz @Row2
      add si,SkipTop
      add si,SkipBottom
      pop ds
      mov ah,1
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask3
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask3:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      add di,Left0
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      sub bl,CutTop
      sub bl,CutBottom
      push ds
      mov cl,Width
      sub cl,byte ptr Left0
      sub cl,byte ptr Right0
      lds ax,Pixels
      mov bh,cl
    @Row3:
      sub si,Left0
      add si,RowBytes
      add si,RowBytes
      or cl,cl
      jz @RowEnd3
    @Pixel3:
      mov al,[si]
      or al,al
      jz @Clear3
      mov es:[di],al
    @Clear3:
      dec si
      inc di
      loop @Pixel3
    @RowEnd3:
      sub si,Right0
      add di,dx
      add di,Left0
      add di,Right0
      dec bl
      or bl,bl
      mov cl,bh
      jnz @Row3
      pop ds
  end;
end;

{ FUNCTION: ISLE 1d56:0fbe vga_DrawSprite }
procedure DrawSprite(X: Word; Y: Integer; Width, Height: Byte; Pixels: Pointer);
{ Draws a whole sprite, which must be inside the page; colour 0 is transparent. }
var
  Shift: Byte;
  Dest: Word;
begin
  asm
      cld
      mov ax,X
      and ax,3
      mov Shift,al
      mov ax,X
      shr ax,1
      shr ax,1
      mov cx,ax
      mov ax,Y
      mov bx,80
      mul bx
      add ax,cx
      add ax,DrawOfs
      mov Dest,ax
      mov ax,$A000
      mov es,ax
      mov ah,1
      mov cl,Shift
      shl ah,cl
      mov al,2
      mov dx,$3C4
      out dx,ax
      mov di,Dest
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      push ds
      mov cl,Width
      xor ch,ch
      lds si,Pixels
      mov bh,cl
    @Pixel0:
      mov al,[si]
      or al,al
      jz @Clear0
      mov es:[di],al
    @Clear0:
      inc si
      inc di
      loop @Pixel0
      add di,dx
      dec bl
      or bl,bl
      mov cl,bh
      jnz @Pixel0
      pop ds
      mov ah,2
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask1
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask1:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      push ds
      mov cl,Width
      lds ax,Pixels
      mov bh,cl
    @Pixel1:
      mov al,[si]
      or al,al
      jz @Clear1
      mov es:[di],al
    @Clear1:
      inc si
      inc di
      loop @Pixel1
      add di,dx
      dec bl
      mov cl,bh
      jnz @Pixel1
      pop ds
      mov ah,4
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask2
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask2:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      push ds
      mov cl,Width
      lds ax,Pixels
      mov bh,cl
    @Pixel2:
      mov al,[si]
      or al,al
      jz @Clear2
      mov es:[di],al
    @Clear2:
      inc si
      inc di
      loop @Pixel2
      add di,dx
      dec bl
      mov cl,bh
      jnz @Pixel2
      pop ds
      mov ah,8
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask3
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask3:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      push ds
      mov cl,Width
      lds ax,Pixels
      mov bh,cl
    @Pixel3:
      mov al,[si]
      or al,al
      jz @Clear3
      mov es:[di],al
    @Clear3:
      inc si
      inc di
      loop @Pixel3
      add di,dx
      dec bl
      mov cl,bh
      jnz @Pixel3
      pop ds
  end;
end;

{ FUNCTION: ISLE 1d56:1124 vga_DrawSpriteFlipped }
procedure DrawSpriteFlipped(X, Y: Integer; Width, Height: Byte; Pixels: Pointer);
{ DrawSprite, mirrored left to right: every line is written from right to left. }
var
  Shift: Byte;
  Dest: Word;
begin
  asm
      cld
      mov ax,X
      and ax,3
      mov Shift,al
      mov ax,X
      sar ax,1
      sar ax,1
      mov cx,ax
      mov ax,Y
      mov bx,80
      mul bx
      add ax,cx
      add ax,DrawOfs
      mov Dest,ax
      mov ax,$A000
      mov es,ax
      mov ah,8
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask0
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask0:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      push ds
      mov cl,Width
      xor ch,ch
      lds si,Pixels
      mov bh,cl
      add di,cx
      dec di
    @Pixel0:
      mov al,[si]
      or al,al
      jz @Clear0
      mov es:[di],al
    @Clear0:
      inc si
      dec di
      loop @Pixel0
      mov cl,bh
      add di,dx
      add di,cx
      add di,cx
      dec bl
      or bl,bl
      jnz @Pixel0
      pop ds
      mov ah,4
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask1
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask1:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      push ds
      mov cl,Width
      lds ax,Pixels
      mov bh,cl
      add di,cx
      dec di
    @Pixel1:
      mov al,[si]
      or al,al
      jz @Clear1
      mov es:[di],al
    @Clear1:
      inc si
      dec di
      loop @Pixel1
      mov cl,bh
      add di,dx
      add di,cx
      add di,cx
      dec bl
      jnz @Pixel1
      pop ds
      mov ah,2
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask2
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask2:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      push ds
      mov cl,Width
      lds ax,Pixels
      mov bh,cl
      add di,cx
      dec di
    @Pixel2:
      mov al,[si]
      or al,al
      jz @Clear2
      mov es:[di],al
    @Clear2:
      inc si
      dec di
      loop @Pixel2
      mov cl,bh
      add di,dx
      add di,cx
      add di,cx
      dec bl
      mov cl,bh
      jnz @Pixel2
      pop ds
      mov ah,1
      mov cl,Shift
      shl ah,cl
      mov di,0
      test ah,$F
      jnz @Mask3
      shr ah,1
      shr ah,1
      shr ah,1
      shr ah,1
      mov di,1
    @Mask3:
      mov al,2
      mov dx,$3C4
      out dx,ax
      add di,Dest
      mov dx,80
      sub dl,Width
      sbb dh,0
      mov bl,Height
      push ds
      mov cl,Width
      lds ax,Pixels
      mov bh,cl
      add di,cx
      dec di
    @Pixel3:
      mov al,[si]
      or al,al
      jz @Clear3
      mov es:[di],al
    @Clear3:
      inc si
      dec di
      loop @Pixel3
      mov cl,bh
      add di,dx
      add di,cx
      add di,cx
      dec bl
      jnz @Pixel3
      pop ds
  end;
end;

{ FUNCTION: ISLE 1d56:12bb vga_FillRect }
procedure FillRect(X1, Y1, X2, Y2: Integer; Colour: Byte);
{ Fills a rectangle, its edges included: first the bytes that it covers in part, at the left and the right, then the
  whole ones between them. }
var
  X, Y: Integer;
  Mask, LeftPart, RightPart: Byte;
begin
  LeftPart := X1 mod 4;
  X1 := X1 div 4;
  RightPart := 3 - X2 mod 4;
  X2 := X2 div 4;

  if (X1 = X2) and (LeftPart > 0) and (RightPart > 0) then
  begin
    Mask := ($F shl LeftPart) and $F and ($F shr RightPart);
    PortW[$3C4] := Mask shl 8 + 2;

    for Y := Y1 to Y2 do
      Mem[$A000:80 * Y + X1 + DrawOfs] := Colour;
  end
  else
  begin
    if LeftPart > 0 then
    begin
      Mask := ($F shl LeftPart) and $F;
      PortW[$3C4] := Mask shl 8 + 2;

      for Y := Y1 to Y2 do
        Mem[$A000:80 * Y + X1 + DrawOfs] := Colour;

      Inc(X1);
    end;

    if RightPart > 0 then
    begin
      Mask := $F shr RightPart;
      PortW[$3C4] := Mask shl 8 + 2;

      for Y := Y1 to Y2 do
        Mem[$A000:80 * Y + X2 + DrawOfs] := Colour;

      Dec(X2);
    end;

    PortW[$3C4] := $F02;

    if X1 <= X2 then
      for X := X1 to X2 do
        for Y := Y1 to Y2 do
          Mem[$A000:80 * Y + X + DrawOfs] := Colour;
  end;
end;

{ FUNCTION: ISLE 1d56:14f2 vga_DrawRect }
procedure DrawRect(X1, Y1, X2, Y2: Integer; Colour: Byte);
{ Draws the outline of a rectangle: the left side, the right side, then the top and the bottom between them.
  Original bugs, for a rectangle inside one byte column: the sides are missing, or, when it starts or ends on the edge
  of the column, the top and the bottom are too wide. The game draws none that narrow. }
var
  X, Y: Integer;
  Mask, LeftPart, RightPart: Byte;
begin
  LeftPart := X1 mod 4;
  X1 := X1 div 4;
  RightPart := 3 - X2 mod 4;
  X2 := X2 div 4;

  if (X1 = X2) and (LeftPart > 0) and (RightPart > 0) then
  begin
    Mask := ($F shl LeftPart) and $F and ($F shr RightPart);
    PortW[$3C4] := Mask shl 8 + 2;
    Mem[$A000:80 * Y1 + X1 + DrawOfs] := Colour;
    Mem[$A000:80 * Y2 + X1 + DrawOfs] := Colour;
  end
  else
  begin
    { the left ends of the top and the bottom, then the left side }
    Mask := ($F shl LeftPart) and $F;
    PortW[$3C4] := Mask shl 8 + 2;
    Mem[$A000:80 * Y1 + X1 + DrawOfs] := Colour;
    Mem[$A000:80 * Y2 + X1 + DrawOfs] := Colour;
    PortW[$3C4] := 1 shl LeftPart shl 8 + 2;

    for Y := Y1 + 1 to Y2 - 1 do
      Mem[$A000:80 * Y + X1 + DrawOfs] := Colour;

    Inc(X1);

    { the same at the right }
    Mask := $F shr RightPart;
    PortW[$3C4] := Mask shl 8 + 2;
    Mem[$A000:80 * Y1 + X2 + DrawOfs] := Colour;
    Mem[$A000:80 * Y2 + X2 + DrawOfs] := Colour;
    PortW[$3C4] := 8 shr RightPart shl 8 + 2;

    for Y := Y1 + 1 to Y2 - 1 do
      Mem[$A000:80 * Y + X2 + DrawOfs] := Colour;

    Dec(X2);

    { the rest of the top and the bottom }
    PortW[$3C4] := $F02;

    if X1 <= X2 then
      for X := X1 to X2 do
      begin
        Mem[$A000:80 * Y1 + X + DrawOfs] := Colour;
        Mem[$A000:80 * Y2 + X + DrawOfs] := Colour;
      end;
  end;
end;

{ FUNCTION: ISLE 1d56:17fb vga_ClearPages }
procedure ClearPages(Colour: Byte);
{ Fills the two pages that are shown, 0 and 1. }
var
  I: Word;
begin
  PortW[$3C4] := $F02;

  for I := 0 to $95FF do
    Mem[$A000:I] := Colour;
end;

{ FUNCTION: ISLE 1d56:1835 vga_SetColour }
procedure SetColour(Index, Red, Green, Blue: Byte);
{ Sets one colour of the palette; the parts go from 0 to 63. }
begin
  asm
      mov dx,$3C8
      mov al,Index
      out dx,al
      inc dx
      nop
      nop
      nop
      mov al,Red
      out dx,al
      mov al,Green
      out dx,al
      mov al,Blue
      out dx,al
  end;
end;

{ FUNCTION: ISLE 1d56:185a vga_PutPixel }
procedure PutPixel(X, Y: Integer; Colour: Byte);
begin
  PortW[$3C4] := (1 shl (X mod 4)) shl 8 + 2;
  Mem[$A000:80 * Y + X div 4 + DrawOfs] := Colour;
end;

{ FUNCTION: ISLE 1d56:18b6 vga_SetColourScheme }
procedure SetColourScheme(Scheme: Byte);
{ Sets the four shades that text is drawn in: colours 12, 2, 4 and 3, from light to dark. }
begin
  SetColour(2, ColourSchemes[Scheme, 1, 0], ColourSchemes[Scheme, 1, 1], ColourSchemes[Scheme, 1, 2]);
  SetColour(3, ColourSchemes[Scheme, 3, 0], ColourSchemes[Scheme, 3, 1], ColourSchemes[Scheme, 3, 2]);
  SetColour(4, ColourSchemes[Scheme, 2, 0], ColourSchemes[Scheme, 2, 1], ColourSchemes[Scheme, 2, 2]);
  SetColour(12, ColourSchemes[Scheme, 0, 0], ColourSchemes[Scheme, 0, 1], ColourSchemes[Scheme, 0, 2]);
end;

{ FUNCTION: ISLE 1d56:19ac vga_SetGamePalette }
procedure SetGamePalette;
{ The palette of the game: a cube of 6 x 6 x 6 colours at 16 to 231, then single colours, some of them in place of
  colours of the cube. }
var
  I, N: Byte;
begin
  for I := $10 to $E7 do
  begin
    N := I - 16;
    SetColour(I, CubeLevels[N mod 6], CubeLevels[N div 6 mod 6], CubeLevels[N div 36 mod 6]);
  end;

  SetColour(5, 16, 16, 63);
  SetColour(6, 8, 8, 55);
  SetColour(7, 0, 0, 50);
  SetColour(8, 0, 0, 45);

  SetColour($E8, 63, 53, 43);
  SetColour($E9, 63, 43, 33);
  SetColour($EA, 56, 36, 26);
  SetColour($EB, 49, 29, 19);
  SetColour($EC, 42, 22, 12);

  SetColour($FC, 43, 23, 13);
  SetColour($FD, 36, 16, 6);
  SetColour($FE, 29, 9, 0);
  SetColour($FF, 22, 2, 0);

  SetColour($ED, 50, 40, 0);
  SetColour($EE, 45, 36, 0);
  SetColour($EF, 40, 32, 0);
  SetColour($F0, 35, 28, 0);

  SetColour($F1, 0, 0, 63);
  SetColour($F2, 0, 0, 53);
  SetColour($F3, 0, 0, 43);
  SetColour($F4, 0, 0, 33);

  SetColour($F5, 0, 33, 63);
  SetColour($F6, 5, 30, 10);
  SetColour($F7, 2, 25, 5);
  SetColour($F8, 0, 20, 0);

  SetColour($F9, 35, 17, 0);
  SetColour($FA, 30, 15, 0);
  SetColour($FB, 25, 12, 0);

  SetColour($E6, 48, 48, 48);
  SetColour($E5, 40, 40, 40);
  SetColour($E4, 33, 33, 33);
  SetColour($E3, 24, 24, 24);

  SetColourScheme(0);

  SetColour(9, 0, 45, 0);
  SetColour(10, 0, 40, 0);
  SetColour(11, 0, 35, 0);
end;

{ FUNCTION: ISLE 1d56:1c5c vga_SetScreenPalette }
procedure SetScreenPalette;
{ The palette of the title, the intro and the other full screens: two ramps of blue (sky and sea), then small groups
  of shades. }
var
  I: Integer;
begin
  SetColour(14, 0, 0, 0);

  for I := 0 to 63 do
    SetColour(16 + I, 0, (95 - I) * 63 div 95, 63);

  for I := 0 to 63 do
    SetColour(80 + I, 0, 0, I * 2 div 3 + 21);

  SetColour($90, 63, 63, 0);
  SetColour($91, 59, 57, 0);
  SetColour($92, 55, 51, 0);
  SetColour($93, 51, 45, 0);
  SetColour($94, 47, 39, 0);

  for I := 0 to 5 do
    SetColour($95 + I, 63 - I * 6, 63 - I * 6, 63);

  SetColour($9B, 63, 0, 0);
  SetColour($9C, 57, 0, 0);
  SetColour($9D, 51, 0, 0);
  SetColour($9E, 45, 0, 0);
  SetColour($9F, 39, 0, 0);

  SetColour($A0, 0, 63, 0);
  SetColour($A1, 0, 55, 0);
  SetColour($A2, 0, 47, 0);

  SetColour($A3, 63, 32, 16);
  SetColour($A4, 55, 24, 8);
  SetColour($A5, 47, 16, 0);

  SetColour($A6, 63, 48, 48);
  SetColour($A7, 55, 40, 40);
  SetColour($A8, 47, 32, 32);

  SetColour($A9, 63, 0, 63);
  SetColour($AA, 56, 0, 56);
  SetColour($AB, 49, 0, 49);
  SetColour($AC, 42, 0, 42);

  SetColour($AD, 63, 45, 10);
  SetColour($AE, 53, 35, 0);
  SetColour($AF, 43, 25, 0);

  SetColour($B0, 0, 0, 0);
  SetColour($B1, 8, 8, 8);
  SetColour($B2, 16, 16, 16);
  SetColour($B3, 24, 24, 24);
end;

{ FUNCTION: ISLE 1d56:1f05 vga_LoadTile }
procedure LoadTile(var Pixels: Byte; TileNo: Byte);
{ Puts the 256 bytes of a map tile, plane after plane, into video memory where DrawMap takes them from. }
var
  Plane: Byte;
  I: Integer;
  Tile: TTile absolute Pixels;
begin
  for Plane := 0 to 3 do
  begin
    Port[$3CE] := 5;
    Port[$3CF] := Port[$3CF] and $FC;
    PortW[$3C4] := (1 shl Plane) shl 8 + 2;

    for I := 0 to 63 do
      Mem[$A000:$9600 + TileNo * 64 + I] := Tile[Plane, I];
  end;
end;

end.
