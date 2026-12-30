; ================================================================================
;  Противники: после каждого миллиона километров добавляется новый вид
; ================================================================================
; запись объекта: адрес БК (2), высота для столкновений (2), ширина, прочность
OBJSIZE equ 6

; счётчик HL, начальное значение DE. Z - пора выпускать новый объект
CntStep:
        ld c,(hl)
        inc hl
        ld b,(hl)
        ld a,b
        or c
        jp nz,.n
        ld b,d
        ld c,e
.n      dec bc
        ld (hl),b
        dec hl
        ld (hl),c
        ret
; то же для группы из 4 объектов BC: Z - пора, место есть, оно в HL.
; Если мест нет, счётчик остаётся на нуле
CntTbl: ld a,(hl)
        or a
        jp z,.f
        dec (hl)
        ret nz
        inc a                   ; сбросить Z
        ret
.f      push hl
        ld h,b
        ld l,c
        ld c,4
.s      inc hl
        ld a,(hl)
        dec hl
        or a
        jp z,.ok
        ld a,l
        add a,OBJSIZE
        ld l,a
        jp nc,.nc
        inc h
.nc     dec c
        jp nz,.s
        pop hl
        inc c                   ; NZ
        ret
.ok     ex (sp),hl
        dec e
        ld (hl),e
        pop hl
        xor a
        ret
; новый объект: HL - запись, DE - адрес, BC - свойства (4 байта)
Spawn:  ld (hl),e
        inc hl
        ld (hl),d
        ld e,4
.l      inc hl
        ld a,(bc)
        ld (hl),a
        inc bc
        dec e
        jp nz,.l
        ret
; HL - запись, DE - спрайт. Z - объекта нет, иначе HL - его адрес
ObjLoad:
        ld (ObjPtr),hl
        ex de,hl
        ld (ObjSpr),hl
        ex de,hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        ld (ObjOld),hl
        ld a,h
        or a
        ret
; CY - ракета выше объекта HL. DE - ракета
RocketUp:
        ex de,hl
        ld hl,(RocketAddr)
        ex de,hl
        ld a,e
        sub l
        ld a,d
        sbc a,h
        ret
; объект улетел
ObjGone:
        ld hl,(ObjPtr)
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        jp EraseOld
; сдвинуть на DE. (сдвиг + C) у края экрана - объект пропадает
ObjGoE: ld hl,(ObjOld)
        add hl,de
        ld a,l
        add a,c
        and 76o
        jp z,ObjGone
        jp ObjSet
ObjGo:  ld hl,(ObjOld)
        add hl,de
; переставить на HL, показать, проверить столкновения
ObjSet: ld (ObjNew),hl
        ex de,hl
        ld hl,(ObjPtr)
        ld (hl),e
        inc hl
        ld (hl),d
        ld hl,(ObjOld)
        ld a,l
        cp e
        jp nz,.mv
        ld a,h
        cp d
        jp nz,.mv
        ld hl,(ObjSpr)          ; стоит на месте: дорисовать, если испорчен
        ex de,hl
        call SprAt
        push hl
        push bc
        call OrRect
        pop bc
        pop hl
        ld a,(OrChg)
        or a
        call nz,Flush
        jp Trap66
.mv     call MoveSpr

; ---- столкновения объекта (ObjPtr), стоящего в (ObjNew)
Trap66: ld hl,(ObjNew)
        ld (ColA),hl
        ex de,hl
        ld hl,(ObjPtr)
        inc hl
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ld a,(hl)
        ld (ColW),a
        inc a
        ld (InBox.w+1),a
        ld h,b
        ld l,c
        add hl,de
        ld (ColB),hl
        ld a,e
        and 63
        ld (ColC),a
        ld a,d
        ld (.lo+1),a
        ld a,(ColB+1)
        ld (.hi+1),a
        ld hl,LiveN             ; пули: попавшая летит дальше и бьёт снова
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
.hi     ld a,0                  ; быстрый отсев по старшему байту (0 - пули уже нет)
        cp d
        jp c,.n
        ld a,d
.lo     cp 0
        jp c,.n
        call InBox
        jp nc,.hit
.n      pop hl
        dec b
        jp nz,.l
.nob    ld hl,Weapon0Addr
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
        jp nc,.hit
        pop hl
