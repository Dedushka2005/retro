// Мини-эмулятор «Специалиста» для проверки: КР580ВМ80А с тактами, ВВ55, видео+цвет, клавиатура.
#include <stdint.h>
#include <string.h>
typedef uint8_t u8; typedef uint16_t u16;
u8 mem[65536], col[65536], keys[8]; /* keys[ряд 0..5]: бит 11-n = столбец n+1 */
u8 A,F,R[8],pb=255,pc_out,ctl; u16 PC,SP; uint64_t T; uint64_t nspk; int halted;
uint32_t spk_t[1<<20]; u8 badw; u16 badpc,badaddr;
#define B R[0]
#define C R[1]
#define D R[2]
#define E R[3]
#define H R[4]
#define L R[5]
#define HL ((H<<8)|L)
static u16 keyscan(void){u16 v=0xFFF;for(int r=0;r<6;r++)if(!(pb&(0x80>>r)))v&=~(keys[2*0+r]|0);return v;}
u16 keyw[6];
static u16 scan(void){u16 v=0xFFF;for(int r=0;r<6;r++)if(!(pb&(0x80>>r)))v&=~keyw[r];return v;}
static u8 rd(u16 a){ if(a>=0xF800){switch(a&3){case 0:return scan()&255;case 1:return pb;case 2:return (pc_out&0xF0)|(scan()>>8);default:return 0x82;}} if(a>=0xC000)return 0x82; return mem[a];}
static void spk(u8 n){ if((n^pc_out)&0x20){spk_t[nspk++&0xFFFFF]=(uint32_t)T;} }
static void wr(u16 a,u8 v){
 if(a>=0xF800){switch(a&3){case 1:pb=v;break;case 2:spk(v);pc_out=v;break;
  case 3:if(v&128){ctl=v;spk(0);pc_out=0;pb=0;}else{u8 b=1<<((v>>1)&7);u8 n=(v&1)?pc_out|b:pc_out&~b;spk(n);pc_out=n;}}return;}
 if(a>=0xC000){badw++;badpc=PC;badaddr=a;return;} mem[a]=v; if(a>=0x9000)col[a]=pc_out&0xD0;}
static u8 par(u8 x){x^=x>>4;x^=x>>2;x^=x>>1;return (~x&1)<<2;}
static u8 szp(u8 x){return (x&0x80)|(x?0:0x40)|par(x)|2;}
static u16 f16(){u16 v=rd(PC)|(rd(PC+1)<<8);PC+=2;return v;}
static void push(u16 v){SP-=2;wr(SP,v&255);wr(SP+1,v>>8);}
static u16 pop(){u16 v=rd(SP)|(rd(SP+1)<<8);SP+=2;return v;}
static u8 g(int r){return r==6?rd(HL):r==7?A:R[r];}
static void s(int r,u8 v){if(r==6)wr(HL,v);else if(r==7)A=v;else R[r]=v;}
static int cc(int c){int f=(c>>1)==0?F&0x40:(c>>1)==1?F&1:(c>>1)==2?F&4:F&0x80;return (c&1)?!!f:!f;}
static void alu(int o,u8 v){unsigned r;int c=F&1;switch(o){
 case 0:case 1:c=o?c:0;r=A+v+c;F=szp(r)|(r>>8)|((A^v^r)&16);A=r;break;
 case 2:case 3:case 7:c=o==3?c:0;r=A-v-c;F=szp(r)|((r>>8)&1)|(~(A^v^r)&16);if(o!=7)A=r;break;
 case 4:{u8 h=((A|v)&8)<<1;A&=v;F=szp(A)|h;}break;case 5:A^=v;F=szp(A);break;case 6:A|=v;F=szp(A);break;}}
