"""Эталон: ассемблер MACRO-11 (подмножество) + эмулятор К1801ВМ1 для исходника БК."""
import re
REG={'R%d'%i:i for i in range(8)}; REG.update(SP=6,PC=7)
Z0=dict(clc=0o241,sec=0o261,halt=0,wait=1,rti=2,nop=0o240,sez=0o264); Z0['return']=0o207
D1=dict(clr=0o5000,com=0o5100,inc=0o5200,dec=0o5300,neg=0o5400,adc=0o5500,sbc=0o5600,tst=0o5700,ror=0o6000,rol=0o6100,asr=0o6200,asl=0o6300)
D1.update({k+'b':v|0o100000 for k,v in list(D1.items())}); D1.update(mtps=0o106400,mfps=0o106700,sxt=0o6700,jmp=0o100,swab=0o300)
D2=dict(mov=0o10000,cmp=0o20000,bit=0o30000,bic=0o40000,bis=0o50000); D2.update({k+'b':v|0o100000 for k,v in list(D2.items())}); D2.update(add=0o60000,sub=0o160000)
BR=dict(br=0o400,bne=0o1000,beq=0o1400,bge=0o2000,blt=0o2400,bgt=0o3000,ble=0o3400,bpl=0o100000,bmi=0o100400,bhi=0o101000,blos=0o101400,bcc=0o103000,bcs=0o103400,blo=0o103400,bhis=0o103000)
def assemble(path,org=0o1000,patch=lambda i,l:l):
    lines=[patch(i,l.replace('"00 - [20<<8.+20]','20040')) for i,l in enumerate(open(path,encoding='utf8').read().replace('\r','').split('\n'),1)]
    sym={}; loc={}; mem={}; big={}
    LAB=re.compile(r'^\s*([\w.$]+):\s*(.*)$')
    def strip(l):
        q=None
        for i,c in enumerate(l):
            if q: q=None if c==q else q
            elif c=='"' and '.asci' in l: q=c
            elif c==';': return l[:i]
        return l
    for ps in (1,2,3):
        pc=org; scope=''; cur=''
        def ev(x):
            x=x.strip(); tok=[];i=0
            def term(s):
                if s=="' ": return 32
                s=s.strip()
                if s=='.': return pc0
                if s.startswith("'"): return s[1].encode('koi8-r')[0]
                if s.startswith('"'): b=s[1:3].encode('koi8-r'); return b[0]|b[1]<<8
                if s.startswith('^B'): return int(s[2:],2)
                if re.fullmatch(r'\d+\.',s): return int(s[:-1])
                if re.fullmatch(r'[0-7]+',s): return int(s,8)
                if s[0].isdigit():
                    if (scope,s) in loc: return loc[scope,s]
                    # метки вида Имя$ область локальных меток не закрывают
                    c=[v for (sc,n),v in loc.items() if n==s and big.get(sc)==big.get(scope)] or [v for (sc,n),v in loc.items() if n==s]
                    if c: return min(c,key=lambda v:abs(v-pc0))
                    if ps<3: return pc0
                    raise Exception('loc '+s+' '+scope)
                if s in sym: return sym[s]
                if ps<3: return pc0
                raise Exception('sym '+s)
            pos=0
            def expr(end=None):
                nonlocal pos
                v=0;op='+';acc=0
                while pos<len(x):
                    c=x[pos]
                    if c.isspace(): pos+=1;continue
                    if c=='>': pos+=1;return acc+v
                    if c in '+-*/': 
                        op=c;pos+=1
                        if c=='-' : op='-'
                        continue
                    if c=='<': pos+=1; t=expr()
                    else:
                        m=re.match(r"'.|\"..|\^B[01]+|[\w.$]+",x[pos:]); assert m,(x,pos); t=term(m[0]);pos+=m.end()
                    if op=='*': v*=t
                    elif op=='/': v//=t
                    else: acc+=v; v=t if op=='+' else -t
                return acc+v
            return expr()&0xffff
        def emit(w):
            nonlocal pc
            mem[pc]=w&255; mem[pc+1]=w>>8&255; pc+=2
        def opnd(s):
            s=s.strip()
            if s in REG: return REG[s],None
            m=re.fullmatch(r'(@?)\((\w+)\)(\+?)',s)
            if m and m[2] in REG:
                r=REG[m[2]]
                if m[3]: return (0o30 if m[1] else 0o20)|r,None
                return ((0o70|r,0) if m[1] else (0o10|r,None))
            m=re.fullmatch(r'(@?)-\((\w+)\)',s)
            if m: return (0o50 if m[1] else 0o40)|REG[m[2]],None
            if s.startswith('@#'): return 0o37,ev(s[2:])
            if s[0]=='#': return 0o27,ev(s[1:])
            d=0
            if s[0]=='@': 
                if s[1:] in REG: return 0o10|REG[s[1:]],None
                d=0o10;s=s[1:]
            m=re.fullmatch(r'(.*)\((\w+)\)',s)
            if m and m[2] in REG: return 0o60|d|REG[m[2]],ev(m[1])
            return 0o67|d,('rel',ev(s))
        def ext(e):
            if e is None: return
            emit(e[1]-pc-2 if isinstance(e,tuple) else e)
        for n,raw in enumerate(lines,1):
            l=strip(raw).rstrip(); pc0=pc
            try:
                m=re.match(r'^\s*([\w$.]+)\s*=\s*(.*)$',l)
                if m: sym[m[1]]=ev(m[2]); continue
                while (m:=LAB.match(l)):
                    k=m[1]
                    if k[0].isdigit(): loc[scope,k]=pc
                    else:
                        sym[k]=pc; scope=k
                        if not k.endswith('$'): cur=k
                        big[k]=cur
                    l=m[2]
                l=l.strip()
                if not l: continue
                p=l.split(None,1); o=p[0]; a=p[1] if len(p)>1 else ''
                if o.startswith('.'):
                    if o in('.byte','.word'):
                        for t in re.findall(r"(?:'.|\"..|[^,])+",a) or ['0']:
                            v=ev(t)
                            if o=='.byte': mem[pc]=v&255;pc+=1
                            else: emit(v)
                            
                    elif o in('.ascii','.asciz'):
                        for c in a[1:a.rindex('"')].encode('koi8-r')+(b'\0' if o=='.asciz' else b''): mem[pc]=c;pc+=1
                    elif o=='.even': pc+=pc&1
                    elif o=='.blkw': pc+=2*ev(a)
                    elif o=='.blkb': pc+=ev(a)
                    elif o in('.END','.SCRIPT'): break
                    else: raise Exception(o)
                    continue
                o=o.lower()
                if o in Z0: emit(Z0[o])
                elif o in('trap','emt'): emit((0o104400 if o=='trap' else 0o104000)|ev(a))
                elif o in BR: 
                    d=(ev(a)-pc-2)>>1; d=d-0x8000 if d>=0x4000 else d
                    if ps==3: assert -128<=d<128,(o,a,d)
                    emit(BR[o]|d&255)
                elif o=='sob': 
                    r,t=a.split(','); emit(0o77000|REG[r.strip()]<<6|((pc+2-ev(t))>>1)&63)
                elif o=='call': s,e=opnd(a); emit(0o4700|s); ext(e)
                elif o in D1: s,e=opnd(a); emit(D1[o]|s); ext(e)
                elif o in D2:
                    dep=0
                    for i,c in enumerate(a):
                        if c=='(':dep+=1
                        if c==')':dep-=1
                        if c==',' and not dep and not(i and a[i-1]=="'"): break
                    s,e=opnd(a[:i]); d,f=opnd(a[i+1:]); emit(D2[o]|s<<6|d); ext(e); ext(f)
                else: raise Exception('op '+o)
            except Exception as x: raise Exception(f'{n}: {raw}: {x!r}')
    return mem,sym,loc