.wn     dec b
        jp nz,.w
        ld hl,(RocketAddr)      ; ракета
        ex de,hl
        ld hl,(ColB)
        call CpHD
        ret c                   ; объект выше
        ld hl,1600o
        add hl,de
        ex de,hl
        ld a,l
        and 63
        ld c,a                  ; столбец ракеты
        ld hl,(ColA)
        call CpHD
        ret nc                  ; ниже
        ld a,(ColW)
        ld b,a
        ld a,(ColC)
        ld d,a
        add a,b
        cp c
        ret c                   ; левее
        ld a,c
        add a,6
        cp d
        ret c                   ; правее
        ld hl,(ObjPtr)          ; врезались: объект гибнет сразу
        ld de,5
        add hl,de
        ld (hl),1
        call ObjHit
        ld de,577o
        jp nc,.sl
        ld de,300o
.sl     ld hl,(ColA)            ; второй взрыв ниже первого; место под ним стирается
        add hl,de
        push hl
        call RocketLoss
        pop hl
        push hl
        ld de,SpriteObj2
        call Trap42
        pop hl
        push hl
        ld de,SpriteObj2
        call FlushAt
        pop hl
        ld de,302o
        add hl,de
        jp WeaponHit
.hit    pop hl
; попадание: минус единица прочности, взрыв, очко. CY=1 - взрыву не нашлось места
ObjHit: ld hl,(ObjPtr)
        ld de,5
        add hl,de
        dec (hl)
        jp nz,.a
        ld hl,(ObjPtr)
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        ld hl,(ColA)
        ld a,h
        cp #40
        jp nc,.in
        xor a                   ; сбит над краем экрана
        call Spr7
        ld hl,(high SHADOW+2)*256
        ld bc,3*256+8
        call Flush
        jp .a
.in     ex de,hl
        ld hl,(ObjSpr)
        ex de,hl
        push hl
        push de
        call Trap42
        pop de
        pop hl
        call FlushAt
.a      ld hl,(ColA)
        ld de,302o
        add hl,de
        jp WeaponHit

; ---- 1-й миллион: летит наискось вправо, держась высоты ракеты
Difficulity1:
        ld hl,Counter1
        ld de,222o
        call CntStep
        jp nz,.m
        call RndRow
        ex de,hl
        ld hl,Obj1
        ld bc,Prop1
        call Spawn
.m      ld hl,Obj1
        ld de,SpriteObj1
        call ObjLoad
        ret z
        call RocketUp
        ld de,102o
        jp nc,.g
        ld de,-76o
.g      ld c,2
        jp ObjGoE
Prop1:  dw 600o
        db 2,2

; ---- 2-й: то же, но быстрее по высоте
Difficulity2:
        ld hl,Counter2
        ld de,160o
        call CntStep
        jp nz,.m
        call RndRow
        ex de,hl
        ld hl,Obj2
        ld bc,Prop2
        call Spawn
.m      ld hl,Obj2
        ld de,SpriteObj2
        call ObjLoad
        ret z
        call RocketUp
        ld de,302o
        jp nc,.g
        ld de,-276o
.g      ld c,4
        jp ObjGoE
Prop2:  dw 1400o
        db 4,3

; обойти 4 объекта: HL - записи, DE - спрайт, подпрограмма в ObjFn
Each4:  ld b,4
.l      push bc
        push de
        push hl
        call ObjLoad
        call nz,.fn
        pop hl
        ld de,OBJSIZE
        add hl,de
        pop de
        pop bc
        dec b
        jp nz,.l
        ret
.fn     push hl
        ld hl,(ObjFn)
        ex (sp),hl
        ret                     ; HL - адрес объекта

; ---- 3-й: гонятся за ракетой, сначала по высоте
Difficulity3:
        ld hl,Counter3
        ld bc,Obj3
        ld de,174o
        call CntTbl
        jp nz,.m
        push hl
        call Rnd
        ld a,l
        and 73o
        ld e,a
        ld d,#40
        rrca
        jp nc,.t
        ld hl,35000o
        add hl,de
        ex de,hl
.t      pop hl
        ld bc,Prop3
        call Spawn
.m      ld hl,Move3
        ld (ObjFn),hl
        ld hl,Obj3
        ld de,SpriteObj3
        jp Each4
