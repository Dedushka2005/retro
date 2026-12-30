; ================================================================================
;  GAME 2 (БК0010-01) -> "Специалист". Имена подпрограмм - из оригинала (TrapNN)
; ================================================================================
        device  NOSLOT64K

        IFNDEF  COLOR8
COLOR8  equ 0
        ENDIF
        IFNDEF  STAGESEL
STAGESEL equ 0          ; 1 - цифра 0..8 на титуле: с какого миллиона начать
        ENDIF
        IFNDEF  CHEAT
CHEAT   equ 0           ; 1 - жизни не убывают
        ENDIF
PA      equ #FF00
PB      equ #FF01
PC_     equ #FF02
CTL     equ #FF03
SPK1    equ #0B
SPK0    equ #0A
C_BLUE  equ #C0
        IF COLOR8
C_RED   equ #50
C_GREEN equ #90
C_DIGIT equ #80         ; голубые цифры: на БК синие точки через одну с зелёными
        ELSE
C_RED   equ #40
C_GREEN equ #80
C_DIGIT equ C_BLUE
        ENDIF
SHADOW  equ #4000
VARS    equ #8000
VIDH    equ #98-#20
STACK   equ #8FD0
ROW6    equ %11111011

        org 0
startprog:
        di
        ld sp,STACK
        ld a,#91
        ld (CTL),a
        ld hl,VARS
        ld de,VARSEND
.c      ld (hl),0
        inc hl
        ld a,l
        cp e
        jp nz,.c
        ld a,h
        cp d
        jp nz,.c
        ld hl,InitTab           ; начальные значения, как в коде оригинала
        ld de,InitVars
        ld b,InitTabEnd-InitTab
.i      ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        jp nz,.i
        ld hl,#ACE1
        ld (Seed),hl

; ---- начальный экран (пока вместо заставки и меню)
Title:  ld sp,STACK
        call ClearVideo
        ld hl,#9800+72
        ld de,strGame2
        ld a,8
        call WideText
        ld hl,(high SHADOW+14)*256+190
        ld de,strPause
        call PutLine
        IF STAGESEL
        ld hl,(high SHADOW+10)*256+210
        ld de,strMillion
        call PutLine
        ENDIF
        call CheckKey
        IF STAGESEL
        ld a,%10111111          ; ряд 2: столбцы 2..4 - PC2..0, 5..9 - PA7..3
        ld (PB),a
        ld a,(PA)
        ld c,a
        ld a,(PC_)
        and #0F
        ld b,a
        ld a,c
        cpl
        ld l,a
        ld a,b
        xor #0F
        ld h,a
        add hl,hl               ; к биту 15 сдвигаем: PC2 - "1"
        add hl,hl
        add hl,hl
        add hl,hl
        ld b,0
.dg     inc b
        add hl,hl
        ld a,h
        rlca
        jp c,.df
        ld a,b
        cp 8
        jp nz,.dg
        ld b,0
.df     ld a,b
        ld (StartKM),a
        ENDIF
        call WaitRelease

; ================================================================================
;  Начало игры
; ================================================================================
StartGame:
        ld sp,STACK
        call ClearVideo
        ld hl,GameVars
.c      ld (hl),0
        inc hl
        ld a,l
        cp low GameVarsEnd
        jp nz,.c
        ld a,h
        cp high GameVarsEnd
        jp nz,.c
        ld a,5
        ld (Lives),a
        IF STAGESEL
        ld a,(StartKM)
        ld (MillionKMCount),a
        ENDIF
        ld a,#FF
        ld (DistDrawn+0),a
        ld (DistDrawn+1),a
        ld (DistDrawn+2),a
        ld (DistDrawn+3),a
        ld (DistDrawn+4),a
        ld hl,60067o
        ld (RocketAddr),hl
        xor a                   ; последний ноль пути не меняется
        ld hl,(high SHADOW+40)*256+247
        call PutDigit
        ld hl,(high SHADOW+46)*256+247
        ld de,Font+KM_K*10      ; КМ
        call PutGlyph9
        ld hl,(high SHADOW+50)*256+247
        ld de,Font+KM_M*10
        call PutGlyph9
        call ShowDist
        call ShowDist
        call ShowDist
        call ShowDist
        call ShowDist
        call ShowLives

GameLoop:
        call Trap46             ; звёзды
        call Trap50             ; клавиши
        ; ---- движение ракеты
        ld hl,(RocketAddr)
        ld (ObjOld),hl
        ex de,hl
        ld hl,(GrowRocketAddr)
        add hl,de
        ld a,l
        and 63
        cp 56                   ; правый край
        jp nz,.r1
        dec hl
.r1     cp 2                    ; левый край
        jp nz,.r2
        inc hl
.r2     ld de,74200o
        call CpHD
        jp c,.r3
        ld de,-300o
        add hl,de
.r3     ld de,40100o
        call CpHD
        jp nc,.r4
        ld de,300o
        add hl,de
.r4     ld (RocketAddr),hl
        ld (ObjNew),hl
        ld hl,(ObjOld)
        call L2S
        push hl
        ld de,7*256+5           ; пламя
        call AddS
        ld bc,2*256+6
        call Func22
        ld a,(FlameT)
        cpl
        ld (FlameT),a
        ld hl,(ObjOld)
        ex de,hl
        ld hl,(ObjNew)
        ld a,l
        cp e
        jp nz,.mv
        ld a,h
        cp d
        jp nz,.mv
        pop hl                  ; ракета на месте: цела ли картинка?
        push hl
        ld de,SprRocket
        ld bc,8*256+15
        call CmpRect
        pop hl
        push hl
        jp nz,.mv
        call .flame             ; да - меняем только пламя
        pop hl
        ld de,7*256+5
        call AddS
        ld bc,2*256+6
        call Flush
        jp .rend
.flame  ld de,7*256+5
        call AddS
        ld a,(FlameT)
        or a
        ld de,SprFlame2
        jp z,.fl
        ld de,SprFlame1
.fl     ld bc,2*256+6
        jp PutRect
.mv     pop hl
        ld a,(ObjNew)
        and 63
        cp 17
        jp nc,.fast
        ld bc,8*256+15
        call Func22
        ld hl,(ObjNew)
        call L2S
        push hl
        ld de,SprRocket
        ld bc,8*256+15
        call PutRect
        pop hl
        call .flame
        ld bc,9*256+15
        call FlushMv
        jp .rend
; Вдали от левого края: стираем только след, середину ракеты выводим готовой
.fast   ex de,hl
        ld hl,(ObjNew)
        call L2S
        ex de,hl                ; HL - старое место, DE - новое
        ld a,l
        cp e
        jp z,.hor
        ld b,l
        jp c,.dn                ; вниз - остаются 3 верхние строки, вверх - 3 нижние
        ld a,l
        add a,12
        ld b,a
.dn     push hl
        push de
        ld l,b
        push hl
        ld bc,8*256+3
        call Func22
        pop hl
        pop de
        push de
        ld a,d
        cp h
        jp nc,.m1
        ld h,d
.m1     ld bc,9*256+3
        call FlushN
        pop de
        pop hl
.hor    ld a,d
        cp h
        jp z,.put
        push hl
        push de
        jp nc,.rt
        ld a,h                  ; ушла влево - стереть правый столбец
        add a,7
        ld h,a
