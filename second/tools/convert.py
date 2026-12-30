"""Данные из исходника БК -> src/data.inc, src/stars.inc. Запуск: python3 tools/convert.py"""
import os,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,R+'/tools'); os.chdir(R)
import bkref; from font import glyphs,order,enc
m,S,loc=bkref.assemble('orig/second_game_optimize.asm'); M=bytearray(65536)
for a,v in m.items(): M[a]=v
w=lambda a:M[a]|M[a+1]<<8
out=[]
def db(name,d,c=''):
    out.append(f'{name}:'+(f'  ; {c}' if c else ''))
    for i in range(0,len(d),16): out.append('\tdb '+','.join('#%02X'%x for x in d[i:i+16]))
def align(): out.append('\talign 256')
align()
lit=[sum(8>>i for i in range(4) if (b>>2*i)&3) for b in range(256)]
db('TabLeft',[x<<4 for x in lit]); db('TabRight',lit)
litn=[sum(8>>i for i in range(4) if (b>>2*i)&2) for b in range(256)]
db('TabLeftN',[x<<4 for x in litn]); db('TabRightN',litn)
def pr(b):   # сила*4 + код для битов 7-6 порта цвета; в клетке побеждает большее значение
    p=[(b>>2*i)&3 for i in range(4)]; c={k:p.count(k) for k in(2,3) if k in p}
    if not c: return 4+3 if 1 in p else 0
    k=max(c.values()); q=next(x for x in p if x in c and c[x]==k)
    return (k+1)*4+{2:2,3:1}[q]
db('TabColor',[pr(b) for b in range(256)])
own=lambda b:pr(b)>=8
pc5=lambda b:pr(b)<<6&0xC0
db('TabSL',[(litn if own(b) else lit)[b]<<4 for b in range(256)],'вторая половина клетки пуста: точки сразу'); db('TabSR',[(litn if own(b) else lit)[b] for b in range(256)])
out.append('\tIF COLOR8'); db('TabPC',[pc5(b)|(0 if pc5(b)==0xC0 else 0x10) for b in range(256)]); out.append('\tELSE'); db('TabPC',[pc5(b) for b in range(256)]); out.append('\tENDIF')
for n,l in(('SpriteObj%s'%x.replace('.',''),'SpriteObj'+x) for x in('1','2','3','4','5','5.2','6','7','7.2','7.3','8')): EXTRA=globals().setdefault('EXTRA',[]); EXTRA.append((n,l))
align()
db('TabNib',[(5 if b&1 else 0)|(0x50 if b&2 else 0) for b in range(16)]+[(5 if b&4 else 0)|(0x50 if b&8 else 0) for b in range(16)]+[sum(0xC0>>2*i for i in range(4) if b>>i&1) for b in range(16)],'полбайта знака -> 2 байта тени, байт экрана')
def spr(name,head=True,lab=None):
    a=S[lab or name]; h,b=w(a),w(a+2); d=M[a+4:a+4+h*b]; c=[d[r*b+x] for x in range(b) for r in range(h)]
    db(name,([h,b] if head else [])+c,f'{b} x {h}')
for n in('SprRocket','SprFlame1','SprFlame2'): spr(n,False)
for n in('SpriteAmmoBox','SpriteLiveBox','SpriteWeapon0','SpriteWeapon1','SpriteWeapon2','SpriteWeapon3','SprMeteorToRt1','SprMeteorToRt2','SprMeteorToLt1','SprMeteorToLt2'): spr(n)
for n,l in EXTRA: spr(n,True,l)
a=S['SprRocket']+4; R=[[M[a+8*r+c] for c in range(8)] for r in range(15)]
def cells(c8):    # середина ракеты готовыми клетками: 3 от столбца 0 и 3 от столбца 1
    o=[]
    for f in(0,1):
        for c in range(3):
            for r in range(15):
                p,q=R[r][f+2*c],R[r][f+2*c+1]; k=max(pr(p),pr(q)); t=litn if k>=8 else lit; pc=k<<6&0xC0
                o+=[pc|(0x10 if c8 and pc!=0xC0 else 0),t[p]<<4|t[q]]
    return o
out.append('\tIF COLOR8'); db('RocketCells',cells(1)); out.append('\tELSE'); db('RocketCells',cells(0)); out.append('\tENDIF')
a=S['SpriteObj8.2']; db('PackBoss',[M[a+8*r+c] for c in range(8) for r in range(31)],'станция 8 x 31, на старте удваивается')
def lz(d):
    o=[]; lit=[]; i=0
    def fl():
        while lit: k=lit[:127]; o.extend([len(k)]+k); del lit[:127]
    while i<len(d):
        b=(0,0)
        for j in range(max(0,i-255),i):
            l=0
            while i+l<len(d) and l<127 and d[j+l]==d[i+l]: l+=1
            b=max(b,(l,i-j))
        if b[0]>=(4 if lit else 3) or b[0]==3: fl(); o+=[128+b[0],b[1]]; i+=b[0]
        else: lit.append(d[i]); i+=1
    fl(); return o+[0]
a=S['SpriteFin1']+4; db('PackShip',lz([M[a+26*r+c] for c in range(26) for r in range(49)]),'корабль 26 x 49, сжат')
for n,l in(('Sound8','Sound8$'),('SoundMillion','SoundMillionData'),('SoundHitAmmo',)*2,('ShootSnd','ShootSndData'),('SoundRocketDead',)*2,('SoundRocketFrags',)*2,('Sound7','Sound7$'),('SoundLiveBox','SoundLiveBoxCatch'),('Sound1','Sound1$'),('Sound2','Sound2$'),('Sound3','Sound3$'),('Sound4','Sound4$'),('Sound6','Sound6$'),('Sound10','Sound10$'),('Sound11','Sound11$')):
    a=S[l]; d=[w(a)]; a+=2
    while w(a): d.append(max(1,round(w(a)*8/9))); a+=2
    out.append(f'{n}:\tdw '+','.join(map(str,d+[0])))
