; Перенос игры BALLY (БК0010-01) на «Специалист». SjASMPlus, ключ --i8080.
; Имена подпрограмм FuncNN - как в исходнике для БК.
;
; Логика работает с экранными адресами БК (40000..77777 восьм.), как в оригинале.
; Вместо экрана БК - теневой экран SHADOW в формате БК (2 бита на точку), но
; развёрнутый по столбцам: H = #40 + байт строки (0..63), L = строка (0..255).
; Flush переносит изменённый прямоугольник в видео-ОЗУ вместе с цветом.

        device  NOSLOT64K

; ---- настройки сборки (можно задать ключом -DИМЯ=значение) -------------------
        IFNDEF  COLOR8
COLOR8  equ 0           ; 0 - 5-цветная схема, 1 - 8-цветная (RG0B)
        ENDIF
        IFNDEF  CHEAT
CHEAT   equ 0           ; 1 - любая посадка завершает этап
        ENDIF
        IFNDEF  EARLYHEAD
EARLYHEAD equ 0         ; 1 - как на БК: голова может сбить шар сразу после старта
        ENDIF
        IFNDEF  STAGESEL
STAGESEL equ 0          ; 1 - в меню стрелками влево/вправо выбирается этап
        ENDIF
        IFNDEF  MUSIC_LEN
        IF COLOR8
MUSIC_LEN equ 1400
        ELSE
MUSIC_LEN equ 1700
        ENDIF
                        ; длина ноты фоновой музыки = темп игры (больше - медленнее)
        ENDIF

; ---- железо -------------------------------------------------------------------
PA      equ #FF00
PB      equ #FF01
PC_     equ #FF02
CTL     equ #FF03
SPK1    equ #0B         ; BSR: PC5=1
SPK0    equ #0A
C_BLUE  equ #C0         ; синий одинаков в обеих схемах
        IF COLOR8
C_RED   equ #50
C_GREEN equ #90
        ELSE
C_RED   equ #40
C_GREEN equ #80
        ENDIF
SPL1_WAIT equ 300       ; подгонка темпа заставки и меню под БК
MENU_WAIT equ 60
; ряд 6 (стрелки, пробел, ВК) - PB2
ROW6    equ %11111011

; ---- память ---------------------------------------------------------------------
SHADOW  equ #4000       ; ..#7FFF
VARS    equ #8000
VIDH    equ #98-#20     ; старший байт видео = H_тени/2 + VIDH (центр экрана)
STACK   equ #8FD0

PlatfW  equ 8
BalH    equ 28
BulletsNum equ 16       ; в оригинале 20 восьм.
HeadBulNum equ 8        ; осколков у головы
CometsNum4 equ 8        ; на этапе 4
CometsNum equ 16        ; тоже 20 восьм.
LASTSTAGE equ 5

        org 0
startprog:
        di
        ld sp,STACK
        ld a,#91        ; A - вход, B - выход, C: мл. - вход, ст. - выход
        ld (CTL),a
        ld hl,VARS      ; очистка переменных
.c      ld (hl),0
        inc hl
        ld a,l
        cp low VARSEND
        jp nz,.c
        ld a,h
        cp high VARSEND         ; дальше - финал, его не трогать
        jp nz,.c
        ld a,(FirstRun)         ; при повторном запуске финал уже на месте
        or a
        jp z,.again
        xor a
        ld (FirstRun),a
        ld hl,HimemImage        ; финал - на своё место, пока цел теневой экран
        ld de,HIMEM
        ld bc,HimemLen
.hm     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec bc
        ld a,b
        or c
        jp nz,.hm
.again
        ld hl,InitTab           ; клавиши и буквы меню
        ld de,KeyTab
        ld b,InitTabEnd-InitTab
.it     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        jp nz,.it
        ld hl,#ACE1
        ld (Seed),hl
        ld a,3
        ld (StarIdx),a
        ld a,#FF
        ld (TxtMask),a
        ld a,4
        ld (ShootCounter),a
        ld a,7
        ld (CometLaunch),a
        ld a,1
        ld (CometLaunch4),a
        ld a,1
        ld (Stage),a
        call ClearVideo
        jp Intro

; ================================================================================
;  Экран
; ================================================================================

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
        ld a,h
        rrca            ; H чётный
        add a,VIDH
        ld (.vh+1),a
.row    ld c,(hl)
        inc h
        ld e,(hl)
        dec h
        ld a,c
        or e
        jp z,.vh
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
        call Color8
        ENDIF
        ld (PC_),a
        ld a,(de)
        ld (.or+1),a
        ld a,(bc)
.or     or 0
.vh     ld b,0
        ld c,l
        ld (bc),a
        inc l
        ld a,l
.end    cp 0
        jp nz,.row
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

Func36: SPR_BEGIN Func36       ; стереть там, где экран совпал со спрайтом
        ld a,(de)
        cp (hl)
        jp nz,.s
        ld (hl),0
.s
        SPR_END Func36

Func40: SPR_BEGIN Func40       ; вывести там, где пусто
        ld a,(hl)
        or a
        jp nz,.s
        ld a,(de)
        ld (hl),a
.s
        SPR_END Func40

; спрайты с маской: пары (маска, данные)
Func10: SPR_BEGIN Func10       ; стереть по маске
        ld a,(de)
        cpl
        and (hl)
        ld (hl),a
        inc de
        SPR_END Func10

MaskOr: SPR_BEGIN MaskOr       ; только данные, наложение
        inc de
        ld a,(de)
        or (hl)
        ld (hl),a
        SPR_END MaskOr

; маска, затем данные туда, где после маски пусто (шар на фоне земли)
MaskBehind: SPR_BEGIN MaskBehind
        ld a,(de)
        cpl
        and (hl)
        ld (hl),a
        inc de
        jp nz,.s
        ld a,(de)
        ld (hl),a
.s
        SPR_END MaskBehind

; копия экран -> буфер DE
GetRect: SPR_BEGIN GetRect
        ld a,(hl)
        ld (de),a
        SPR_END GetRect
; буфер DE -> экран
PutRect: SPR_BEGIN PutRect
        ld a,(de)
        ld (hl),a
        SPR_END PutRect

; Func12 - платформа с растяжением. HL - адрес БК, A - масштаб.
; Высота 30+6*A. Верхние 7 и нижние 15 строк - во всю ширину, между ними мачта
; шириной 2 байта (остальные байты спрайта там пустые).
Func12: ld (PlScale),a
        call L2S
        push hl
        ld de,PlatformSprite
        ld b,PlatfW
.c1     push bc         ; верх
        push hl
        ld b,7
        call PlRows
        pop hl
        inc h
        ld bc,30*2-14
        ex de,hl
        add hl,bc
        ex de,hl
        pop bc
        dec b
        jp nz,.c1
        pop hl
        push hl
        inc h
        inc h
        inc h
        ld a,l
        add a,7
        ld l,a
        push hl
        ld de,PlatformSprite+3*60+14
        call PlMast
        pop hl
        inc h
        ld de,PlatformSprite+4*60+14
        call PlMast
        ; низ: L после мачты
        pop de
        ld h,d
        push de
        ld de,PlatformSprite+15*2
        ld b,PlatfW
.c2     push bc
        push hl
        ld b,15
        call PlRows
        pop hl
        inc h
        ld bc,30*2-30
        ex de,hl
        add hl,bc
        ex de,hl
        pop bc
        dec b
        jp nz,.c2
        pop hl
        ; вывод на экран
        push hl
        ld bc,PlatfW*256+7
        call Flush
        pop hl
        push hl
        ld a,l
        add a,7
        ld l,a
        ld a,(PlScale)
        ld c,a
        add a,a
        add a,c
        add a,a
        add a,8
        ld c,a          ; 6*масштаб+8
        add a,l
        ld (PlBot),a
        inc h
        inc h
        ld b,4
        call Flush
        pop hl
        ld a,(PlBot)
        ld l,a
        ld bc,PlatfW*256+15
        jp Flush

PlMast: ld c,3          ; три растянутых участка
.m1     push bc
        ld a,(PlScale)
        ld b,a
.m2     push bc
        push de
        ld b,2
        call PlRows
        pop de
        pop bc
        dec b
        jp nz,.m2
        pop bc
        dec c
        ret z           ; третий: дальше сразу 15 нижних строк
        push bc
        ld b,4
        call PlRows
        pop bc
        jp .m1

PlRows: ld a,(de)       ; B строк одного столбца
        cpl
        and (hl)
        inc de
        ld c,a
        ld a,(de)
        or c
        ld (hl),a
        inc de
        inc l
        dec b
        jp nz,PlRows
        ret

; Func20/Func04 - мерцающие звёзды. Стирание и вывод совмещены в один проход.
Func20: ld hl,GameStars
Stars:  ld a,(hl)
        inc hl
.star   push af
        ld b,(hl)       ; прежний кадр 0..4
        ld a,(StarIdx)
        ld (hl),a       ; новый - в таблицу
        ld c,a
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)       ; DE - адрес в тени
        inc hl
        push hl
        ex de,hl        ; HL - экран
        ; кадр k занимает строки 4-k..4+k: берём больший из двух
        ld a,c
        cp b
        jp nc,.big
        ld a,b