.rt     ld bc,1*256+15
        call Func22
        pop de
        pop hl
.put    push hl
        push de
        ex de,hl
        push hl
        ld de,SprRocket
        ld bc,8*256+15
        call PutRect
        pop hl
        call .flame
        pop de
        pop hl
        ld a,h                  ; H - левый край общей области, D - правый
        cp d
        jp c,.x3
        ld b,h
        ld h,d
        ld d,b
.x3     ld l,e
        ld a,(ObjNew)
        rrca
        ld bc,RocketCells
        jp nc,.x4
        ld bc,RocketCells+90
.x4     ld a,(ObjNew)
        and 63
        inc a
        and #FE
        or high SHADOW
        ld e,a                  ; отсюда 3 готовые клетки
        push bc
        push de
        push hl
        sub h                   ; слева от них
        jp z,.x5
        ld b,a
        ld c,15
        call FlushN
.x5     pop hl
        pop de
        push hl
        push de
        ld a,e
        add a,6
        ld h,a
        ld a,d
        add a,9
        sub h                   ; справа, с пламенем
        ld b,a
        ld c,15
        call FlushN
        pop de
        pop hl
        ld a,e
        rrca
        add a,VIDH
        ld h,a
        pop de                  ; DE - готовые клетки
        ld b,3
.x6     push hl
        ld c,15
.x7     ld a,(de)
        ld (PC_),a
        inc de
        ld a,(de)
        ld (hl),a
        inc de
        inc l
        dec c
        jp nz,.x7
        pop hl
        inc h
        dec b
        jp nz,.x6
.rend
        call Trap56             ; пули
        call Trap60             ; путь
        ld a,(MillionKMCount)
        cp 9
        jp nz,.nf
        jp GameWon
.nf     ld hl,Sound8
        call Trap14
        ld a,(DistT)
        cpl
        ld (DistT),a
        or a
        call nz,ShowDist
        call PauseKey
        call Trap62             ; оружейный ящик
        call Weapon0
        call Trap60
        call Trap60
        call Trap60
        call Trap60
        call Trap60
        call Weapon1
        call Weapon2
        call Weapon3
        ld a,(MillionKMCount)
        cp 8
        call nc,Difficulity8
        ld a,(MillionKMCount)
        cp 7
        call nc,Difficulity7
        ld a,(MillionKMCount)
        cp 6
        call nc,Difficulity6
        ld a,(MillionKMCount)
        cp 5
        call nc,Difficulity5
        ld a,(MillionKMCount)
        cp 4
        call nc,Difficulity4
        ld a,(MillionKMCount)
        cp 3
        call nc,Difficulity3
        ld a,(MillionKMCount)
        cp 2
        call nc,Difficulity2
        ld a,(MillionKMCount)
        cp 1
        call nc,Difficulity1
        call Difficulity0
        call LiveBoxProc
        call RocketFragScattrAnim
        call ObjectFragScattrAnim
        jp GameLoop

; HL-DE: CY - HL меньше. Портит A
CpHD:   ld a,l
        sub e
        ld a,h
        sbc a,d
        ret
; HL (тень) + D столбцов и E строк, с переходом через правый край на следующую строку
AddS:   ld a,l
        add a,e
        ld l,a
        ld a,h
        add a,d
        ld h,a
        cp high SHADOW+64
        ret c
        sub 64
        ld h,a
        inc l
        ret

; случайный адрес 0..33777, как таймер БК. HL - результат, портит A,B
Rnd:    ld b,8
.l      call Random
        dec b
        jp nz,.l
        ld a,h
        and #3F
        cp #38
        jp c,.o
        sub #20
.o      ld h,a
        ret
; случайная строка: 40000 + строка*64
RndRow: call Rnd
        ld a,l
        and #C0
        ld l,a
        ld a,h
        add a,#40
        ld h,a
        ret

; ---- вывод ------------------------------------------------------------------------
; одна клетка (2 байта БК): HL - тень (любой из двух столбцов), C - строк
; сохраняет DE; HL,BC портит
FlushC: ld a,h
        and #FE
        ld h,a
        cp #50
        call c,MarkC
        push de
.r      push bc
        ld c,(hl)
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
        jp c,.bl
        ld b,high TabLeftN
        ld d,high TabRightN
.bl     rrca
        rrca
        and #C0
        IF COLOR8
        call Color8
        ENDIF
        ld (PC_),a
        ld a,(bc)
        ld b,a
        ld a,(de)
        or b
.vh     ld e,a
        ld a,h
        rrca
        add a,VIDH
        ld b,a
        ld c,l
        ld a,e
        ld (bc),a
        inc l
        pop bc
        dec c
        jp nz,.r
        pop de
        ret

; вывести общую область старого и нового места. ObjOld, ObjNew - адреса БК, B,C - размер
FlushMv:
        push bc
        ld hl,(ObjOld)
        call L2S
        ex de,hl
        ld hl,(ObjNew)
        call L2S                ; HL - новое, DE - старое
        pop bc
        ld a,h
        sub d
        jp nc,.r                ; |разница столбцов| к ширине, H - меньший
        cpl
        inc a
        jp .w
.r      ld h,d
.w      cp 8                    ; переехали через край - выводим по отдельности
        jp nc,.sep
        add a,b
        ld b,a
        ld a,l
        sub e
        jp nc,.d
        cpl
        inc a
        jp .h
.d      ld l,e
.h      cp 16
        jp nc,.sep
        add a,c
        ld c,a
        jp Flush
.sep    ld hl,(ObjOld)
        call L2S
        ld bc,9*256+18
        call Flush
        ld hl,(ObjNew)
        call L2S
        ld bc,9*256+18
        jp Flush

; прямоугольник HL (B x C) совпадает с DE? NZ - нет
CmpRect:
        push bc
        push hl
.r      ld a,(de)
        cp (hl)
        jp nz,.no
        inc de
        inc l
        dec c
        jp nz,.r
        pop hl
        pop bc
        inc h
        ld a,h
        cp high SHADOW+64
        jp nz,.nw
        ld h,high SHADOW
        inc l
.nw     dec b
        jp nz,CmpRect
        ret
.no     pop hl
        pop bc
        ret

; Спрайт: байты высота, ширина, данные по столбцам.
; HL - адрес БК, DE - спрайт -> HL - тень, DE - данные, B,C - размер
SprAt:  call L2S
        ld a,(de)
        ld c,a
        inc de
        ld a,(de)
        ld b,a
        inc de
        ret
Trap34: call SprAt              ; вывод
        jp PutRect
Trap36: call SprAt              ; наложение
        jp Func06
Trap42: call SprAt              ; очистка
        jp Func22
; то же и сразу на экран
FlushAt:
        call SprAt
        jp Flush
; перенос: стереть ObjSpr с ObjOld (по битам), наложить на ObjNew, показать
MoveSpr:
        ld hl,(ObjSpr)
        ex de,hl
        ld hl,(ObjOld)
        call Trap40
PutNew: ld hl,(ObjSpr)
        ex de,hl
        ld hl,(ObjNew)
        call Trap36
ShowMv: ld hl,(ObjSpr)
        ld c,(hl)
        inc hl
        ld b,(hl)
        jp FlushMv