Prop3:  dw 1200o
        db 3,4
Move3:  push hl
        ld hl,(RocketAddr)
        ld de,300o
        add hl,de
        pop de                  ; HL - ракета+3 строки, DE - объект
        call CpHD
        jp nc,.lo
        ld de,-100o
        jp ObjGo
.lo     ld b,h
        ld c,l
        ld hl,600o
        add hl,de
        ld a,c
        sub l
        ld a,b
        sbc a,h
        ld de,100o
        jp nc,ObjGo
        ld a,l
        and 63
        ld e,a
        ld a,c
        and 63
        cp e
        ld de,1
        jp nc,ObjGo
        ld de,-1
        jp ObjGo

; ---- 4-й: выходят на столбец ракеты (через такт), потом догоняют по высоте
Difficulity4:
        ld hl,Counter4
        ld bc,Obj4
        ld de,210o
        call CntTbl
        jp nz,.m
        push hl
        call RndRow
        ex de,hl
        ld a,e
        and 100o
        jp z,.t
        ld a,e
        add a,74o
        ld e,a
.t      pop hl
        ld bc,Prop4
        call Spawn
.m      ld hl,Move4
        ld (ObjFn),hl
        ld hl,Obj4
        ld de,SpriteObj4
        jp Each4
Prop4:  dw 1000o
        db 3,4
Move4:  ld a,l
        and 63
        ld c,a
        ld a,(RocketAddr)
        and 63
        cp c
        jp z,.v
        ld de,1
        jp nc,.h
        ld de,-1
.h      ld a,(Tog4)
        cpl
        ld (Tog4),a
        or a
        jp z,ObjGo
        ld de,0
        jp ObjGo
.v      call RocketUp
        ld de,100o
        jp nc,ObjGo
        ld de,-100o
        jp ObjGo

; ---- 5-й: большой, движется через такт и стреляет
Difficulity5:
        ld hl,Counter5
        ld de,514o
        call CntStep
        jp nz,.m
        call RndRow
        ex de,hl
        ld hl,Obj5
        ld bc,Prop5
        call Spawn
.m      ld a,(Obj52+1)
        or a
        jp nz,.s
        ld hl,(Obj5)
        ex de,hl
        ld hl,Obj52
        ld bc,Prop52
        call Spawn
.s      ld hl,Obj5
        ld de,SpriteObj5
        call ObjLoad
        jp z,.shot
        call RocketUp
        ld de,201o
        jp nc,.g
        ld de,-177o
.g      ld a,(Tog5)
        cpl
        ld (Tog5),a
        or a
        jp nz,.g2
        ld de,0
.g2     ld c,5
        ld hl,(ObjOld)
        add hl,de
        ld a,l
        add a,c
        and 76o
        jp z,ObjGone            ; улетел - выстрел в этот такт стоит
        call ObjSet
.shot   ld hl,Obj52
        ld de,SpriteObj52
        call ObjLoad
        ret z
        ld de,1
        ld c,1
        jp ObjGoE
Prop5:  dw 1400o
        db 5,5
Prop52: dw 400o
        db 2,1

; ---- 6-й: быстро летит на высоте ракеты
Difficulity6:
        ld hl,Counter6
        ld de,444o
        call CntStep
        jp nz,.m
        ld hl,(RocketAddr)
        ld a,l
        and #C0
        ld l,a
        ld de,300o
        add hl,de
        ex de,hl
        ld hl,Obj6
        ld bc,Prop6
        call Spawn
.m      ld hl,Obj6
        ld de,SpriteObj6
        call ObjLoad
        ret z
        ld de,2
        ld c,4
        jp ObjGoE
Prop6:  dw 1100o
        db 4,3

; ---- 7-й: ходит вверх-вниз у левого края и выпускает мины
Difficulity7:
        ld hl,Counter7
        ld de,1444o
        call CntStep
        jp nz,.m
        ld a,(Obj7+1)
        or a
        jp nz,.m
        ld (Dir7),a
        call RndRow
        inc l
        inc l
        ex de,hl
        ld hl,Obj7
        ld bc,Prop7
        call Spawn
.m      ld hl,Obj7
        ld de,SpriteObj7
        call ObjLoad
        jp z,Mines7
        ld a,(Dir7)
        or a
        ld bc,-300o
        jp z,.d
        ld bc,300o
