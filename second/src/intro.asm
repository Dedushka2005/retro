; ================================================================================
;  Заставка, меню, управление, информация. Имена TrapNN - из оригинала
; ================================================================================

; ---- очистка экрана бегущей квадратной рамкой: к центру красно-синяя, обратно
; красно-зелёная. Рамка в байт БК (полклетки) по бокам и 4 строки сверху и снизу
ClsSqr: xor a
        ld (RingK),a
        ld de,RingIn
        call Ring
.in     call SplPoll
        ld a,(RingK)
        inc a
        ld (RingK),a
        ld de,RingIn
        call Ring
        ld hl,RingK
        dec (hl)
        ld de,RingOff
        call Ring
        ld bc,RING_WAIT
        call Delay
        ld hl,RingK
        inc (hl)
        ld a,(hl)
        cp 31
        jp c,.in
        dec (hl)
        ld de,RingOut
        call Ring
.out    call SplPoll
        ld hl,RingK
        inc (hl)
        ld de,RingOff
        call Ring
        ld bc,RING_WAIT
        call Delay
        ld hl,RingK
        dec (hl)
        jp z,.last
        dec (hl)
        ld de,RingOut
        call Ring
        jp .out
.last   ld de,RingOff
        call Ring
        jp ClearShadow

; цвет и точки чётной строки, цвет и точки нечётной
RingIn  db C_RED,#55,C_RED,#AA
RingOut db C_RED,#FF,C_GREEN,#FF
RingOff db C_BLUE,0,C_BLUE,0
RING_WAIT equ 500

; рамка номер (RingK), DE - вид
Ring:   ld hl,.c0+1
        ld a,(de)
        ld (hl),a
        ld (RingC0),a
        inc de
        ld a,(de)
        ld b,a                  ; B - точки чётных строк, C - нечётных
        inc de
        ld a,(de)
        ld (.c1+1),a
        ld (RingC1),a
        inc de
        ld a,(de)
        ld c,a
        ld a,(RingK)
        add a,a
        add a,a
        ld l,a                  ; верхняя строка
        cpl
        inc a
        ld (.end+1),a           ; строка под рамкой
        ld a,(RingK)
        rrca
        ld de,#F00F             ; D - чья половина, E - что сохранить
        jp nc,.ev
        ld de,#0FF0