.big    ld d,a          ; k
        ld a,4
        sub d
        ld e,a          ; первая строка
        add a,l
        ld l,a
        ld a,d
        add a,a
        inc a
        ld (.hgt+1),a
        add a,l
        ld (.e1+1),a
        ld a,e
        add a,a
        ld (.skip1+1),a ; до того же места в правом столбце: 9-(2k+1)
        ld (.skip2+1),a
        ld a,b          ; адреса кадров = начало страницы + k*18
        call .fr
        ld d,a
        ld a,c
        call .fr
        ld c,a
        ld e,d
        ld b,high StarSprites
        ld d,b
        push hl
        call .cl
.skip1  ld a,0
        add a,e
        ld e,a
.skip2  ld a,0
        add a,c
        ld c,a
        pop hl
        push hl
        inc h
        call .cl
        pop hl
        ld b,2
.hgt    ld c,0
        call Flush
        call NextStar
        pop hl
        pop af
        dec a
        jp nz,.star
        ret
.fr     add a,a         ; A*18+E, портит только флаги и ячейку
        ld (.t+1),a
        add a,a
        add a,a
        add a,a
.t      add a,0
        add a,e
        ret
.cl     ld a,(hl)
        or a
        jp z,.p1
        ex de,hl
        cp (hl)         ; на экране то, что рисовали? тогда меняем
        ex de,hl
        jp nz,.s1
.p1     ld a,(bc)
        ld (hl),a
.s1     inc e
        inc c
        inc l
        ld a,l
.e1     cp 0
        jp nz,.cl
        ret

; следующий кадр звезды: 0..4 и обратно
NextStar:
        ld a,(StarIdx)
        ld b,a
        ld a,(StarDir)
        or a
        ld a,b
        jp z,.up
        or a
        jp z,.flip      ; до нуля дошли - растём
        dec a
        jp .set
.up     cp 4
        jp nz,.inc
        ld a,2
.flip   ld b,a
        ld a,(StarDir)
        cpl
        ld (StarDir),a
        ld a,b
.inc    inc a
.set    ld (StarIdx),a
        ret

; Func00 - очистка экрана диагональными зубчатыми линиями
Func00: call ClearShadow
        ld a,C_BLUE
        ld (PC_),a
        ld a,64
        ld (WipeCnt),a
        ld hl,(high SHADOW)*256+255     ; R4: левый нижний угол, вверх
        ld (WipeA),hl
        ld hl,(high SHADOW+63)*256+0    ; R3: правый верхний угол, вниз
        ld (WipeB),hl
        jp .draw
.loop   call SplPoll
        ld a,1          ; стираем прошлую линию
        call WipeLine
        ld hl,(WipeA)
        ld a,l
        sub 4
        ld l,a
        ld (WipeA),hl
        ld hl,(WipeB)
        ld a,l
        add a,4
        ld l,a
        ld (WipeB),hl
        ld a,(WipeCnt)
        or a
        ret z
.draw   xor a
        call WipeLine
        ld bc,450       ; ~5 мс
        call Delay
        ld hl,WipeCnt
        dec (hl)
        jp .loop

; ступенчатая линия из двух концов. A=0 - рисовать, 1 - стирать
WipeLine:
        ld (WipeOp),a
        ld hl,(WipeA)
        ex de,hl
        ld hl,(WipeB)
.seg    call WipeRun
        ex de,hl
        dec l
        dec l
        dec l
        call WipeRun            ; второй конец идёт вверх
        ld a,l
        sub 5
        ld l,a
        ex de,hl
        inc d
        dec h
        ld a,h
        cp high SHADOW-1
        ret z                   ; ушли за левый край
        ld a,l
        or a
        ret z                   ; ушли за нижний край
        jp .seg

; четыре точки x 4 строки: HL - координаты в формате тени. HL += 4 строки. Портит A,BC
WipeRun:
        ld a,h
        rrca
        ld c,#F0
        jp nc,.l
        ld c,#0F
.l      and #7F
        add a,VIDH
        push hl
        ld h,a
        ld a,(WipeOp)
        or a
        ld a,c
        jp nz,.clr
        REPT 4
        ld a,c
        or (hl)
        ld (hl),a
        inc l
        ENDR
.e      ld a,l
        pop hl
        ld l,a
        ret
.clr    cpl
        ld c,a
        REPT 4
        ld a,c
        and (hl)
        ld (hl),a
        inc l
        ENDR
        jp .e

; Func30 - бегущая волна искажения. Соседние байты БК меняются местами
; полосой, потом следующей полосой возвращаются на место.
Func30: ld h,high SHADOW
        ld b,1
        call Wave
        ld h,high SHADOW
.l      ld b,2
        push hl
        call Wave
        pop hl
        inc h
        inc h
        ld a,h
        cp high SHADOW+62
        jp nz,.l
        ld b,1
Wave:   ld l,0          ; H - столбец, B - число слов
        ld a,b
        ld (WaveW),a
.row    ld a,(WaveW)
        ld b,a
        push hl
.w      ld d,(hl)
        inc h
        ld a,(hl)
        ld (hl),d
        dec h
        ld (hl),a
        inc h
        inc h
        dec b
        jp nz,.w
        pop hl
        push hl
        ld a,(WaveW)
        add a,a
        ld b,a
        ld c,1
        ld a,SPK1
        ld (CTL),a
        call Flush
        ld a,SPK0
        ld (CTL),a
        pop hl
        inc l
        jp nz,.row
        ret

; ---- текст --------------------------------------------------------------------------
; Знак A в тень. HL - тень. HL сохраняется
PutChar:
        push hl
        push hl
        ld l,a
        ld h,0
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl       ; *10
        ld de,Font
        add hl,de
        ex de,hl
        pop hl
        ld c,10
.row    ld a,(de)
        inc de
        push de
        ld e,a
        ld b,4
        push hl
.n      ld a,e          ; два бита шрифта -> четыре красные точки
        rra
        ld e,a
        ld a,0
        jp nc,.z1
        ld a,#0F
.z1     ld d,a
        ld a,e
        rra
        ld e,a
        ld a,d
        jp nc,.z2
        or #F0
.z2     push hl
        ld hl,TxtMask
        and (hl)                ; #FF - красный, #55 - синий
        pop hl
        ld (hl),a
        inc h
        dec b
        jp nz,.n
        pop hl
        pop de
        inc l
        dec c
        jp nz,.row
        pop hl
        ret