.d      ld a,(Tog7)
        cpl
        ld (Tog7),a
        or a
        jp nz,.k
        push hl
        ld hl,SpriteObj72
        ld (ObjSpr),hl
        pop hl
.k      ld de,40301o            ; повороты у краёв
        call CpHD
        jp nc,.t1
        ld a,1
        ld (Dir7),a
.t1     ld de,75001o
        call CpHD
        jp c,.t2
        xor a
        ld (Dir7),a
.t2     push hl
        add hl,bc
        ld (ObjNew),hl
        ex de,hl
        ld hl,(ObjPtr)
        ld (hl),e
        inc hl
        ld (hl),d
        pop hl
        ld a,h
        cp #41
        jp c,.top
        ld hl,(ObjSpr)
        ex de,hl
        ld hl,(ObjOld)
        call Trap42
        call PutNew
        jp .chk
.top    push hl                 ; вылезает за верхний край - обрезаем. На БК в этом
        xor a                   ; месте портилась картинка станции 8-го миллиона
        call Spr7
        ld hl,(ObjNew)
        ld a,1
        call Spr7
        pop hl
        ld hl,(high SHADOW+2)*256
        ld bc,3*256+16
        call Flush
.chk    call Trap66
        jp Mines7
; ObjSpr (3 x 8) по адресу HL, строки -3..: A=0 - стереть, 1 - наложить
Spr7:   ld (Spr7M),a
        ex de,hl
        ld hl,(ObjSpr)
        inc hl
        inc hl
        ex de,hl                ; DE - данные
        ld a,h
        push af
        call L2S
        pop af
        ld b,0                  ; сколько строк спрятано
        cp #40
        jp nc,.v
        xor a
        sub l
        ld b,a
        ld l,0
.v      ld a,8
        sub b
        ld c,a
        ld a,3
.c      push af
        push hl
        push bc
        ld a,e                  ; пропустить спрятанные строки
        add a,b
        ld e,a
        jp nc,.nc
        inc d
.nc
.r      ld a,(Spr7M)
        or a
        jp z,.w
        ld a,(de)
        or (hl)
.w      ld (hl),a
        inc de
        inc l
        dec c
        jp nz,.r
        pop bc
        pop hl
        inc h
        pop af
        dec a
        jp nz,.c
        ret
Mines7: ld a,(Obj7+1)
        or a
        jp z,.m
        ld hl,Counter72
        ld bc,Obj7T
        ld de,20o
        call CntTbl
        jp nz,.m
        push hl
        ld hl,(Obj7)
        ex de,hl
        pop hl
        ld bc,Prop73
        call Spawn
.m      ld hl,Move7
        ld (ObjFn),hl
        ld hl,Obj7T
        ld de,SpriteObj73
        jp Each4
Move7:  ld de,1
        ld c,2
        jp ObjGoE
Prop7:  dw 700o
        db 2,30o
Prop73: dw 1000o
        db 1,5

; ---- 8-й: станция у левого края, из неё вылетают корабли
BOSSH   equ 62
BOSSTOP equ 80
Difficulity8:
        ld a,(Flag8)
        or a
        jp nz,.on
        ld a,1
        ld (Flag8),a            ; путь больше не показываем
        ld a,8
        ld (Boss8),a
.on     ld a,(Boss8)
        or a
        jp z,.stay
        cp 8                    ; выезжает по 2 столбца за такт
        jp z,.first
        call BossArgs
        call FuncBic
.first  ld hl,Boss8
        dec (hl)
        call BossArgs
        push bc
        call Func06
        pop bc
        ld hl,SHADOW+BOSSTOP
        call Flush
        jp .ships
.stay   ld a,(DirtyN)           ; стоит: дорисовать только задетые места
        or a
        jp z,.ships
        ld hl,DirtyC
.dl     push af
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        push hl
        call BossFix
        pop hl
        pop af
        dec a
        jp nz,.dl
        ld (DirtyN),a
.ships  ld hl,Counter8
        ld bc,Obj8
        ld de,30o
        call CntTbl
        jp nz,.m
        ld de,55006o
        ld bc,Prop8
        call Spawn
.m      ld hl,Move8
        ld (ObjFn),hl
        ld hl,Obj8
        ld de,SpriteObj8
        jp Each4
