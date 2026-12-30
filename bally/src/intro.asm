; ================================================================================
;  Заставки, меню, управление, информация
; ================================================================================

; ---- крупные клетки -------------------------------------------------------------
; Цвет и точки пары байтов БК: D - левый, E - правый -> A - точки, цвет выставлен
; и запомнен в CurCol. Сохраняет BC, DE, HL
PairPix:
        ld a,d
        or e
        ret z
        push hl
        push bc
        ld h,high TabColor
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
        ld (CurCol),a
        ld l,d
        ld a,(hl)
        ld h,b
        ld l,e
        or (hl)
        pop bc
        pop hl
        ret

; C одинаковых строк в клетке: HL - тень (столбец чётный), D, E - байты БК.
; Сохраняет BC, DE, HL
RunPair:
        push hl
        push bc
        push hl
        push hl
        ld b,c
.a      ld (hl),d
        inc l
        dec b
        jp nz,.a
        pop hl
        inc h
        ld b,c
.b      ld (hl),e
        inc l
        dec b
        jp nz,.b
        pop hl
        call PairPix
        ld b,a
        ld a,h
        rrca
        add a,VIDH
        ld h,a
.v      ld (hl),b
        inc l
        dec c
        jp nz,.v
        pop bc
        pop hl
        ret

; A - знак -> DE - его данные в шрифте. Портит A, HL сохраняет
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

; быстрая очистка тени через стек
FastClear:
        ld hl,0
        add hl,sp
        ld (SpSave),hl
        ld sp,SHADOW+#4000
        ld de,0
        ld bc,8                 ; 8 * 256 * 8 байт
.l      push de
        push de
        push de
        push de
        dec b
        jp nz,.l
        dec c
        jp nz,.l
        ld hl,(SpSave)
        ld sp,hl
        ret

; Func102 - очистка экрана двумя встречными зелёными полосами
Func102:
        ld a,C_GREEN
        ld (PC_),a
        ld c,0                  ; C - верхняя строка верхней полосы
.i      ld h,#98
        ld b,32
.c      ld l,c
        xor a
        call .four
        ld a,c
        cp 252
        ld a,#FF
        call nz,.four
        ld a,c                  ; снизу - зеркально
        cpl
        ld l,a
        xor a
        call .up
        ld a,c
        cp 252
        ld a,#FF
        call nz,.up
        inc h
        dec b
        jp nz,.c
        push bc
        ld bc,1500
        call Delay
        pop bc
        call SplPoll
        ld a,c
        add a,4
        ld c,a
        jp nz,.i
        jp FastClear
.four   ld (hl),a
        inc l
        ld (hl),a
        inc l
        ld (hl),a
        inc l
        ld (hl),a
        inc l
        ret
.up     ld (hl),a
        dec l
        ld (hl),a
        dec l
        ld (hl),a
        dec l
        ld (hl),a
        dec l
        ret

; любая клавиша во время заставок - сразу в меню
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

; ---- 1: огромный шар опускается сверху и уходит вниз -------------------------------
; В оригинале - аппаратная прокрутка. Точка спрайта = клетка 8 x 9, поэтому за шаг
; вниз меняются только строки на границах рядов: они и перерисовываются.
Splash1:
        ld hl,-252
        ld (SplTop),hl
.step   ld hl,(SplTop)
        ld de,SplashDiff
        ld c,29
.k      ld a,(de)               ; сколько клеток меняется на этой границе
        inc de
        or a
        jp z,.nk
        ld b,a
        ld a,h
        or a
        jp nz,.skip             ; граница вне экрана
        push hl
.e      ld a,(de)
        inc de
        ld h,a
        ld a,(de)
        inc de
        ld (hl),a
        inc h
        ld (hl),a
        push bc
        ld b,a
        ld a,h
        or a
        rra
        add a,VIDH
        ld h,a
        ld a,b
        or a
        jp z,.z
        cpl                     ; #55,#AA,#FF -> #C0,#80,#40
        inc a
        rrca
        rrca
        and #C0
        IF COLOR8
        call Color8
        ENDIF
        ld (PC_),a
        ld a,#FF