db('Font',sum([glyphs[c] for c in order],[]),'%d знаков по 10 строк'%len(order))
out.append('; буквы К и М')
E=lambda t:','.join(map(str,enc(t)))
for n,t in(('strPause','ПАУЗА - 1'),('strMillion','МИЛЛИОН 0-9'),('strIgra','ИГРА'),('strOver','ОКОНЧЕНА'),('strSecond','COENSD    ****  '),('strPresent','ПРЕДСТАВЛЯЕТ'),
    ('strAuthor','БОРТНИК  БОРИС'),('strMoscow','г.МОСКВА'),('strDate','26.01.1991'),('strGame','GAME'),('strControl','УПРАВЛЕНИЕ')): out.append(n+':\tdb '+E(t)+',#FF')
out.append('strBil:\tdb '+E('(C)  BIL ')+',#FF,'+E('corp')+',#FF,'+E('.')+',#FF')
def snd(d): out.append('\tdw '+','.join(str(x if i==0 else max(1,round(x*8/9))) for i,x in enumerate(d))+',0')
def menu(n,l,d):    # адрес экрана БК, ширина курсора в байтах, текст; в конце звук
    out.append(n+':')
    for a,b,t in l: out.append(f'\tdw #{0x4000+((a&63)<<8)+(a>>6&255):04X}\n\tdb {b},{E(t)},#FF')
    snd(d)
menu('datMenu',((0o62030,16,'ИГРА'),(0o64414,40,'УПРАВЛЕНИЕ'),(0o67014,40,'ИНФОРМАЦИЯ'),(0o71426,20,'ВЫХОД')),(5,0o1400,0o1600,0o1000))
menu('datMenu1',((0o55014,40,'КЛАВИАТУРА'),(0o57420,32,'ДЖОЙСТИК'),(0o62026,20,'ВЫХОД')),(16,128,128,128,512))
menu('datMenu2',((0o52610,4,'1 ДВИЖЕНИЕ →'),(0o55210,4,'2 ДВИЖЕНИЕ ←'),(0o57610,4,'3 ДВИЖЕНИЕ ↑'),(0o62210,4,'4 ДВИЖЕНИЕ ↓'),(0o64610,4,'5 ВЫСТРЕЛ')),(16,0o500,0o1000,0o300))
menu('datMenu3',((0o61406,52,'ОТ КЛАВИАТУРЫ'),(0o64010,48,'ОТ ДЖОЙСТИКА'),(0o66410,48,'ПАРАЛЛЕЛЬНОЕ')),(16,512,192,512))
def info(n,a):      # шагов по 2 строки, столбец-клетка, длина, знаки; 0 - конец
    a=S[a]; out.append(n+':')
    while M[a+3] or M[a+2]:
        k,c,l=M[a:a+3]; assert c%2==0
        out.append(f'\tdb {(k+1)//2},{c//2},{l},'+E(bytes(M[a+3:a+3+l]).decode('koi8-r'))); a+=3+l
    out.append(f'\tdb {(M[a]+1)//2},0,0,0')
info('datInfo','datInfo$')
db('SprDrop',M[S['SpriteDrop']:S['SpriteDrop']+11])
a=S['SprBIL']; db('SprBIL',sum([[0]*9]+[[M[a+6*r+c] for r in range(9)] for c in range(6)]+[[0]*9],[]))
a+=54; db('SprCopy',sum([[0]*11]+[[M[a+3*r+c] for r in range(11)] for c in range(3)]+[[0]*11],[]))
db('sprSecond',M[S['sprSecond']:S['sprSecond']+180])
k,mm=enc('К')[0],enc('М')[0]
out.append(f'KM_K\tequ {k}\nKM_M\tequ {mm}')
open('src/data.inc','w').write('; Создано tools/convert.py - руками не править\n'+'\n'.join(out)+'\n')
out.clear()   # данные финала - в верхнюю память
M[S['datText7$']+4+10+1+1]=8   # в оригинале 7: нечётный столбец, полклетки
for n in 7,8,9,10,11: info('datFin%d'%n,'datText%d$'%n)
for n,t in(('strBally','BALLY'),('strPlanet','PLANET'),('strMe','У МЕНЯ'),('strAll','ВСЕ')): out.append(n+':\tdb '+E(t)+',#FF')
a=S['SpriteFin2']+4; db('SpriteFin2',[M[a+6*r+c] for c in range(6) for r in range(31)],'планета 6 x 31')
t=[]
for b in range(256):
    q=[b>>2*i&3 for i in range(4)]; n=q.count(1)
    if n>=3: t+=[b,4*n+3,sum(8>>i for i in range(4) if q[i]==1)]
db('BlueTab',t,'байт, вес, точки'); out.append('BLUE_N\tequ %d'%(len(t)//3))
open('src/data2.inc','w').write('; Создано tools/convert.py - руками не править\n'+'\n'.join(out)+'\n')
sh=lambda x:((x&63)|64)<<8|x>>6&255 if x else 0
a=S['T46.Arr0']; open('src/stars.inc','w').write('; Stars0..Stars3\n'+'\n'.join('\tdw '+','.join('#%04X'%sh(w(a+16*i+2*j)) for j in range(8)) for i in range(4))+'\n')