Move8:  ex de,hl
        ld hl,(RocketAddr)
        ex de,hl                ; объект - ракета
        call CpHD
        ld de,-77o
        jp nc,.g
        ld de,101o
.g      ld c,3
        jp ObjGoE
Prop8:  dw 600o
        db 3,2
; видимая часть станции: DE - данные, HL - тень, B,C - размер
BossArgs:
        ld a,(Boss8)
        ld hl,Boss8Spr
        ld de,2*BOSSH
        ld b,16
.l      or a
        jp z,.e
        add hl,de
        dec b
        dec b
        dec a
        jp .l
.e      ex de,hl
        ld hl,SHADOW+BOSSTOP
        ld c,BOSSH
        ret

; наложить DE на HL (B x C), запомнив первую и последнюю изменённые строки (OrChg=0 - нет)
OrRect: xor a
        ld (OrChg),a
        ld (OrLast),a
.c      push bc
        push hl
.r      ld a,(de)
        or (hl)
        cp (hl)
        jp nz,.ch
.b      inc de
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
        jp nz,.c
        ret
.ch     ld (hl),a
        ld a,(OrChg)
        or a
        jp z,.f
        cp l
        jp c,.nf
.f      ld a,l
        ld (OrChg),a
.nf     ld a,(OrLast)
        cp l
        jp nc,.b
        ld a,l
        ld (OrLast),a
        jp .b