; ---- звук. HL - длительность, тоны, 0
Trap14: ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
.n      ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ld a,b
        or c
        ret z
        push hl
        push de
        ld h,b
        ld l,c
        call Tone
        pop de
        pop hl
        jp .n
; DE периодов с полупериодом HL
Tone:   ld a,SPK1
        ld (CTL),a
        call Half
        ld a,SPK0
        ld (CTL),a
        call Half
        dec de
        ld a,d
        or e
        jp nz,Tone
        ret

; ================================================================================
;  Клавиатура
; ================================================================================
; Направления складываются, как от джойстика оригинала, и стрелять можно на ходу
Trap50: ld a,ROW6
        ld (PB),a
        ld hl,0
        ld a,(PC_)
        rrca                    ; PC0 - вниз
        jp c,.n1
        ld hl,300o
.n1     rrca                    ; PC1 - вверх
        jp c,.n2
        ld de,-300o
        add hl,de
.n2     ld a,(PA)
        ld b,a
        and %00000100           ; вправо
        jp nz,.n3
        inc hl
.n3     ld a,b
        and %00010000           ; влево
        jp nz,.n4
        dec hl
.n4     ld (GrowRocketAddr),hl
        ld a,b
        cpl
        and %00100000
        ld (FireFlag),a
        ret
; 1 - пауза до нажатия другой клавиши
PauseKey:
        ld a,%10111111
        ld (PB),a
        ld a,(PC_)
        and %0100
        ret nz
        call WaitRelease
.w      call IsPressed
        jp nz,.w
        ret

; ================================================================================
;  Звёзды
; ================================================================================
Trap46: ld hl,StarCnt
        ld de,Stars0
        ld a,0
.arr    ld (StarNo),a
        push hl                 ; счётчик
        push de                 ; массив
        ld a,(hl)
        or a
        jp nz,.dec
        ld (hl),8
        ex de,hl
        inc hl
        ld b,8                  ; свободное место
.f      ld a,(hl)
        or a
        jp z,.new
        inc hl
        inc hl
        dec b
        jp nz,.f
        jp .move
.new    push hl
        call Rnd
        ld a,(StarNo)
        ld de,StarT0
        or a
        jp z,.alt
        dec a
        jp nz,.left
        ld de,StarT1
.alt    ld a,(de)               ; через раз - с верхнего или нижнего края
        cpl
        ld (de),a
        or a
        jp nz,.left
        ld a,l
        and 63
        ld l,a
        ld h,#40
        ld a,(StarNo)
        or a
        jp z,.set
        ld de,35700o
        add hl,de
        jp .set
.left   ld a,l
        and #C0
        ld l,a
        ld a,h
        add a,#40
        ld h,a
.set    call L2S                ; храним сразу адрес в тени
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        pop de
        pop hl
        push hl
        push de
.dec    pop de
        pop hl
        push hl
        push de
        dec (hl)
.move   ld a,(StarNo)
        add a,a
        ld e,a
        ld d,0
        ld hl,StarIncr
        add hl,de
        ld a,(hl)
        ld (.dr+1),a
        inc hl
        ld a,(hl)
        ld (.dc+1),a
        pop hl
        push hl
        ld b,8
.s      push bc
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,d
        or a
        jp z,.nx
        push hl
        ex de,hl
        ld d,h
        ld e,l
        ld a,(hl)               ; вместе со звездой стирается всё, что под ней
        ld (hl),0
        cp #90
        jp nz,.e1
        ld a,h
        xor 1
        ld h,a
        ld a,(hl)               ; вторая половина клетки пуста - сразу стираем
        or a
        jp nz,.e1
        ld a,h
        and #FE
        rrca
        add a,VIDH
        ld h,a
        ld (hl),0
.e2     ld a,e                  ; DE - где была
.dr     add a,0
        ld l,a
        ld a,d
.dc     add a,0
        jp p,.nw                ; H < #80
        sub 64                  ; за правым краем - следующая строка
        inc l
.nw     ld h,a
        cp high SHADOW
        jp z,.off
        ld a,l
        cp 240
        jp nc,.off
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        inc hl
        push hl
        ex de,hl
        ld a,(hl)
        or a
        jp nz,.d1
        ld (hl),#90
        ld a,h
        xor 1
        ld h,a
        ld a,(hl)
        or a
        jp nz,.d2
        ld a,C_GREEN
        ld (PC_),a
        ld a,h
        rrca                    ; H - соседний столбец: CY=1 - точка в левой половине
        ld c,#10
        jp c,.d3
        ld c,#01
.d3     and #7F
        add a,VIDH
        ld h,a
        ld (hl),c
.d4     pop hl
.nx     inc hl
.nx2    pop bc
        dec b
        jp nz,.s
        pop de
        ld hl,16
        add hl,de
        ex de,hl
        pop hl
        inc hl
        ld a,(StarNo)
        inc a
        cp 4
        jp nz,.arr
        ret
.e1     ld h,d
        ld l,e
        ld c,1
        call FlushC
        jp .e2
.d1     or #90
        ld (hl),a
.d2     ld c,1
        call FlushC
        jp .d4
.off    pop hl                  ; улетела; указатель, как в оригинале, не продвигается
        ld (hl),0
        dec hl
        ld (hl),0
        jp .nx2
StarIncr: db 1,1, -1,1, 0,1, 0,2 ; строк, столбцов

; ================================================================================
;  Пули
; ================================================================================
Trap56: ld hl,ShootDelay
        ld a,(hl)
        or a
        jp nz,.dec
        ld a,(FireFlag)
        or a
        jp z,.fly
        ld hl,BulletBuffer+1
        ld b,6
.f      ld a,(hl)               ; нужна тройка пустых мест
        inc hl
        inc hl
        or (hl)
        inc hl
        inc hl
        or (hl)
        jp z,.new
        inc hl
        inc hl
        dec b
        jp nz,.f
        jp .fly
.new    push hl
        ld hl,ShootSnd
        call Trap14
        ld a,6
        ld (ShootDelay),a
        ld hl,(RocketAddr)
        ld de,1275o
        add hl,de
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        dec hl
        push hl
        ld hl,-276o
        add hl,de
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        dec hl
        push hl
        ld hl,-302o
        add hl,de
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        ld hl,ShootDelay
.dec    dec (hl)
.fly    xor a
        ld (LiveN),a
        ld hl,BulletBuffer
        ld b,6
.l      push bc
        ld bc,-102o
        call Trap54
        ld bc,-2
        call Trap54
        ld bc,76o
        call Trap54
        pop bc
        dec b
        jp nz,.l
        ret
; одна пуля: HL - ячейка, BC - приращение. HL += 2
Trap54: ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        or a
        ret z
        push hl
        push bc
        ld a,e
        and 63
        cp 2
        ld b,0
        jp c,.off
        ld a,d
        cp #41                  ; 40400
        jp c,.off
        cp #7B                  ; 75400
        jp nc,.off
        inc b
.off    push bc
        push de
        ex de,hl
        call L2S
        call Clr3
        pop hl
        pop af                  ; рисовать?
        pop bc
        or a
        jp z,.del
        add hl,bc
        ex de,hl
        pop hl
        push hl
        dec hl
        ld (hl),d
        dec hl
        ld (hl),e
        push de
        ld a,l
        ld hl,LiveN
        ld e,(hl)
        inc (hl)
        inc hl
        ld d,0
        add hl,de
        ld (hl),a
        pop hl
        call L2S
        call Put3
        pop hl
        ret