; Func104 - строка: DE - текст (#FF - конец), HL - тень. Выход: DE за строкой
PutStr: ld a,(de)
        inc de
        cp #FF
        ret z
        push de
        call PutChar
        push hl
        ld bc,4*256+10
        call Flush
        pop hl
        ld a,h
        add a,4
        ld h,a
        pop de
        jp PutStr

; DrawText: HL - список адресов (первый и приращения, 0 - конец), DE - строки
DrawText:
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
.l      push hl
        push bc
        ld h,b
        ld l,c
        call L2S
        call PutStr
        pop bc
        pop hl
        ld a,(hl)
        inc hl
        push af
        or (hl)
        jp z,.end
        pop af
        push hl
        ld h,(hl)
        ld l,a
        add hl,bc
        ld b,h
        ld c,l
        pop hl
        inc hl
        jp .l
.end    pop af
        ret

; ================================================================================
;  Звук и задержки
; ================================================================================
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

; Func72 - звук с повышением тона. HL - блок: длит., тон, тон, ..., 0
Func72: ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ex de,hl
        ld (SndDur),hl
        ex de,hl
.note   call SplPoll
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        or e
        ret z
        push hl
        ld hl,(SndDur)
        ex de,hl        ; HL - тон, DE - длительность
        xor a
        ld (SndFrac),a
.per    ld a,SPK1
        ld (CTL),a
        call Half
        ld a,SPK0
        ld (CTL),a
        call Half
        ld a,(SndFrac)  ; тон -= 8/9 (в оригинале -1 своих единиц)
        sub #E4
        ld (SndFrac),a
        jp nc,.nb
        dec hl
.nb     dec de
        ld a,d
        or e
        jp nz,.per
        pop hl
        jp .note

; Func14 - звучание набора: пары (длительность, тон), 0 - конец
Func14: ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        or e
        ret z
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        push hl
        ld h,b
        ld l,c
.per    ld a,SPK1
        ld (CTL),a
        call Half
        ld a,SPK0
        ld (CTL),a
        call Half
        dec de
        ld a,d
        or e
        jp nz,.per
        pop hl
        jp Func14

; Func50 - одна нота фоновой музыки; она же задаёт темп игры
Func50: ld a,(MusicOff)
        or a
        jp nz,.mute
        ld hl,(CurNote)
        ld de,-EndMelody
        push hl
        add hl,de
        ld a,h
        or l
        pop hl
        jp nz,.ok
        ld hl,Melody2
.ok     ld c,(hl)
        inc hl
        ld (CurNote),hl
        ld a,c
        or a
        jp p,.go
.mute   ld de,MUSIC_LEN*2       ; пауза той же длины
.q      dec de
        ld a,d
        or e
        jp nz,.q
        jp .keys
.go     ld b,c
        ld de,MUSIC_LEN
.l      dec b                   ; 48 тактов = 24 мкс, как в оригинале
        jp nz,.w
        ld a,SPK1
        ld (CTL),a
        ld b,c
        ld a,SPK0
        ld (CTL),a
.w      ld a,a
        or a
        dec de
        ld a,d
        or e
        jp nz,.l
.keys
        ; включение/выключение музыки
        ld hl,KeyTab+1*3
        call TestKey
        jp nz,.n3
        xor a
        ld (MusicOff),a
        ret
.n3     ld hl,KeyTab+2*3
        call TestKey
        ret nz
        ld a,1
        ld (MusicOff),a
        ret

; ================================================================================
;  Клавиатура
; ================================================================================
KeyFire:                ; Z - нажата горелка
        ld hl,KeyTab
        jp TestKey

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

; Func16 - мигают звёзды, ждём клавишу
Func16: call WaitRelease
.l      ld bc,950               ; ~90 мс
.d      push bc
        call IsPressed
        pop bc
        jp z,.seed
        dec bc
        ld a,b
        or c
        jp nz,.d
        call Func20
        call Random
        jp .l
.seed   ld hl,(Seed)            ; вместо таймера БК: случайность - миг нажатия
        add hl,bc
        ld a,h
        or l
        jp nz,.ok
        inc l                   ; ноль генератору нельзя
.ok     ld (Seed),hl
        xor a
        ret

; Func112 - пауза
Func112:
        ld hl,KeyTab+3*3
        call TestKey
        ret nz
        call Func16
        jp WaitRelease

; ================================================================================
;  Случайные числа: Z или NZ. Портит A,HL
; ================================================================================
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

; ================================================================================
;  Воздушные потоки (Func26)
; ================================================================================
; HL - адрес БК, A - байт. HL сохраняется
AirDot: ld (.v+1),a
        ld a,h
        cp high SHADOW          ; выше экрана - не рисуем (БК портил бы память)
        ret c
        push hl
        push de
        push bc
        call L2S
.v      ld (hl),0
        ld a,h                  ; вывод одной клетки: как в Flush
        and #FE
        ld h,a
        rrca
        add a,VIDH
        ld (.vh+1),a
        ld c,(hl)
        inc h
        ld e,(hl)
        ld a,c
        or e
        jp z,.vh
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
        call Color8
        ENDIF
        ld (PC_),a
        ld a,(de)
        ld (.or+1),a
        ld a,(bc)
.or     or 0
.vh     ld h,0
        ld (hl),a
        pop bc
        pop de
        pop hl
        ret

Func26: ld hl,AirFlow
        ld c,10
        ld b,1                  ; направление
.el     ld e,(hl)
        inc hl
        ld d,(hl)               ; DE - старый адрес
        dec hl
        push de
        ld a,e
        and 63
        jp nz,.nl
        ld a,b                  ; в начале строки и влево - в конец строки
        inc a
        jp nz,.mv
        ld a,e
        or 63
        ld e,a
        jp .set                 ; оригинал: 4$ не выполняется
.nl     cp 63
        jp nz,.mv
        ld a,b
        dec a
        jp nz,.mv
        ld a,e
        and #C0
        ld e,a
        jp .set
.mv     ld a,b
        dec a
        jp z,.r
        dec de
        jp .set
.r      inc de
.set    ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        pop de
        push bc
        ld b,4
.er     xor a                   ; стираем по старым параметрам
        ex de,hl
        call AirDot
        inc hl
        ex de,hl
        ld a,(hl)
        inc hl
        or a
        jp z,.same
        ld a,e
        sub 128
        ld e,a
        jp nc,.same
        dec d
.same   dec b
        jp nz,.er
        pop bc
        ld a,c                  ; смена направления через каждую пару
        rrca
        jp nc,.nn
        ld a,b
        cpl
        inc a
        ld b,a
.nn     dec c
        jp nz,.el

        ld hl,AirFlow
        ld c,10
.dr     ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld b,4
.d1     ld a,273o
        ex de,hl
        call AirDot
        inc hl
        ex de,hl
        push hl
        call Random
        pop hl
        ld (hl),0
        jp z,.n2
        ld (hl),2
        ld a,e
        sub 128
        ld e,a
        jp nc,.n2
        dec d
.n2     inc hl
        dec b
        jp nz,.d1
        dec c
        jp nz,.dr
        ret

; ================================================================================
;  Луна
; ================================================================================
Func34: ld a,20
        ld (MoonPass),a
Func42: xor a
        ld (MoonPhase),a
        ld hl,MoonCnt
        ld (hl),21
        inc hl
        ld (hl),22
        inc hl
        ld (hl),21
        ld hl,72276o
        ld (MoonAddr),hl
        ret

; Выход: CY - время вышло
MoonStep:
        ld a,(MoonMoves)
        or a
        jp nz,.draw
        inc a
        ld (MoonMoves),a
        call .cntptr
        dec (hl)
        jp nz,.incr
        ld a,(MoonPhase)
        cp 2
        jp z,.done
        inc a
        ld (MoonPhase),a
.incr   ld a,(MoonPhase)
        ld hl,MoonIncr
        add a,a
        ld e,a
        ld d,0
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        ld (MoonAdd),hl
        jp .draw
.done   call Func42
        ld a,64
        ld (MoonMoves),a
        ld hl,MoonPass
        dec (hl)
        ret nz                  ; CY=0 после dec? - сбрасываем явно ниже
        scf
        ret
.draw   ld hl,(MoonAddr)
        call L2S
        ld (MoonOld),hl
        ld de,MoonSprite
        ld bc,3*256+19
        call Func36
        ld hl,(MoonAdd)
        ld a,h
        or l
        ld (MoonMvd),a
        ex de,hl
        ld hl,(MoonAddr)
        add hl,de
        ld (MoonAddr),hl
        ld hl,0
        ld (MoonAdd),hl
        ld hl,(MoonAddr)
        call L2S
        push hl
        ld de,MoonSprite
        ld bc,3*256+19
        call Func40
        ld hl,(MoonOld)
        ld bc,3*256+19
        ld a,(MoonMvd)
        or a
        call nz,Flush
        pop hl
        ld bc,3*256+19
        call Flush
        ld hl,MoonMoves
        dec (hl)
        or a
        ret
.cntptr ld a,(MoonPhase)
        ld hl,MoonCnt
        add a,l
        ld l,a
        ret

; ================================================================================
;  Фон этапа и платформы
; ================================================================================
DrawGameScr1:
        ld hl,71203o            ; земля, два раза
        call .gr
        ld hl,71243o
        call .gr
        ld hl,(high SHADOW+2)*256+229   ; море: с адреса 74502 до 75677
        ld b,62
.sea0   ld (hl),125o
        inc h
        dec b
        jp nz,.sea0
        ld h,high SHADOW
.sea1   ld l,230
        ld b,9
.sea2   ld (hl),125o
        inc l
        dec b
        jp nz,.sea2
        inc h
        ld a,h
        cp high SHADOW+64
        jp nz,.sea1
        ld hl,high SHADOW*256+239       ; низ экрана
        ld b,16
.br     push bc
        push hl
        ld de,BrickSprite
        ld bc,4*256+17
        call Func06
        pop hl
        ld a,h
        add a,4
        ld h,a
        pop bc
        dec b
        jp nz,.br
        ld hl,high SHADOW*256+202
        ld bc,64*256+54
        jp Flush
.gr     call L2S
        ld de,GroundSprite
        ld bc,32*256+27
        jp Func06

; подъём платформы с шаром
AnimGameScr0:
        ld hl,71200o
        ld (PlAddr),hl
        ld a,3
        ld (PlS0),a
        ld b,29
.l      push bc
        ld hl,Melody3
        call Func14
        ld hl,(PlAddr)
        call L2S
        ld de,PlatformSprite
        call PlErase7
        ld hl,(PlAddr)
        ld de,-3176o
        add hl,de
        push hl
        call L2S
        ld de,BalloonSprite0
        ld bc,4*256+BalH
        call Func10
        pop hl
        ld de,-600o
        add hl,de
        call L2S
        push hl
        ld de,BalloonSprite0
        ld bc,4*256+BalH
        call MaskOr
        pop hl
        ld bc,4*256+BalH+6
        call Flush
        ld hl,(PlAddr)
        push hl
        ld de,-600o
        add hl,de
        ld (PlAddr),hl
        ld a,(PlS0)
        inc a
        ld (PlS0),a
        call Func12
        pop hl
        call L2S                ; стёртые края прежней чаши
        ld bc,PlatfW*256+7
        call Flush
        call Func20
        pop bc
        dec b
        jp nz,.l
        ret

; стереть по маске 7 верхних строк платформы: HL - тень
PlErase7:
        ld bc,PlatfW*256+7
; B столбцов по C строк из спрайта высотой 30 (пары), DE - начало
PlErase:
        push bc
        push de
        push hl
.r      ld a,(de)
        cpl
        and (hl)
        ld (hl),a
        inc de
        inc de
        inc l
        dec c
        jp nz,.r
        pop hl
        inc h
        pop de
        ex de,hl
        ld bc,60
        add hl,bc
        ex de,hl
        pop bc
        dec b
        jp nz,PlErase
        ret

; стартовая платформа опускается
AnimGameScr1:
        ld hl,(PlatformStart)
        call L2S
        ld de,PlatformSprite
        ld c,9
        ld a,3
.l      push af
        push hl
        push de
        push bc
        ld b,PlatfW
        call PlErase
        pop bc
        pop de
        pop hl
        ld a,l
        push af                 ; начало стёртого
        add a,c
        ld l,a
        ld a,c
        add a,a
        add a,e
        ld e,a
        jp nc,.nc
        inc d
.nc     push de
        push hl
        ld e,c                  ; вывод стёртого (мачта - столбцы 2..5)
        pop hl
        pop bc                  ; BC - спрайт
        pop af
        push bc
        push hl
        ld l,a
        ld c,e
        ld a,c
        cp 9
        ld b,PlatfW
        jp z,.w8
        inc h
        inc h
        ld b,4
.w8     call Flush
        pop hl
        ; ищем конец растянутого участка: слово в столбцах 2,3
        inc h
        inc h
        ld d,(hl)
        inc h
        ld e,(hl)
        dec h
.scan   inc l
        inc l
        ld a,(hl)
        cp d
        jp nz,.fnd
        inc h
        ld a,(hl)
        dec h
        cp e
        jp z,.scan
.fnd    dec h
        dec h
        pop de
        ld c,4
        pop af
        dec a
        jp nz,.l
        ld hl,(PlatformStart)
        ld de,600o
        add hl,de
        ld (PlatformStart),hl
        ld a,(YDn)
        jp Func12

; платформа едет вправо
AnimGameScr2:
        ld a,(MoveRt)
        ld e,a
        ld a,72537o & 255
        sub e
        ld l,a
        ld h,high 72537o
        call L2S
        push hl
        ld de,SpriteBuffer
        ld bc,PlatfW*256+36
        call PutRect
        pop hl
        push hl
        inc h
        ld de,SpriteBuffer
        ld bc,PlatfW*256+36
        call GetRect
        pop hl
        push hl
        ld bc,1*256+36          ; освободившийся столбец
        call Flush
        ld a,(MoveRt)
        ld e,a
        ld a,(72537o & 255)+1
        sub e
        ld l,a
        ld h,high 72537o
        ld a,1
        call Func12
        pop hl
        ret

; посадочная платформа поднимается
AnimGameScr3:
        ld hl,(PlatformFinish)
        call L2S
        ld de,PlatformSprite
        call PlErase7
        ld hl,(PlatformFinish)
        ld de,-600o
        add hl,de
        ld (PlatformFinish),hl
        push hl
        call L2S
        ld a,l
        add a,6
        ld l,a
        ld bc,PlatfW*256+7
        call Flush
        pop hl
        ld a,(YUp)
        ld c,a
        ld a,7
        sub c
        push af
        ld a,c
        dec a
        ld (YUp),a
        pop af
        jp Func12

; ================================================================================
;  Шар
; ================================================================================
; HL - тень -> DE - спрайт для чётной/нечётной позиции
BalSpr: ld de,BalloonSprite0
        ld a,h
        rrca
        ret nc
        ld de,BalloonSprite1
        ret

; вывод общей области старого (BalOld) и нового положения шара
BalFlush:
        ld hl,(BallonAddr)
        call L2S
        ex de,hl
        ld hl,(BalOld)          ; HL - старое, DE - новое
        ld a,h
        cp d
        jp c,.x
        ld h,d
.x      ld a,l
        sub e
        jp nc,.up
        cpl                     ; едем вниз: верх - старый
        inc a
        jp .y
.up     ld l,e
.y      add a,BalH
        ld c,a
        ld b,5
        ld a,h
        cp high SHADOW+60
        jp nz,Flush
        dec b
        jp Flush

; прорисовка шара на фоне поверхности (DrawBallon4), приращение в Delta
DrawBallon4:
        ld hl,(BallonAddr)
        call L2S
        ld (BalOld),hl
        ld de,BalBuffer
        ld bc,4*256+BalH
        call PutRect
        ld hl,(Delta)
        ex de,hl
        ld hl,(BallonAddr)
        add hl,de
        ld (BallonAddr),hl
        call L2S
        push hl
        ld de,BalBuffer
        ld bc,4*256+BalH
        call GetRect
        pop hl
        call BalSpr
        ld bc,4*256+BalH
        call MaskBehind
        jp BalFlush

; Func24 - огонь горелки
Func54: call KeyFire
        ret nz
        ld a,(FlameSw)
        cpl
        ld (FlameSw),a
        or a
        ld de,SpriteFlame
        jp z,.f
        ld de,SpriteFlame+6
.f      ld hl,(BallonAddr)
        ld bc,2101o
        add hl,bc
        call L2S
        push hl
        ld bc,2*256+3
        call Func06
        pop hl
        ld bc,2*256+3
        jp Flush

; HL-DE: Z - равно, CY - HL<DE
CpHD:   ld a,h
        cp d
        ret nz
        ld a,l
        cp e
        ret

; Func62 - уменьшение счёта
Func62: ld hl,Score+3
.l      ld a,(hl)
        dec a
        ld (hl),a
        ret p
        ld (hl),9
        dec hl
        ld a,l
        cp low Score-1
        jp nz,.l
        ret

; Func46 - очистка буфера под шаром
Func46: ld hl,BalBuffer
        ld b,4*BalH
        xor a
.l      ld (hl),a
        inc hl
        dec b
        jp nz,.l
        ret

; ================================================================================
;  Этап 1
; ================================================================================
; начать этап (Stage)
RestartStage:
        ld sp,STACK
        ld a,(Stage)
        dec a
        jp z,StartStage1
        cp 4-1                  ; у этапов 4 и 5 вводного экрана нет
        jp nc,StartStage1
        jp StageIntro

StartStage1:
        ld sp,STACK
        ld hl,HeadAddr          ; очистить всё, что относится к голове
        ld b,HeadOffs-HeadAddr
        xor a
.ch     ld (hl),a
        inc hl
        dec b
        jp nz,.ch
        ld a,2
        ld (HeadCnt),a
        ld a,(Stage)
        cp 5
        ld hl,Sound23
        call z,Func72
        ld hl,Sound8
        call Func72
        ld a,5                  ; шар выдерживает 5 попаданий
        ld (CannonHitCount),a
        ld (NeedFirst),a
        ld a,2                  ; и две кометы, третья - смертельна
        ld (CometHitCount),a
        ld hl,73572o
        ld (CannonAddr),hl
        ld hl,BulletBuffer
        ld b,(BulletsNum+CometsNum)*4  ; буферы снарядов и комет подряд
        xor a
.cb     ld (hl),a
        inc hl
        dec b
        jp nz,.cb
        ld hl,Score
        ld (hl),2
        inc hl
        ld (hl),5
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0
        ld a,1
        ld (MoonMoves),a
        ld hl,AirFlowInit       ; потоки - в исходное положение
        ld de,AirFlow
        ld b,AirFlowInitEnd-AirFlowInit
.cp     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        jp nz,.cp
        call Func00
        call DrawGameScr1
        ld hl,72500o            ; часть экрана под будущей платформой
        call L2S
        ld de,SpriteBuffer
        ld bc,PlatfW*256+36
        call GetRect
        call AnimGameScr0
        call Func16
        call Func34
        call Func46
        call Func30
        ld hl,40202o
        ld (BallonAddr),hl
        ld hl,0
        ld (FirePower),hl
        ld hl,Melody2
        ld (CurNote),hl
        ld hl,72537o
        ld (PlatformFinish),hl
        ld hl,43400o
        ld (PlatformStart),hl
        ld a,5
        ld (YUp),a
        ld a,31
        ld (MoveRt),a
        ld (YDn),a

; ---- большой цикл игры ------------------------------------------------------------
GameLoop:
        ld a,(YDn)
        or a
        jp z,.g4
        call AnimGameScr1
        ld hl,YDn
        dec (hl)
        jp .g10
.g4     ld a,(MoveRt)
        or a
        jp z,.g9
        call AnimGameScr2
        ld hl,MoveRt
        dec (hl)
        jp .g10
.g9     ld a,(YUp)
        or a
        call nz,AnimGameScr3
.g10    call Func20             ; звёзды

        ; уровень горелки 0..256, шаг 16
        call KeyFire
        ld hl,(FirePower)
        jp nz,.nofire
        ld a,h
        or a
        jp nz,.fok              ; максимум
        ld de,16
        add hl,de
        jp .fset
.nofire ld a,l
        and #EF
        ld l,a
        or h
        jp z,.fset
        ld de,-32
        add hl,de
.fset   ld (FirePower),hl
.fok
        ; ветер: зависит от высоты, (строка/8) & 7
        ld hl,(BallonAddr)
        ld a,h
        rrca
        and 7
        ld de,1
        jp z,.wind              ; 0 - вправо
        dec a
        jp z,.half1
        dec a
        jp z,.calm
        dec a
        jp z,.half3
        dec a
        jp nz,.calm
.left   ld de,-1                ; 4 - влево
        jp .wind
.half1  ld a,(Tog1)             ; 1 - вправо через раз
        cpl
        ld (Tog1),a
        or a
        jp nz,.calm
        jp .wind
.half3  ld a,(Tog3)             ; 3 - влево через раз
        cpl
        ld (Tog3),a
        or a
        jp z,.calm
        jp .left
.calm   ld de,0
.wind   ; DE += 64 - (FirePower & ~63)
        ld hl,(FirePower)
        ld a,l
        and #C0
        cpl
        ld l,a
        ld a,h
        cpl
        ld h,a
        inc hl
        add hl,de
        ld de,64
        add hl,de
        ld (Delta),hl

        ld hl,(BallonAddr)
        ld de,40300o+1
        call CpHD
        jp nc,.g26
        ld a,(Delta)            ; у верхней границы
        and 177o
        ld (Delta),a
        xor a
        ld (Delta+1),a
.g26    ld hl,(BallonAddr)
        ld de,63000o
        call CpHD
        jp c,.g27
        ; нижняя зона: сели или промахнулись
        ld hl,(Delta)
        inc hl
        ld a,l
        and #40
        or #40
        ld l,a
        ld (Delta),hl
        ld hl,(BallonAddr)
        ld de,63300o+1
        call CpHD
        jp c,.g29
        ld de,3375o
        add hl,de               ; HL - точка под шаром
        IF CHEAT
        jp FinishStage
        ENDIF
        ld de,-67137o           ; HL - FinishAddr
        add hl,de               ; -2..0 - посадка
        ld a,h
        or l
        jp z,FinishStage
        ld a,h
        inc a
        jp nz,.side
        ld a,l
        cp -2
        jp nc,FinishStage
        ; сели криво: оригинал сверяет +4, +3..-1, -2
.side   ld a,h
        or a
        jp nz,.neg
        ld a,l
        cp 3                    ; 1,2 - правее цели
        jp nc,.miss
        cp 2
        jp nz,.stay
        ld hl,1
        jp .sd
.neg    ld a,l
        cp -4                   ; -4,-3 - левее цели
        jp c,.miss
        ld a,h
        inc a
        jp nz,.miss
        ld a,l
        cp -4
        jp nz,.stay
        ld hl,-1
.sd     ld (Delta),hl
        jp .g29
.stay   ld a,(Delta)
        and #BF
        ld (Delta),a
        jp .g29
.miss   ld hl,(BallonAddr)
        ld de,65600o+1
        call CpHD
        jp c,.g29
        ld de,73000o
        call CpHD
        jp c,.b4
        ld a,(Delta)            ; на земле: взлёт только с горелкой
        and #BF
        ld (Delta),a
        call KeyFire
        jp nz,.g30
.b4     call DrawBallon4
        jp .g30

.g27    call Func46
        ld hl,(BallonAddr)
        ld a,l
        and 63
        jp nz,.g28
        ld a,(Delta)            ; левый край
        and ~76o & 255
        ld (Delta),a
        jp .g29
.g28    cp 60
        jp nz,.g29
        ld a,(Delta)            ; правый край
        and #FE
        ld (Delta),a

.g29    ld hl,(BallonAddr)      ; перерисовать шар
        call L2S
        ld (BalOld),hl
        ld bc,4*256+BalH
        ld de,0
        call Func22
        ld hl,(Delta)
        ex de,hl
        ld hl,(BallonAddr)
        add hl,de
        ld (BallonAddr),hl
        call L2S
        call BalSpr
        ld bc,4*256+BalH
        call MaskOr
        call BalFlush

.g30    call Func50             ; музыка
        call Func62             ; счёт
        call Func112            ; пауза
        ld hl,KeyTab+4*3        ; выход в меню
        call TestKey
        jp z,StartGameMenu
        ld a,(Stage)
        cp 2
        call z,Proc2St
        ld a,(Stage)
        cp 3
        call z,Proc3St
        ld a,(Stage)
        cp 4
        call z,Proc4St
        ld a,(Stage)
        cp 5
        call z,Proc5St
        call Func54             ; огонь
        call Func26             ; облака
        call MoonStep
        jp c,StageTimeOut
        jp GameLoop

; ================================================================================
;  Завершение этапа
; ================================================================================
StageTimeOut:
        ld hl,datTimeOut
        ld de,strTimeOut
        call DrawText
FailWait:
        ld hl,Sound21
        call Func72
        call CheckKey
        jp GoTryAgain

; одна строка экрана E наружу, с паузой 27 мс
OutRow: push de
        ld h,high SHADOW
        ld l,e
        ld bc,64*256+1
        call Flush
        ld bc,2000
        call Delay
        pop de
        ret
; C чёрных строк начиная с E
BlankRows:
        ld h,high SHADOW
        ld l,e
.x      ld (hl),0
        inc h
        ld a,h
        cp high SHADOW+64
        jp nz,.x
        push bc
        call OutRow
        pop bc
        inc e
        dec c
        jp nz,BlankRows
        ret

; В оригинале экран прокручивается аппаратно на полную высоту, и итоговая картинка
; строится сверху вниз. Здесь она строится в том же порядке без прокрутки.
FinishStage:
        ld sp,STACK
        call Func30
        ld de,0                 ; 5 нижних строк кирпичей - наверх
.top    ld h,high SHADOW
.t1     ld a,e
        add a,251
        ld l,a
        ld a,(hl)
        ld l,e
        ld (hl),a
        inc h
        ld a,h
        cp high SHADOW+64
        jp nz,.t1
        call OutRow
        inc e
        ld a,e
        cp 5
        jp nz,.top
        ld c,34
        call BlankRows
        ; счёт - в строку результата
        ld hl,strSuccess
        ld de,ResText
        ld b,7*17
.cs     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        jp nz,.cs
        ld hl,Score
        ld de,ResText+4*17+6
        ld b,4
.sc     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        jp nz,.sc
        ld a,39
        ld (TxtRow),a
        ld hl,ResText
        ld b,7
.line   push bc
        ld a,(TxtRow)
        ex de,hl
        ld l,a
        ld h,high SHADOW
.ch     ld a,(de)
        inc de
        cp #FF
        jp z,.eol
        push de
        call PutChar
        pop de
        ld a,h
        add a,4
        ld h,a
        jp .ch
.eol    push de
        ld a,(TxtRow)
        ld e,a
        ld b,10
.tr     push bc
        call OutRow
        pop bc
        inc e
        dec b
        jp nz,.tr
        ld c,16
        call BlankRows
        ld a,e
        ld (TxtRow),a
        pop hl
        pop bc
        dec b
        jp nz,.line
        ld a,(TxtRow)
        ld e,a
        ld c,30
        call BlankRows
        ; рамка по бокам
        call FrameSides
        ld hl,high SHADOW*256
        ld bc,1*256+0
        call Flush
        ld hl,(high SHADOW+62)*256
        ld bc,2*256+0
        call Flush
        ld hl,Sound26
        call Func72
        call WaitRelease
.w      call IsPressed
        jp nz,.w
        ld hl,Sound27
        call Func72
        call Func74
        ld a,(Stage)
        cp LASTSTAGE
        jp z,GameFinish         ; игра пройдена
        inc a
        ld (Stage),a
        jp GameMenu             ; рамка уже на экране

FrameSides:
        ld l,0
.fr     ld a,l
        rrca
        ld a,356o
        ld b,273o
        jp nc,.f1
        ld a,273o
        ld b,356o
.f1     ld h,high SHADOW
        ld (hl),a
        ld h,high SHADOW+63
        ld (hl),b
        inc l
        jp nz,.fr
        ret

; ================================================================================
;  Вводный экран этапов 2..
; ================================================================================
StageIntro:
        call Func74
        ld a,#55
        ld (TxtMask),a
        ld a,(Stage)
        cp 2
        ld hl,datInfoStg2
        ld de,strInfoStg2
        jp z,.txt
        ld hl,datInfoStg3
        ld de,strInfoStg3
.txt    call DrawText
        call OutAuthor
        ld hl,Sound12
        call Func72
        call CheckKey
        jp StartStage1          ; дальше этап строится как первый

; ================================================================================
;  Этап 2: пушка
; ================================================================================
; Func122 - передвинуть пушку, A - приращение (+1/-1)
Func122:
        ld (CanStep),a
        ld hl,(CannonAddr)
        call L2S
        push hl
        ld de,CanScrBuffer
        ld bc,5*256+23
        call PutRect
        pop hl
        ld a,(CanStep)
        ld b,a
        add a,h
        cp h
        ld c,h
        ld h,a
        jp c,.l                 ; влево: новый край и есть левый
        ld a,c
.l      ld (CanX),a
        ld a,(CannonAddr)
        add a,b
        ld (CannonAddr),a
        call CannonPut
        ld a,(CanX)
        ld h,a
        ld bc,6*256+23
        cp high SHADOW+59
        jp nz,Flush
        dec b
        jp Flush
; Func124 - запомнить фон и нарисовать пушку. HL - тень. Сохраняет L
CannonPut:
        push hl
        push hl
        ld de,CanScrBuffer
        ld bc,5*256+23
        call GetRect
        pop hl
        ld de,CannonSprite
        ld bc,5*256+23
        call MaskPut
        pop hl
        ret

MaskPut: SPR_BEGIN MaskPut      ; маска и данные сразу
        ld a,(de)
        cpl
        and (hl)
        ld (hl),a
        inc de
        ld a,(de)
        or (hl)
        ld (hl),a
        SPR_END MaskPut

; ---- один столбец (снаряд). HL - тень, C - высота. Строки 244..255 - это
; отрицательные строки (выше экрана), их пропускаем. Портят A,DE,C,L
ColClr: ld a,l
        cp 244
        jp nc,.s
        ld (hl),0
.s      inc l
        dec c
        jp nz,ColClr
        ret
ColMask: ld a,l
        cp 244
        jp nc,.s
        ld a,(de)
        cpl
        and (hl)
        ld (hl),a
        inc de
        ld a,(de)
        or (hl)
        ld (hl),a
        dec de
.s      inc de
        inc de
        inc l
        dec c
        jp nz,ColMask
        ret
ColOr:  ld a,l
        cp 244
        jp nc,.s
        ld a,(de)
        or (hl)
        ld (hl),a
.s      inc de
        inc l
        dec c
        jp nz,ColOr
        ret
ColFlush:
        ld a,l
        cp 244
        jp c,.ok
        add a,c                 ; остаток ниже верхнего края
        ret nc
        ret z
        ld c,a
        ld l,0
.ok     ld b,1
        jp Flush

; вспышка (ShootSprite) в HL: рисовать, звук DE, стереть
Flash:  push de
        push hl
        ld de,ShootSprite
        ld c,7
        call ColOr
        pop hl
        push hl
        ld c,7
        call ColFlush
        pop hl
        ex (sp),hl
        call Func72
        pop hl
        push hl
        ld c,7
        call ColClr
        pop hl
        ld c,7
        jp ColFlush

; Func126 - выстрел: вспышка над стволом
Func126:
        ld hl,(CannonAddr)
        ld de,-1076o
        add hl,de
        call L2S
        push hl
        ld de,MuzzleBuf
        ld bc,1*256+7
        call GetRect
        pop hl
        push hl
        ld de,ShootSprite       ; здесь - с заменой фона
        ld bc,1*256+7
        call PutRect
        pop hl
        push hl
        ld c,7
        call ColFlush
        ld hl,Sound15
        call Func72
        pop hl
        push hl
        ld de,MuzzleBuf
        ld bc,1*256+7
        call PutRect
        pop hl
        ld c,7
        jp ColFlush

; ---- усложнения второго этапа, вызывается каждый тик
Proc2St:
        ld a,(NeedFirst)
        or a
        jp z,.p1
        xor a
        ld (NeedFirst),a
        ld hl,(CannonAddr)
        call L2S
        call CannonPut
        ld bc,5*256+23
        call Flush
.p1     ld b,255                ; столбец пушки; 255 - платформа ещё едет
        ld a,(YUp)
        or a
        jp nz,.p4
        ld a,(CannonAddr)
        and 63
        ld b,a
        ld a,(BallonAddr)
        and 63
        cp b
        jp z,.left
        jp c,.left
        ld a,b                  ; пушка левее шара
        cp 64-5
        jp z,.p4
        ld a,1
        jp .mv
.left   ld a,b
        or a
        jp z,.p4
        ld a,-1
.mv     push bc
        call Func122
        pop bc
.p4     ld a,(ShootCounter)
        and 47o
        ld (ShootCounter),a
        jp nz,.p14
        ld a,b                  ; под посадочной вышкой не стреляет
        sub 30
        cp 6
        jp c,.p14
        ld a,40
        ld (ShootCounter),a
        ld hl,BulletBuffer
        ld b,BulletsNum
.find   ld a,(hl)
        inc hl
        or (hl)
        jp z,.free
        inc hl
        inc hl
        inc hl
        dec b
        jp nz,.find
        jp .p14
.free   push hl
        call Func126
        ld hl,(CannonAddr)
        ld de,-3176o
        add hl,de
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        inc hl
        inc hl
        ld (hl),0               ; летит вверх
.p14    ld hl,BulletBuffer
        ld b,BulletsNum
.fly    push bc
        push hl
        ld (BulPtr),hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        or e
        jp z,.next
        ld a,(hl)
        ex de,hl                ; HL - адрес БК
        or a
        jp nz,.dn
        call Func130
        jp .hit
.dn     call Func132
.hit    ld a,(CannonHitCount)
        or a
        jp z,GoFail
.next   pop hl
        ld de,4
        add hl,de
        pop bc
        dec b
        jp nz,.fly
        ld hl,ShootCounter
        dec (hl)
        ret

; записать HL в адрес текущего снаряда
BulSet: ex de,hl
        ld hl,(BulPtr)
        ld (hl),e
        inc hl
        ld (hl),d
        ex de,hl
        ret

; Func130 - полёт снаряда вверх. HL - адрес БК
Func130:
        push hl
        call L2S
        push hl
        ld c,7
        call ColClr
        pop hl
        pop de                  ; DE - старый адрес, HL - тень
        push hl
        ld hl,-300o
        add hl,de
        push hl
        ld hl,7*64              ; дошёл до верха?
        add hl,de
        ld a,h
        and high 137000o
        pop hl
        jp nz,.go
        dec hl
        call BulSet
        inc de                  ; DE - ячейка адреса+1
        ex de,hl
        ld (hl),#FF             ; дальше - вниз
        pop hl
        ld c,7
        jp ColFlush
.go     call BulSet
        ld (BulAdr),hl
        pop de                  ; тень старого места не нужна
        call L2S
        push hl
        ld de,BulletUp
        ld c,7
        call ColMask
        pop hl
        ld c,10
        call ColFlush
        ; дальше проверка попадания

; HitCheck - снаряд BulAdr против шара
HitCheck:
        ld hl,(BallonAddr)
        ld de,-600o
        add hl,de
        ld a,l
        and 63
        ld b,a                  ; B - левый столбец шара
        ld a,(BulAdr)
        and 63
        sub b
        ret c
        cp 4
        ret nc
        ld c,a                  ; C - столбец относительно шара
        ld a,l
        and #C0
        ld l,a
        ex de,hl                ; DE - строка верха (адрес)
        ld hl,(BulAdr)
        ld a,l
        and #C0
        ld l,a
        call CpHD
        ret c                   ; выше шара
        push hl
        ld hl,3000o
        add hl,de
        ex de,hl
        pop hl
        ld a,d
        cp h
        jp c,.low
        jp nz,.hit
        ld a,e
        cp l
        jp nc,.hit
.low    ld a,b                  ; ниже - только средние столбцы (корзина)
        inc a
        and 63
        ld b,a
        ld a,(BulAdr)
        and 63
        sub b
        ret c
        cp 2
        ret nc
        push hl
        ld hl,1200o             ; 4200-3000
        add hl,de
        ex de,hl
        pop hl
        ex de,hl
        call CpHD
        ret c
.hit    ld hl,(BulAdr)
        call L2S
        push hl
        ld c,7
        call ColClr
        pop hl
        ld de,Sound17
        call Flash
        ld hl,CannonHitCount
        dec (hl)
        ld a,1                  ; и сразу следующий выстрел
        ld (ShootCounter),a
BulFree: ld hl,(BulPtr)
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        ret

; Func132 - падение снаряда. HL - адрес БК
Func132:
        push hl
        call L2S
        push hl
        ld c,4
        call ColClr
        pop hl
        pop de
        push hl
        ld hl,4*64
        add hl,de
        push de
        ld de,71000o
        call CpHD
        pop de
        jp c,.go
        pop hl                  ; у земли: вспышка на 2 строки выше
        push de
        ld c,4
        call ColFlush
        call BulFree
        pop hl
        ld de,-200o
        add hl,de
        call L2S
        ld de,Sound16
        jp Flash
.go     ld hl,200o
        add hl,de
        call BulSet
        call L2S
        ld de,BulletDn
        ld c,4
        call ColMask
        pop hl
        ld c,6
        jp ColFlush

; ================================================================================
;  Этап 3: кометы
; ================================================================================
Proc3St:
        ld a,(CometLaunch)
        or a
        jp nz,.p5
        ld a,13
        ld (CometLaunch),a
        ld hl,CometBuffer
        ld b,CometsNum
.find   ld a,(hl)
        or a
        jp z,.free
        inc hl
        inc hl
        inc hl
        inc hl
        dec b
        jp nz,.find
        jp .p5
.free   ld (hl),1
        inc hl
        inc hl
        push hl
        call CometRnd           ; строка 0..134, столбец 59
        call RowAdr
        or 59
        ld e,a
        pop hl
        ld (hl),e
        inc hl
        ld (hl),d
.p5     ld hl,CometLaunch
        dec (hl)
        ld hl,CometBuffer
        ld b,CometsNum
.fly    ld a,(hl)
        or a
        jp z,.next
        push bc
        push hl
        call Func134
        pop hl
        pop bc
.next   ld de,4
        add hl,de
        dec b
        jp nz,.fly
        ret

; случайная строка A = 0..134
CometRnd:
        ld b,8
.rnd    call Random
        dec b
        jp nz,.rnd
        ld a,(Seed)
        and 127
        ld c,a
        ld a,(Seed+1)
        and 7
        add a,c
        ret
; A - строка -> DE = 40000 + строка*64, A = E
RowAdr: ld e,a
        rrca
        rrca
        and 63
        or high 40000o
        ld d,a
        ld a,e
        rrca
        rrca
        and #C0
        ld e,a
        ret

; ================================================================================
;  Этап 4: кометы с двух сторон
; ================================================================================
Proc4St:
        ld a,(NeedFirst)
        or a
        jp z,.p2
        xor a
        ld (NeedFirst),a
        ld a,24                 ; первые кометы - с задержкой
        ld (CometDelay),a
.p2     ld hl,CometDelay
        ld a,(hl)
        or a
        jp z,.p3
        dec (hl)
        ret
.p3     ld a,(CometLaunch4)
        or a
        jp nz,.p8
        ld a,7
        ld (CometLaunch4),a
        ld hl,CometBuffer
        ld b,CometsNum4
.find   ld a,(hl)
        or a
        jp z,.free
        inc hl
        inc hl
        inc hl
        inc hl
        dec b
        jp nz,.find
        jp .p8
.free   push hl
        call CometRnd
        and ~64                 ; строки 0..63, изредка 128..134
        call RowAdr
        pop hl
        ld a,(Seed+1)
        rlca
        ld (hl),3               ; справа налево или слева направо
        jp nc,.new
        ld (hl),1
        ld a,e
        or 59
        ld e,a
.new    inc hl
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
.p8     ld hl,CometLaunch4
        dec (hl)
        ld hl,CometBuffer
        ld b,CometsNum4
.fly    ld a,(hl)
        or a
        jp z,.next
        push bc
        push hl
        cp 3
        jp c,.left
        call Func140
        jp .fl1
.left   call Func134
.fl1    pop hl
        pop bc
.next   ld de,4
        add hl,de
        dec b
        jp nz,.fly

; Func142 - столкновения комет: каждая с каждой следующей
        ld hl,CometBuffer
        ld b,CometsNum4-1
.c1     push bc
        push hl
        ld (Coll1),hl
.c2     ld de,4
        add hl,de
        push bc
        push hl
        ld (Coll2),hl
        call Func144
        pop hl
        pop bc
        dec b
        jp nz,.c2
        pop hl
        ld de,4
        add hl,de
        pop bc
        dec b
        jp nz,.c1
        ret

; Func144 - кометы Coll1 и Coll2 встретились? Тогда гибнут обе
Func144:
        ld a,(hl)
        or a
        ret z
        inc hl
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)               ; BC - адрес второй
        ld hl,(Coll1)
        ld a,(hl)
        or a
        ret z
        inc hl
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)               ; DE - адрес первой
        ld hl,1106o
        add hl,bc
        call DeHl
        ret nc                  ; первая ниже
        ld hl,1106o
        add hl,de
        ld a,c
        sub l
        ld a,b
        sbc a,h
        ret nc                  ; вторая ниже
        ld a,e
        and 63
        ld l,a
        ld a,c
        and 63
        sub l                   ; разность столбцов -5..5
        add a,5
        cp 11
        ret nc
        push bc
        ld hl,(Coll1)
        ld (hl),0
        ld hl,(Coll2)
        ld (hl),0
        ex de,hl
        call CometClr
        pop hl
        call CometClr
        ld hl,Sound22
        jp Func72
