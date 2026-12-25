"""Los dibujos simples de las mecanicas (24/12/2026, aprobados por el usuario en las maquetas 17 y 19 y en la de las barras; docs/PLAN_SUPER.md, seccion 9):
un color plano, un borde grueso e irregular del mismo tono y un solo detalle, como el corazon de la barra de Whitty. Los usan tools/build_mechanics_art.py y
las barras de los contadores. Cada icono se dibuja en un lienzo de 120x120 (o `size`) y `done()` lo devuelve recortado, al doble.
"""
import math
import numpy as np
from PIL import Image,ImageDraw
#: Se suma a la semilla de cada icono: con otra, el borde sale un poco distinto (para animarlo, como dibujado a mano).
SEED=0
K=8  # se dibuja a 8x y se reduce
def curve(p,closed=True,n=26):
    p=np.array(p,float); N=len(p); out=[]
    for i in range(N if closed else N-1):
        a,b,c,d=(p[(i+k)%N] if closed else p[min(max(i+k,0),N-1)] for k in (-1,0,1,2)); t=np.linspace(0,1,n,endpoint=False)[:,None]
        out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t**2+(3*b-a-3*c+d)*t**3))
    r=np.concatenate(out); return r if closed else np.vstack([r,p[-1]])
def poly(p,closed=True,n=26):
    p=np.array(p,float); q=list(p)+([p[0]] if closed else []); return np.concatenate([np.linspace(q[i],q[i+1],n,endpoint=i==len(q)-2) for i in range(len(q)-1)])
class Icon:
    def __init__(s,fill,line,seed=1,size=(120,120)):
        s.size=size; s.i=Image.new('RGBA',(size[0]*K,size[1]*K),(0,0,0,0)); s.d=ImageDraw.Draw(s.i); s.fill=fill; s.line=line; s.r=np.random.RandomState(seed)
    def wob(s,q,amp):
        n=len(q); k=max(6,n//22); z=s.r.randn(k,2)*amp; x=np.linspace(0,k,n,endpoint=False); i=x.astype(int); f=(x-i)[:,None]; f=f*f*(3-2*f); return q+z[i]*(1-f)+z[(i+1)%k]*f
    def stroke(s,q,w,col):
        n=len(q); ph=s.r.rand()*6.28; seg=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]; m=int(seg[-1]*3)+2; t=np.linspace(0,seg[-1],m); x=np.interp(t,seg,q[:,0]); y=np.interp(t,seg,q[:,1])
        r=w/2*(1+.16*np.sin(t/11+ph)+.08*np.sin(t/4.3+2*ph))
        for a,b,c in zip(x,y,r): s.d.ellipse([(a-c)*K,(b-c)*K,(a+c)*K,(b+c)*K],fill=col)
    def shape(s,q,w=9,fill=None,amp=.8,line=None):
        q=s.wob(q,amp); s.d.polygon([tuple(v*K) for v in q],fill=fill or s.fill); s.stroke(np.vstack([q,q[:1]]),w,line or s.line)
    def mark(s,q,w=8,col=None,amp=.5): s.stroke(s.wob(q,amp),w,col or s.line)
    def solid(s,q,col=None,amp=.6): s.d.polygon([tuple(v*K) for v in s.wob(q,amp)],fill=col or s.line)
    def dot(s,x,y,r,col=None): s.solid(curve([(x-r,y),(x,y-r*1.08),(x+r,y),(x,y+r)]),col,.2)
    def done(s):
        i=s.i.resize((s.size[0]*2,s.size[1]*2),Image.LANCZOS); return i.crop(i.getbbox())
def flame(c,dx=0,k=1.,seed=3):
    q=lambda P: np.array(P,float)*k+(dx,(1-k)*104)
    c.shape(curve(q([(58,12),(70,34),(83,40),(90,66),(80,94),(56,104),(32,94),(24,70),(34,52),(42,56),(46,34)])),9)
    c.solid(curve(q([(58,58),(68,76),(66,92),(56,96),(46,91),(45,78),(53,72)])))
def fire(f,l): c=Icon(f,l,3+SEED); flame(c); return c
def shock(f,l,f2,l2):
    c=Icon(f,l,5+SEED); flame(c,-14,.84); ang=[90,30,150]; O=np.array((90,34.)); R=25
    for w,col in ((16,l2),(7,f2)):
        for a in ang:
            v=np.array((np.cos(np.radians(a)),np.sin(np.radians(a))))*R; c.mark(poly([O-v,O+v],False),w,col,.25)
    return c
def battery(f,l):
    c=Icon(f,l,8+SEED); c.shape(poly([(46,10),(74,9),(75,24),(45,24)]),9); c.shape(poly([(30,24),(91,22),(93,108),(28,109)]),10); c.solid(poly([(66,34),(43,71),(58,71),(53,98),(79,59),(63,59)])); return c
def train(f,l):
    c=Icon(f,l,11+SEED); c.shape(poly([(26,18),(44,17),(42,46),(28,46)]),9); c.shape(poly([(62,16),(106,15),(107,50),(61,50)]),9); c.shape(poly([(14,46),(107,45),(108,86),(9,87)]),10)
    for x in (32,86): c.shape(curve([(x-11,94),(x,82),(x+11,94),(x,106)]),8)
    return c
