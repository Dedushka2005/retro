; ================================================================================
;  Финал после 9 миллионов км. Лежит в верхней памяти (HIRAM), туда её копирует старт
; ================================================================================
GameWon:
        ld sp,STACK
        call ClearVideo
        ld a,high SHADOW        ; станции больше нет, слева осколки рисуем быстро
        call .edge
        ld de,C_DIGIT*256+0
        call FinTx
        ld de,datFin7           ; "Вы выполнили свою миссию!" и счёт
        call Trap02
        LDBK 66014o
        call PutScore
        ld bc,176*256+5
        ld d,C_RED
        call BigSet
        call Trap24
        call CheckKey

        ld de,datFin8           ; предыдущая игра
        call FinText
        LDBK 60014o
        ld de,strBally
        ld bc,13*256+#77
        call Trap06
        ld d,C_RED
        call .big
        ld de,datFin9           ; следующая
        call FinText
        LDBK 60010o
        ld de,strPlanet
        ld bc,13*256+#EE
        call Trap06
        ld d,C_GREEN
        call .big
        ld de,datFin10          ; её задача
        call FinText
        call Trap24
        call CheckKey

; ---- ракета спускается среди взрывов. Нижние 16 строк остаются, как в оригинале
.s4     ld hl,#9800
.cl     ld (hl),0
        inc l
        ld a,l
        cp 240
        jp nz,.cl
        ld l,0
        inc h
        ld a,h
        cp #B8
        jp nz,.cl
        call ClearShadow
        ld hl,40070o
        ld (FinPos),hl
        ld bc,(low Sound7s+2)*256+2
        call .snd
.down   call Rnd
        ld a,h
        add a,#40
        ld h,a
        ld a,(FinPos)           ; темп: взрыв раз в четыре такта, на БК - каждый такт
        and #C0
        call z,WeaponHit
        ld hl,0
        ld (RocketAddr),hl
        call ObjectFragScattrAnim
        call Difficulity0
        call Trap46
        ld hl,(FinPos)
        push hl
        ld de,-65000o
        add hl,de
        ld de,100o
        jp nc,.d1
        dec de
.d1     pop hl
        push hl
        add hl,de
        ld (FinPos),hl
        pop hl
        call L2S
        push hl
        ld de,SprRocket
        ld bc,8*256+15
        call FuncBic
        ld hl,(FinPos)
        call L2S
        push hl
        ld de,SprRocket
        ld bc,8*256+15
        call Func06
        pop hl
        pop de                  ; DE - старое место, HL - новое, строкой ниже
        dec l
        ld bc,9*256+16
        call FlushN
        ld hl,(FinPos)
        ld de,-74000o
        add hl,de
        jp nc,.down

; ---- корабль и планета
.s5     call BlueSwap
        ld hl,FragObjTbl
        ld b,17*8
.z      ld (hl),0
        inc hl
        dec b
        jp nz,.z
        xor a
        ld (RocketFragTbl),a
        call ClearVideo
        ld hl,PackShip
        ld de,Boss8Spr          ; картинка станции больше не нужна - её место
        call Unpack
        LDBK 54046o
        ld (FinPos),hl
        call ShipPut
        ld b,128
.w      push bc
        call Trap46
        call ShipFix
        LDBK 56000o
        ld de,SpriteFin2
        ld bc,6*256+31
        call Repair
        pop bc
        dec b
        jp nz,.w
        ld hl,(high SHADOW+37)*256+128 ; луч
        ld b,32
.ray    push bc
        push hl
        ld (hl),#EE
        ld c,1
        call FlushC
        ld hl,Sound10
        call Trap14
        pop hl
        dec h
        pop bc
        dec b
        jp nz,.ray

; ---- взрыв планеты
.s6     ld hl,Sound11
        call Trap14
        ld hl,(high SHADOW+6)*256+128
        ld bc,32*256+1
        call ClrFl
        ld hl,RocketFragTbl
        ld (hl),18
        ld b,12