; на экране что-то менялось в клетке HL: станцию, возможно, придётся дорисовать
; дорисовать станцию в прямоугольнике DE (тень, D=#40..#4F), B x C внутри неё
BossFix:
        push bc
        push de
        ld a,d                  ; Boss8Spr + столбец*62 + строка
        and 15
        ld h,0
        ld l,a
        add hl,hl
        ld b,h
        ld c,l
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl               ; *64
        ld a,l
        sub c
        ld l,a
        ld a,h
        sbc a,b
        ld h,a
        ld bc,Boss8Spr-BOSSTOP
        add hl,bc
        ld d,0
        add hl,de
        ex de,hl
        pop hl
        pop bc
        push hl
        push bc
        xor a
        ld (OrChg),a
        ld (OrLast),a
.c      push bc
        push hl
        push de
        ld a,c
        rra                     ; CY=0 после xor/cp ниже не важен: берём бит 0
        jp nc,.r
        inc c
        jp .r2
.r      ld a,(de)
        or (hl)
        cp (hl)
        jp nz,.ch1
.b1     inc de
        inc l
.r2     ld a,(de)
        or (hl)
        cp (hl)
        jp nz,.ch2
.b2     inc de
        inc l
        dec c
        dec c
        jp nz,.r
        pop de
        ld hl,BOSSH
        add hl,de
        ex de,hl
        pop hl
        pop bc
        inc h
        dec b
        jp nz,.c
        pop bc
        pop hl
        ld a,(OrChg)            ; номер первой испорченной строки
        or a
        ret z
        ld l,a
        ld a,(OrLast)
        inc a
        sub l
        ld c,a
        jp FlushN
.ch1    call .ch
        jp .b1
.ch2    call .ch
        jp .b2
.ch     ld (hl),a
        ld a,(OrChg)
        or a
        jp z,.f
        cp l
        jp c,.nf
.f      ld a,l
        ld (OrChg),a
.nf     ld a,(OrLast)
        cp l
        ret nc
        ld a,l
        ld (OrLast),a
        ret

; HL - верхний левый угол изменения на экране, H < #50, B x C - размер.
; Запомнить часть, лежащую на станции. Портит A
MarkR:  ld a,(Flag8)
        or a
        ret z
        push hl
        push bc
        ld a,l
        cp BOSSTOP
        jp nc,.t
        add a,c
        jp c,.out               ; (так низко высокие картинки не бывают)
        sub BOSSTOP
        jp c,.out
        jp z,.out
        ld c,a
        ld l,BOSSTOP
        ld a,l
.t      cp BOSSTOP+BOSSH
        jp nc,.out
        add a,c
        sub BOSSTOP+BOSSH
        jp c,.h
        cpl                     ; лишние строки долой
        inc a
        add a,c
        ld c,a
.h      ld a,h
        add a,b
        sub #50
        jp c,.w
        cpl
        inc a
        add a,b
        ld b,a
.w      push de
        ex de,hl
        ld hl,DirtyN
        ld a,(hl)
        cp DIRTYMAX
        jp z,.full
        inc (hl)
        add a,a
        add a,a
        add a,low DirtyC
        ld l,a
        ld a,high DirtyC
        adc a,0
        ld h,a
.put    ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (hl),c
        inc hl
        ld (hl),b
        pop de
.out    pop bc
        pop hl
        ret
.full   ld (hl),1               ; не помещается - проверим станцию целиком
        ld hl,DirtyC
        ld de,SHADOW+BOSSTOP
        ld bc,16*256+BOSSH
        jp .put
; часть за правым краем - в начале следующей строки
MarkW:  push hl
        push bc
        ld a,h
        add a,b
        sub high SHADOW+64
        ld b,a
        inc l
        ld h,high SHADOW
        call MarkR
        pop bc
        pop hl
        ret
; то же для одной клетки FlushC: H - чётный столбец, C - строк
MarkC:  push bc
        ld b,2
        call MarkR
        pop bc
        ret

; быстро, если вторая половина клетки пуста и это не место станции:
; стереть осколок (2 строки) или пулю (3 строки) в HL
Clr2:   xor a
        ld (hl),a
        inc l
        ld (hl),a
        dec l
        ld a,h
.edge   cp #50
        ld c,2
        jp c,FlushC
        xor 1
        ld h,a
        inc l
        ld a,(hl)
        dec l                   ; dec портит Z, поэтому or - последним
        or (hl)
        jp nz,FlushC
        ld a,h
        and #FE
        rrca
        add a,VIDH
        ld h,a
        xor a
        ld (hl),a
        inc l
        ld (hl),a
        ret
Clr3:   xor a
        ld (hl),a
        inc l
        ld (hl),a
        inc l
        ld (hl),a
        dec l
        dec l
        call Side3
        jp nz,FlushC
        xor a
        ld (hl),a
        inc l
        ld (hl),a
        inc l
        ld (hl),a
        ret
; соседний столбец (3 строки) пуст? Z - да, HL - видео, B - половина (0 - левая)
Side3:  ld c,3
        ld a,h
        cp #50
        jp c,.slow
        xor 1
        ld h,a
        ld a,(hl)
        inc l
        or (hl)
        inc l
        or (hl)
        dec l
        dec l
        ret nz
        ld a,h
        rrca
        jp c,.left              ; сосед справа - мы слева
        add a,VIDH
        ld h,a
        ld b,1
        xor a
        ret
.left   and #7F
        add a,VIDH
        ld h,a
        ld b,0
        xor a
        ret
.slow   or 1
        ret
; осколок
Put2:   ld (hl),#AA
        inc l
        ld (hl),#55
        dec l
        ld a,h
.edge   cp #50
        ld c,2
        jp c,FlushC
        xor 1
        ld h,a
        inc l
        ld a,(hl)
        dec l                   ; dec портит Z, поэтому or - последним
        or (hl)
        jp nz,FlushC
        ld a,h
        rrca
        ld c,#F0
        jp c,.l
        ld c,#0F
.l      and #7F
        add a,VIDH
        ld h,a
        ld a,C_GREEN
        ld (PC_),a
        ld (hl),c
        inc l
        ld a,C_BLUE
        ld (PC_),a
        ld (hl),c
        ret
; пуля
BUL1    equ %11011000
BUL2    equ %00111111
Put3:   ld (hl),BUL1
        inc l
        ld (hl),BUL2
        inc l
        ld (hl),BUL1
        dec l
        dec l
        call Side3
        jp nz,FlushC
        ld a,(TabPC+BUL1)
        ld (PC_),a
        ld a,b
        or a
        jp nz,.r
        ld a,(TabSL+BUL1)
        ld (hl),a
        inc l
        inc l
        ld (hl),a
        dec l
        ld a,(TabPC+BUL2)
        ld (PC_),a
        ld a,(TabSL+BUL2)
        ld (hl),a
        ret
.r      ld a,(TabSR+BUL1)
        ld (hl),a
        inc l
        inc l
        ld (hl),a
        dec l
        ld a,(TabPC+BUL2)
        ld (PC_),a
        ld a,(TabSR+BUL2)
        ld (hl),a
        ret