def crown(f,l):
    c=Icon(f,l,13+SEED); c.shape(poly([(12,34),(36,56),(59,16),(83,55),(108,32),(98,98),(23,99)]),10); c.mark(poly([(30,82),(92,81)],False),7); return c
def hands(f,l):
    """Aplauso: una mano delante de la otra, inclinadas, con cuatro dedos cortos y el pulgar, y tres rayitas."""
    c=Icon(f,l,17+SEED)
    H=np.array([(34,100),(27,80),(10,62),(13,52),(23,52),(33,60),(32,30),(38,20),(46,23),(49,36),(52,17),(59,13),(65,18),(66,36),(71,20),(78,18),(83,25),(82,44),(87,35),(94,36),(97,45),(92,72),(80,100)],float)-(58,62)
    def hand(dx,dy,rot,k):
        a=np.radians(rot); M=np.array([[np.cos(a),-np.sin(a)],[np.sin(a),np.cos(a)]]); return curve(H@M.T*k+(dx,dy),n=14)
    c.shape(hand(73,56,24,.78),7.5,amp=.35); c.shape(hand(50,72,2,.82),7.5,amp=.35)
    for a,b in (((12,22),(20,31)),((31,8),(35,20)),((53,3),(53,14))): c.mark(poly([a,b],False),6.5)
    return c
# colores: (relleno, borde) encendido y apagado; los del corazon original son (#FFA935,#FF3514) y (#A8700F,#B01205)
ON={'fire':('#FFA935','#FF3514'),'shock':('#FFA935','#FF3514','#C9F6FF','#1C7BE0'),'battery':('#D6FF6B','#0E9A2C'),'train':('#9BE8FF','#1457E0'),'crown':('#FFE04A','#F0560A'),'hands':('#CFFFE9','#0C9C86')}
OFF={'fire':('#A8700F','#B01205'),'shock':('#A8700F','#B01205','#5F8D9E','#1B4783'),'battery':('#6F8A33','#0B5A1D'),'train':('#6AA6BE','#1D4BB0'),'crown':('#A5871F','#94380A'),'hands':('#6C9A88','#0C5D52')}
FN={'fire':fire,'shock':shock,'battery':battery,'train':train,'crown':crown,'hands':hands}
def icon(n,on): return FN[n](*(ON if on else OFF)[n]).done()


# ------------------------------------------------------------------ las notas y los objetos
def circ(x,y,r,k=1.): return curve([(x+r*math.cos(a),y+r*k*math.sin(a)) for a in np.linspace(0,2*math.pi,8,endpoint=False)])
HE=[(60,104),(30,78),(14,52),(18,28),(38,18),(54,26),(60,38),(66,26),(82,18),(102,28),(106,52),(90,78)]
def punto(c,x,y,r,col=None): c.d.ellipse([(x-r)*8,(y-r)*8,(x+r)*8,(y+r)*8],fill=col or c.line)
def bomba():
    c=Icon('#6E6790','#231B3D',2+SEED); c.mark(curve([(80,40),(88,24),(100,26)],False),8,'#231B3D'); c.shape(poly([(64,30),(86,40),(80,54),(58,44)]),8); c.shape(circ(52,72,34),10); s=[(104+(15 if i%2==0 else 7)*math.cos(i*math.pi/5),24+(15 if i%2==0 else 7)*math.sin(i*math.pi/5)) for i in range(10)]; c.shape(poly(s,n=6),5,'#FFE04A',.3,'#FF3514'); return c
def roto(f,l):
    c=Icon(f,l,4+SEED); c.shape(curve(HE),10); c.mark(poly([(60,36),(50,52),(66,64),(54,80),(60,100)],False),8); return c
def cura(): c=Icon('#FF9AA8','#D0102E',5+SEED); c.shape(curve(HE),10); c.mark(poly([(60,44),(60,78)],False),10,None,.2); c.mark(poly([(43,61),(77,61)],False),10,None,.2); return c
def nocura(): c=Icon('#A98790','#5E0F1C',6+SEED); c.shape(curve(HE),10); c.mark(poly([(20,98),(100,20)],False),11,None,.4); return c
def cupcake():
    c=Icon('#C08A5C','#4A2210',7+SEED); c.shape(poly([(28,62),(92,62),(82,106),(38,106)]),9); c.mark(poly([(50,70),(53,98)],False),6); c.mark(poly([(70,70),(67,98)],False),6); c.shape(curve([(22,62),(20,46),(34,34),(44,18),(62,14),(78,22),(88,36),(100,46),(98,62),(60,68)]),10,'#6B4634'); return c
