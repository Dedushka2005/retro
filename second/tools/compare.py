"""Сверка тик за тиком: оригинал (эмуляция БК) против порта.
python3 tools/compare.py second.sym тиков зерно [сценарий]"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import random,bkref; from emu import *; from font import glyphs,LAT
symf,N,sd=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); mode=([x for x in sys.argv if x[0]!='-']+['rand'])[4]
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def patch(i,l):   # честная игра: жизни убывают
    if ';sub     #10., (R2)' in l: return l.replace(';sub','sub',1)
    if 'cmp     #10., (R2)' in l and '###' in l: return ''
    return l
mem,S,loc=bkref.assemble(R+'/orig/second_game_optimize.asm',patch=patch); v=bkref.VM(mem); v.r[6]=0o760; v.ww(0o34,S['DisTrap'])
G=dict(glyphs); G.update({k:glyphs[x] for k,x in LAT.items()})
for ch,g in G.items():
    a=ch.encode('koi8-r','replace')[0]; a=a if a<128 else a-0o40
    for k,b in enumerate(g): v.m[S['FONT']-0o500+10*a+k]=b
joy=[0]; io=v.io; v.io=lambda a: joy[0] if a==0o177714 else io(a)
seed=[0]
def rnd():
    for _ in range(8):
        x=seed[0]<<1
        if x>65535: x=(x&65535)^0x2D
        seed[0]=x
    h=seed[0]>>8&0x3F
    if h>=0x38: h-=0x20
    return h<<8|seed[0]&255
v.rnd=rnd
LEV=int(next((x[2:] for x in sys.argv if x[:2]=='-m'),0))
v.push(0o100); v.r[7]=S['ExpandSprite8']
while v.r[7]!=0o100: v.step()
BUF=(S['Sprite8Buf'],996); buf=bytes(v.m[BUF[0]:BUF[0]+996])
v.r[6]=0o760; v.r[7]=S['StartGame$']; v.key=0o33; assert v.until(S['GameLoop$']); v.key=None; v.ww(S['CtrlMode'],1)
e=Emu(R+'/second5.bin'); y=syms(symf); assert e.until(y['CheckKey']); e.ms(100); e.press(6,7,100); assert e.until(y['GameLoop'],20000)
seed[0]=sd*7919%65535+1; e.mem[y['Seed']]=seed[0]&255; e.mem[y['Seed']+1]=seed[0]>>8
sv=lambda n:bytes(e.mem[y[n]:y[n]+1])[0]
def setl(n):
    v.ww(S['Lives'],v.rw(S['Lives'])+(n-sv('Lives'))*10); e.mem[y['Lives']]=n
    global pl; pl=n
v.ww(S['MillionKMCount'],LEV); e.mem[y['MillionKMCount']]=LEV
if '-q' in sys.argv:      # поскорее выпустить всех
    for n,k in((1,20),(2,30),(4,5),(5,40),(6,10),(7,15)):
        v.ww(S['Counter%d'%n],k); e.mem[y['Counter%d'%n]]=k
        if n in(1,2,5,6,7): e.mem[y['Counter%d'%n]+1]=0
OB=[('Object1Param','Obj1',1),('Object2Param','Obj2',1),('Object3ParamTbl','Obj3',4),('Object4ParamTbl','Obj4',4),('Object5Param','Obj5',1),('Object5Param.2','Obj52',1),('Object6Param','Obj6',1),('Object7Param','Obj7',1),('Obj7ParamTbl','Obj7T',4),('Object8ParamTbl','Obj8',4)]
seen=set()
def shad(): return [v.m[0o40000+r*64+c] for c in range(64) for r in range(256)]
rs=random.Random(sd); bad=0; tb=[]; tp=[]; panel=0; ev={'life':0}; pl=None; sprw=set()
KEYS={1:(6,10),2:(6,8),4:(6,3),8:(6,4),32:(6,7)}   # на БК бит джойстика гасит противоположное направление
wset=S['Weapon0Addr']
for t in range(N):
    if t%7==0: joy[0]=rs.choice([0,1,2,4,8,4,8,1|4,2|8])|(32 if rs.random()<.6 else 0)
    if mode in('box','life','god'):         # бессмертие и погоня за ящиком (или коробкой с жизнью)
        if mode in('box','god') and sv('Lives')<9: setl(9)
        if mode=='life' and sv('Lives')<3: setl(3)
        q=v.rw(S['AmmoBoxAddr' if mode=='box' else 'LiveBoxAddr'])
        if q and mode!='god':
            r=v.rw(S['RocketAddr']); dy=(q>>6)-(r>>6)-3; dx=(q&63)-(r&63)-2; joy[0]=joy[0]&32
            joy[0]|=(8 if dy>3 else 4 if dy<-3 else 0)|(1 if dx>2 else 2 if dx<-2 else 0)
    for b,k in KEYS.items(): e.key(*k,bool(joy[0]&b))
    a,b=v.t,e.T
    v.step()
    dead=False
    while v.r[7] not in(S['GameLoop$'],S['RocketDead']):
        if v.r[7]==S['Difficulity8']: v.m[BUF[0]:BUF[0]+996]=buf   # на БК объект 7 портит картинку станции
        v.step()
    dead=v.r[7]==S['RocketDead']
    if not e.until(y['RocketDead' if dead else 'GameLoop'],3000): print('порт не дошёл',t,dead,hex(e.reg('PC',ctypes.c_uint16))); bad+=1; break
    tb.append((v.t-a)/3000); tp.append((e.T-b)/2000)
    if dead: print('гибель на тике',t); break
    err=[]
    for n in('RocketAddr','Weapon0Addr','Weapon1Addr','Weapon2Addr','Weapon3Addr','AmmoBoxAddr','LiveBoxAddr'):
        if v.rw(S[n])!=e.w(y[n]): err.append((n,oct(v.rw(S[n])),oct(e.w(y[n]))))
    for i in range(4): 
        if v.rw(S['Weapon0Addr']+2*i): sprw.add(i)
    for a_,b_,k in OB:
        for i in range(k):
            p,q=S[a_]+10*i,y[b_]+6*i; pa,qa=v.rw(p),e.w(q)
            if pa: seen.add(b_)
            if pa!=qa or pa and v.rw(p+6)!=e.mem[q+5]: err.append((b_,i,oct(pa),oct(qa),v.rw(p+6),e.mem[q+5]))
    for i in range(18):
        if v.rw(S['BulletBuffer']+2*i)!=e.w(y['BulletBuffer']+2*i): err.append(('пуля',i))
    sc=[x-0o20 & 15 for x in bytes(v.m[S['Score']+1:S['Score']+4])]; 
    lp=(v.rw(S['Lives'])-S['FONT'])//10-0o20
    if lp!=sv('Lives'): err.append(('жизни',lp,sv('Lives')))
    if pl is not None and lp!=pl: ev['life']+=1
    pl=lp
    if seed[0]!=e.w(y['Seed']): err.append(('зерно',seed[0],e.w(y['Seed'])))
    d=[(i>>8,i&255,p,q) for i,(p,q) in enumerate(zip(shad(),e.mem[0x4000:0x8000])) if p!=q]
    pn=[x for x in d if x[1]>=247 and x[0]>=20]; d=[x for x in d if x not in pn]; panel+=bool(pn)
    if pn and '-p' in sys.argv and t%50==0: print('панель',t,len(pn),pn[:5])
    lit=lambda z:(z|z>>1)&0x55
    pf=[x for x in pn if lit(x[2])!=lit(x[3])]; pform=globals().get('pform',0)+bool(pf)
    if d: err.append(('экран',len(d),d[:4]))
    if err:
        print('тик',t,err); bad+=1
        if '-r' in sys.argv: print({b_:[(oct(e.w(y[b_]+6*i)),e.mem[y[b_]+6*i+5]) for i in range(k)] for a_,b_,k in OB}, 'пули',[oct(e.w(y['BulletBuffer']+2*i)) for i in range(18)],'ракета',oct(e.w(y['RocketAddr'])))
    if t%10==0:
        m=e.mem; w=[]
        for c in range(32):
            for r in range(256):
                p,q=m[0x4000+c*512+r],m[0x4100+c*512+r]; n='N' if max(m[y['TabColor']+p],m[y['TabColor']+q])>=8 else ''
                if m[0x9800+c*256+r]!=(m[y['TabLeft'+n]+p]|m[y['TabRight'+n]+q]): w.append((c,r))
        if w: print('видео!=тень',t,len(w),w[:4]); bad+=1
    if bad>4: break
avg=lambda x:sum(x)/len(x)
print('зерно',sd,'тиков',t+1,'расхождений',bad,'| мс/тик: БК %.0f (макс %.0f), порт %.0f (макс %.0f)'%(avg(tb),max(tb),avg(tp),max(tp)),'| оружие',sorted(sprw),'объекты',sorted(seen),'жизни менялись',ev['life'],'счёт',list(e.mem[y['Score']:y['Score']+3]),'цвет панели отличался тиков',panel,'форма',pform)
if pf: print('форма панели, последняя:',pf[:6])
if '-s' in sys.argv: e.shot('compare.png')