class VM:
    def __init__(s,mem):
        s.m=bytearray(65536)
        for a,v in mem.items(): s.m[a]=v
        s.r=[0]*8; s.N=s.Z=s.V=s.C=0; s.key=None; s.rnd=lambda:0; s.t=0; s.lastkey=0
    def rw(s,a):
        a&=0xfffe
        if a>=0xff80: return s.io(a)
        return s.m[a]|s.m[a+1]<<8
    def io(s,a):
        if a==0o177716: return 0o100000|(0 if s.key is not None else 0o100)
        if a==0o177662: 
            if s.key is not None: s.lastkey=s.key
            return s.lastkey
        if a==0o177710: return s.rnd()
        return 0
    def ww(s,a,v):
        a&=0xfffe
        if a<0xff80: s.m[a]=v&255; s.m[a+1]=v>>8&255
        else: s.out(a,v)
    def out(s,a,v): pass
    def ea(s,f,b):
        md=f>>3;r=f&7;R=s.r
        s.t+=(0,12,12,20,12,20,20,28)[md]
        if md==0: return -1-r
        if md==1: return R[r]
        if md==2: a=R[r]; R[r]=(a+(1 if b and r<6 else 2))&0xffff; return a
        if md==3: a=R[r]; R[r]=(a+2)&0xffff; return s.rw(a)
        if md==4: R[r]=(R[r]-(1 if b and r<6 else 2))&0xffff; return R[r]
        if md==5: R[r]=(R[r]-2)&0xffff; return s.rw(R[r])
        x=s.rw(R[7]); R[7]=(R[7]+2)&0xffff; a=(x+R[r])&0xffff
        return a if md==6 else s.rw(a)
    def ld(s,e,b):
        if e<0: return s.r[-1-e]&(255 if b else 0xffff)
        if b: return s.m[e] if e<0xff80 else (s.io(e&0xfffe)>>(8*(e&1)))&255
        return s.rw(e)
    def st(s,e,v,b,sx=False):
        if e<0:
            r=-1-e
            if b: s.r[r]=(v if not sx else (v&255)|(0xff00 if v&128 else 0)) if sx else (s.r[r]&0xff00)|v&255
            else: s.r[r]=v&0xffff
        elif b: 
            if e<0xff80: s.m[e]=v&255
        else: s.ww(e,v)
    def push(s,v): s.r[6]=(s.r[6]-2)&0xffff; s.ww(s.r[6],v)
    def pop(s): v=s.rw(s.r[6]); s.r[6]=(s.r[6]+2)&0xffff; return v
    def psw(s): return s.N<<3|s.Z<<2|s.V<<1|s.C
    def setp(s,p): s.N=p>>3&1;s.Z=p>>2&1;s.V=p>>1&1;s.C=p&1
    def step(s):
        R=s.r;pc=R[7]
        if pc==0o102062:    # звук из ПЗУ БК: R2 - периодов, R3 - полупериод в sob
            s.t+=(R[2]or 65536)*(2*20*(R[3]or 65536)+60)+60; s.snd=getattr(s,'snd',0)+1; R[2]=0; R[0]=0; R[7]=s.pop(); return
        w=s.m[pc]|s.m[pc+1]<<8; R[7]=pc+2; s.t+=12
        h=w>>12; b=h>>3; g=h&7
        if g and g<7:
            if g==6: b2=0
            else: b2=b
            e=s.ea(w>>6&63,b2); x=s.ld(e,b2); d=s.ea(w&63,b2); M=255 if b2 else 0xffff; S=128 if b2 else 0x8000
            s.t+=4 if w&0o70 else 0
            if g==1: s.st(d,x,b2,True); s.N=int(x&S>0);s.Z=int(x==0);s.V=0; return
            y=s.ld(d,b2)
            if g==2: v=(x-y)&M; s.C=int(x<y); s.V=int(((x^y)&(x^v)&S)>0)
            elif g==3: v=x&y; s.V=0
            elif g==4: v=y&~x&M; s.V=0; s.st(d,v,b2)
            elif g==5: v=y|x; s.V=0; s.st(d,v,b2)
            elif not b: v=(x+y)&M; s.C=int(x+y>M); s.V=int((~(x^y)&(x^v)&S)>0); s.st(d,v,0)
            else: v=(y-x)&M; s.C=int(y<x); s.V=int(((x^y)&(y^v)&S)>0); s.st(d,v,0)
            s.N=int(v&S>0); s.Z=int(v==0); return
        if w&0o177000==0o77000:
            r=w>>6&7; s.t+=8
            if (w&63)==1: s.t+=20*((R[r]-1)&0xffff); R[r]=0; return
            R[r]=(R[r]-1)&0xffff
            if R[r]: R[7]-=2*(w&63)
            return
        k=w&0o177400; 
        if (0o400<=k<=0o3400) or 0o100000<=k<=0o103400:
            N,Z,V,C=s.N,s.Z,s.V,s.C
            c={0o400:1,0o1000:not Z,0o1400:Z,0o2000:N==V,0o2400:N!=V,0o3000:not Z and N==V,0o3400:Z or N!=V,0o100000:not N,0o100400:N,0o101000:not(C or Z),0o101400:C or Z,0o103000:not C,0o103400:C}[k]
            s.t+=4
            if c: d=w&255; R[7]=(R[7]+2*(d-256 if d>127 else d))&0xffff
            return
        if k==0o104400: s.push(s.psw()); s.push(R[7]); R[7]=s.rw(0o34); s.setp(s.rw(0o36)); s.t+=48; return
        if w==0o207: R[7]=s.pop(); s.t+=8; return
        if w==2: R[7]=s.pop(); s.setp(s.pop()); s.t+=20; return
        if w==0o264: s.Z=1; return
        if w==0o240: return
        if w==0o241: s.C=0; return
        if w==0o261: s.C=1; return
        if w&0o177700==0o4700: e=s.ea(w&63,0); s.push(R[7]); R[7]=e; s.t+=12; return
        if w&0o177700==0o100: R[7]=s.ea(w&63,0); return
        if w&0o177700==0o300: e=s.ea(w&63,0); v=s.ld(e,0); v=(v>>8|v<<8)&0xffff; s.st(e,v,0); s.N=v>>7&1; s.Z=int(v&255==0); s.V=s.C=0; return
        o=w>>6&0o77; 
        if w&0o177700==0o106400: s.setp(s.ld(s.ea(w&63,1),1)); return
        if 0o50<=o<=0o63 and g==0:
            e=s.ea(w&63,b); x=s.ld(e,b); M=255 if b else 0xffff; S=128 if b else 0x8000; s.t+=4 if w&0o70 else 0
            if o==0o50: v=0;s.V=s.C=0
            elif o==0o51: v=~x&M;s.V=0;s.C=1
            elif o==0o52: v=x+1&M;s.V=int(v==S)
            elif o==0o53: v=x-1&M;s.V=int(x==S)
            elif o==0o54: v=-x&M;s.V=int(v==S);s.C=int(v!=0)
            elif o==0o57: v=x;s.V=s.C=0
            elif o==0o60: v=x>>1|(S if s.C else 0);s.C=x&1
            elif o==0o61: v=(x<<1|s.C)&M;s.C=int(x&S>0)
            elif o==0o62: v=x>>1|x&S;s.C=x&1
            elif o==0o63: v=x<<1&M;s.C=int(x&S>0)
            else: raise Exception(oct(w))
            s.N=int(v&S>0);s.Z=int(v==0)
            if o>=0o60: s.V=s.N^s.C
            if o!=0o57: s.st(e,v,b)
            return
        raise Exception('op %o @%o'%(w,pc))
    def until(s,a,n=10**8):
        while n:
            s.step(); n-=1
            if s.r[7]==a: return True
        return False