.ev     and #7F
        add a,#98
        ld h,a
        call .side              ; левый бок
        ld a,d
        ld d,e
        ld e,a
        ld a,low (#98+#98+31)
        sub h
        ld h,a
        call .side              ; правый
        ld a,(RingK)
        ld d,a
        inc a
        rrca
        and #7F
        ld e,a                  ; первая целая клетка
        ld a,62
        sub d
        rrca
        and #7F
        sub e
        ret c
        inc a
        ld d,a                  ; их число
        ld a,e
        add a,#98
        ld h,a
        push hl
        call .top
        pop hl
        ld a,l
        cpl
        sub 3
        ld l,a
.top    ld a,(RingK)            ; 4 строки
        push de
.tc     push hl
        REPT 2
        ld a,(RingC0)
        ld (PC_),a
        ld (hl),b
        inc l
        ld a,(RingC1)
        ld (PC_),a
        ld (hl),c
        inc l
        ENDR
        pop hl
        inc h
        dec d
        jp nz,.tc
        pop de
        ret
.side   push hl
        push bc
        ld a,b
        and d
        ld b,a
        ld a,c
        and d
        ld c,a
.s
.c0     ld a,0
        ld (PC_),a
        ld a,(hl)
        and e
        or b
        ld (hl),a
        inc l
.c1     ld a,0
        ld (PC_),a
        ld a,(hl)
        and e
        or c
        ld (hl),a
        inc l
        ld a,l
.end    cp 0
        jp nz,.s
        pop bc
        pop hl
        ret

; любая клавиша во время заставки - сразу в меню
SplPoll:
        push af
        ld a,(InSplash)
        or a
        jp z,.r
        push bc
        call IsPressed
        pop bc
        jp z,SkipSplash
.r      pop af
        ret

; ---- буквы. Маска A задаёт цвет: она вдвое шире точки, соседние точки
; перекрываются (на этом у оригинала держатся двухцветные буквы)
SetMask:
        ld d,a
        rrca
        rrca
        rrca
        rrca
        ld c,a
        and 15
        ld e,a                  ; маска >> 4
        ld a,c
        and #F0
        ld c,a                  ; маска << 4
        ld hl,TMTab
        ld b,0
.v      ld a,b
        rrca
        ld a,0
        jp nc,.a
        ld a,e
.a      ld (hl),a
        ld a,b
        and 2
        jp z,.b
        ld a,(hl)
        or d
        ld (hl),a
.b      ld a,b
        and 4
        jp z,.c
        ld a,(hl)
        or c
        ld (hl),a
        ld a,e
.c      inc hl
        ld (hl),a
        ld a,b
        and 8
        jp z,.d
        ld a,(hl)
        or d
        ld (hl),a
.d      inc hl
        inc b
        ld a,b
        cp 16
        jp nz,.v
        ret

; Trap12: HL - тень, DE - знаки (#FF - конец), (TRep) - повторов строки,
; (TOff) - с какой строки знака начинать. 9 строк знака
Trap12: ld a,(de)
        inc de
        cp #FF
        ret z
        push de
        push hl
        call Glyph12
        pop hl
        ld a,h
        add a,4
        ld h,a
        pop de
        jp Trap12
; один знак A
Glyph12:
        call GlyphAdr
        ld a,(TOff)
        add a,e
        ld e,a
        jp nc,.nc
        inc d
.nc     push hl
        ld c,9
.r      ld a,(de)
        inc de
        push de
        push bc
        push hl
        ld b,a
        ld a,(TRep)
        ld c,a
        ld a,b
        call .two
        ld a,b
        rrca
        rrca
        rrca
        rrca
        call .two
        pop hl
        ld a,l
        add a,c
        ld l,a
        pop bc
        pop de
        dec c
        jp nz,.r
        pop hl
        ld a,(TRep)
        ld c,a
        add a,a
        add a,a
        add a,a
        add a,c
        ld c,a
        ld b,4
        jp FlushN
.two    and 15
        add a,a
        add a,low TMTab
        ld e,a
        ld d,high TMTab
        ASSERT high TMTab == high (TMTab+31)
        call .one
.one    ld a,(de)
        inc de
        push hl
        push bc
.f      ld (hl),a
        inc l
        dec c
        jp nz,.f
        pop bc
        pop hl
        inc h
        ret

; Trap06: крупные буквы, точка - байт БК x B строк, C - цвет. HL - тень, DE - знаки
Trap06: ld a,(de)
        inc de
        cp #FF
        ret z
        push de
        push bc
        push hl
        call GlyphAdr
        push hl
        ld a,10
.r      push af
        push bc
        push hl
        ld a,(de)
.b      or a
        jp z,.e
        rrca
        jp nc,.z
        push af
        push hl
        push bc
.f      ld (hl),c
        inc l
        dec b
        jp nz,.f
        pop bc
        pop hl
        pop af
        and #7F
.z      inc h
        jp .b
.e      pop hl
        pop bc
        ld a,l
        add a,b
        ld l,a
        inc de
        pop af
        dec a
        jp nz,.r
        ld a,b                  ; 10 * B строк
        add a,a
        add a,a
        add a,b
        add a,a
        ld c,a
        ld b,8
        pop hl
        call FlushN
        pop hl
        ld a,h
        add a,8
        ld h,a
        pop bc
        pop de
        jp Trap06

; Trap30: заливка. HL - тень, B - ширина (чётная), C - пар строк,
; D - байт чётных строк, E - нечётных; цвет один - у ненулевого
Trap30: push hl
        push bc
.c      push hl
        push bc
.a      ld (hl),d
        inc l
        ld (hl),e
        inc l
        dec c
        jp nz,.a
        pop bc
        pop hl
        inc h
        dec b
        jp nz,.c
        ld a,d
        call PixOf
        ld d,a
        ld a,e
        call PixOf
        ld e,a
        pop bc
        pop hl
        ld a,h
        rrca
        add a,VIDH
        ld h,a
.v      push hl
        push bc
.w      ld (hl),d
        inc l
        ld (hl),e
        inc l
        dec c
        jp nz,.w
        pop bc
        pop hl
        inc h
        dec b
        dec b
        jp nz,.v
        ret
; A - байт БК на обе половины клетки -> A - точки, цвет выставлен. Портит BC,L
PixOf:  or a
        ret z
        ld c,a
        ld b,high TabPC
        ld a,(bc)
        ld (PC_),a
        ld b,high TabSL
        ld a,(bc)
        ld l,a
        ld b,high TabSR
        ld a,(bc)
        or l
        ret

; Растущее слово: HL - тень, DE - знаки, A - строк в точке, (WtVal) - байт цвета.
; Каждая следующая буква на строку выше, как в оригинале
WideText:
        ld (WtLines),a
        push hl
        ld a,(WtVal)
        call PixOf
        ld (WtPix),a
        pop hl
.ch     ld a,(de)
        inc de
        cp #FF
        ret z
        push de
        push hl
        call GlyphAdr
        inc de
        ld b,8
.r      push bc
        ld a,(de)
        inc de
        push de
        push hl
        ld e,a
        ld b,8
.b      push bc
        ld a,e
        rrca
        ld e,a
        push de
        sbc a,a
        ld b,a
        ld a,(WtVal)
        and b
        ld c,a
        ld a,(WtPix)
        and b
        ld d,a
        ld a,(WtLines)
        ld e,a
        push hl
        push hl
        call .fill
        inc h
        ld a,l
        sub e
        ld l,a
        call .fill
        pop hl
        ld a,h
        rrca
        add a,VIDH
        ld h,a
        ld c,d
        call .fill
        pop hl
        inc h
        inc h
        pop de
        pop bc
        dec b
        jp nz,.b
        pop hl
        ld a,(WtLines)
        add a,l
        ld l,a
        pop de
        pop bc
        dec b
        jp nz,.r
        pop hl
        ld de,16*256-1
        add hl,de
        pop de
        jp .ch
.fill   ld b,e
.f      ld (hl),c
        inc l
        dec b
        jp nz,.f
        ret

; Trap24: три зелёные полосы, на них знак копирайта и BIL
Trap24: ld a,#AA
        ld l,4
        call .l
        ld l,6
        call .l
        ld l,8
        call .l
        ld de,SprBIL
        LDBK 40137o
        ld bc,8*256+9
        call PutRect
        ld de,SprCopy
        LDBK 40032o
        ld bc,5*256+11
        call PutRect
        LDBK 40000o
        ld bc,64*256+12
        jp FlushN
.l      ld h,high SHADOW
        ld b,64
.x      ld (hl),a
        inc h
        dec b
        jp nz,.x
        ret

; сдвиг блока: B столбцов, C строк, HL - откуда, A - на сколько. MoveDn: HL -
; последняя строка блока, MoveUp: HL - первая
MoveDn: add a,l
        ld e,a
        ld d,h
.c      push hl
        push de
        push bc
.r      ld a,(hl)
        ld (de),a
        dec l
        dec e
        dec c
        jp nz,.r
        pop bc
        pop de
        pop hl
        inc h
        inc d
        dec b
        jp nz,.c
        ret

; Надпись из тени HL (9 строк знаков по C одинаковых строк экрана, 28 клеток) -> на
; экран с другой строки E; B - сколько из C строк обновить (остальные уже такие)
FlushR: ld a,b
        ld (.w+1),a
        ld a,c
        ld (.s1+1),a
        ld (.s2+1),a
        ld b,28
.c      push bc
        push hl
        push de
        ld a,h
        rrca
        add a,VIDH
        ld d,a
        ld c,9
.r      ld a,(hl)
        inc h
        or (hl)
        dec h
        jp z,.z
        push bc
        push de
        ld d,(hl)
        inc h
        ld e,(hl)
        dec h
        push hl
        ld h,high TabColor      ; побеждает цвет сильнейшего байта
        ld l,d
        ld a,(hl)
        ld l,e
        cp (hl)
        jp nc,.k
        ld a,(hl)
.k      ld h,high TabLeft
        ld b,high TabRight
        cp 8
        jp c,.bl
        ld h,high TabLeftN
        ld b,high TabRightN
.bl     rrca
        rrca
        and #C0
        IF COLOR8
        call Color8
        ENDIF
        ld (PC_),a
        ld l,d
        ld a,(hl)
        ld h,b
        ld l,e
        or (hl)
        pop hl
        pop de
        pop bc
.z      push de
.w      ld b,0
.v      ld (de),a
        inc e
        dec b
        jp nz,.v
        pop de
        ld a,e
.s1     add a,0
        ld e,a
        ld a,l
.s2     add a,0
        ld l,a
        dec c
        jp nz,.r
        pop de
        pop hl
        inc h
        inc h
        pop bc
        dec b
        jp nz,.c
        ret
; погасить строку экрана A
ClrRow: ld l,a
        ld h,#98
        ld b,32
.c      ld (hl),0
        inc h
        dec b
        jp nz,.c
        ret

; очистить в тени и показать: HL, B, C
ClrFl:  push hl
        push bc
        call Func22
        pop bc
        pop hl
        jp FlushN

; маска букв A, повторов строки B, начало знака C
SetText:
        push de
        push hl
        ld hl,TRep
        ld (hl),b
        ld hl,TOff
        ld (hl),c
        call SetMask
        pop hl
        pop de
        ret

; ================================================================================
;  Заставка
; ================================================================================
SLIDE_WAIT equ 100
DROP_WAIT equ 60
T16ROW  equ 162                 ; строка, где съезжаются буквы
Intro:  call WaitRelease
        ld a,1
        ld (InSplash),a
        call ClsSqr
        ld a,#FA
        ld bc,4*256+0
        call SetText
        LDBK 40004o
        ld de,strBil            ; (C) BIL corp. - строчные на строку выше
        call Trap12
        ld a,1
        ld (TOff),a
        call Trap12
        xor a
        ld (TOff),a
        call Trap12
        xor a
        ld (T16Y),a
        ld hl,strSecond
Sp1:    ld a,(hl)
        cp #FF
        jp z,Sp2
        inc hl
        push hl
        ld bc,T16Buf
        call .get
        pop hl
        ld a,(hl)
        inc hl
        push hl
        ld bc,T16Buf+8
        call .get
        ld a,4
.st     push af
        call SplPoll
        call .step
        call .fall
        pop af
        dec a
        jp nz,.st
        pop hl
        jp Sp1
.get    call GlyphAdr           ; 8 строк знака A в буфер BC
        ld l,8
.g      ld a,(de)
        ld (bc),a
        inc de
        inc bc
        dec l
        jp nz,.g
        ret
; половины строки - на байт к центру, с краёв - новые столбцы букв
.step   ld hl,(high SHADOW+30)*256+T16ROW
        ld b,31
.s1     ld d,h
        inc d
        call .col
        dec h
        dec b
        jp nz,.s1
        ld hl,(high SHADOW+33)*256+T16ROW
        ld b,31
.s2     ld d,h
        dec d
        call .col
        inc h
        dec b
        jp nz,.s2
        ld de,T16Buf            ; левый край: старшие биты вперёд
        ld hl,high SHADOW*256+T16ROW
        ld c,8
.l      ld a,(de)
        rlca
        ld b,0
        jp nc,.l1
        ld b,#F5
.l1     rlca
        ld (de),a
        jp nc,.l2
        ld a,b
        or #0F
        ld b,a
.l2     call .put3
        inc de
        dec c
        jp nz,.l
        ld hl,(high SHADOW+63)*256+T16ROW
        ld c,8
.rr     ld a,(de)               ; правый: младшие
        rrca
        ld b,0
        jp nc,.r1
        ld b,#0F
.r1     rrca
        ld (de),a
        jp nc,.r2
        ld a,b
        or #F5
        ld b,a
.r2     call .put3
        inc de
        dec c
        jp nz,.rr
        ld hl,high SHADOW*256+T16ROW
        ld bc,64*256+24
        jp FlushN
.put3   ld (hl),b
        inc l
        ld (hl),b
        inc l
        ld (hl),b
        inc l
        ret
.col    push hl
        ld e,l
        ld c,6
.c1     REPT 4
        ld a,(hl)
        ld (de),a
        inc l
        inc e
        ENDR
        dec c
        jp nz,.c1
        pop hl
        ret
; копирайт опускается на 4 строки (в тени пока остаётся наверху)
.fall   ld a,(T16Y)
        add a,4
        ld (T16Y),a
        ld bc,4*256+4
CopyR:  ld e,a
        ld hl,(high SHADOW+4)*256
        jp FlushR

Sp2:    ld hl,Sound1
        call Trap14
        ld a,13                 ; копирайт - вверх, название - вниз
.i      push af
        call SplPoll
        add a,128-13-1
        ld bc,1*256+4
        call CopyR
        pop af
        push af
        ld b,a
        ld a,13+1               ; строка названия
        sub b
        add a,a
        add a,a
        add a,T16ROW
        ld e,a
        dec a
        call ClrRow
        ld hl,(high SHADOW+4)*256+T16ROW
        ld bc,3*256+3
        call FlushR
        pop af
        push af
        cpl
        add a,20+1
        ld e,a
        ld d,0
        ld hl,228
        call Tone
        pop af
        dec a
        jp nz,.i
        ld hl,(high SHADOW+4)*256+35 ; теперь и в тени на новые места
        ld bc,56*256+36
        ld a,115
        call MoveDn
        ld hl,(high SHADOW+4)*256
        ld bc,56*256+36
        call Func22
        ld hl,(high SHADOW+4)*256+T16ROW+23
        ld bc,56*256+24
        ld a,52
        call MoveDn
        ld hl,(high SHADOW+4)*256+T16ROW
        ld bc,56*256+24
        call Func22
        ld a,#50                ; на БК #D0: синие и красные точки через одну
        ld bc,4*256+0
        call SetText
        LDBK 64410o
        ld de,strPresent        ; ПРЕДСТАВЛЯЕТ
        call Trap12
        ld hl,1                 ; звук всё ниже
.z      push hl
        ld de,1
        call Tone
        pop hl
        inc hl
        ld a,h
        or a
        jp z,.z
        ld a,l
        cp 85
        jp nz,.z

        ld a,#F6                ; имя роняют капли
        ld bc,3*256+1
        call SetText
        ld de,strAuthor
        LDBK 40005o
.n      ld a,(de)
        inc de
        cp #FF
        jp z,.ne
        push de
        push hl
        ld b,46
        call Trap20
        pop hl
        ld de,4*256
        add hl,de
        pop de
        jp .n
.ne     LDBK 40041o
        ld a,10                 ; пробел
        ld b,80
        call Trap20
        LDBK 52500o
        ld de,strMoscow
        ld bc,2*256+#EE
        call Trap06
        ld a,#F4
        ld bc,3*256+1
        call SetText
        ld a,87
        call WaitN
        LDBK 40515o
        call Trap22             ; дата
        ld a,44
        call WaitN

        ld a,T16ROW+52          ; название уезжает вверх и всё стирает
.u      call SplPoll
        dec a
        push af
        call ClrRow
        pop af
        dec a
        push af
        call ClrRow
        pop af
        push af
        ld e,a
        ld hl,(high SHADOW+4)*256+T16ROW+52
        ld bc,2*256+3
        call FlushR
        ld bc,SLIDE_WAIT
        call Delay
        pop af
        or a
        jp nz,.u
        call ClearVideo
        call Trap24
        ld a,#CC                ; GAME растёт, сзади - огромная 2
        ld (WtVal),a
        ld a,1
        ld de,strGame
.gz     call SplPoll
        ld bc,10*256+147        ; до какого роста, строка
        call Grow
        jp nz,.gz
        ld a,2
        call GlyphAdr
        LDBK 43022o
.d1     inc de
        ld a,(de)
        or a
        jp z,.d9
        push de
        push hl
        ld d,a
        ld e,8
.d2     ld a,d
        rrca
        ld d,a
        jp nc,.d3
        push hl
        call .cell
        inc h
        inc h
        call .cell
        pop hl
.d3     ld a,h
        add a,4
        ld h,a
        dec e
        jp nz,.d2
        pop hl
        pop de
        ld a,l
        add a,32
        ld l,a
        jp nc,.d1
.d9     LDBK 43022o
        ld bc,32*256+232
        call FlushN
        ld b,16
.d8     push bc
        ld hl,683
        ld de,48
        call Tone
        call SplPoll
        pop bc
        dec b
        jp nz,.d8
        jp SkipSplash
; клетка x 32 строки: закрасить, где пусто
.cell   push hl
        ld b,32
.ce     ld a,(hl)
        inc h
        or (hl)
        jp nz,.cn
        ld (hl),#EE
        dec h
        ld (hl),#EE
        inc h
.cn     dec h
        inc l
        dec b
        jp nz,.ce
        pop hl
        ret

; один шаг роста: A - размер, B - предел, C - строка + 3 размера, DE - слово.
; -> A - следующий размер, Z - предел достигнут
Grow:   push bc
        push de
        push af
        ld b,a
        add a,a
        add a,b
        ld l,a
        ld a,c
        sub l
        ld l,a
        ld h,high SHADOW
        ld a,b
        call WideText
        ld hl,SndGrow
        call Trap14
        pop af
        pop de
        pop bc
        inc a
        cp b
        ret

; A раз по 4 мс, на заставке прерывается клавишей
WaitN:  ld bc,333
        push af
        call Delay
        pop af
        call SplPoll
        dec a
        jp nz,WaitN
        ret

; Trap20: капля падает и превращается в букву. HL - тень, B - высота, A - знак
Trap20: push af
.f      push bc
        push hl
        ld de,SprDrop
        ld bc,1*256+11
        call PutRect
        pop hl
        push hl
        ld bc,1*256+11
        call FlushN
        ld bc,DROP_WAIT
        call Delay
        call SplPoll
        pop hl
        inc l
        pop bc
        dec b
        jp nz,.f
        push hl
        ld bc,1*256+10
        call ClrFl
        pop hl
        ld a,h                  ; слово БК по нечётному адресу ложится на байт левее
        dec a
        and #FE
        ld h,a
        pop af
        call Glyph12
        ld hl,114
        ld de,24
        jp Tone

; Trap22: цифры бегают вправо-влево и встают на места. HL - тень
Trap22: ld (T22X),hl
        ld hl,strDate
        ld de,T22Buf
        ld a,#FF
        ld (de),a
.c      inc de
        ld a,(hl)
        ld (de),a
        inc hl
        cp #FF
        jp nz,.c
        ld de,T22Buf+1
.left   call .draw              ; справа налево
        dec de
        ld b,-4
        ld a,(de)
        cp #FF
        jp z,.l9
        call .erase
        jp .left
.l9     call .snd
        inc de
        ld a,#FF
        ld (de),a
        inc de
        ld a,(de)
        cp #FF
        ret z
        ld b,4
        call .shift
.right  call .draw              ; слева направо
        inc de
        ld b,4
        ld a,(de)
        cp #FF
        jp z,.r9
        call .erase
        jp .right
.r9     dec de
        ld a,#FF
        ld (de),a
        dec de
        ld a,(de)
        cp #FF
        ret z
        ld b,-4
        call .shift
        call .snd
        jp .left
.snd    push de
        ld hl,Sound2
        call Trap14
        pop de
        ret
.shift  ld a,(T22X+1)
        add a,b
        ld (T22X+1),a
        ret
.draw   push de
        ld hl,(T22X)
        ld a,(de)
        call Glyph12
        pop de
        ret
.erase  push de
        push bc
        ld a,5
        call WaitN
        ld hl,(T22X)
        ld bc,4*256+24
        call ClrFl
        pop bc
        call .shift
        pop de
        ret

; ================================================================================
;  Меню
; ================================================================================
SkipSplash:
DrawMenu:
        ld sp,STACK
        xor a
        ld (InSplash),a
        call ClsSqr
DrawMenu1:
        ld sp,STACK
        call ClearVideo
        call Trap24
        LDBK 44002o             ; название крупно: 12 рядов по 6 строк
        push hl
        ld de,sprSecond
        ld c,12
.r      push bc
        push hl
        ld b,15
.b      ld a,(de)
        inc de
        push de
        ld e,a
        ld d,4
.q      ld c,0
        ld a,e
        rrca
        jp nc,.q1
        ld c,#55
.q1     rrca
        ld e,a
        ld a,c
        jp nc,.q2
        or #AA
.q2     REPT 6
        ld (hl),a
        inc l
        ENDR
        ld a,l
        sub 6
        ld l,a
        inc h
        dec d
        jp nz,.q
        pop de
        dec b
        jp nz,.b
        pop hl
        ld a,l
        add a,6
        ld l,a
        pop bc
        dec c
        jp nz,.r
        pop hl
        ld bc,60*256+72
        call FlushN
        ld de,datMenu
        ld a,3
        call Trap26
        or a
        jp z,StartGame
        dec a
        jp z,SetControls
        dec a
        jp z,ShowInfo
        call ClearVideo         ; выход в монитор
        jp #C000

; Trap26: DE - меню, A - номер последнего пункта -> A - выбранный
Trap26: ld (MenuLast),a
        push de
        inc a
        push af
        ld a,#FC
        ld bc,2*256+0
        call SetText
        xor a
        ld (MenuItem),a
        pop af
        call DrawItems
.sel    pop de
        push de
        call MenuInv
.k      call Random             ; время в меню перемешивает случайные числа
        ld a,ROW6
        ld (PB),a
        ld a,(PC_)
        rrca                    ; PC0 - вниз
        jp nc,.dn
        rrca                    ; PC1 - вверх
        jp nc,.up
        ld a,(PA)
        cpl
        and %00100001           ; ВК или пробел
        jp z,.k
        ld hl,Sound4
        call Trap14
        call WaitRelease
        pop de
        ld a,(MenuItem)
        ret
.dn     ld a,(MenuLast)
        ld b,a
        ld a,(MenuItem)
        cp b
        jp z,.k
        inc a
        jp .mv
.up     ld a,(MenuItem)
        or a
        jp z,.k
        dec a
.mv     push af
        ld hl,Sound3
        call Trap14
        pop af
        pop de
        push de
        push af
        call MenuInv
        pop af
        ld (MenuItem),a
        jp .sel

; вывести A пунктов меню DE и сыграть звук, который стоит за ними
DrawItems:
        push af
        call ItemHdr
        push de
        call Trap12
        pop de
        call SkipStr
        pop af
        dec a
        jp nz,DrawItems
        ex de,hl
        call Trap14
        jp WaitRelease
; DE - пункт -> HL - место, B - ширина, DE - текст
ItemHdr:
        ex de,hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ex de,hl
        ret
SkipStr:
        ld a,(de)
        inc de
        cp #FF
        jp nz,SkipStr
        ret
; обратить пункт (MenuItem) меню DE
MenuInv:
        ld a,(MenuItem)
        ld c,a
        inc c
.n      dec c
        jp z,.f
        inc de
        inc de
        inc de
        call SkipStr
        jp .n
.f      call ItemHdr
; обратить B байт по 20 строк, HL - строка текста (курсор - на строку выше)
InvRect:
        dec l
        ld c,20
        push hl
        push bc
.c      push hl
        ld c,20
.r      ld a,(hl)
        cpl
        ld (hl),a
        inc l
        dec c
        jp nz,.r
        pop hl
        inc h
        dec b
        jp nz,.c
        pop bc
        pop hl
        jp FlushN

; ---- управление. Джойстика у "Специалиста" нет: пункт "ДЖОЙСТИК" задаёт второй
; набор клавиш
SetControls:
        LDBK 42000o
        ld bc,64*256+120
        ld de,#7700
        call Trap30
        LDBK 52412o
        ld bc,44*256+48
        ld de,0
        call Trap30
        ld de,datMenu1
        ld a,2
        call Trap26
        push af
        LDBK 52312o
        ld bc,44*256+48
        ld de,#0077
        call Trap30
        pop af
        cp 2
        jp z,.exit
        or a
        ld hl,KeyTab
        jp z,.kb
        ld hl,KeyTab2
.kb     push hl
        LDBK 51406o
        ld bc,52*256+60
        ld de,0
        call Trap30
        call Trap32
        jp SetControls
.exit   LDBK 47412o
        ld bc,44*256+18
        ld de,0
        call Trap30
        LDBK 60004o
        ld bc,56*256+40
        ld de,0
        call Trap30
        ld a,#A8
        ld bc,3*256+0
        call SetText
        LDBK 50114o
        ld de,strControl
        call Trap12
        ld de,datMenu3
        ld a,2
        call Trap26
        ld (CtrlMode),a
        jp DrawMenu

; Trap32: задать пять клавиш, адрес таблицы - в стеке
Trap32: ld a,#FA
        ld bc,2*256+0
        call SetText
        ld de,datMenu2
        ld a,5
        call DrawItems
        ld de,datMenu2
        pop bc                  ; адрес возврата
        pop hl
        push bc
.i      push hl
        call ItemHdr
        push hl
        push bc
        call SkipStr
        pop bc
        pop hl
        ex (sp),hl
        push de                 ; стек: место, след. пункт
        push hl                 ; таблица
        ld hl,4
        add hl,sp
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        call .inv
        pop de                  ; DE - таблица
.k      call ScanKey
        jp z,.k
        ld hl,3
        add hl,de
        push hl
        ld hl,Sound6
        call Trap14
        ld hl,4
        add hl,sp
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        call .inv
        call WaitRelease
        pop hl                  ; таблица
        pop de                  ; следующий пункт
        pop bc
        ld a,(de)               ; за последним пунктом - звук длиной 16
        cp 16
        jp nz,.i
        ret
.inv    ld b,4
        jp InvRect

; найти нажатую клавишу и записать её в DE: ряд, порт, маска. NZ - нашлась.
; 1 занята паузой
ScanKey:
        ld b,%01111111
.r      ld a,b
        ld (PB),a
        ld a,(PA)
        ld l,low PA
        cpl
        or a
        jp nz,.f
        ld a,(PC_)
        ld l,low PC_
        cpl
        and #0F
        jp nz,.f
.n      ld a,b
        rrca
        ld b,a
        cp %11111101
        jp nz,.r
        xor a
        ret
.f      ld c,a                  ; оставить один бит
        cpl
        inc a
        and c
        ld c,a
        ld a,b
        cp %10111111
        jp nz,.ok
        ld a,l
        cp low PC_
        jp nz,.ok
        ld a,c
        cp %0100
        jp z,.n
.ok     ex de,hl
        ld (hl),b
        inc hl
        ld (hl),e
        inc hl
        ld (hl),c
        dec hl
        dec hl
        ex de,hl
        or 1
        ret

; ================================================================================
;  Информация: текст ползёт вверх. У БК - прокруткой экрана, здесь строки текста
; двигаются по одной, на 2 точки за шаг
; ================================================================================
INFO_WAIT equ 4760             ; 57 мс на шаг
LINES   equ 32                  ; запись: столбец экрана, клеток, строка, высота
ShowInfo:
        call ClearVideo
        ld de,C_RED*256+#55
        ld hl,INFO_WAIT
        xor a
        call TxSet
        xor a
        ld (Trap02.od+1),a
        ld de,datInfo
        call Trap02
        jp DrawMenu1
; текст с чистого экрана: D - цвет, E - #55, если точка светит и соседу слева,
; HL - длительность шага, A<>0 - клавишей не прервать
TxSet:  ld (TxFin),a
        ld (TxWait),hl
        ld a,d
        ld (TxCol),a
        ld a,e
        ld (Trap02.bl+1),a
        ld a,1
        ld (Trap02.od+1),a
        xor a
        ld (LnHead),a
        ld (LnCnt),a
        ld (BgN),a
        ret
; крупная надпись, которая поедет вместе с текстом: B - строка, C - строк в точке, D - цвет
BigSet: ld a,b
        ld (BgL),a
        ld a,d
        ld (BgCol),a
        ld a,c
        ld (BgC),a
        ld a,9
        ld (BgN),a
        ret
; Цвет надписи один, поэтому хватает протянуть вверх первую строку каждого ряда точек
BigStep:
        ld a,(BgN)
        or a
        ret z
        ld b,a
        ld a,(BgCol)
        ld (PC_),a
        ld a,(BgC)
        ld e,a
        ld a,(BgL)
        ld l,a
.r      ld a,l
        or a
        jp z,.sk                ; этот ряд у самого края
        dec a
        ld a,0                  ; nop
        jp z,.o
        ld a,#77                ; ld (hl),a
.o      ld (.w2),a
        ld h,#98+2
        ld c,28
.c      ld a,(hl)
        dec l
        ld (hl),a
        dec l
.w2     ld (hl),a
        inc l
        inc l
        inc h
        dec c
        jp nz,.c
.sk     ld a,l
        add a,e
        ld l,a
        dec b
        jp nz,.r
        ld hl,BgL
        ld a,(hl)
        sub 2
        ld (hl),a
        ret nc
        add a,e
        ld (hl),a
        ld hl,BgN
        dec (hl)
        ret
Trap02:
.next   ld a,(de)               ; шагов до строки, 0 - конец
        inc de
        or a
        ret z
        ld c,a
.sc     push de
        push bc
        call .step
        ld a,(TxFin)
        or a
        call z,IsPressed        ; клавиша - выход
        pop bc
        pop de
        ret z
        dec c
        jp nz,.sc
        ld a,(de)               ; длина 0 - строки нет
        inc de
        ld c,a
        ld a,(de)
        inc de
        or a
        jp z,.next
        ld b,a                  ; B - знаков, C - столбец
        push de
        push bc
        ld a,(LnCnt)            ; новая запись
        inc a
        ld (LnCnt),a
        dec a
        call .rec
        ld a,c
        add a,#98
        ld (hl),a
        inc hl
        ld a,b
        add a,a
        ld (hl),a
        inc hl
        ld (hl),0               ; строка 256
        inc hl
        ld (hl),0
        pop bc
        pop de
; строка 0 у всех знаков пустая; с 1 начинаем, чтобы текст встал как на БК
.od     ld a,1
.g      push af                 ; пять пар строк знаков
        push de
        push bc
        call .step
        pop bc
        pop de
        pop af
        push af
        push bc
        push de
        ld (LnRow),a
        ld a,c
        add a,#98
        ld h,a
.ch     push bc
        ld a,(de)
        inc de
        push de
        call GlyphAdr
        ld a,(LnRow)
        add a,e
        ld e,a
        jp nc,.nc
        inc d
.nc     ld l,254
        call .row
        call .row
        inc h
        inc h
        pop de
        pop bc
        dec b
        jp nz,.ch
        pop de
        pop bc
        pop af
        add a,2
        cp 10
        jp c,.g
.e      inc de                  ; через знаки
        dec b
        jp nz,.e
        jp .next
; строка знака (DE) в две клетки HL
.row    ld a,(de)
        inc de
        push de
        ld b,a
        rrca                    ; точка светит и соседу слева
.bl     and #55
        or b
        ld b,a
        ld d,high TabNib
        and 15
        or 32
        ld e,a
        ld a,(de)
        ld (hl),a
        inc h
        ld a,b
        rrca
        rrca
        rrca
        rrca
        and 15
        or 32
        ld e,a
        ld a,(de)
        ld (hl),a
        dec h
        inc l
        pop de
        ret
; A - номер строки -> HL - запись
.rec    ld l,a
        ld a,(LnHead)
        add a,l
        and LINES-1
        add a,a
        add a,a
        ld l,a
        ld h,high LnTab
        ASSERT low LnTab == 0
        ret
; всё на 2 точки вверх
.step   call BigStep
        ld a,(TxCol)
        ld (PC_),a
        xor a
        ld (LnCells),a
        ld a,(LnCnt)
        or a
        jp z,.wait
        ld b,a
        ld c,0
.ln     push bc
        ld a,c
        call .rec
        call .line
        pop bc
        inc c
        dec b
        jp nz,.ln
        ld a,(LnHead)           ; верхняя ушла совсем?
        add a,a
        add a,a
        add a,3
        ld l,a
        ld h,high LnTab
        ld a,(hl)
        or a
        jp nz,.wait
        ld a,(LnHead)
        inc a
        and LINES-1
        ld (LnHead),a
        ld hl,LnCnt
        dec (hl)
.wait   ld a,(LnCells)          ; темп оригинала, сколько бы строк ни было
        ld e,a
        ld d,0
        ld hl,0
        ld b,26
.m      add hl,de
        dec b
        jp nz,.m
        ld a,(TxWait)
        sub l
        ld c,a
        ld a,(TxWait+1)
        sbc a,h
        ld b,a
        ret c
        jp Delay
.line   ld d,(hl)
        inc hl
        ld b,(hl)
        ld a,b                  ; знаков
        rrca
        ld e,a
        ld a,(LnCells)
        add a,e
        ld (LnCells),a
        inc hl
        ld a,(hl)
        inc hl
        ld c,(hl)               ; C - строк
        or a
        jp z,.top
        sub 2
.en     dec hl
        ld (hl),a
        inc hl
        ld e,a                  ; DE - куда
        ld a,c
        cp 10
        jp z,.full
        add a,2
.full   ld (hl),a
        jp .go
.top    ld a,c                  ; строка 0: или уходит вверх, или ещё только входит
        or a
        ld a,254
        jp z,.en
        ld e,0
        dec c
        dec c
        ld (hl),c
.go     ex de,hl
        ld (.ds+1),hl
        inc l
        inc l
        ld (.sp+1),hl
        ld a,c                  ; переход в развёртку: 6 байт на пару строк
        ld l,a
        add a,a
        add a,l                 
        cpl
        add a,30+1
        ld l,a
        ld h,0
        ld de,.p5
        add hl,de
        ld (.j+1),hl
        ld hl,0
        add hl,sp
        ld (.rs+1),hl
.cl
.sp     ld sp,0
.ds     ld hl,0
.j      jp 0
.p5     REPT 5
        pop de
        ld (hl),e
        inc l
        ld (hl),d
        inc l
        nop
        ENDR
        ld (hl),0
        inc l
        ld (hl),0
        ld hl,.sp+2
        inc (hl)
        ld hl,.ds+2
        inc (hl)
        dec b
        jp nz,.cl
.rs     ld sp,0
        ret

; ---- для финала: корабль и планета
ShipFix:
        ld hl,(FinPos)
        ld de,Boss8Spr
        ld b,26
.c      push bc
        push hl
        ld c,7
.r      REPT 7
        ld a,(de)
        cp (hl)
        call nz,Repair.fix
        inc de
        inc l
        ENDR
        dec c
        jp nz,.r
        pop hl
        inc h
        pop bc
        dec b
        jp nz,.c
        ret
; вернуть на экран испорченные звёздами и осколками байты картинки
Repair: push bc
        push hl
.r      ld a,(de)
        cp (hl)
        call nz,.fix
        inc de
        inc l
        dec c
        jp nz,.r
        pop hl
        inc h
        pop bc
        dec b
        jp nz,Repair
        ret
.fix    ld (hl),a
        push hl
        push de
        push bc
        ld c,1
        call FlushC
        pop bc
        pop de
        pop hl
        ret
ShipPut:
        ld hl,(FinPos)
        push hl
        ld de,Boss8Spr
        ld bc,26*256+49
        call PutRect
        pop hl
        ld bc,27*256+51
        jp FlushN

; 1..127 - столько байтов подряд, 128+n, d - n байтов с расстояния d, 0 - конец
Unpack: ld a,(hl)
        inc hl
        or a
        ret z
        jp m,.m
        ld b,a
.l      ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        jp nz,.l
        jp Unpack
.m      and #7F
        ld b,a
        ld a,e
        sub (hl)
        inc hl
        push hl
        ld l,a
        ld a,d
        sbc a,0
        ld h,a
.c      ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        jp nz,.c
        pop hl
        jp Unpack