def pastilla(f,l,mala=False):
    c=Icon(f,l,9+SEED); a=math.radians(-45); M=np.array([[math.cos(a),-math.sin(a)],[math.sin(a),math.cos(a)]]); q=lambda P: np.array(P,float)@M.T+(60,60)
    c.shape(q(curve([(-46,0),(-40,-19),(-22,-23),(22,-23),(40,-19),(46,0),(40,19),(22,23),(-22,23),(-40,19)])),10); c.mark(q(poly([(0,-22),(0,22)],False)),8)
    if mala: c.mark(q(poly([(22,-13),(22,13)],False)),7,None,.1); c.mark(q(poly([(9,0),(35,0)],False)),7,None,.1)
    return c
def nube():
    c=Icon('#C7D6F2','#35508F',10+SEED); c.shape(curve([(14,60),(20,42),(36,38),(46,20),(68,18),(80,34),(98,38),(106,58),(96,74),(60,78),(24,74)]),10)
    for x,y in ((34,92),(60,98),(86,92)): c.mark(poly([(x+3,y-6),(x-3,y+8)],False),8,None,.1)
    return c
def bota():
    c=Icon('#E09A5C','#5A2A0E',11+SEED); c.shape(poly([(34,12),(74,12),(74,52),(104,66),(108,92),(14,92),(16,66),(34,56)]),10); c.mark(poly([(12,100),(110,100)],False),12); return c
def puerta():
    c=Icon('#FFE04A','#9A5A00',12+SEED); c.shape(poly([(24,10),(94,10),(94,110),(24,110)]),10,'#3A1D05'); punto(c,68,48,5,'#FFE04A'); punto(c,84,48,5,'#FFE04A'); c.shape(poly([(24,10),(54,22),(54,104),(24,110)]),9); punto(c,45,62,5); return c
def llave():
    c=Icon('#FFE04A','#B56A00',13+SEED); c.shape(poly([(52,58),(68,58),(68,110),(52,110)]),9); c.shape(circ(32,40,24,.95),10); c.shape(circ(88,40,24,.95),10); punto(c,32,40,9); punto(c,88,40,9); c.shape(circ(60,48,11),8); return c
def risa():
    c=Icon('#8FF5EA','#0C7F7A',14+SEED); c.shape(poly([(10,24),(24,22),(24,50),(38,49),(37,20),(51,19),(53,92),(39,93),(38,64),(25,64),(26,95),(12,96)],n=8),8,amp=.4); c.shape(poly([(76,18),(92,17),(114,90),(99,93),(94,78),(76,79),(72,95),(58,93)],n=8),8,amp=.4); c.mark(poly([(80,62),(90,61)],False),7,None,.1); return c
def espejo():
    c=Icon('#8DF0FF','#1277C8',15+SEED); f=[(12,30),(76,30),(76,14),(108,38),(76,62),(76,46),(12,46)]; c.shape(poly(f,n=10),9,amp=.4); c.shape(poly([(120-x,y+46) for x,y in f],n=10),9,'#FF9AD8',.4,'#C81272'); return c
def ojo():
    c=Icon('#F6EFFF','#5B1FA8',16+SEED); c.shape(curve([(8,60),(30,36),(60,26),(90,36),(112,60),(90,84),(60,94),(30,84)]),10); punto(c,60,60,19); punto(c,60,60,8,'#F6EFFF'); return c
def pinchos():
    c=Icon('#8F93A8','#2A2C3E',17+SEED); s=[(60+(54 if i%2==0 else 34)*math.cos(i*math.pi/9),60+(54 if i%2==0 else 34)*math.sin(i*math.pi/9)) for i in range(18)]; c.shape(poly(s,n=6),8,amp=.3); c.mark(poly([(46,46),(74,74)],False),9,'#D0102E'); c.mark(poly([(74,46),(46,74)],False),9,'#D0102E'); return c
def capa():
    c=Icon('#FF6A5C','#6E0410',18+SEED); c.shape(curve([(14,84),(16,54),(34,28),(60,18),(86,28),(104,54),(106,84),(60,88)]),10); c.mark(poly([(60,36),(80,50),(73,72),(47,72),(40,50),(60,36)],False),7); c.shape(poly([(8,84),(112,84),(108,102),(12,102)]),9,'#FFD9B0'); return c
def mano(c,f,ox=0,oy=0,a=0,k=1.,flip=1):
    """Una mano abierta de perfil: dedos juntos y pulgar."""
    P=np.array([(0,44),(-19,36),(-24,14),(-20,-16),(-14,-44),(0,-54),(13,-45),(18,-16),(21,10),(17,34)],float)*k; r=math.radians(a); M=np.array([[math.cos(r),-math.sin(r)],[math.sin(r),math.cos(r)]]); q=lambda p:(np.array(p,float)*(flip,1))@M.T+(ox,oy)
    c.shape(q(curve(P)),9,f); c.mark(q(poly(np.array([(3,-34),(4,-8)],float)*k,False)),6); return q
def canto():
    c=Icon('#FFD9B8','#B23A1E',22+SEED); c.mark(curve([(22,14),(66,8),(100,28),(112,64)],False),9,'#39B4F0'); q=mano(c,'#FFD9B8',66,64,84,.86); c.shape(poly([(8,44),(28,42),(30,88),(8,90)]),9,'#F4F6FF'); return c
def vida(f,l): c=Icon(f,l,25+SEED); c.shape(curve(HE),10); return c
