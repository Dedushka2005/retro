; ================================================================================
;  Финал после пятого этапа. Живёт в HIMEM: при запуске копируется туда из конца файла
; ================================================================================
GameFinish:
        ld sp,STACK
        ld a,#55
        ld (TxtMask),a
        ld hl,datCongrat
        ld de,strCongratulations
        call DrawText
        call OutAuthor
        call WaitRelease
        ld hl,Reklama
        call PlayMelody
        ld hl,Sound28
        call Func72
        call Func74
        jp GameFinish

; Func152 - мелодия. HL - куда уйти по нажатию клавиши. Ноты: периоды, тон, пауза
PlayMelody:
        ld (MelExit),hl
        ld hl,FinalMelody
.n      ld e,(hl)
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
.p      ld a,SPK1
        ld (CTL),a
        call Half
        ld a,SPK0
        ld (CTL),a
        call Half
        dec de
        ld a,d
        or e
        jp nz,.p
        pop hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        inc bc
        call Delay
        call IsPressed
        jp nz,.n
        ld hl,(MelExit)
        ld sp,STACK
        jp (hl)

; ---- РЕКЛАМА прыгает, затем раскрывается на весь экран ------------------------------------
RekW    equ 28                  ; клеток в слове
Reklama:
        call Func102
        ld a,C_RED
        ld (PC_),a
        ld hl,Scratch           ; пустая строка и 10 строк по 28 клеток
        ld b,RekW
.bl     ld (hl),0
        inc hl
        dec b
        jp nz,.bl
        ld c,0
.r      ld de,strReklama
        ld b,7
.ch     push bc
        ld a,(de)
        inc de
        push de
        call GlyphAdr
        ld a,e
        add a,c
        ld e,a
        jp nc,.nc
        inc d
.nc     ld a,(de)
        ld b,4
.b      push bc
        ld c,0
        rrca
        jp nc,.z1
        ld c,#F0
.z1     rrca
        ld b,a
        ld a,c
        jp nc,.z2
        or #0F
.z2     ld (hl),a
        inc hl
        ld a,b
        pop bc
        dec b
        jp nz,.b
        pop de
        pop bc
        dec b
        jp nz,.ch
        inc c
        ld a,c
        cp 10
        jp nz,.r
        ; прыжки: размах убывает на четверть
        ld a,240
        ld (RekY),a
        ld a,218
        ld (RekAmp),a
        ld a,1
        ld (RekDir),a
.leg    ld a,(RekAmp)
        ld b,a
.mv     push bc
        ld a,(RekDir)           ; по 2 строки за шаг, последняя нечётная - одна
        dec b
        jp z,.one
        add a,a
.one    ld b,a
        ld a,(RekY)
        add a,b
        ld (RekY),a
        sub 2
        ld l,a
        ld de,Scratch           ; две пустые строки, 7 строк букв, две пустые
        ld b,11
.ln     push bc
        ld h,#98+2
        ld c,#AA                ; строки букв - в шахматном порядке
        ld a,b
        rrca
        jp c,.pt
        ld c,#55
.pt     call RekLine
        pop bc
        inc l
        dec b
        jp nz,.ln
        pop bc
        dec b
        jp z,.turn
        dec b
        jp nz,.mv
.turn
        ld hl,Sound29
        call Func72
        ld a,(RekDir)
        cpl
        inc a
        ld (RekDir),a
        ld a,(RekAmp)
        or a
        rra
        jp z,.big
        ld b,a
        rra
        and #7F
        add a,b
        ld (RekAmp),a
        jp .leg
        ; раскрытие от середины; каждый проход - своим узором
.big    ld (RekSeen),a          ; 0: первый проход клавишей не прервать
.all    ld hl,ReklColorTbl
.pass   ld a,(hl)
        inc hl
        or a
        jp z,.all
        push hl
        ld d,a
        ld e,a
        rrca                    ; соседние строки сдвинуты на точку
        rrca
        ld b,a
        call PairPix
        ld (RekP1),a
        ld d,b
        ld e,b
        call PairPix
        ld (RekP2),a
        ld hl,Scratch+5*RekW    ; строка шрифта 4 и выше
        ld (RekUp),hl
        ld hl,Scratch+6*RekW    ; 5 и ниже
        ld (RekDn),hl
        ld hl,111*256+112       ; H - верхняя строка, L - нижняя
        ld (RekRow),hl
        ld b,5
.gr     push bc
        ld b,20
.li     push bc
        ld a,(RekRow+1)
        ld hl,(RekUp)
        call .line
        ld a,(RekRow)
        ld hl,(RekDn)
        call .line
        ld hl,(RekRow)
        dec h
        inc l
        ld (RekRow),hl
        ld bc,300
        call Delay
        ld a,(RekSeen)
        or a
        jp z,.np
        call IsPressed
        jp z,Game2