; стереть комету по адресу HL
CometClr:
        call L2S
        push hl
        ld bc,6*256+10
        call Func22
        pop hl
        ld bc,6*256+10
        jp Flush

; Func140 - комета летит вправо-вниз. HL - элемент буфера
Func140:
        ld (CometPtr),hl
        inc hl
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        ld (CometAdr),hl
        call L2S
        ld bc,6*256+10
        call Func22             ; стереть
        call Func136
        jp c,Func134.gone       ; врезалась в шар
        ld hl,(CometAdr)
        ld a,l
        and 63
        cp 58
        jp z,Func134.gone       ; долетела до правого края
        ld de,65                ; строкой ниже, столбцом правее
        add hl,de
        ex de,hl
        ld hl,(CometPtr)
        ld a,(hl)
        ld b,a
        xor 7                   ; кадры 3 и 4 чередуются
        ld (hl),a
        inc hl
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
        ex de,hl
        ld a,b
        cp 3
        ld de,CometR1
        jp z,.spr
        ld de,CometR2
.spr    call L2S
        push hl
        ld bc,6*256+10
        call PutRect
        pop hl
        dec h                   ; общая область старого и нового места
        dec l
        ld bc,7*256+11
        jp Flush

; Func134 - комета летит влево-вниз. HL - элемент буфера
Func134:
        ld (CometPtr),hl
        inc hl
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        ld (CometAdr),hl
        call L2S
        ld bc,6*256+10
        ld de,0
        call Func22             ; стереть
        call Func136
        jp c,.gone              ; врезалась в шар
        ld hl,(CometAdr)
        ld a,l
        and 63
        jp z,.gone              ; долетела до левого края
        ld de,63                ; строкой ниже, столбцом левее
        add hl,de
        ex de,hl
        ld hl,(CometPtr)
        ld a,(hl)
        ld b,a
        xor 3                   ; кадры 1 и 2 чередуются
        ld (hl),a
        inc hl
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
        ex de,hl
        ld de,CometL1
        dec b
        jp z,.spr
        ld de,CometL2