.z      ld (hl),a
        pop bc
        dec b
        jp nz,.e
        pop hl
        jp .nk
.skip   ld a,b
        add a,a
        add a,e
        ld e,a
        jp nc,.nk
        inc d
.nk     ld a,l                  ; следующая граница - 9 строк ниже
        add a,9
        ld l,a
        jp nc,.nc
        inc h
.nc     dec c
        jp nz,.k
        ld hl,StarsSet1
        call Stars
        call SplPoll
        ld bc,SPL1_WAIT
        call Delay
        ld hl,(SplTop)
        inc hl
        ld (SplTop),hl
        ld a,h
        dec a
        jp nz,.step
        ld hl,Sound1
        call Func72
        jp Func102

; ---- спрайты вдвое крупнее -----------------------------------------------------------
; DE - пары (маска, данные) по столбцам, B - столбцов, C - строк -> Scratch
Build2x:
        ld a,c
        ld (ImgH),a
        ld hl,Scratch
.c      push bc
        push hl
        ld a,l
        add a,c
        ld l,a
        jp nc,.n
        inc h
.n      ld (.right+1),hl
        pop hl
.r      inc de
        ld a,(de)
        inc de
        push de
        push af
        and #0F
        call .dbl
        ld (hl),a
        inc hl
        pop af
        rrca
        rrca
        rrca
        rrca
        and #0F
        call .dbl
        ex de,hl
.right  ld hl,0
        ld (hl),a
        inc hl
        ld (.right+1),hl
        ex de,hl
        pop de
        dec c
        jp nz,.r
        ld hl,(.right+1)
        pop bc
        dec b
        jp nz,.c
        ret
.dbl    push hl
        ld hl,Dbl
        add a,l
        ld l,a
        jp nc,.d
        inc h
.d      ld a,(hl)
        pop hl
        ret

; HL - тень, DE - первая строка картинки в Scratch, B - клеток, C - строк картинки
Draw2x:
.c      push bc
        push hl
        push de
.r      push bc
        push de
        push hl
        ex de,hl
        ld d,(hl)
        ld a,(ImgH)
        ld c,a
        ld b,0
        add hl,bc
        ld e,(hl)
        pop hl
        ld c,2
        call RunPair
        inc l
        inc l
        pop de
        inc de
        pop bc
        dec c
        jp nz,.r
        pop hl
        ld a,(ImgH)
        ld c,a
        ld b,0
        add hl,bc
        add hl,bc
        ex de,hl
        pop hl
        inc h
        inc h
        pop bc
        dec b
        jp nz,.c
        ret

; ---- 2: снизу выезжает вышка
Splash2:
        ld de,PlatformSprite
        ld bc,8*256+30
        call Build2x
        ld c,1                  ; видно строк вышки
.l      push bc
        ld a,c
        add a,a
        cpl
        inc a
        ld l,a
        ld h,high SHADOW+24
        ld de,Scratch
        ld b,8
        call Draw2x
        call SplPoll
        ld bc,1100
        call Delay
        pop bc
        inc c
        ld a,c
        cp 31
        jp nz,.l
        ld hl,Sound2
        jp Func72

; ---- 3: сверху въезжает шар
Splash3:
        ld de,BalloonBig
        ld bc,4*256+BalH
        call Build2x
        ld c,1
.l      push bc
        ld a,BalH
        sub c
        ld hl,Scratch
        add a,l
        ld l,a
        jp nc,.n
        inc h
.n      ex de,hl
        ld hl,(high SHADOW+28)*256
        ld b,4
        call Draw2x
        call SplPoll
        ld bc,350
        call Delay
        pop bc
        inc c
        ld a,c
        cp BalH+1
        jp nz,.l
        ld hl,(high SHADOW+28)*256+2
        ld de,Scratch
        ld bc,4*256+BalH
        call Draw2x
        ld hl,(high SHADOW+28)*256
        ld de,0
        ld b,4
