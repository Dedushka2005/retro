; Общие подпрограммы, взяты из переноса BALLY: вывод с цветом, звук, клавиатура
; HL = адрес БК -> HL = адрес в теневом экране
L2S:    ld a,l
        and 63
        or high SHADOW
        add hl,hl
        add hl,hl
        ld l,h
        ld h,a
        ret

; Вывод прямоугольника: HL - теневой адрес, B - ширина в байтах БК, C - высота
Flush:  ld a,h
        cp #50
        call c,MarkR    ; левая четверть: там может стоять станция
        ld a,h
        add a,b
        cp high SHADOW+64+1
        call nc,MarkW   ; перешли через правый край
FlushN: ld a,h
        rrca            ; нечётный край - берём целую клетку
        jp nc,.even
        dec h
        inc b
.even   ld a,b
        inc a
        rra             ; CY=0 после inc: ширина мала
        and 63
        ld b,a          ; число клеток 8x1 по горизонтали
.col    push bc
        push hl
        ld a,l
        add a,c
        ld (.end+1),a
        ld (.end2+1),a
        ld a,h
        rrca            ; H чётный
        add a,VIDH
        ld (.vh+1),a
        ld (.vh2+1),a
.vh     ld b,0                  ; видео-столбец
.row    ld a,(hl)
        inc h
        or (hl)
        jp nz,.nz
        dec h
        ld c,l
        ld (bc),a
        inc l
        ld a,l
.end    cp 0
        jp nz,.row
        jp .cend
.sR     ld d,high TabPC         ; занята только правая половина клетки
        ld a,(de)
        ld (PC_),a
        ld d,high TabSR
        ld a,(de)
        jp .vh2
.sL     ld b,high TabPC         ; только левая
        ld a,(bc)
        ld (PC_),a
        ld b,high TabSL
        ld a,(bc)
        jp .vh2
.nz     ld e,(hl)
        dec h
        ld a,(hl)
        or a
        jp z,.sR
        ld c,a
        ld a,e
        or a
        jp z,.sL
        ld b,high TabColor
        ld d,b
        ld a,(bc)
        ld b,a
        ld a,(de)
        cp b
        jp nc,.k
        ld a,b
.k      ld b,high TabLeft
        ld d,high TabRight
        cp 8
        jp c,.blue
        ld b,high TabLeftN      ; не синяя клетка: синие точки фона гасим
        ld d,high TabRightN
.blue   rrca
        rrca
        and #C0
        IF COLOR8
        cp C_BLUE
        jp z,.c8
        or #10
.c8
        ENDIF
        ld (PC_),a
        ld a,(de)
        ld e,a
        ld a,(bc)
        or e
.vh2    ld b,0
        ld c,l
        ld (bc),a
        inc l
        ld a,l
.end2   cp 0
        jp nz,.row
.cend
        pop hl
        pop bc
        inc h
        inc h
        ld a,h
        cp high SHADOW+64
        jp nz,.nw
        ld h,high SHADOW ; линейный адрес БК: за правым краем - следующая строка
        inc l
.nw     dec b
        jp nz,.col
        ret

        IF COLOR8
Color8: cp #40          ; красный
        jp z,.r
        cp #80          ; зелёный
        ret nz
.r      or #10
        ret
        ENDIF

; Очистка видео-ОЗУ и теневого экрана
ClearVideo:
        ld hl,#9000
.a      ld (hl),0
        inc hl
        ld a,h
        cp #C0
        jp nz,.a
ClearShadow:
        ld hl,SHADOW
.b      xor a
.b1     ld (hl),a
        inc l
        jp nz,.b1
        inc h
        ld a,h
        cp high SHADOW+64
        jp nz,.b
        ret

; ---- операции со спрайтами. DE - спрайт (по столбцам), HL - тень, B - ширина, C - высота
        MACRO SPR_BEGIN name
name_col: push bc
        push hl
name_row:
        ENDM
        MACRO SPR_END name
        inc de
        inc l
        dec c
        jp nz,name_row
        pop hl
        pop bc
        inc h
        ld a,h
        cp high SHADOW+64
        jp nz,name_nw
        ld h,high SHADOW
        inc l
name_nw: dec b
        jp nz,name_col
        ret
        ENDM

Func06: SPR_BEGIN Func06       ; наложение
        ld a,(de)
        or (hl)
        ld (hl),a
        SPR_END Func06

Func22: SPR_BEGIN Func22       ; безусловная очистка
        ld (hl),0
        SPR_END Func22

; буфер DE -> экран
PutRect: SPR_BEGIN PutRect
        ld a,(de)
        ld (hl),a
        SPR_END PutRect

Delay:  dec bc          ; 24 такта = 12 мкс на единицу
        ld a,b
        or c
        jp nz,Delay
        ret

; полупериод: HL единиц по 7.5 мкс. Портит A,BC
Half:   ld b,h
        ld c,l
        inc b
        ld a,c
        or a
        jp nz,.l
        dec b
        ret z
.l      dec c
        jp nz,.l
        dec b
        jp nz,.l
        ret

IsPressed:              ; Z - нажата любая клавиша
        ld a,%00000011
        ld (PB),a
        ld a,(PC_)
        cpl
        and #0F
        ld b,a
        ld a,(PA)
        cpl
        or b
        jp z,.no
        xor a
        ret
.no     inc a
        ret

; ждать отпускания, потом нажатия
CheckKey:
        call WaitRelease
.w      call Random             ; время ожидания перемешивает случайные числа
        call IsPressed
        jp nz,.w
        ret
WaitRelease:
        ld bc,1500
        call Delay
        call IsPressed
        jp z,WaitRelease
        ret

Random: ld hl,(Seed)
        add hl,hl
        jp nc,.n
        ld a,l
        xor #2D
        ld l,a
.n      ld (Seed),hl
        ld a,h
        and #40
        ret
