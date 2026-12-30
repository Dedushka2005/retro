"""Сверка этапов: оригинал (эмуляция БК) против порта, тик за тиком.
python3 tools/compare.py сценарий тиков bally.sym [этап [зерно [бессмертие 0/1]]]"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import random,bkref; from emu import *
mode,N,symf=sys.argv[1],int(sys.argv[2]),sys.argv[3]
stage=int(sys.argv[4]) if len(sys.argv)>4 else 1
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def patch(i,l):  # честная игра: убираем чит "любая посадка - финиш"
    if 'jmp     FinishStage$    ; ###' in l or 'tst     @#CometHitCount ; нет ещё' in l: return ''
    if ';jmp     GoFailS$        ; ###' in l: return l.replace(';jmp','jmp',1)
    l=l.replace(';dec     @#CannonHitCount','dec     @#CannonHitCount')
    return l.replace(';dec     @#CometHitCount','dec     @#CometHitCount')
mem,S,loc=bkref.assemble(R+'/orig/Bally_game_optimize.asm',patch=patch)
v=bkref.VM(mem); L=lambda n:next(a for (s,k),a in loc.items() if k==n)
v.r[6]=0o760; v.ww(0o34,S['DisTrap']); v.ww(S['Stage'],0o60+stage); v.ww(S['CannonHitCount'],5); v.ww(S['CometHitCount'],2); v.ww(S['HeadCnt'],2); v.ww(S['HeadAddr'],0); v.ww(S['HeadTimeLife'],0); v.r[7]=S['StartStage1']
v.until(S['Func16']); v.key=0o40; assert v.until(S['LoopGCBig$']); v.key=None
e=Emu(R+'/bally5.bin'); y=syms(symf)
assert e.until(y['Splash1']); e.press(6,7,100); assert e.until(y['MenuLoop'])   # мимо заставок в меню
e.mem[y['Stage']]=stage; e.mem[y['CannonHitCount']]=5; ctypes.c_uint16.in_dll(e.l,'PC').value=y['StartStage1']
assert e.until(y['Func16']); e.ms(100); e.key(6,7,1); assert e.until(y['GameLoop']); e.key(6,7,0)
def bk2sh(): return [v.m[0o40000+r*64+c] for c in range(64) for r in range(256)]
def cmpx(tag,ball=None):
    a=bk2sh(); b=e.mem[0x4000:0x8000]; sh=co=0; ex=[]
    for i,(p,q) in enumerate(zip(a,b)):
        if p==q: continue
        lit=lambda z:[(z>>2*k&3)>0 for k in range(4)]
        if lit(p)!=lit(q): sh+=1; ex.append((i>>8,i&255,p,q))
        else:
            c,r=i>>8,i&255
            h=v.rw(S['HeadAddr'])-0o40000 if stage==5 else -1   # шар и голова перекрашены намеренно
            if h>=0 and h%64<=c<h%64+3 and h>>6<=r<(h>>6)+14: continue
            if not(ball and ball[0]<=c<ball[0]+4 and ball[1]<=r<ball[1]+28): co+=1; ex.append((c,r,p,q))
    if sh or co: print(tag,'форма',sh,'цвет',co,ex[:4])
    return sh+co
print('фон до синхронизации:',cmpx('старт'))   # звёзды могут быть в другой фазе
e.mem[0x4000:0x8000]=(ctypes.c_uint8*16384)(*bk2sh())
def sidx(a): return (a-S['StarSpr0'])//18
for i in range(17):
    e.mem[y['GameStars']+1+3*i]=sidx(v.rw(S['GameStars']+2+4*i))
k=sidx(v.rw(L('5SprAddr$'))); e.mem[y['StarIdx']]=k; 
e.mem[y['StarDir']]=1 if v.rw(L('6StarDirect$')) else 0
if e.mem[y['StarDir']]: e.mem[y['StarDir']]=255
v.ww(S['CheckBgMusic$'] if 'CheckBgMusic$' in S else L('CheckBgMusic$'),1)
if len(sys.argv)>5: z=int(sys.argv[5]); e.mem[y['Seed']]=z&255; e.mem[y['Seed']+1]=z>>8
if len(sys.argv)>6 and sys.argv[6]=='1': v.ww(S['CometHitCount'],250); e.mem[y['CometHitCount']]=250; v.ww(S['CannonHitCount'],250); e.mem[y['CannonHitCount']]=250
seed=[e.w(y['Seed'])]; coll=0; heads=0
def bit():
    x=seed[0]<<1
    if x>65535: x=(x&65535)^0x2D
    seed[0]=x; return 2 if x&0x4000 else 0
def rnd():
    if v.r[7]<S['Func30']: return bit()             # облака
    for _ in range(8): bit()                        # новая комета: строка 0..134
    if stage==5:                                    # голова: столбец, время жизни
        global heads; heads+=1
        # порт отодвигает первую голову от шара (EARLYHEAD=0)
        return seed[0]|16 if heads==1 and (seed[0]&0o74)<16 else seed[0]
    return ((seed[0]&127)+(seed[0]>>8&7))*64+(seed[0]>>15)   # бит 0 - направление (этап 4)
v.rnd=rnd
rs=random.Random(5); fire=False; bad=0; tb=[];tp=[]
drop=False
C5=loc[('Func144','5$')]
for t in range(N):
    ba=v.rw(S['BallonAddr']); by=(ba-0o40000)>>6
    if mode=='rand' and t%6==0: fire=rs.random()<.55
    if mode=='hover': fire=by>90 if not fire else by>70
    if mode=='low': fire=(by>150) if t%60<40 else False
    drop=drop or (ba&63)>=30
    if mode=='land': fire=(by>8 and not drop)   # набрать ход по ветру и снизиться на вышку
    if mode=='none': fire=False
    if mode=='ground': fire=(t//70)%2==1
    v.key=0o40 if fire else None; e.key(6,7,fire)
    t0=v.t; x0=e.T
    # до следующего прохода цикла либо финиша/конца времени
    while True:
        v.step(); pc=v.r[7]
        if pc==C5: coll+=1
        if pc in(S['LoopGCBig$'],S['FinishStage$'],S['StageTimeOut'],S['GoFail$'],S['GoFailS$']): break
    tgt={S['LoopGCBig$']:'GameLoop',S['FinishStage$']:'FinishStage',S['StageTimeOut']:'StageTimeOut',S['GoFail$']:'GoFail',S['GoFailS$']:'GoFail'}[pc]
    if not e.until(y[tgt],2000): print('порт не дошёл до',tgt,'тик',t); bad+=1; break
    tb.append((v.t-t0)/3000); tp.append((e.T-x0)/2000)
    pa=v.rw(S['BallonAddr']); qa=e.w(y['BallonAddr'])
    sc=bytes(v.m[S['Score']:S['Score']+4]).decode(); sq=''.join(str(x) for x in e.mem[y['Score']:y['Score']+4])
    hp,hq=v.rw(S['CannonHitCount']),e.mem[y['CannonHitCount']]
    if stage in(3,4): hp,hq=v.rw(S['CometHitCount']),e.mem[y['CometHitCount']]
    if hp!=hq: print('тик',t,'жизни',hp,hq); bad+=1
    if pa!=qa or sc!=sq: print('тик',t,'шар',oct(pa),oct(qa),'счёт',sc,sq); bad+=1
    o=pa-0o40000
    if cmpx('тик %d шар(%d,%d)'%(t,o&63,o>>6),(o&63,o>>6)): bad+=1
    # видео должно точно соответствовать тени
    if t%50==0 or tgt!='GameLoop':
        m=e.mem; w=[]
        for c in range(32):
            for r in range(256):
                p,q=m[0x4000+c*512+r],m[0x4100+c*512+r]; n='N' if max(m[y['TabColor']+p],m[y['TabColor']+q])>=8 else ''
                if m[0x9800+c*256+r]!=(m[y['TabLeft'+n]+p]|m[y['TabRight'+n]+q]): w.append((c,r))
        if w: print('видео!=тень',t,len(w),w[:3]); bad+=1
    if bad>6: break
    if tgt!='GameLoop': print('событие',tgt,'тик',t); break
s=sorted(tb)
print(mode,'тиков',t+1,'расхождений',bad,'мс/тик БК(оценка, без музыки) ср.%.0f; порт ср.%.0f макс.%.0f'%(sum(tb)/len(tb),sum(tp)/len(tp),max(tp)),'счёт',sc,'жизни',hp,'столкновений комет',coll)