.np     pop bc
        dec b
        jp nz,.li
        ld hl,(RekUp)
        ld de,-RekW
        add hl,de
        ld (RekUp),hl
        ld hl,(RekDn)
        ld de,RekW
        add hl,de
        ld (RekDn),hl
        pop bc
        dec b
        jp nz,.gr
        ld a,1
        ld (RekSeen),a
        pop hl
        jp .pass
.line   ex de,hl                ; A - строка, HL - буфер
        ld l,a
        ld h,#98+2
        rrca
        ld a,(RekP1)
        jp c,.odd
        ld a,(RekP2)
.odd    ld c,a
RekLine:
        REPT RekW
        ld a,(de)
        and c
        ld (hl),a
        inc de
        inc h
        ENDR
        ret

; ---- GAME 2 -------------------------------------------------------------------------------
Game2:  ld sp,STACK
        call ClearVideo
        ld a,8
        ld (WtRows),a
        ld a,1
        ld (WtOff),a
        ld a,-1
        ld (WtStep),a
        ld a,1
.g      ld (WtLines),a
        ld c,a                  ; верх: 136-3*(масштаб-1)
        add a,a
        add a,c
        cpl
        add a,136+3+1
        ld l,a
        ld h,#98
        ld de,strGame
        call WideText
        ld hl,SndGrow
        call Func14
        ld a,(WtLines)
        inc a
        cp 12
        jp nz,.g
        xor a
        ld (BdBreak),a
        ld (AdSeen),a
        ld hl,2*256+36
        ld (BdLines),hl
        ld hl,(#98+8)*256+16
        ld de,Font+2*10+1
        call BigDigit
        ld hl,Sound7
        call Func72
        call Func102
AdLoop: ld a,C_RED              ; слово SECOND ромбом
        ld (PC_),a
        ld hl,SecondTab
.s      ld a,(hl)
        inc hl
        or a
        jp z,.snd
        ld (WtLines),a
        ld a,(hl)
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ex de,hl
        ld b,a
        and #7F
        call GlyphAdr
        inc de
.r      ld a,(de)
        inc de
        or a
        jp z,.e
        push de
        push hl
        ld d,a
        ld a,b                  ; сдвиг на полклетки
        rlca
        ld a,d
        jp nc,.ns
        add a,a
.ns     ld d,a
        push bc
        ld b,4
.c      push bc
        ld e,0
        ld a,d
        rrca
        jp nc,.z1
        ld e,#F0
.z1     rrca
        ld d,a
        ld a,e
        jp nc,.z2
        or #0F
.z2     and #AA
        ld e,a
        push hl
        ld a,(WtLines)
        ld c,a
.l      ld (hl),e
        inc l
        dec c
        jp nz,.l
        pop hl
        inc h
        pop bc
        dec b
        jp nz,.c
        pop bc
        pop hl
        ld a,(WtLines)
        add a,l
        ld l,a
        pop de
        jp .r
.e      pop hl
        jp .s
.snd    ld hl,Sound30
        call Func72
        ld a,C_RED
        ld (PC_),a
        ; бегущий текст: экран сдвигается сразу на 2 строки
        ld hl,AdText
        call AdRecord
.scr    call ScrollUp2
        ld l,254
        call AdLine
        ld l,255
        call nz,AdLine
        jp z,.end
        ld a,(AdSeen)
        or a
        jp z,.scr
        call IsPressed
        jp nz,.scr
        jp Rocket
.end    ld a,1
        ld (AdSeen),a
        jp AdLoop

ScrollUp2:
        ld hl,0
        add hl,sp
        ld (SpSave),hl
        ld hl,#9800
.c      ld sp,hl                ; источник - на 2 строки ниже
        pop de
        ld a,16
.l
        REPT 8
        pop de
        ld (hl),e
        inc l
        ld (hl),d
        inc l
        ENDR
        dec a
        jp nz,.l
        inc h
        ld a,h
        cp #B8
        jp nz,.c
        ld hl,(SpSave)
        ld sp,hl
        ret

; следующая запись текста: HL - пустых строк, отступ, длина, знаки
AdRecord:
        ld a,(hl)
        ld (AdBlank),a
        inc hl
        ld a,(hl)
        ld (AdInd),a
        inc hl
        ld a,(hl)
        ld (AdLen),a
        inc hl
        ld (AdPtr),hl
        xor a
        ld (AdRow),a
        ld a,(AdLen)
        or a
        ret
; вывести очередную строку текста в строку экрана L. Z - текст кончился
AdLine: ld h,#98                ; сначала очистить
        ld b,32
        xor a
.c      ld (hl),a
        inc h
        dec b
        jp nz,.c
        ld a,(AdBlank)
        or a
        jp z,.txt
        dec a
        ld (AdBlank),a
        inc a
        ret                     ; NZ
.txt    ld a,(AdInd)
        ld b,a                  ; B - позиция в полуклетках
        or a
        rra
        add a,#98
        ld h,a
        ld a,(AdLen)
        ld c,a
        ex de,hl
        ld hl,(AdPtr)
        ex de,hl
.ch     push bc
        ld a,(de)
        inc de
        push de
        call GlyphAdr
        ld a,(AdRow)
        add a,e
        ld e,a
        jp nc,.nc
        inc d
.nc     ld a,(de)
        ld d,a
        ld c,4
.n      ld e,0                  ; два бита шрифта - четыре точки
        ld a,d
        rrca
        jp nc,.z1
        ld e,#CC
.z1     rrca
        ld d,a
        ld a,e
        jp nc,.z2
        or #33
.z2     ld e,a
        ld a,b
        rrca
        ld a,e
        jp c,.right
        and #F0
        ld (hl),a
        jp .nx
.right  and #0F
        or (hl)
        ld (hl),a
        inc h
.nx     inc b
        dec c
        jp nz,.n
        pop de
        ld a,b
        pop bc
        ld b,a
        dec c
        jp nz,.ch
        ld a,(AdRow)
        inc a
        ld (AdRow),a
        cp 10
        ret nz
        ex de,hl
        jp AdRecord

; ---- ракета улетает над бегущей землёй -----------------------------------------------------
Rocket: ld sp,STACK
        ld a,LASTSTAGE
        ld (Stage),a
        call ClearVideo
        call Func00
        ld hl,(high SHADOW+56)*256+208
        ld (RocPos),hl
        call GroundPrep
        xor a
        ld (RocI),a
.step   call Ground
        ld hl,(RocPos)          ; стереть
        push hl
        ld bc,8*256+15
        ld de,0
        call Func22
        pop hl
        dec h                   ; на 3 строки выше и на байт левее
        ld a,l
        sub 3
        ld l,a
        ld (RocPos),hl
        push hl
        ld de,SpriteRocket
        ld bc,8*256+15
        call Func06
        pop hl
        push hl
        ld a,h                  ; факел
        add a,8
        ld h,a
        ld a,l
        add a,9
        ld l,a
        push hl
        ld bc,2*256+6
        ld de,0
        call Func22
        pop hl
        dec h
        dec l
        dec l
        dec l
        ld a,(RocI)
        rrca
        ld de,RocketFlame1
        jp nc,.f
        ld de,RocketFlame
.f      ld bc,2*256+6
        call Func06
        pop hl
        ld bc,10*256+18
        ld a,h                  ; не вылезать за правый край
        cp high SHADOW+55
        jp c,.fl
        ld b,9
.fl     call Flush
        call Func20
        ld hl,Sound31
        call Func14
        ld bc,1200
        call Delay
        ld hl,RocI
        inc (hl)
        ld a,(hl)
        cp 55
        jp nz,.step
        ld hl,StartGameMenu
        call PlayMelody
        jp StartGameMenu

; земля, сдвинутая вправо на RocI байт. Рисуется сразу в обе половины экрана.
; Чётный и нечётный сдвиги (по 16 клеток) заранее лежат в тени, в строках 225..251:
; страница цвета, страница точек
Ground: ld a,(RocI)
        ld b,a
        or a
        rra
        cpl
        inc a
        and 15
        ld c,a                  ; первая клетка = -(сдвиг/2)
        ld h,#98
.c      push bc
        ld a,b
        rrca                    ; вариант
        ld a,c
        jp nc,.ev
        add a,16
.ev     add a,a
        add a,high SHADOW
        ld d,a
        ld a,h
        ld c,h
        add a,16
        ld b,a
        ld l,225
.r      ld e,l
        ld a,(de)
        ld (PC_),a
        inc d
        ld a,(de)
        dec d
        ld (hl),a
        ld h,b
        ld (hl),a
        ld h,c
        inc l
        ld a,l
        cp 252
        jp nz,.r
        pop bc
        ld a,c
        inc a
        and 15
        ld c,a
        inc h
        ld a,h
        cp #A8
        jp nz,.c
        ret

GroundPrep:
        ld b,0                  ; вариант*16+клетка
.c      push bc
        ld a,b
        add a,a
        add a,high SHADOW
        ld (.page+1),a
        ld a,b
        rlca
        rlca
        rlca
        rlca
        and 1
        ld c,a
        ld a,b
        add a,a
        sub c
        push af
        call .adr
        ld (.left+1),hl
        pop af
        inc a
        call .adr
        ex de,hl
        ld c,225
.r      push de
        ld a,(de)
        ld e,a
.left   ld hl,0
        ld d,(hl)
        inc hl
        ld (.left+1),hl
        call PairPix
.page   ld h,0
        ld l,c
        inc h
        ld (hl),a
        dec h
        ld a,(CurCol)
        ld (hl),a
        pop de
        inc de
        inc c
        ld a,c
        cp 252
        jp nz,.r
        pop bc
        inc b
        ld a,b
        cp 32
        jp nz,.c
        ret
.adr    and 31                  ; столбец A -> GroundSprite + 27*A
        ld l,a
        ld h,0
        ld d,h
        ld e,l
        add hl,hl
        add hl,de               ; *3
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,de               ; *27
        ld de,GroundSprite
        add hl,de
        ret

SndGrow: dw 24,27,0
        include "final.inc"