.spr    call L2S
        push hl
        ld bc,6*256+10
        call PutRect
        pop hl
        dec l                   ; общая область старого и нового места
        ld bc,7*256+12
        jp Flush
.gone   ld hl,(CometPtr)
        ld (hl),0
        ld hl,(CometAdr)
        call L2S
        ld bc,6*256+10
        jp Flush

; Func136 - попала ли комета CometAdr в шар. Выход: CY - попала (шар ещё цел)
Func136:
        ld hl,(BallonAddr)
        ex de,hl
        ld hl,(CometAdr)
        ld bc,1106o
        add hl,bc
        call DeHl               ; шар целиком ниже кометы?
        ret nc
        ld hl,(BallonAddr)
        ld bc,3304o
        add hl,bc
        ex de,hl
        ld hl,(CometAdr)
        call CpHD               ; комета ниже шара?
        ret nc
        ld a,(BallonAddr)
        and 63
        ld b,a
        ld a,(CometAdr)
        and 63
        ld c,a
        add a,5
        cp b
        ret z
        ccf
        ret nc                  ; c+5 <= b
        ld a,b
        add a,4
        ld b,a
        ld a,c
        cp b
        ret nc                  ; c >= b+4
        ld hl,(CometAdr)        ; комета уже стёрта - показать это до звука
        call L2S
        ld bc,6*256+10
        call Flush
        ld hl,Sound22
        call Func72
        ld hl,CometHitCount
        ld a,(hl)
        or a
        jp z,GoFail
        dec (hl)
        scf
        ret