.t      ld c,2
        call RunPair
        inc h
        inc h
        dec b
        jp nz,.t
        ret

; ---- 4: шар опускается на вышку. Клетки готовятся заранее: (цвет, точки)
Splash4:
        ld hl,(high SHADOW+28)*256+1
        ld bc,Scratch
        ld a,4
.c      push af
        push hl
.r      ld d,(hl)
        inc h
        ld e,(hl)
        dec h
        call PairPix
        ld e,a
        ld a,(CurCol)
        ld (bc),a
        inc bc
        ld a,e
        ld (bc),a
        inc bc
        inc l
        ld a,l
        cp 59
        jp nz,.r
        pop hl
        inc h
        inc h
        pop af
        dec a
        jp nz,.c
        ld a,14                 ; тон: 14 периодов
        ld (TmpSnd),a
        ld c,0
.step   push bc
        ld hl,#98*256+14*256+2
        ld a,l
        add a,c
        ld l,a
        ld de,Scratch
        ld b,4
.v      push hl
        ld c,58
.p      ld a,(de)
        ld (PC_),a
        inc de
        ld a,(de)
        ld (hl),a
        inc de
        inc l
        dec c
        jp nz,.p
        pop hl
        inc h
        dec b
        jp nz,.v
        call SplPoll
        pop bc
        push bc
        ld a,c                  ; тон 30..168, единица 8/9
        add a,30
        ld b,a
        rrca
        rrca
        rrca
        and 31
        ld c,a
        ld a,b
        sub c
        ld (TmpSnd+2),a
        ld hl,TmpSnd
        call Func14
        pop bc
        inc c
        ld a,c
        cp 139
        jp nz,.step
        ld h,high SHADOW+28     ; то же в тени
.s      ld l,1
.s1     ld b,(hl)
        ld (hl),0
        ld a,l
        add a,139
        ld l,a
        ld (hl),b
        sub 138
        ld l,a
        cp 59
        jp nz,.s1
        inc h
        ld a,h
        cp high SHADOW+36
        jp nz,.s
        ld hl,Sound3
        jp Func72

; ---- 5: надписи по одной букве
Splash5:
        ld hl,(high SHADOW+4)*256
        ld de,strCopyright
        call PutStr
        ld hl,Sound4
        call Func72
        ld de,ScrAboutChr
.l      ld a,(de)
        cp #FF
        ret z
        push de
        ex de,hl
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        call PutChar
        ld bc,4*256+10
        call Flush
        ld hl,Sound5
        call Func72
        pop de
        inc de
        inc de
        inc de
        jp .l

; ---- 6: растущее слово GAME и огромная цифра 1
Splash6:
        ld hl,high SHADOW*256+16
        ld de,0
        ld bc,32*256+240
.c      call RunPair
        inc h
        inc h
        dec b
        jp nz,.c
        ld a,10
        ld (WtRows),a
        xor a
        ld (WtOff),a
        ld (WtStep),a
        ld a,2