.del    pop hl
        dec hl
        ld (hl),a
        dec hl
        ld (hl),a
        inc hl
        inc hl
        ret

; ================================================================================
;  Пройденный путь: разряд = цифра*10 + (0/1). Единица появляется после первого
;  переноса и сдвигает цифру на строку - так в оригинале
; ================================================================================
Trap60: ld hl,Distance+4
.l      ld a,(hl)
        add a,10
        cp 99
        jp nc,.c
        ld (hl),a
        ret
.c      ld (hl),1
        ld a,l
        cp low (Distance+1)
        dec hl
        jp nz,.l
        push hl
        ld hl,MillionKMCount
        inc (hl)
        ld hl,SoundMillion
        call Trap14
        pop hl
        jp .l

; показать путь: изменившиеся цифры и одну - по кругу (её могли задеть)
ShowDist:
        ld a,(Flag8)
        or a
        ret nz
        ld a,(DistNo)
        dec a
        jp p,.m
        ld a,4
.m      ld (DistNo),a
        ld c,a
        ld b,0
        ld hl,DistDrawn
        add hl,bc
        ld (hl),#FF
        ld hl,Distance
        ld de,DistDrawn
        ld b,0
.l      ld a,(de)
        cp (hl)
        jp z,.n
        ld a,(hl)
        ld (de),a
        push hl
        push de
        push bc
        ld c,a
        ld a,b
        add a,a
        add a,a
        add a,high SHADOW+20
        ld h,a
        ld l,247
        ld a,c
        call PutDigit
        pop bc
        pop de
        pop hl
.n      inc hl
        inc de
        inc b
        ld a,b
        cp 5
        jp nz,.l
        ret
ShowLives:
        ld a,(Lives)
        ld c,a
        add a,a
        add a,a
        add a,c
        add a,a
        ld hl,(high SHADOW+60)*256+247
; A - смещение в цифрах шрифта, HL - тень
PutDigit:
        ld e,a
        ld d,0
        push hl
        ld hl,Font
        add hl,de
        ex de,hl
        pop hl
; DE - 9 строк знака, HL - тень
PutGlyph9:
        ld c,9
; C строк знака DE синим: бит - две точки. HL - тень, столбец кратен 4.
; Сразу и в тень, и на экран: под знаком всё равно ничего не остаётся
PutGlyph:
        ld a,h
        rrca
        add a,VIDH
        ld (.v1+1),a
        ld a,C_DIGIT
        ld (PC_),a
.row    push bc
        ld a,(de)
        inc de
        push de
        push hl
        ld c,a
        ld d,high TabNib
        and 15
        ld e,a
        ld a,(de)
        ld (hl),a               ; тень
        inc h
        ld a,e
        or 16
        ld e,a
        ld a,(de)
        ld (hl),a
        inc h
        ld a,c
        rrca
        rrca
        rrca
        rrca
        and 15
        ld b,a
        ld e,a
        ld a,(de)
        ld (hl),a
        inc h
        ld a,b
        or 16
        ld e,a
        ld a,(de)
        ld (hl),a
        ld a,c                  ; экран
        and 15
        or 32
        ld e,a
        ld a,(de)
.v1     ld h,0
        ld (hl),a
        inc h
        ld a,b
        or 32
        ld e,a
        ld a,(de)
        ld (hl),a
        pop hl
        inc l
        pop de
        pop bc
        dec c
        jp nz,.row
        ret
; A - знак -> DE - данные
GlyphAdr:
        push hl
        ld l,a
        ld h,0
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl
        ld de,Font
        add hl,de
        ex de,hl
        pop hl
        ret
; строка обычных букв: DE - текст, HL - тень
PutLine:
        ld a,(de)
        inc de
        cp #FF
        ret z
        push de
        push hl
        call GlyphAdr
        ld c,10
        call PutGlyph
        pop hl
        pop de
        ld a,h
        add a,4
        ld h,a
        jp PutLine
; широкие синие буквы: точка - клетка x A строк. HL - видео, DE - текст
WideText:
        ld (WtLines),a
        ld a,C_BLUE
        ld (PC_),a
.ch     ld a,(de)
        inc de
        cp #FF
        ret z
        push de
        push hl
        call GlyphAdr
        inc de
        ld a,(WtLines)
        ld c,a
        ld b,8