; CY=1, если DE < HL
DeHl:   ld a,e
        sub l
        ld a,d
        sbc a,h                 ; CY - DE < HL
        ret

; ================================================================================
;  Этап 5: голова падает, взрывается и разлетается осколками
; ================================================================================
Proc5St:
        ld a,(HeadCnt)
        or a
        jp nz,.p2
        ld a,48
        ld (HeadCnt),a
        call CometRnd
        ld a,(Seed)
        and 74o                 ; столбец 0, 4, .. 60, самый верх
        ld l,a
        IF !EARLYHEAD
        ld a,(HeadSeen)         ; первая голова этапа не должна появиться рядом
        or a                    ; с шаром (столбцы 0..12): сдвигаем на 16 байт
        jp nz,.far
        inc a
        ld (HeadSeen),a
        ld a,l
        cp 16
        jp nc,.far
        or 16
        ld l,a
.far
        ENDIF
        ld h,high 40000o
        ld (HeadAddr),hl
        call CometRnd
        ld a,(Seed)
        and 31
        add a,6
        ld (HeadLife),a
.p2     call Func146
        call Func150
        ld hl,HeadCnt
        dec (hl)
        ret

; Func146 - полёт головы и встреча с шаром
Func146:
        ld hl,(HeadAddr)
        ld a,h
        or a
        ret z
        push hl
        call L2S
        push hl
        ld bc,3*256+14
        call Func22             ; стереть
        ld hl,HeadLife
        dec (hl)
        pop hl
        jp nz,.fly
        ld bc,3*256+14
        call Flush
        pop hl
        ld de,701o              ; отсюда полетят осколки
        add hl,de
        ld (HeadCenter),hl
        ld hl,0
        ld (HeadAddr),hl
        ret