.g      ld (WtLines),a
        ld c,a                  ; верх: 136-5*(масштаб-1)
        add a,a
        add a,a
        add a,c
        cpl
        add a,136+10+1
        ld l,a
        ld h,#98
        ld de,strGame
        call WideText
        ld hl,Sound6
        call Func72
        ld a,(WtLines)
        inc a
        cp 11
        jp nz,.g
        ld a,1
        ld (BdBreak),a
        ld hl,3*256+32
        ld (BdLines),hl
        ld hl,(#98+6)*256+24
        ld de,Font+1*10+1
        jp BigDigit

; слово из синих букв во всю ширину: бит шрифта - клетка. HL - видео, DE - текст
WideText:
        ld a,C_BLUE
        ld (PC_),a
.ch     ld a,(de)
        inc de
        cp #FF
        ret z
        push de
        push hl
        call GlyphAdr
        ld a,(WtOff)
        add a,e
        ld e,a
        jp nc,.nc
        inc d
.nc     ld a,(WtLines)
        ld c,a
        ld a,(WtRows)
        ld b,a
.r      push bc
        ld a,(de)
        inc de
        push de
        push hl
        ld e,a
        ld d,8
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
        dec d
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
        ld a,(WtStep)
        add a,l
        ld l,a
        pop de
        jp .ch

; огромная красная цифра позади слова (только видео). HL - видео, DE - строки знака
BigDigit:
        ld a,C_RED
        ld (PC_),a
.r      ld a,(de)
        inc de
        or a
        ret z
        push de
        push hl
        ld e,a
        ld b,8
.b      ld a,(BdLines+1)        ; клеток на точку
        ld d,a
        ld a,e
        rrca
        ld e,a
        jp nc,.off
.w      call .fill
        inc h
        dec d
        jp nz,.w
        jp .nb
.off    inc h
        dec d
        jp nz,.off
.nb     dec b
        jp nz,.b
        pop hl
        pop de
        ld a,(BdLines)
        add a,l
        ld l,a
        ret c                   ; дальше - за нижним краем
        jp .r
.fill   push hl
        ld a,(BdLines)
        ld c,a
.l      ld a,(hl)
        or a
        jp nz,.occ
        ld (hl),#FF
.n      inc l
        jp z,.e
        dec c
        jp nz,.l
.e      pop hl
        ret
.occ    ld a,(BdBreak)          ; цифра 1 под буквами обрывается, как в оригинале
        or a
        jp z,.n
        jp .e

; ================================================================================
;  Меню
; ================================================================================
Intro:  call WaitRelease
        ld a,1
        ld (InSplash),a
        call Func00
        call Splash1
        call Splash2
        call Splash3
        call Splash4
        call Splash5
        xor a
        ld (InSplash),a
        call Func16             ; звёзды, ждём клавишу
        call Splash6
GoTryAgain:
        ld hl,Sound7
        call Func72
SkipSplash:
StartGameMenu:
        ld sp,STACK
        xor a
        ld (InSplash),a
        ld a,#FF
        ld (TxtMask),a
        call Func102
GameMenu:
        ld sp,STACK
        call DrawFrame
        ld hl,(high SHADOW+16)*256+237 ; кусок земли
        ld de,GroundSprite+27*2
        ld b,30
        call MenuLand
        ld de,GroundSprite+1
        ld b,2
        call MenuLand
        ld hl,(high SHADOW+16)*256+237
        ld bc,32*256+13
        call Flush
        ld hl,45001o            ; две вышки с шарами
        ld a,31
        call Func12
        ld hl,45067o
        ld a,31
        call Func12
        ld hl,(high SHADOW+3)*256+14
        call MenuBall
        ld hl,(high SHADOW+57)*256+14
        call MenuBall
        ld hl,datMenu
        ld de,strMenu
        call DrawText
        ld a,#AA                ; номер этапа - зелёным
        ld (TxtMask),a
        ld hl,(high SHADOW+20)*256+128
        ld de,strEtap
        call PutStr
        call MenuStage
        ld a,#A8
        ld (AnimColor),a
        xor a
        ld (MenuItem),a
        ld (CurOn),a
        ld (CurPhase),a
        ld hl,Sound8
        call Func72
        call WaitRelease
MenuLoop:
        call AnimMenu1
        ld a,(CurPhase)         ; курсор мигает через раз
        cpl
        ld (CurPhase),a
        or a
        call nz,SelCursor
        ld hl,StarSetMenu
        call Stars
        call Random
        ld bc,MENU_WAIT
.w      push bc
        ld a,ROW6
        ld (PB),a
        ld a,(PC_)
        rrca                    ; PC0 - вниз
        jp nc,.down
        rrca                    ; PC1 - вверх
        jp nc,.up
        ld a,(PA)
        cpl
        and %00100001           ; ВК или пробел
        jp nz,.enter
        IF STAGESEL
        ld a,(PA)
        ld b,1
        and %00000100           ; вправо/влево - выбор этапа
        jp z,.stg
        ld b,-1
        ld a,(PA)
        and %00010000
        jp z,.stg
        ENDIF
        pop bc
        dec bc
        ld a,b
        or c
        jp nz,.w
        jp MenuLoop
.down   ld a,(MenuItem)
        cp 3
        jp z,.same
        inc a
        jp .move
.up     ld a,(MenuItem)
        or a
        jp z,.same
        dec a
.move   ld b,a
        ld a,(CurOn)            ; погасить на старом месте
        or a
        push bc
        call nz,SelCursor
        pop bc
        ld a,b
        ld (MenuItem),a
        ld hl,Sound10
        call Func72
.same   pop bc
        jp MenuLoop
        IF STAGESEL
.stg    ld a,(Stage)
        add a,b
        jp z,.same
        cp LASTSTAGE+1
        jp z,.same
        ld (Stage),a
        call MenuStage
        call WaitRelease
        jp .same
        ENDIF
.enter  pop bc
        ld a,(MenuItem)
        or a
        jp z,StartGame
        dec a
        jp z,SetControls
        dec a
        jp z,ShowInfo
        call ClearVideo         ; выход в монитор
        jp #C000
MenuLand   push hl
        push de
        ld c,13
.g      ld a,(de)
        or (hl)
        ld (hl),a
        inc de
        inc l
        dec c
        jp nz,.g
        pop hl
        ld de,27
        add hl,de
        ex de,hl
        pop hl
        inc h
        dec b
        jp nz,MenuLand
        ret
MenuBall   push hl
        ld de,BalloonSprite1
        ld bc,4*256+BalH
        call MaskOr
        pop hl
        ld bc,4*256+BalH
        jp Flush

MenuStage:
        ld a,#AA
        ld (TxtMask),a
        ld hl,(high SHADOW+40)*256+128
        ld a,(Stage)
        call PutChar
        ld bc,4*256+10
        call Flush
        ld a,#FF
        ld (TxtMask),a
        ret

; обратить 5 байт x 10 строк у номера пункта
SelCursor:
        ld a,(CurOn)
        cpl
        ld (CurOn),a
        ld a,(MenuItem)
        ld b,a
        add a,a
        add a,b
        add a,a
        add a,a
        add a,176               ; строка 176+12*пункт
        ld l,a
        ld h,high SHADOW+7
        push hl
        ld b,5
.c      push hl
        ld c,10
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
        pop hl
        ld bc,5*256+10
        jp Flush

; буквы BALLY растут и сжимаются, меняя цвет. Элемент: рост, размер, буква, строка, столбец
AnimMenu1:
        ld hl,AnimTab
        ld b,5
.l      push bc
        ld a,(hl)
        inc hl
        or a
        jp z,.less
        inc (hl)
        ld a,(hl)
        cp 10
        jp nz,.g
        dec hl
        ld (hl),0
        inc hl
.g      ld c,(hl)               ; размер
        inc hl
        ld a,(hl)
        inc hl
        ld (AnimChr),a
        ld a,(hl)
        sub 4
        ld (hl),a
        ld e,a
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ex de,hl
        call AnimLetter
        jp .n
.less   dec (hl)
        ld a,(hl)
        cp 1
        jp nz,.s
        dec hl
        ld (hl),#FF
        inc hl
.s      ld c,(hl)
        inc hl
        ld a,(hl)
        inc hl
        ld (AnimChr),a
        ld e,(hl)
        ld a,e
        add a,4
        ld (hl),a
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ex de,hl
        call .blank
        call AnimLetter
        call .blank
.n      pop hl
        pop bc
        dec b
        jp nz,.l
        ret
.blank  push bc                 ; 4 пустые строки, HL += 4 строки
        push hl
        ld de,0
        ld bc,4*256+4
.b      call RunPair
        inc h
        inc h
        dec b
        jp nz,.b
        pop hl
        pop bc
        ld a,l
        add a,4
        ld l,a
        ret

; Func106 - буква AnimChr, каждая строка 1+C раз. HL - тень -> HL под буквой
AnimLetter:
        inc c
        push hl
        ld a,c
        ld (.h1+1),a
        ld (.h2+1),a
        ld (.h3+1),a
        add a,a
        cpl
        inc a
        ld e,a
        ld d,#FF
        ld hl,AnimFillEnd
        add hl,de
        ld (.f1+1),hl
        ld (.f2+1),hl
        ld (.f3+1),hl
        ld a,(AnimColor)        ; точки трёх возможных клеток; цвет один на всю букву
        ld e,a
        ld d,0
        ld (.r01+1),a
        call PairPix
        ld (.p01+1),a
        ld a,e
        ld d,a
        ld e,0
        ld (.r10+2),a
        call PairPix
        ld (.p10+1),a
        ld e,d
        ld h,d
        ld l,e
        ld (.r11+1),hl
        call PairPix
        ld (.p11+1),a
        pop hl
        ld a,(AnimChr)
        call GlyphAdr
        inc de
        ld b,8
.r      push bc
        ld a,(de)
        inc de
        push de
        push hl
        ld b,4
.c      rrca
        jp c,.x1
        rrca
        jp c,.c01
        ld c,a
        push bc
        ld de,0
        ld b,0
        jp .go
.x1     rrca
        ld c,a
        push bc
        jp c,.r11
.r10    ld de,0
.p10    ld b,0
        jp .go
.c01    ld c,a
        push bc
.r01    ld de,0
.p01    ld b,0
        jp .go
.r11    ld de,0
.p11    ld b,0
.go     ld a,d
.f1     call 0
        ld a,l
.h1     sub 0
        ld l,a
        inc h
        ld a,e
.f2     call 0
        ld a,l
.h2     sub 0
        ld l,a
        ld d,h
        inc d
        or a
        ld a,h
        rra
        add a,VIDH
        ld h,a
        ld a,b
.f3     call 0
        ld h,d
        ld a,l
.h3     sub 0
        ld l,a
        pop bc
        ld a,c
        dec b
        jp nz,.c
        pop hl
        ld a,(.h1+1)
        add a,l
        ld l,a
        pop de
        pop bc
        dec b
        jp nz,.r
        ld a,(AnimColor)
        add a,#55
        ld (AnimColor),a
        ret
        REPT 11
        ld (hl),a
        inc l
        ENDR
AnimFillEnd:
        ret

StartGame:
        ld hl,Sound9
        call Func72
        jp RestartStage

; ---- выбор клавиш
SetControls:
        ld hl,Sound14
        call Func72
        call Func74
        ld de,strControls
        ld a,#AA
        ld (TxtMask),a
        ld hl,datControls
        call DrawText
        ld a,#55
        ld (TxtMask),a
        ld hl,datControls2
        call DrawText
        call OutAuthor
        ld hl,(high SHADOW+8)*256+128
        ld de,KeyTab
        ld b,5
.l      push bc
        push de
        push hl
        call .on
        call WaitRelease
        pop hl
        pop de
        push de
        push hl
.k      call ScanKey
        jp z,.k
        ld hl,Sound11
        call Func72
        pop hl
        push hl
        call .off
        pop hl
        ld a,l
        add a,12
        ld l,a
        pop de
        inc de
        inc de
        inc de
        pop bc
        dec b
        jp nz,.l
        call WaitRelease
        jp StartGameMenu
.on     push hl                 ; чёрным по красному
        ld b,48
.o1     push hl
        ld c,10
.o2     ld a,(hl)
        rlca
        or (hl)
        cpl
        ld (hl),a
        inc l
        dec c
        jp nz,.o2
        pop hl
        inc h
        dec b
        jp nz,.o1
.fl     pop hl
        ld bc,48*256+10
        jp Flush
.off    push hl                 ; снова синим по чёрному
        ld b,48
.f1     push hl
        ld c,10
.f2     ld a,(hl)
        cpl
        and #55
        ld (hl),a
        inc l
        dec c
        jp nz,.f2
        pop hl
        inc h
        dec b
        jp nz,.f1
        jp .fl

; найти нажатую клавишу и записать её в DE: ряд, порт, маска. NZ - нашлась
ScanKey:
        ld b,%01111111
        ld c,6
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
        ld a,b
        rrca
        ld b,a
        dec c
        jp nz,.r
        ret
.f      ld c,a                  ; оставить один бит
        cpl
        inc a
        and c
        ld c,a
        ld a,b
        ld (de),a
        inc de
        ld a,l
        ld (de),a
        inc de
        ld a,c
        ld (de),a
        dec de
        dec de
        or a
        ret

; HL - клавиша из KeyTab. Z - нажата. Портит A,DE,HL
TestKey:
        ld a,(hl)
        ld (PB),a
        inc hl
        ld e,(hl)
        ld d,high PA
        inc hl
        ld a,(de)
        and (hl)
        ret

; ---- четыре экрана информации
ShowInfo:
        ld hl,Sound14
        call Func72
        call Func74
        ld de,strInformation1
        ld hl,datInformation1
        call .page
        push de
        ld b,47                 ; красная черта под заголовком
        ld hl,(high SHADOW+8)*256+74
.u      ld (hl),#FF
        inc l
        ld (hl),#FF
        inc l
        ld (hl),#FF
        dec l
        dec l
        inc h
        dec b
        jp nz,.u
        ld hl,(high SHADOW+8)*256+74
        ld bc,47*256+3
        call Flush
        pop de
        call .wait
        ld hl,datInformation2
        call .page
        call .wait
        ld hl,datInformation3
        call .page
        call .wait
        ld hl,datInformation4
        call .page
        call .wait
        jp GameMenu
.page   ld a,#55
        ld (TxtMask),a
        call DrawText
        push de
        call OutAuthor
        pop de
        ret
.wait   push de                 ; Func116
        ld hl,Sound12
        call Func72
        call CheckKey
        ld hl,Sound13
        call Func72
        call Func74
        pop de
        ret

; Func114 - автор и копирайт красным
OutAuthor:
        ld a,#FF
        ld (TxtMask),a
        ld hl,datAbout
        ld de,strAbout
        call DrawText
        ld hl,41004o
        call L2S
        ld de,strCopyright
        jp PutStr

; Func74 - очистка внутри рамки сверху вниз
Func74: ld e,5
.cl     ld h,high SHADOW+1
        ld l,e
.c1     ld (hl),0
        inc h
        ld a,h
        cp high SHADOW+63
        jp nz,.c1
        push de
        ld h,high SHADOW
        ld bc,64*256+1
        call Flush
        pop de
        inc e
        ld a,e
        cp 251
        jp nz,.cl
        ret

; рамка: 5 строк кирпича сверху и снизу, полосы по бокам
DrawFrame:
        ld h,high SHADOW
.fx     ld a,h
        and 3                   ; столбец кирпича
        ld de,BrickSprite+12
.fc     or a
        jp z,.fd
        push hl
        ld hl,17
        add hl,de
        ex de,hl
        pop hl
        dec a
        jp .fc
.fd     ld b,5
        ld l,0
.fy     ld a,(de)
        ld (hl),a
        ld c,a
        ld a,l
        add a,251
        ld l,a
        ld (hl),c
        sub 251-1
        ld l,a
        inc de
        dec b
        jp nz,.fy
        inc h
        ld a,h
        cp high SHADOW+64
        jp nz,.fx
        call FrameSides
        ld hl,high SHADOW*256
        ld bc,64*256+5
        call Flush
        ld hl,high SHADOW*256+251
        ld bc,64*256+5
        call Flush
        ld hl,high SHADOW*256
        ld bc,2*256+0
        call Flush
        ld hl,(high SHADOW+62)*256
        ld bc,2*256+0
        jp Flush
