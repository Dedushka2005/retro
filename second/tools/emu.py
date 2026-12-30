import ctypes,os,subprocess,tempfile
from PIL import Image
D=os.path.dirname(os.path.abspath(__file__))
class Emu:
    def __init__(s,binf,c8=False,so=None):
        so=so or tempfile.mktemp('.so')
        subprocess.check_call(['gcc','-O2','-w','-shared','-Wl,-Bsymbolic','-fPIC','-o',so,D+'/emu8080.c'])
        s.l=l=ctypes.CDLL(so); l.run.argtypes=[ctypes.c_uint64]; l.until.argtypes=[ctypes.c_uint16,ctypes.c_uint64]
        l.until2.argtypes=[ctypes.c_uint16,ctypes.c_uint16,ctypes.c_uint64]; l.reset(); s.mem=(ctypes.c_uint8*65536).in_dll(l,'mem'); s.col=(ctypes.c_uint8*65536).in_dll(l,'col')
        s.keyw=(ctypes.c_uint16*6).in_dll(l,'keyw'); s.c8=c8
        d=open(binf,'rb').read(); s.mem[:len(d)]=d
        s.sym={}
    def reg(s,n,t=ctypes.c_uint64): return t.in_dll(s.l,n).value
    @property
    def T(s): return s.reg('T')
    def ms(s,m): s.l.run(int(m*2000))
    def until(s,a,ms=60000): return s.l.until(a,int(ms*2000))
    def key(s,row,colm,on): # ряд, столбец с 1
        b=1<<(12-colm); s.keyw[row-1]=(s.keyw[row-1]|b) if on else s.keyw[row-1]&~b
    def press(s,row,colm,ms=150): s.key(row,colm,1); s.ms(ms); s.key(row,colm,0); s.ms(60)
    def shot(s,name,k=2):
        P5={0:(255,255,255),1:(255,40,40),2:(0,220,0),3:(40,60,255)}
        im=Image.new('RGB',(384,256)); px=im.load()
        for c in range(48):
            for y in range(256):
                a=0x9000+c*256+y; v=s.mem[a]
                if not v: continue
                q=s.col[a]
                rgb=tuple(0 if q&b else 255 for b in(128,64,16)) if s.c8 else P5[q>>6]
                for i in range(8):
                    if v>>(7-i)&1: px[c*8+i,y]=rgb
        im.resize((384*k,256*k),0).save(name)
    def start(s,y,digit=None):  # мимо заставки и меню - сразу к началу игры
        s.until(y['Intro']); ctypes.c_uint16.in_dll(s.l,'PC').value=y['StartGame']; s.until(y['CheckKey']); s.ms(100)
        s.press(*(digit or (6,7)),100); return s.until(y['GameLoop'],20000)
    def w(s,a): return s.mem[a]|s.mem[a+1]<<8
def syms(f):
    r={}
    for l in open(f):
        p=l.split()
        if len(p)>=3 and p[1].lower()=='equ': r[p[0].rstrip(':')]=int(p[2],16)
    return r
