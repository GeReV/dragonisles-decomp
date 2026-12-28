; TIMER.ASM: the timer module linked ({$L}) into the game's sound unit, at 22ef:0e70-13a6 in the original.
; The Skateboard Kid (1992) links the same module, and this source comes from its reconstruction. For TASM 2.0. The names are this project's, not the original's.
;
; It reprograms PIT channel 0 to a faster rate and installs an INT 8 handler. The handler chains the original
; INT 8 at 18.2 Hz by accumulating the divisor, and on each tick when the countdown runs out it calls the unit's
; Pascal routine MusicTick on a private 1 KB stack.

DATA    SEGMENT WORD PUBLIC
        EXTRN   TickEnabled:WORD        ; DGROUP cd54 (non-zero: the handler runs MusicTick)
        EXTRN   TickCount:WORD          ; DGROUP cda4 (ticks until the next MusicTick)
DATA    ENDS

CODE    SEGMENT BYTE PUBLIC
        ASSUME  CS:CODE, DS:DATA

        EXTRN   MusicTick:NEAR          ; 22ef:079a, returns AX = ticks to the next call
        PUBLIC  SetPit, TimerSetRate, TimerInstall, TimerRemove, Int8Handler

OldInt8         DD      0               ; 0e70
SlowMode        DW      0               ; 0e74  1 while the PIT runs at the BIOS rate
Divisor         DW      0               ; 0e76
Accum           DW      0               ; 0e78
InTick          DW      0               ; 0e7a
SavedDS         DW      0               ; 0e7c
SavedSS         DW      0               ; 0e7e
SavedSP         DW      0               ; 0e80
PrivStack       DB      1024 DUP ('S')  ; 0e82
StackTop        DW      0               ; 1282

; 1284: unreached in the original.
        mov     ax,OFFSET TickEnabled
        mov     dx,OFFSET TickCount

; 128a: AX = PIT channel 0 divisor.
SetPit  PROC    NEAR
        push    ax
        mov     al,36h
        out     43h,al
        pop     ax
        out     40h,al
        xchg    ah,al
        out     40h,al
        xchg    ah,al
        ret
SetPit  ENDP

; 1299: procedure TimerSetRate(Divisor: Word); near; external;
TimerSetRate PROC NEAR
        push    bp
        mov     bp,sp
        mov     ax,[bp+4]
        pushf
        cli
        mov     Divisor,ax
        cmp     ax,1
        mov     SlowMode,0
        adc     SlowMode,0
        call    SetPit
        popf
        pop     bp
        sti
        ret     2
TimerSetRate ENDP

; 12be: procedure TimerInstall; near; external;
TimerInstall PROC NEAR
        push    ax
        push    dx
        xor     ax,ax
        call    SetPit
        mov     SlowMode,1
        mov     Divisor,ax
        mov     Accum,ax
        mov     InTick,ax
        mov     ax,ds
        mov     SavedDS,ax
        push    es
        mov     ah,35h
        mov     al,8
        int     21h
        mov     WORD PTR OldInt8,bx
        mov     WORD PTR OldInt8+2,es
        pop     es
        push    ds
        mov     ah,25h
        mov     al,8
        mov     dx,OFFSET Int8Handler
        mov     bx,cs
        mov     ds,bx
        int     21h
        pop     ds
        pop     ax
        pop     dx
        ret
TimerInstall ENDP

; 1302: procedure TimerRemove; near; external;
TimerRemove PROC NEAR
        xor     ax,ax
        call    SetPit
        push    ds
        mov     ah,25h
        mov     al,8
        lds     dx,OldInt8
        int     21h
        pop     ds
        ret
TimerRemove ENDP

; 1315: the INT 8 handler.
Int8Handler PROC FAR
        push    ax
        mov     ax,Divisor
        add     Accum,ax
        mov     ax,SlowMode
        adc     ax,0
        jnz     Chain
        mov     al,20h
        out     20h,al
        jmp     Body
Chain:  pushf
        call    OldInt8
Body:   push    es
        push    ds
        mov     ax,SavedDS
        mov     es,ax
        mov     ds,ax
        cmp     TickEnabled,0
        jz      Done
        dec     TickCount
        jnz     Done
        cmp     InTick,0
        jnz     Done
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        mov     SavedSS,ss
        mov     SavedSP,sp
        mov     ax,cs
        mov     ss,ax
        mov     sp,OFFSET StackTop
Again:  inc     InTick
        sti
        call    MusicTick
        cli
        dec     InTick
        mov     bx,TickCount
        neg     bx
        cmp     bx,ax
        jc      Later
        mov     TickCount,0
        jmp     Again
Later:  add     TickCount,ax
        mov     bx,SavedSS
        mov     ss,bx
        mov     sp,SavedSP
        sti
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
Done:   pop     ds
        pop     es
        pop     ax
        iret
Int8Handler ENDP

CODE    ENDS
        END