.rf     inc hl
        ld (hl),low 60006o
        inc hl
        ld (hl),high 60006o
        dec b
        jp nz,.rf
        ld b,95
.ex     push bc
        call RocketFragScattrAnim
        ld hl,60004o
        call WeaponHit
        call ObjectFragScattrAnim
        call Trap46
        call ShipFix
        pop bc
        dec b
        jp nz,.ex
        ld b,17
.ex2    push bc
        call ObjectFragScattrAnim
        call Trap46
        call ShipFix
        pop bc
        dec b
        jp nz,.ex2

; ---- корабль улетает: сперва влево-вверх, потом за левый край
        ld b,38
.fly    push bc
        ld hl,(FinPos)
        push hl
        ld a,h
        add a,25
        ld h,a
        ld bc,1*256+49
        call Func22
        pop hl
        push hl
        ld a,l
        add a,47
        ld l,a
        ld bc,26*256+2
        call Func22
        pop hl
        dec h
        dec l
        dec l
        ld (FinPos),hl
        call ShipPut
        call Trap46
        pop bc
        dec b
        jp nz,.fly
        ld b,38
.off    push bc
        ld hl,(FinPos)
        push hl
        ld b,26
.o1     push hl
        ld d,h
        ld e,l
        inc d
        ld c,49
.o2     ld a,(de)
        ld (hl),a
        inc e
        inc l
        dec c
        jp nz,.o2
        pop hl
        inc h
        dec b
        jp nz,.o1
        pop hl
        ld bc,26*256+49
        call FlushN
        call Trap46
        pop bc
        dec b
        jp nz,.off

.txt    call ClearVideo
        ld bc,(low Sound7s)*256+3
        call .snd
        call BlueSwap
        ld de,C_RED*256+#55
        call FinTx
        xor a
        ld (Trap02.od+1),a      ; здесь прокрутка на нечётное число строк
        ld de,datFin11          ; "Слабовато!"
        call Trap02
        call CheckKey
        call ClearVideo
        LDBK 44010o
        ld de,strMe             ; "У меня все"
        ld bc,8*256+#55
        call Trap06
        ld hl,(high SHADOW+20)*256+133
        ld de,strAll
        ld bc,12*256+#AA
        call Trap06
        call CheckKey
        call WaitRelease
        ld a,#50
        call .edge
        call ExpandBoss
        jp DrawMenu1
.snd    ld a,b                  ; звук осколков: B - какой, C - с которого по счёту
        ld (ObjectFragScattrAnim.sh+1),a
        ld a,c
        ld (ObjectFragScattrAnim.th+1),a
        ret
.edge   ld (Clr2.edge+1),a
        ld (Put2.edge+1),a
        ret
.big
        ld bc,128*256+13
        call BigSet
        jp CheckKey

; Синие клетки корабля и планеты. В игре красная или зелёная точка гасит в клетке все
; синие (звёзды); здесь байт, где синих точек 3-4 из 4, спорит на равных, а чужие точки
; в нём гаснут. Второй вызов возвращает таблицы на место
BlueSwap:
        ld hl,BlueTab
        ld b,BLUE_N
.l      ld e,(hl)
        inc hl
        ld d,high TabColor
        call .x
        ld d,high TabRightN
        call .x
        rlca
        rlca
        rlca
        rlca
        ld d,high TabLeftN
        ld (de),a
        dec b
        jp nz,.l
        ret
.x      ld a,(de)               ; (DE) <-> (HL), A - новое в (DE)
        ld c,(hl)
        ld (hl),a
        ld a,c
        ld (de),a
        inc hl
        ret
FinTx:  ld hl,2000              ; 24 мс на шаг
        ld a,1
        jp TxSet
; следующий текст: выталкивает вверх всё, что на экране
FinText:
        push de
        ld a,11
.h      push af
        call ClrRow             ; шапка исчезает сразу
        pop af
        dec a
        jp p,.h
        pop de
        call Trap02
        jp ClearShadow

        include "data2.inc"