.fly    push hl
        ld a,l                  ; 4 строками ниже
        add a,4
        ld l,a
        ld de,SpriteBoshka
        ld bc,3*256+14
        call Func06
        pop hl
        ld bc,3*256+18
        call Flush
        pop hl
        ld de,400o
        add hl,de
        ld (HeadAddr),hl
        ex de,hl                ; DE - голова
        ld hl,(BallonAddr)
        push hl
        ld hl,1503o
        add hl,de
        ld b,h
        ld c,l
        pop hl
        ld a,l                  ; шар целиком ниже головы?
        sub c
        ld a,h
        sbc a,b
        ret nc
        ld a,l
        and 63
        ld c,a                  ; C - столбец шара
        push bc
        ld bc,3304o
        add hl,bc
        pop bc
        call DeHl               ; голова ниже шара?
        ret nc
        ld a,e
        and 63
        sub c                   ; по столбцам пересечение при -2..3
        add a,2
        cp 6
        ret nc
        jp GoFail               ; встреча смертельна

; Func150 - осколки головы
Func150:
        ld hl,HeadBul
        ld b,HeadBulNum
.cl     push bc
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ex de,hl
        ld a,h
        or a
        call nz,BulClr3
        pop hl
        pop bc
        dec b
        jp nz,.cl
        ld hl,(HeadCenter)
        ld a,h
        or a
        jp z,.move
        ex de,hl                ; взрыв: все осколки в центре
        ld hl,HeadCenter
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld b,HeadBulNum
.fill   ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        dec b
        jp nz,.fill
        ld hl,Sound24
        call Func72