.r      push bc
        ld a,(de)
        inc de
        push de
        push hl
        ld e,a
        ld d,(high (#B800))
.b      ld a,e
        rrca
        ld e,a
        sbc a,a
        ld b,c
.f      ld (hl),a
        inc l
        dec b
        jp nz,.f
        ld a,l
        sub c
        ld l,a
        inc h
        ld a,e
        ld a,(WtCol)
        inc a
        and 7
        ld (WtCol),a
        jp nz,.b
        pop hl
        ld a,l
        add a,c
        ld l,a
        pop de
        pop bc
        dec b
        jp nz,.r
        pop hl
        ld a,h
        add a,8
        ld h,a
        pop de
        jp .ch

; ================================================================================
;  Оружейный ящик
; ================================================================================
Trap62: ld hl,(AmmoBoxDelay)
        ld a,h
        or l
        jp nz,.d
        call RndRow
        ld (AmmoBoxAddr),hl
        ld hl,500o
.d      dec hl
        ld (AmmoBoxDelay),hl
        ld hl,(AmmoBoxAddr)
        ld a,h
        or a
        ret z
        ld (ObjOld),hl
        ld de,SpriteAmmoBox
        call Trap42
        ld a,(AmmoT)            ; сдвиг на каждый четвёртый раз
        inc a
        and 3
        ld (AmmoT),a
        dec a
        ld hl,(ObjOld)
        jp nz,.ns
        inc hl
.ns     ld (ObjNew),hl
        ld a,l
        inc a
        inc a
        and 63
        jp nz,.live
        ld h,a
        ld l,a
        ld (AmmoBoxAddr),hl
        ld hl,(ObjOld)
        ld de,SpriteAmmoBox
        jp FlushAt
.live   ex de,hl                ; DE - ящик
        ld hl,(RocketAddr)
        push hl
        ld bc,-1300o
        add hl,bc
        call CpHD
        pop hl
        jp nc,.draw             ; ящик выше
        push hl
        ld bc,1600o
        add hl,bc
        dec hl
        call CpHD
        pop hl
        jp c,.draw              ; ящик ниже
        ld a,l
        and 63
        ld b,a                  ; столбец ракеты
        ld a,e
        and 63
        inc a
        cp b
        jp c,.draw              ; ракета правее
        dec a
        ld c,a
        ld a,b
        add a,6
        cp c
        jp nc,.catch
.draw   ex de,hl
        ld (AmmoBoxAddr),hl
        ld de,SpriteAmmoBox
        push de
        call Trap34
        pop hl
        ld bc,3*256+12
        jp FlushMv
.catch  ld hl,0
        ld (AmmoBoxAddr),hl
        ld hl,(ObjOld)
        ld de,SpriteAmmoBox
        call FlushAt
        ld hl,SoundHitAmmo
        call Trap14
        call Rnd
        ld a,l
        and 3
        ld c,a                  ; вид оружия
        inc a
        ld (NewWpn),a
        ld hl,WpnSlot           ; свободное место на панели
        ld b,4
.e      ld a,(hl)
        or a
        jp z,.put
        inc hl
        dec b
        jp nz,.e
        ld a,(NewWpn)           ; нет - пополняем такое же, начиная справа
        ld b,4
.s      dec hl
        cp (hl)
        jp z,.fill
        dec b
        jp nz,.s
        ret
.put    ld a,(NewWpn)
        ld (hl),a
.fill   ld de,WpnAmmo-WpnSlot
        push hl
        add hl,de
        ld (hl),8
        pop hl
; нарисовать место HL панели: оружие и шкалу зарядов
ShowSlot:
        ld a,(hl)
        ld (SlotW),a
        ld de,WpnAmmo-WpnSlot
        push hl
        add hl,de
        ld a,(hl)
        ld (SlotN),a
        pop hl
        ld a,l
        sub low WpnSlot
        add a,a
        add a,a
        add a,high SHADOW
        ld h,a
        ld l,248
        push hl
        ld bc,2*256+7
        ld a,(SlotW)
        or a
        jp z,.clr
        call WpnSprite
        inc de
        inc de
        call PutRect
        jp .bar
.clr    call Func22
.bar    pop hl
        push hl
        inc h
        inc h
        ld l,253                ; шкала снизу вверх
        ld b,8
        ld a,(SlotN)
        ld c,a
.b      ld (hl),0
        inc c
        dec c
        jp z,.z
        dec c
        ld (hl),#55
.z      dec l
        dec b
        jp nz,.b
        pop hl
        dec l
        dec l
        ld bc,3*256+9
        jp Flush
; A=1..4 -> DE - спрайт оружия
WpnSprite:
        push hl
        ld hl,SpriteWeapon0-16
        ld de,16
.l      add hl,de
        dec a
        jp nz,.l
        ex de,hl
        pop hl
        ret

; ================================================================================
;  Дополнительное оружие
; ================================================================================
; стрельба оружием A (1..4): CY=1 - выпущено (заряд потрачен)
WpnFire:
        ld c,a
        ld a,(FireFlag)
        or a
        ret z
        ld hl,WpnSlot
        ld b,4
        ld a,c
.f      cp (hl)
        jp z,.ok
        inc hl
        dec b
        jp nz,.f
        or a
        ret
.ok     push hl
        ld de,WpnAmmo-WpnSlot
        add hl,de
        dec (hl)
        pop hl
        jp nz,.sh
        ld (hl),0               ; заряды кончились
.sh     call ShowSlot
        scf
        ret

; Плюс: кружит у носа, потом уходит вперёд
Weapon0:
        ld hl,(Weapon0Addr)
        ld a,h
        or a
        jp z,.fire
        ld (ObjOld),hl
        ld hl,SpriteWeapon0
        ld (ObjSpr),hl
        ld hl,(RocketAddr)
        ld de,564o
        add hl,de
        ex de,hl                ; DE - новое место
        ld hl,(Wpn0Cycle)
        ld bc,-500o
        add hl,bc
        jp nc,.lt
        add hl,de               ; + (счётчик-500)
        ex de,hl
.lt     ld hl,(Wpn0Cycle)
        ld a,h
        or a
        jp nz,.big
        ld a,14
        sub l
        jp c,.big
        ld l,a
        add hl,de               ; + (16-счётчик)
        ex de,hl
.big    ex de,hl
        ld (ObjNew),hl
        ld (Weapon0Addr),hl
        ex de,hl
        ld hl,(ObjSpr)
        ex de,hl
        push hl
        ld hl,(ObjOld)
        call Trap40
        pop hl
        ld a,l
        and 63
        cp 55
        jp c,.dr
        call ShowMv
        jp .cnt
.dr     call PutNew
.cnt    ld hl,(Wpn0Cycle)
        dec hl
        ld (Wpn0Cycle),hl
        ld a,h
        or l
        jp nz,.fire
        ld (Weapon0Addr),hl
.fire   ld a,(Weapon0Addr+1)
        or a
        ret nz
        ld a,1
        call WpnFire
        ret nc
        ld hl,(RocketAddr)
        ld (Weapon0Addr),hl
        ld hl,514o
        ld (Wpn0Cycle),hl
        ret

; Ракета: летит влево
Weapon1:
        ld hl,(Weapon1Addr)
        ld a,h
        or a
        jp z,.fire
        ld (ObjOld),hl
        ld de,SpriteWeapon1
        ex de,hl
        ld (ObjSpr),hl
        ex de,hl
        ld a,l
        and 63
        jp z,WpnEnd1
        dec hl
        ld (ObjNew),hl
        ld (Weapon1Addr),hl
        call MoveSpr
.fire   ld a,(Weapon1Addr+1)
        or a
        ret nz
        ld a,2
        call WpnFire
        ret nc
        ld hl,(RocketAddr)
        ld de,677o
        add hl,de
        ld (Weapon1Addr),hl
        ret
WpnEnd1:
        ld h,a
        ld l,a
        ld (Weapon1Addr),hl
        call EraseOld
        jp Weapon1.fire
; стереть ObjSpr с ObjOld и показать
EraseOld:
        ld hl,(ObjSpr)
        ex de,hl
        ld hl,(ObjOld)
        push hl
        push de
        call Trap40
        pop de
        pop hl
        jp FlushAt

; Икс: летит влево и возвращается
Weapon2:
        ld hl,(Weapon2Addr)
        ld a,h
        or a
        jp z,.fire
        ld (ObjOld),hl
        ld hl,SpriteWeapon2
        ld (ObjSpr),hl
        ld hl,(Wpn2Par)
        ld a,(Wpn2Back)
        or a
        jp z,.dn
        inc hl
        inc hl
.dn     dec hl
        ld (Wpn2Par),hl
        ld a,l
        and 63
        jp nz,.go
        ld (Wpn2Back),a
        ld h,a
        ld l,a
        ld (Weapon2Addr),hl
        call EraseOld
        jp .fire
.go     ex de,hl
        ld hl,(RocketAddr)
        add hl,de
        ld (ObjNew),hl
        ld (Weapon2Addr),hl
        ld a,l
        and 76o
        jp nz,.mv
        ld a,1
        ld (Wpn2Back),a
.mv     call MoveSpr
.fire   ld a,(Weapon2Addr+1)
        or a
        ret nz
        ld a,3
        call WpnFire
        ret nc
        ld hl,(RocketAddr)
        ld (Weapon2Addr),hl
        ld hl,676o
        ld (Wpn2Par),hl
        ret

; Шар: летит влево на высоте ракеты
Weapon3:
        ld hl,(Weapon3Addr)
        ld a,h
        or a
        jp z,.fire
        ld (ObjOld),hl
        ld a,l
        and 63
        ld e,a
        ld d,0
        ld hl,SpriteWeapon3
        ld (ObjSpr),hl
        ld hl,(RocketAddr)
        ld a,l
        and #C0
        ld l,a
        add hl,de
        dec hl
        ld (ObjNew),hl
        ld a,l
        and 76o
        jp nz,.mv
        ld h,a
        ld l,a
        ld (Weapon3Addr),hl
        call EraseOld
        jp .fire
.mv     ld (Weapon3Addr),hl
        call MoveSpr
.fire   ld a,(Weapon3Addr+1)
        or a
        ret nz
        ld a,4
        call WpnFire
        ret nc
        ld hl,(RocketAddr)
        ld de,676o
        add hl,de
        ld (Weapon3Addr),hl
        ret

; ================================================================================
;  Метеориты
; ================================================================================
Difficulity0:
        ld a,(MeteorRtCnt)
        or a
        jp nz,.d1
        ld hl,MeteorRtTbl+1
        ld de,4
        ld b,4
.f1     ld a,(hl)
        or a
        jp z,.n1
        add hl,de
        dec b
        jp nz,.f1
        jp .m1
.n1     push hl
        call RndRow
        ld a,l
        add a,4
        ld l,a
        ex de,hl
        pop hl
        ld (hl),high SprMeteorToRt2
        dec hl
        ld (hl),low SprMeteorToRt2
        inc hl
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
        ld a,32
.d1     dec a
        ld (MeteorRtCnt),a
.m1     ld hl,MeteorRtTbl
        ld b,4
.l1     push bc
        push hl
        call MeteorRt
        pop hl
        ld de,4
        add hl,de
        pop bc
        dec b
        jp nz,.l1
        ; ---- с правого края
        ld a,(MeteorLtCnt)
        or a
        jp nz,.d2
        ld hl,MeteorLtTbl+1
        ld de,6
        ld b,4
.f2     ld a,(hl)
        or a
        jp z,.n2
        add hl,de
        dec b
        jp nz,.f2
        jp .m2
.n2     push hl
        call Rnd
        ld a,l
        and 63
        ld l,a
        ld h,0
        rrca
        ld de,75000o
        ld bc,-201o
        jp nc,.bot
        ld de,40500o
        ld bc,177o
.bot    add hl,de
        ex de,hl
        pop hl
        ld (hl),high SprMeteorToLt2
        dec hl
        ld (hl),low SprMeteorToLt2
        inc hl
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (hl),c
        inc hl
        ld (hl),b
        ld a,32
.d2     dec a
        ld (MeteorLtCnt),a
.m2     ld hl,MeteorLtTbl
        ld b,4
.l2     push bc
        push hl
        call MeteorLt
        pop hl
        ld de,6
        add hl,de
        pop bc
        dec b
        jp nz,.l2
        ret

; элемент HL -> ObjPtr, ObjSpr, ObjOld; Z - пусто
MetLoad:
        ld (ObjPtr),hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ld a,b
        or a
        ret z
        push hl
        ld h,b
        ld l,c
        ld (ObjOld),hl
        ex de,hl
        ld (ObjSpr),hl
        push hl
        inc hl
        inc hl
        ex de,hl
        call L2S
        call MetBic             ; стереть прошлый кадр
        pop de
        pop hl
        or 1
        ret
MeteorRt:
        call MetLoad
        ret z
        ld hl,(ObjOld)
        ld a,e
        cp low SprMeteorToRt1   ; кадры чередуются, сдвиг через раз
        ld de,SprMeteorToRt1
        jp nz,.k
        ld de,SprMeteorToRt2
        inc hl
.k      ld a,l
        and 63
        cp 60
MetGo:  jp z,MetGone
        ld (ObjNew),hl
        ex de,hl
        ld (ObjSpr),hl
        ld b,h
        ld c,l
        ld hl,(ObjPtr)
        ld (hl),c
        inc hl
        ld (hl),b
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
        ex de,hl
        call L2S
        inc bc
        inc bc
        ld d,b
        ld e,c
        call MetOr
        ld bc,5*256+10
        call FlushMv
        ld hl,(ObjNew)
        inc hl
        inc hl
        jp Trap64
; развёрнутые стирание и наложение метеорита 5 x 10: DE - данные, HL - тень
        MACRO MET10 inv
.c      push hl
        REPT 10
        ld a,(de)
        IF inv
        cpl
        and (hl)
        ELSE
        or (hl)
        ENDIF
        ld (hl),a
        inc de
        inc l
        ENDR
        pop hl
        inc h
        ld a,h
        cp high SHADOW+64
        jp nz,.nw
        ld h,high SHADOW
        inc l
.nw     dec b
        jp nz,.c
        ret
        ENDM
MetBic: ld b,5
        MET10 1
MetOr:  ld b,5
        MET10 0
MetGone:
        ld hl,(ObjPtr)
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        ld hl,(ObjSpr)
        ex de,hl
        ld hl,(ObjOld)
        jp FlushAt
MeteorLt:
        call MetLoad
        ret z
        ld c,(hl)
        inc hl
        ld b,(hl)
        ld hl,(ObjOld)
        ld a,e
        cp low SprMeteorToLt1
        ld de,SprMeteorToLt1
        jp nz,.k
        ld de,SprMeteorToLt2
        add hl,bc
.k      ld a,l
        dec a
        and 63
        jp MetGo

; ---- столкновения. HL - адрес метеорита + 2, (ObjPtr) - его запись
; HL <= адрес <= HL+1100, столбец <= столбец адреса <= столбец+2 ?
Trap64: ld (ColA),hl
        ld a,3
        ld (InBox.w+1),a
        ld de,1100o
        ex de,hl
        add hl,de
        ld (ColB),hl            ; DE - A
        ld a,e
        and 63
        ld (ColC),a
        ld a,d
        ld (.lo+1),a
        ld a,(ColB+1)
        ld (.hi+1),a
        ld hl,LiveN
        ld a,(hl)
        or a
        jp z,.nob
        ld b,a
.l      inc hl
        push hl
        ld l,(hl)
        ld h,high BulletBuffer
        ld e,(hl)
        inc hl
        ld d,(hl)
.hi     ld a,0
        cp d
        jp c,.n
        ld a,d
.lo     cp 0
        jp c,.n
        push hl
        call InBox
        pop hl
        jp nc,.hit
.n      pop hl
        dec b
        jp nz,.l
.nob
        ld hl,Weapon0Addr       ; четыре вида оружия идут подряд
        ld b,4
.w      ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        or a
        jp z,.wn
        push hl
        call InBox
        pop hl
        jp nc,ClearSprite
.wn     dec b
        jp nz,.w
        ; ракета
        ld hl,(RocketAddr)
        ex de,hl
        ld hl,(ColB)
        call CpHD
        ret c                   ; метеорит выше
        ld hl,1600o
        add hl,de
        ld b,h
        ld c,l
        ld hl,(ColA)
        ld a,c
        sub l
        ld a,b
        sbc a,h
        ret c                   ; ниже
        ld a,e
        and 63
        ld b,a
        add a,7
        ld c,a
        ld a,(ColC)
        ld d,a
        ld a,c
        cp d
        ret c                   ; правее
        ld a,d
        add a,2
        cp b
        ret c                   ; левее
        call RocketLoss
        jp ClearSprite
.hit    pop de                  ; пуля погибла: БК чистит слово, то есть клетку
        ld d,(hl)
        ld (hl),0
        dec hl
        ld e,(hl)
        ld (hl),0
        ex de,hl
        call L2S
        ld a,h
        and #FE
        ld h,a
        push hl
        ld bc,2*256+3
        call Func22
        pop hl
        ld c,3
        call FlushC
        jp ClearSprite
; DE в прямоугольнике A..B? CY - нет. Портит A,C,HL
InBox:  ld hl,(ColA)
        ld a,e
        sub l
        ld a,d
        sbc a,h
        ret c
        ld hl,(ColB)
        call CpHD
        ret c
        ld a,(ColC)
        ld c,a
        ld a,e
        and 63
        sub c
        ret c
        ; ширина: у метеорита 3
.w      cp 3
        ccf
        ret

; метеорит сбит: стереть, осколки, очко
ClearSprite:
        ld hl,(ObjPtr)
        ld e,(hl)
        ld (hl),0
        inc hl
        ld d,(hl)
        ld (hl),0
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0
        ld hl,(ColA)
        dec hl
        dec hl
        push hl
        push de
        call Trap42
        pop de
        pop hl
        push hl
        call FlushAt
        pop hl
        ld de,302o
        add hl,de
; HL - центр взрыва
WeaponHit:
        push hl
        ld hl,Score+2           ; счёт: три десятичных разряда
.sc     inc (hl)
        ld a,(hl)
        cp 10
        jp nz,.sd
        ld (hl),0
        dec hl
        ld a,l
        cp low (Score-1)
        jp nz,.sc
.sd     ld hl,FragObjTbl
        ld de,17
        ld b,8
.f      ld a,(hl)
        or a
        jp z,.ok
        add hl,de
        dec b
        jp nz,.f
        pop hl
        scf                     ; CY - места для осколков нет
        ret
.ok     ld (hl),18
        inc hl
        pop de                  ; DE - центр
        ld bc,FragStart
.p      ld a,(bc)               ; начальные смещения восьми осколков
        inc bc
        push hl
        ld l,a
        ld a,(bc)
        inc bc
        ld h,a
        add hl,de
        call L2S
        ld a,l
        ld (FragTmp),a
        ld a,h
        pop hl
        push af
        ld a,(FragTmp)
        ld (hl),a
        inc hl
        pop af
        ld (hl),a
        inc hl
        ld a,c
        cp low (FragStart+16)
        jp nz,.p
        ret
FragStart: dw 0,64,129,192,256,192,191,64
FragStep:  db -4,0, -2,1, 0,2, 2,1, 4,0, 2,-1, 0,-2, -2,-1   ; строк, столбцов

; разлёт осколков сбитых объектов
ObjectFragScattrAnim:
        xor a
        ld (FragSnd),a
        ld hl,FragObjTbl
        ld b,8
.e      push bc
        push hl
        ld a,(hl)
        or a
        call nz,.one
        pop hl
        ld de,17
        add hl,de
        pop bc
        dec b
        jp nz,.e
        ret
.one    dec (hl)
        ld a,(hl)
        ld (FragTmp),a
        inc hl
        push hl
        ld bc,FragStep
        ld a,8
.m      ld (FragCnt),a
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,d
        or a
        jp z,.n                 ; пропавшие не расходуют приращений - как в оригинале
        push hl
        push bc
        ex de,hl
        ld d,h
        ld e,l
        call Clr2
        pop bc
        ld a,(bc)
        inc bc
        add a,e
        ld e,a
        ld a,(bc)
        inc bc
        add a,d
        cp high SHADOW
        jp nc,.lo
        add a,64                ; за левым краем - предыдущая строка
        dec e
        jp .ok
.lo     cp high SHADOW+64
        jp c,.ok
        sub 64
        inc e
.ok     ld d,a
        and 74o                 ; у краёв экрана осколки пропадают
        jp z,.z
        ld a,e
        cp 4
        jp c,.z
        cp 240
        jp c,.st
.z      ld d,0
.st     pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        inc hl
.n      inc hl
        ld a,(FragCnt)
        dec a
        jp nz,.m
        pop hl
        ld a,(FragTmp)
        or a
        ret z
        ld b,8
.d      ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        or a
        jp z,.dn
        push hl
        push bc
        ex de,hl
        call Put2
        pop bc
        pop hl
.dn     dec b
        jp nz,.d
        ld hl,FragSnd
        inc (hl)
        ld a,(hl)
        cp 3
        ld hl,Sound7
        jp c,Trap14
        ld hl,Sound7s           ; третий взрыв за такт и дальше - короче: на БК
        jp Trap14               ; рисование быстрее, а темп нужен тот же
Sound7s: dw 2,28,0
; DE - осколок, HL - нижняя граница: вылетел за край -> DE=0
FragOut:
        ld a,e
        and 74o
        jp z,.z
        ld a,d
        cp #41
        jp c,.z
        cp #80                  ; ушёл через верх
        jp nc,.z
        cp h
        ret c
.z      ld de,0
        ret

; ================================================================================
;  Попадание в ракету
; ================================================================================
RocketLoss:
        ld a,(RocketFragTbl)
        or a
        jp nz,.has
        ld hl,(RocketAddr)
        ld de,4
        add hl,de
        ex de,hl
        ld hl,RocketFragTbl
        ld (hl),16
        inc hl
        ld b,12
.f      ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        dec b
        jp nz,.f
.has    ld hl,Lives
        IF !CHEAT
        dec (hl)
        jp z,RocketDead
        ENDIF
        jp ShowLives

RocketFragScattrAnim:
        ld hl,RocketFragTbl
        ld a,(hl)
        or a
        ret z
        dec (hl)
        ld a,(hl)
        ld (FragTmp),a
        inc hl
        ld bc,RocFragStep
.m      ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,d
        or a
        jp z,.n
        push hl
        push de
        push bc
        ex de,hl
        call L2S
        push hl
        ld bc,1*256+3
        call Func22
        pop hl
        ld c,3
        call FlushC
        pop bc
        ld a,(bc)
        ld l,a
        inc bc
        ld a,(bc)
        ld h,a
        dec bc
        pop de
        add hl,de
        ex de,hl
        ld hl,75000o
        call FragOut
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        inc hl
.n      inc hl
        inc bc
        inc bc
        ld a,c
        cp low (RocFragStep+24)
        jp nz,.m
        ld a,(FragTmp)
        or a
        ret z
        ld hl,RocketFragTbl+1
        ld b,12
.d      ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        or a
        jp z,.dn
        push hl
        push bc
        ex de,hl
        call L2S
        ld (hl),#3C
        inc l
        ld (hl),#FF
        inc l
        ld (hl),#C3
        dec l
        dec l
        ld c,3
        call FlushC
        pop bc
        pop hl
.dn     dec b
        jp nz,.d
        ld hl,SoundRocketFrags
        jp Trap14
RocFragStep: dw -400o,-177o,-76o,3,102o,201o,300o,177o,76o,-3,-102o,-201o

; ---- конец игры
RocketDead:
        ld sp,STACK
.l      ld de,140o
        ld hl,85                ; 140 восьм. * 8/9
        call Tone
        call RocketFragScattrAnim
        ld a,(RocketFragTbl)
        or a
        jp nz,.l
        ld hl,SoundRocketDead
        call Trap14
GameWon:                        ; (финал - следующий этап работы)
GameOver:
        ld sp,STACK
        call ClearVideo
        ld a,1
.g      push af
        ld hl,#9800+20
        ld de,strIgra
        call WideText
        ld hl,SndGrow
        call Trap14
        pop af
        inc a
        cp 7
        jp nz,.g
        ld hl,(#98)*256+176
        ld de,strOver
        call RedText
        ld hl,Score             ; цифры счёта
        ld de,ScoreTxt
        ld b,3
.s      ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        jp nz,.s
        ld a,#FF
        ld (de),a
        ld hl,(#98+10)*256+104
        ld de,ScoreTxt
        call RedText
        call CheckKey
        call WaitRelease
        jp Title
; красные буквы x5: точка - полклетки. HL - видео, DE - текст
RedText:
        ld a,C_RED
        ld (PC_),a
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
        ld d,a
        ld b,4
.b      ld e,0
        ld a,d
        rrca
        jp nc,.z1
        ld e,#F0
.z1     rrca
        ld d,a
        ld a,e
        jp nc,.z2
        or #0F
.z2     REPT 5
        ld (hl),a
        inc l
        ENDR
        ld a,l
        sub 5
        ld l,a
        inc h
        dec b
        jp nz,.b
        pop hl
        ld a,l
        add a,5
        ld l,a
        pop de
        pop bc
        dec b
        jp nz,.r
        pop hl
        ld a,h
        add a,4
        ld h,a
        pop de
        jp .ch

; ================================================================================
;  Коробка с жизнью
; ================================================================================
LiveBoxProc:
        ld hl,(LiveBoxDelay)
        ld a,h
        or l
        jp nz,.d
        call RndRow
        ld (LiveBoxAddr),hl
        ld hl,1000o
.d      dec hl
        ld (LiveBoxDelay),hl
        ld hl,(LiveBoxAddr)
        ld a,h
        or a
        ret z
        ld (ObjOld),hl
        inc hl
        ld (ObjNew),hl
        inc hl                  ; проверки - на байт правее
        ex de,hl
        ld hl,SpriteLiveBox
        ld (ObjSpr),hl
        ld a,e
        inc a
        and 63
        jp nz,.fly
.gone   ld hl,0
        ld (LiveBoxAddr),hl
        jp EraseOld
.fly    push de
        ld hl,SpriteLiveBox
        ex de,hl
        ld hl,(ObjOld)
        call Trap40
        pop de
        ld hl,(RocketAddr)
        push hl
        ld hl,1200o
        add hl,de
        ld b,h
        ld c,l
        pop hl
        ld a,c
        sub l
        ld a,b
        sbc a,h
        jp c,.draw              ; выше
        ld a,l
        and 63
        ld c,a
        push de
        ex de,hl
        ld hl,1600o-1
        add hl,de
        pop de
        call CpHD
        jp c,.draw              ; ниже
        ld a,e
        and 63
        ld b,a                  ; столбец коробки
        ld a,c
        add a,9
        cp b
        jp c,.draw
        ld a,b
        add a,2
        cp c
        jp c,.draw
        ld a,(Lives)
        cp 9
        jp z,.show
        inc a
        ld (Lives),a
        ld hl,0
        ld (LiveBoxAddr),hl
        call .show
        call ShowLives
        ld hl,SoundLiveBox
        jp Trap14
.show   ld hl,(ObjOld)
        ld de,SpriteLiveBox
        jp FlushAt
.draw   ld hl,(ObjNew)
        ld (LiveBoxAddr),hl
        jp PutNew

SndGrow: dw 16,57,0
        include "lib.asm"
        include "objects.asm"
Trap40: call SprAt              ; стирание по битам
FuncBic: SPR_BEGIN FuncBic
        ld a,(de)
        cpl
        and (hl)
        ld (hl),a
        SPR_END FuncBic
; порядок - как у переменных InitVars
InitTab:
        db 2,1,7,0              ; StarCnt
        db 0,#FF                ; StarT0, StarT1
        include "stars.inc"
        dw 240o,621o            ; AmmoBoxDelay, LiveBoxDelay
        db 3,37o                ; MeteorRtCnt, MeteorLtCnt
        db 0,#FF,0              ; FlameT, DistT, AmmoT
        dw 124o,143o            ; Counter1, Counter2
        db 1,145o               ; Counter3, Counter4
        dw 460o,103o,1237o      ; Counter5, Counter6, Counter7
        db 0,1                  ; Counter72, Counter8
InitTabEnd:
        include "data.inc"
endprog:
        ASSERT endprog <= SHADOW
        IF COLOR8
        savebin "second8.bin",startprog,endprog-startprog
        ELSE
        savebin "second5.bin",startprog,endprog-startprog
        ENDIF

        org VARS
Seed    ds 2
InitVars:
StarCnt ds 4
StarT0  ds 1
StarT1  ds 1
Stars0  ds 64
AmmoBoxDelay ds 2
LiveBoxDelay ds 2
MeteorRtCnt ds 1
MeteorLtCnt ds 1
FlameT  ds 1
DistT   ds 1
AmmoT   ds 1
Counter1 ds 2
Counter2 ds 2
Counter3 ds 1
Counter4 ds 1
Counter5 ds 2
Counter6 ds 2
Counter7 ds 2
Counter72 ds 1
Counter8 ds 1
Tog4    ds 1
Tog5    ds 1
Tog7    ds 1
Spr7M   ds 1
ObjFn   ds 2
ColW    ds 1
OrChg   ds 1
OrLast  ds 1
StarNo  ds 1
StartKM ds 1
ObjOld  ds 2
ObjNew  ds 2
ObjSpr  ds 2
ObjPtr  ds 2
ColA    ds 2
ColB    ds 2
ColC    ds 1
FragTmp ds 1
FragSnd ds 1
FragCnt ds 1
WtLines ds 1
WtCol   ds 1
NewWpn  ds 1
SlotW   ds 1
SlotN   ds 1
ScoreTxt ds 4
ShootDelay ds 1
LiveN   ds 1+18           ; живые пули: сколько и младшие байты их адресов
MeteorRtTbl ds 16
MeteorLtTbl ds 24
Wpn0Cycle ds 2
Wpn2Par ds 2
Wpn2Back ds 1
DistNo  ds 1
DistDrawn ds 5
Lives   ds 1
RocketAddr ds 2
GrowRocketAddr ds 2
FireFlag ds 1
GameVars:                       ; очищаются при каждом начале игры
RocketFragTbl ds 1+24
FragObjTbl ds 17*8
BulletBuffer ds 36
        ASSERT high BulletBuffer == high (BulletBuffer+35)
Score   ds 3
Distance ds 5
MillionKMCount ds 1
LiveBoxAddr ds 2
AmmoBoxAddr ds 2
Weapon0Addr ds 2
Weapon1Addr ds 2
Weapon2Addr ds 2
Weapon3Addr ds 2
WpnSlot ds 4
WpnAmmo ds 4
Obj1    ds 6
Obj2    ds 6
Obj3    ds 6*4
Obj4    ds 6*4
Obj5    ds 6
Obj52   ds 6
Obj6    ds 6
Obj7    ds 6
Obj7T   ds 6*4
Obj8    ds 6*4
Dir7    ds 1
Boss8   ds 1
Flag8   ds 1
DIRTYMAX equ 40
DirtyN  ds 1            ; задетые места станции: столбец/строка, размер
DirtyC  ds 4*DIRTYMAX
GameVarsEnd:
VARSEND:
