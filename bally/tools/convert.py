"""Данные из исходника БК -> src/data.inc. python3 -I tools/convert.py (из каталога проекта)"""
import re,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from font import glyphs,order,enc
src=open('orig/Bally_game_optimize.asm',encoding='utf8').read().replace('\r','').split('\n')
def strip(l): 
    return l.split(';')[0]
def items(label,n=10**9,kinds='byte|word',nbytes=False):
    i=next(k for k,l in enumerate(src) if l.startswith(label+':')); first=i; out=[]
    while (sum(1 if k=='byte' else 2 for k,_ in out) if nbytes else len(out))<n:
        l=strip(src[i]) if '.asci' not in src[i] else src[i]
        m=re.match(r'([\w$]+):(.*)',l)
        if m:
            if n==10**9 and i>first: break
            l=m[2]
        i+=1; m=re.match(r'\s*\.(%s)\s+(.*)'%kinds,l)
        if not m:
            if l.strip() and n==10**9: break
            continue
        for t in m[2].split(','):
            t=t.strip(); s=re.match(r'StarSpr(\d)',t)
            if s: v=int(s[1])
            elif t.endswith('.'): v=int(t[:-1])
            else: v=int(t[2:],2) if t.startswith('^B') else int(t,8)&0xffff
            out+=[(m[1],v)]
    return out
def by(label,n):
    o=[]
    for k,v in items(label,n,nbytes=True): o+=[v] if k=='byte' else [v&255,v>>8]
    return o[:n]
def words(label,n=10**9): return [v for _,v in items(label,n)]
out=[]
def db(name,d,c=''):
    out.append(f'{name}:' + (f'  ; {c}' if c else ''))
    for i in range(0,len(d),16): out.append('\tdb '+','.join('#%02X'%x for x in d[i:i+16]))
def cols(d,w): return [d[r*w+c] for c in range(w) for r in range(len(d)//w)]
def align(): out.append('\talign 256')
# --- таблицы вывода: байт БК -> точки Специалиста и цвет
align()
lit=[sum(8>>i for i in range(4) if (b>>2*i)&3) for b in range(256)]
db('TabLeft',[x<<4 for x in lit]); db('TabRight',lit)
# то же без синих точек: для клеток, где победил красный или зелёный
litn=[sum(8>>i for i in range(4) if (b>>2*i)&2) for b in range(256)]
db('TabLeftN',[x<<4 for x in litn]); db('TabRightN',litn)
def pr(b):   # сила*4 + код для битов 7-6 порта цвета; в клетке побеждает большее значение
    p=[(b>>2*i)&3 for i in range(4)]; c={k:p.count(k) for k in(2,3) if k in p}
    if not c: return 4+3 if 1 in p else 0    # синий (море, небо) уступает красному и зелёному
    m=max(c.values()); k=next(x for x in p if x in c and c[x]==m)
    return (m+1)*4+{2:2,3:1}[k]
db('TabColor',[pr(b) for b in range(256)])
# --- спрайты по столбцам
def pair(name,s,m,n,w):
    a,b=cols(by(s,n),w),cols(by(m,n),w); d=[]
    for x,y in zip(b,a): d+=[x,y]
    db(name,d,f'ширина {w}, высота {n//w}, пары (маска, данные)')
db('GroundSprite',cols(by('GroundSprite',27*32),32),'32 x 27')
pair('PlatformSprite','PlatformSprite','PlatformSprMask',240,8)
db('BrickSprite',cols(by('Block2Sprite',48)+by('BlockSprite',20),4),'4 x 17')
db('MoonSprite',cols(by('MoonSprite',57),3),'3 x 19')
db('SpriteFlame',cols(by('SpriteFlame',6),2)+cols(by('SpriteFlame',12)[6:],2),'2 кадра 2 x 3')
align()   # все кадры звезды в одной странице
db('StarSprites',sum([cols(by('StarSpr%d'%k,18),2) for k in range(5)],[]),'5 кадров 2 x 9')
# --- этап 2
def rows(l,n,w,idx): d=by(l,n); return sum([d[r*w:r*w+w] for r in idx],[])
def pair2(name,s,m,n,w,idx,c):
    d=[]
    for x,y in zip(cols(rows(m,n,w,idx),w),cols(rows(s,n,w,idx),w)): d+=[x,y]
    db(name,d,c+', пары (маска, данные)')
pair2('CannonSprite','CannonSprite','CannonSprMask',75,5,[0,1,2,3,4,5]+[4,5]*4+list(range(6,15)),'5 x 23, ствол уже вытянут')
pair2('BulletUp','BulletUpSprite','BulletUpSprMask',7,1,range(7),'1 x 7')
pair2('BulletDn','BulletDnSprite','BulletDnSprMask',7,1,range(3,7),'1 x 4')
db('ShootSprite',by('ShootSprite',7),'1 x 7')
for d in 'LR':
    for k in(1,2): db('Comet%s%d'%(d,k),cols(by('SpriteComet%s%d'%(d,k),60),6),'6 x 10')
# голова: контур из оригинала, в строке один цвет; синие точки рядом с красными гаснут -
# так получаются глаза, рот и щели между лицом и волосами
H=by('SpriteBoshka',42)
def head():
    o=[]
    for r in range(14):
        px=[(H[r*3+x//4]>>2*(x%4))&3 for x in range(12)]
        for x in range(12):
            if not px[x]: continue
            c=2 if r<3 or r>10 else 3
            if (r in(3,4,5) and x in(2,9)) or (r==6 and x in(4,7)) or (r in(9,10) and x in(2,5,6,9)): c=1
            px[x]=c
        o+=[sum(px[4*b+i]<<2*i for i in range(4)) for b in range(3)]
    return o
db('SpriteBoshka',cols(head(),3),'3 x 14')
db('HeadBullet',by('SpiteHeadBullet',3),'1 x 3')
for k in(1,2,3): db('SpriteBlow%d'%k,cols(by('SpriteBlow%d'%k,68),4),'4 x 17')
# --- шар: контур из оригинала, цвет подобран так, чтобы в клетке 8x1 был один цвет
B=by('BallonSprite',112); M=by('BallonSprMask',112)
def balloon(phase):
    o=[]
    for r in range(28):
        px=[(B[r*4+x//4]>>2*(x%4))&3 for x in range(16)]
        for x in range(16):
            if not px[x]: continue
            cell=(x+4*phase)//8
            if r<14: c=((3,1) if not phase else (3,2,1))[cell]
            elif r<16: c=((3,1) if not phase else (1,2,1))[cell]
            elif r<20: c=1
            elif r==20: c=1 if not phase or cell!=1 else 3
            else: c=[2,3,3,2,3,2,3][r-21]
            px[x]=c
        o+=[sum(px[4*b+i]<<2*i for i in range(4)) for b in range(4)]
    assert all(bool((o[r*4+x//4]>>2*(x%4))&3)==bool((B[r*4+x//4]>>2*(x%4))&3) for r in range(28) for x in range(16))
    return o
for p in (0,1):
    d=[]
    for x,y in zip(cols(M,4),cols(balloon(p),4)): d+=[x,y]
    db('BalloonSprite%d'%p,d,'4 x 28, '+('нечётный' if p else 'чётный')+' байт БК; пары (маска, данные)')
# --- таблицы игры
def shadow(a): a-=0o40000; return (0x40+(a&63))<<8|(a>>6)
w=words('GameStars',35); out.append('GameStars:\tdb %d'%w[0])
for i in range(w[0]): out.append('\tdb %d\n\tdw #%04X'%(w[1+2*i],shadow(w[2+2*i])))
for nm,dy in (('StarsSet1',2),('StarSetMenu',0)):   # в заставке экран прокручен на 2 строки
    n=words(nm,1)[0]; w=words(nm,1+2*n); out.append(nm+':\tdb %d'%n)
    for i in range(n): out.append('\tdb %d\n\tdw #%04X'%(w[1+2*i],shadow(w[2+2*i])+dy))
out.append('AirFlowInit:')
a=items('AirFlowData',50)
for i in range(10): out.append('\tdw #%04X\n\tdb '%a[i*5][1]+','.join(str(v) for _,v in a[i*5+1:i*5+5]))
out.append('AirFlowInitEnd:')
m=words('MoonMovParam',6); out.append('MoonIncr:\tdw '+','.join('#%04X'%m[i] for i in(1,3,5)))
# --- звуки. Единица высоты: sob = 20 тактов/3 МГц = 6.67 мкс; здесь цикл 15 тактов/2 МГц = 7.5 мкс
for n in (*range(1,28),):
    s=words('Sound%d$'%n); s=s[:s.index(0,1)+1] if 0 in s else s
    out.append(f'Sound{n}:\tdw '+','.join(str(x) for x in [s[0]]+[round(x*8/9) for x in s[1:]]))
s=words('Melody3$',3); out.append('Melody3:\tdw %d,%d,0'%(s[0],round(s[1]*8/9)))
i=next(k for k,l in enumerate(src) if l.startswith('Melody2$:')); d=[]
while not src[i].startswith('EndMelody$'):
    m=re.search(r'(\w+\$):',src[i])
    if m and m[1]=='Melody1$': n1=len(d)
    m=re.search(r'\.byte\s+(.*)',strip(src[i])); i+=1
    if m: d+=[int(x,8) for x in m[1].split(',')]
db('Melody2',d); out.append('EndMelody:\nMelody1\tequ Melody2+%d'%n1)
# --- шрифт и тексты
db('Font',sum([glyphs[c] for c in order],[]),'%d знаков по 10 строк'%len(order))
def strs(label,n):
    i=next(k for k,l in enumerate(src) if l.startswith(label+':')); r=[];cur=''
    while len(r)<n:
        m=re.search(r'\.asci([iz])\s+"(.*?)"',src[i]); i+=1
        if not m: continue
        cur+=m[2]
        if m[1]=='z': r.append(cur);cur=''
    return r
for name,l,n in (('strSuccess','strSuccess',7),('strTimeOut','Text11$',4),('strInfoStg2','strInfoStg2',5),('strInfoStg3','strInfoStg3',2),('strYouDied','strYouDied',5),('strAbout','strAbout',2),('strCopyright','strCopyright',1),('strMenu','strMenu',4),('strEtap','strMenu',5),('strInformation1','strInformation1',36),('strControls','strControls',6),('strGame','strGame',1)):
    out.append(name+':')
    for s in strs(l,n)[4 if name=='strEtap' else 0:]: out.append('\tdb '+','.join(map(str,enc(s)))+',#FF ; '+s)
for a,b in (('datInfoStg2',)*2,('datInfoStg3',)*2,('datYouDied',)*2,('datAbout',)*2,('datMenu',)*2,*(('datInformation%d'%k,)*2 for k in(1,2,3,4))): out.append(a+':\tdw '+','.join('#%04X'%x for x in words(b)))
out.append('datTimeOut:\tdw '+','.join('#%04X'%x for x in words('datText11$')))
w=words('datControls'); out.append('datControls:\tdw #%04X,0\ndatControls2:\tdw '%w[0]+','.join('#%04X'%x for x in [(w[0]+w[1])&0xffff]+w[2:]))
# --- заставки
t=words('ScrAboutChr',34); txt=''.join(strs('strAbout',2))+re.search(r'"(.*)"',src[next(k for k,l in enumerate(src) if l.startswith('strAbout:'))+2])[1]
i=next(k for k,l in enumerate(src) if l.startswith('strAbout:')); txt=''.join(re.search(r'"(.*)"',src[i+k])[1] for k in range(5))
assert len(txt)==34
out.append('ScrAboutChr:')
for ch,a in zip(txt,t): out.append('\tdb %d\n\tdw #%04X'%(enc(ch)[0],shadow(a)))
out.append('\tdb #FF')
pix=lambda r,x: (B[r*4+x//4]>>2*(x%4))&3 if 0<=r<28 else 0
d=[]
for k in range(29):
    ch=[(0x40+16+2*x,pix(k-1,x)*0x55) for x in range(16) if pix(k-1,x)!=pix(k,x)]
    d+=[len(ch)]+[v for c in ch for v in c]
db('SplashDiff',d,'огромный шар: что меняется на границе рядов - число, (столбец тени, байт БК)')
def two(r,x): # клетка - две точки: один цвет, силуэт прежний
    a,b=((B[r*4+x//4]>>2*(k%4))&3 for k in(x,x+1))
    if a and b and a!=b: a=b=2 if 2 in(a,b) and r<17 else 3 if 3 in(a,b) else a
    return a|b<<2
db('BalloonBig',sum([[0,x] for x in cols([two(r,x)|two(r,x+2)<<4 for r in range(28) for x in range(0,16,4)],4)],[]),'шар в исходных цветах для крупного показа')
db('Dbl',[sum(((n>>2*(i//2))&3)<<2*i for i in range(4)) for n in range(16)],'две точки -> четыре')
key=lambda row,col: [0xff^(1<<8-row),2 if col<5 else 0,1<<(4-col if col<5 else 12-col)]
out.append('; начальные значения KeyTab и AnimTab'); an=[]
i=next(k for k,l in enumerate(src) if l.startswith('AnimGameName:'))
for k in range(5):
    a=[int(x,8) for x in re.search(r'\.byte\s+(\d+),\s*(\d+)',src[i+3*k]).groups()]
    c=re.search(r"<'(.) - 40>",src[i+3*k+1])[1]; h=shadow(int(re.search(r'\.word\s+(\d+)',src[i+3*k+2])[1],8))
    an+=[a[0],a[1],enc(c)[0],h&255,h>>8]
db('InitTab',key(6,7)+key(2,4)+key(2,5)+key(2,2)+key(2,3)+an); out.append('InitTabEnd:')
open('src/data.inc','w').write('; Создано tools/convert.py - руками не править\n'+'\n'.join(out)+'\n')
# --- финал: отдельный файл
out=[]
for n in (28,29,30):
    s=words('Sound%d$'%n); s=s[:s.index(0,1)+1] if 0 in s else s
    out.append(f'Sound{n}:\tdw '+','.join(str(x) for x in [s[0]]+[round(x*8/9) for x in s[1:]]))
s=words('Sound31$',7); out.append('Sound31:\tdw '+','.join(str(x if k%2==0 else round(x*8/9)) for k,x in enumerate(s)))
for name,l,n in (('strCongratulations','strCongratulations',9),('strReklama','strReklama',1)):
    out.append(name+':')
    for s in strs(l,n): out.append('\tdb '+','.join(map(str,enc(s)))+',#FF ; '+s)
out.append('datCongrat:\tdw '+','.join('#%04X'%x for x in words('datCongrat')))
db('ReklColorTbl',[x&255 for x in words('ReklColorTbl',9)]+[0])
# SECOND: разбор формата функции 162
i=next(k for k,l in enumerate(src) if l.startswith('SecondName:')); b=[]
while '.even' not in src[i]:
    for t in re.search(r'\.byte\s+(.*)',src[i])[1].split(','):
        t=t.strip(); b.append(ord(t[1])-0o20 if t[0]=="'" else int(t,8))
    i+=1
a=0o5430; k=0; sc,_=b[:2]; k=2; out.append('SecondTab:\t; строк на точку, знак (+128 - сдвиг на полклетки), видеоадрес')
while b[k]:
    c=b[k]; k+=1
    if c==0o320: sc=b[k]; k+=2
    elif c==0o377: a=((a+b[k]*64)|63)+1; k+=1
    elif c>0o320: a+=c-0o320
    else:
        out.append('\tdb %d,%d,%d,#%02X ; %s'%(sc,enc(chr(c+0o20))[0]|a%2*128,a>>6,0x98+a%64//2,chr(c+0o20))); a+=8
out.append('\tdb 0')
i=next(k for k,l in enumerate(src) if l.startswith('byte_34064:')); out.append('AdText:\t; пустых строк, отступ, длина, текст')
while True:
    n,x,l=[int(t,8) for t in re.search(r'\.byte\s+(\d+),\s*(\d+),\s*(\d+)',src[i]).groups()]
    if l==0: out.append('\tdb 0,0,0'); break
    t=re.search(r'"(.*)"',src[i+1])[1]; assert len(t)==l,t
    out.append('\tdb %d,%d,%d,'%(n,x,l)+','.join(map(str,enc(t)))+' ; '+t); i+=2
db('SpriteRocket',cols(by('SpriteRocket',120),8),'8 x 15')
db('RocketFlame',cols(by('RocketFlame',12),2),'2 x 6'); db('RocketFlame1',cols(by('RocketFlame1',12),2),'2 x 6')
# мелодия: исполняем функцию 152 оригинала и записываем ноты
import bkref
mem,S,loc=bkref.assemble('orig/Bally_game_optimize.asm'); v=bkref.VM(mem); v.r[6]=0o760; v.r[4]=S['FinalMelody']; v.r[7]=S['Func152']; v.ww(0o760,0)
L=lambda n:loc[('Func152',n)]; notes=[]; prev=0
while v.r[7]:
    pc=v.r[7]
    if pc==L('7$') and prev<pc: notes.append([v.r[4],round(v.r[2]*8/9),v.r[0]*20/3/12])
    if pc==L('14$') and prev<pc: notes[-1][2]+=7*v.r[3]*20/3/12
    prev=pc; v.step()
open('src/final.inc','w').write('; Создано tools/convert.py - руками не править\n'+'\n'.join(out)+'\n'); out=[]
out.append('FinalMelody:\t; %d нот: периодов, тон, пауза'%len(notes))
for n in notes: out.append('\tdw %d,%d,%d'%(n[0],n[1],round(n[2])))
out.append('\tdw 0')
open('src/melody.inc','w').write('; Создано tools/convert.py - руками не править\n'+'\n'.join(out)+'\n')