static u16 rp(int p){return p==3?SP:(R[2*p]<<8)|R[2*p+1];}
static void srp(int p,u16 v){if(p==3)SP=v;else{R[2*p]=v>>8;R[2*p+1]=v;}}
void reset(void){memset(mem,0x55,65536);memset(col,0,65536);memset(keyw,0,12);PC=0;SP=0x7fff;A=F=0;T=0;nspk=0;halted=0;badw=0;}
void step(void){u8 o=rd(PC++);int d=(o>>3)&7,x=o&7,p=(o>>4)&3;
 if(o==0x76){halted=1;T+=7;return;}
 if((o&0xC0)==0x40){s(d,g(x));T+=(d==6||x==6)?7:5;return;}
 if((o&0xC0)==0x80){alu(d,g(x));T+=x==6?7:4;return;}
 if(o<0x40){switch(x){case 0:T+=4;return;
  case 1:if(o&8){unsigned r=HL+rp(p);F=(F&~1)|(r>>16);H=r>>8;L=r;T+=10;}else{srp(p,f16());T+=10;}return;
  case 2:switch(o){case 2:case 0x12:wr(rp(p),A);T+=7;break;case 0xA:case 0x1A:A=rd(rp(p));T+=7;break;
   case 0x22:{u16 a=f16();wr(a,L);wr(a+1,H);T+=16;}break;case 0x2A:{u16 a=f16();L=rd(a);H=rd(a+1);T+=16;}break;
   case 0x32:wr(f16(),A);T+=13;break;case 0x3A:A=rd(f16());T+=13;break;}return;
  case 3:srp(p,rp(p)+((o&8)?-1:1));T+=5;return;
  case 4:{u8 v=g(d)+1;F=(F&1)|szp(v)|((v&15)==0)<<4;s(d,v);T+=d==6?10:5;}return;
  case 5:{u8 v=g(d)-1;F=(F&1)|szp(v)|((v&15)!=15)<<4;s(d,v);T+=d==6?10:5;}return;
  case 6:s(d,rd(PC++));T+=d==6?10:7;return;
  case 7:T+=4;{int c=F&1;switch(d){case 0:c=A>>7;A=A<<1|c;break;case 1:c=A&1;A=A>>1|c<<7;break;case 2:{int n=A>>7;A=A<<1|c;c=n;}break;case 3:{int n=A&1;A=A>>1|c<<7;c=n;}break;
    case 4:{int cy=c;u8 a=0;if((A&15)>9||(F&16))a=6;if(A>0x99||cy){a|=0x60;cy=1;}alu(0,a);c=cy;}break;case 5:A=~A;break;case 6:c=1;break;case 7:c=!c;}F=(F&~1)|c;}return;}}
 switch(x){case 0:T+=5;if(cc(d)){PC=pop();T+=6;}return;
  case 1:if(!(o&8)){u16 v=pop();if(p==3){A=v>>8;F=(v&0xD7)|2;}else srp(p,v);T+=10;}else if(o==0xE9){PC=HL;T+=5;}else if(o==0xF9){SP=HL;T+=5;}else{PC=pop();T+=10;}return;
  case 2:{u16 a=f16();T+=10;if(cc(d))PC=a;}return;
  case 3:switch(o){case 0xC3:PC=f16();T+=10;break;case 0xE3:{u16 v=pop();push(HL);H=v>>8;L=v;T+=18;}break;case 0xEB:{u8 t=D;D=H;H=t;t=E;E=L;L=t;T+=4;}break;case 0xD3:case 0xDB:PC++;T+=10;break;default:T+=4;}return;
  case 4:{u16 a=f16();T+=11;if(cc(d)){push(PC);PC=a;T+=6;}}return;
  case 5:if(!(o&8)){push(p==3?(A<<8|F):rp(p));T+=11;}else{u16 a=f16();push(PC);PC=a;T+=17;}return;
  case 6:alu(d,rd(PC++));T+=7;return;
  case 7:push(PC);PC=o&0x38;T+=11;}}
void run(uint64_t n){uint64_t e=T+n;while(T<e&&!halted)step();}
int until(u16 a,uint64_t n){uint64_t e=T+n;do step();while(PC!=a&&T<e&&!halted);return PC==a;}
int until2(u16 a,u16 b,uint64_t n){uint64_t e=T+n;do step();while(PC!=a&&PC!=b&&T<e&&!halted);return PC==a?1:PC==b?2:0;}