.move   ld hl,HdOffsTbl
        ld (HeadOffs),hl
        ld hl,HeadBul
        ld b,HeadBulNum
.m1     push bc
        push hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,d
        or a
        call nz,HeadBulMove
        pop hl
        inc hl
        inc hl
        pop bc
        dec b
        jp nz,.m1
        ret

; осколок: HL - ячейка адреса + 1, DE - адрес БК.
; Как в оригинале, приращения раздаются по порядку только уцелевшим осколкам
HeadBulMove:
        dec hl
        ld (BulPtr),hl
        ld hl,40400o
        ld bc,152*64            ; вышел за верх - появится внизу
        call CpHD
        jp nc,.wrap
        ld hl,65000o-1
        call CpHD
        jp nc,.nowrap
        ld bc,-152*64           ; и наоборот
.wrap   ex de,hl
        add hl,bc
        ex de,hl
.nowrap ld hl,(HeadOffs)
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ld (HeadOffs),hl
        ex de,hl
        add hl,bc
        call BulSet
        push hl
        call L2S
        push hl
        ld de,HeadBullet
        ld bc,1*256+3
        call PutRect
        pop hl
        ld bc,1*256+3
        call Flush
        pop de                  ; DE - осколок; попал в шар?
        ld hl,100o
        add hl,de
        ld b,h
        ld c,l
        ld hl,(BallonAddr)
        ld a,c
        sub l
        ld a,b
        sbc a,h
        ret c                   ; выше шара
        ld bc,3304o
        add hl,bc
        call CpHD
        ret c                   ; ниже
        ld a,l
        and 63
        ld b,a                  ; столбец шара + 4
        ld a,e
        and 63
        ld c,a
        ld a,b
        sub c
        ret c
        cp 5
        ret nc
        ld hl,CannonHitCount
        dec (hl)
        jp z,GoFail
        ex de,hl
        call BulClr3
        ld hl,(BulPtr)
        ld (hl),0
        inc hl
        ld (hl),0
        ld hl,Sound25
        jp Func72

; стереть осколок по адресу БК HL
BulClr3:
        call L2S
        push hl
        ld bc,1*256+3
        call Func22
        pop hl
        ld bc,1*256+3
        jp Flush

HdOffsTbl: dw -3,-300o,3,300o,-102o,-177o,102o,177o

; ---- шар сбит
GoFail: ld sp,STACK
        ld hl,(BallonAddr)
        call L2S
        push hl
        ld de,BalloonSprite0
        ld bc,4*256+BalH
        call Func10
        pop hl
        ld bc,4*256+BalH
        call Flush
        ld hl,SpriteBlow1
        ld de,Sound18
        call Blow
        ld hl,SpriteBlow2
        ld de,Sound19
        call Blow
        ld hl,SpriteBlow3
        ld de,Sound20
        call Blow
        ld hl,datYouDied
        ld de,strYouDied
        call DrawText
        jp FailWait
; кадр взрыва HL со звуком DE
Blow:   push hl
        push de
        ex de,hl
        call .pos
        call Func06
        call .fl
        ld bc,1140
        call Delay
        pop hl
        call Func72
        pop de
        call .pos
        call Func10a
        call .fl
        ld bc,1140
        jp Delay
.pos    ld hl,(BallonAddr)
        ld bc,1100o
        add hl,bc
        call L2S
        ld bc,4*256+17
        ret
.fl     call .pos
        jp Flush
Func10a: SPR_BEGIN Func10a      ; стереть по самому спрайту
        ld a,(de)
        cpl
        and (hl)
        ld (hl),a
        SPR_END Func10a

        include "intro.asm"
FirstRun: db 1
        include "data.inc"
        include "melody.inc"
        ASSERT $ <= SHADOW
; финал исполняется в HIMEM; этот образ может заходить на теневой экран
HimemImage:
        DISP HIMEM
        include "final.asm"
HimemEnd:
        ENT
HimemLen equ HimemEnd-HIMEM
        ASSERT HimemEnd <= STACK-160
endprog:
        ASSERT endprog <= VARS
        IF COLOR8
        savebin "bally8.bin",startprog,endprog-startprog
        ELSE
        savebin "bally5.bin",startprog,endprog-startprog
        ENDIF

; ================================================================================
;  Переменные
; ================================================================================
        org VARS
Seed    ds 2
StarIdx ds 1
StarDir ds 1
WipeA   ds 2
WipeB   ds 2
WipeCnt ds 1
WipeOp  ds 1
WaveW   ds 1
SndDur  ds 2
SndFrac ds 1
CurNote ds 2
MusicOff ds 1
MoonPass ds 1
MoonPhase ds 1
MoonCnt ds 3
MoonMoves ds 1
MoonAddr ds 2
MoonAdd ds 2
MoonOld ds 2
MoonMvd ds 1
PlScale ds 1
PlBot   ds 1
PlAddr  ds 2
PlS0    ds 1
PlatformStart ds 2
PlatformFinish ds 2
YDn     ds 1
MoveRt  ds 1
YUp     ds 1
BallonAddr ds 2
BalOld  ds 2
Delta   ds 2
FirePower ds 2
FlameSw ds 1
Tog1    ds 1
Tog3    ds 1
TxtRow  ds 1
TxtMask ds 1
Stage   ds 1
NeedFirst ds 1
CannonHitCount ds 1
CannonAddr ds 2
CanStep ds 1
CanX    ds 1
ShootCounter ds 1
BulPtr  ds 2
BulAdr  ds 2
MuzzleBuf ds 7
BulletBuffer ds BulletsNum*4
CometBuffer ds CometsNum*4      ; кадр (0 - пусто, 1, 2), 0, адрес БК
CometPtr ds 2
CometAdr ds 2
CometHitCount ds 1
CometLaunch ds 1
CometLaunch4 ds 1
CometDelay ds 1
HeadAddr ds 2                    ; 0 - головы нет
HeadLife ds 1
HeadCnt ds 1
HeadSeen ds 1                   ; первая голова этапа уже была
HeadCenter ds 2                  ; где взорвалась, 0 - нигде
HeadBul ds HeadBulNum*2           ; адреса осколков
HeadOffs ds 2
Coll1   ds 2
Coll2   ds 2
CanScrBuffer ds 5*23
Score   ds 4
AirFlow ds 60
BalBuffer ds 4*BalH
SpriteBuffer ds PlatfW*36
ResText ds 7*17
InSplash ds 1
CurCol  ds 1
SpSave  ds 2
SplTop  ds 2
ImgH    ds 1
TmpSnd  ds 6
WtRows  ds 1
WtOff   ds 1
WtStep  ds 1
WtLines ds 1
WtBits  ds 1
BdBreak ds 1
BdLines ds 2                    ; строк на точку, клеток на точку
KeyTab  ds 5*3                  ; горелка, музыка вкл., выкл., пауза, меню
AnimTab ds 5*5
AnimColor ds 1
AnimChr ds 1
MenuItem ds 1
CurOn   ds 1
CurPhase ds 1
MelExit ds 2
RekY    ds 1
RekAmp  ds 1
RekDir  ds 1
RekSeen ds 1
RekP1   ds 1
RekP2   ds 1
RekUp   ds 2
RekDn   ds 2
RekRow  ds 2
AdSeen  ds 1
AdBlank ds 1
AdInd   ds 1
AdLen   ds 1
AdRow   ds 1
AdPtr   ds 2
RocPos  ds 2
RocI    ds 1
Scratch ds 480
VARSEND:
HIMEM   equ VARSEND
