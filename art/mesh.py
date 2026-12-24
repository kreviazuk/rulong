"""Flat shaded low-poly art primitives -> indexed binary glTF, Y up, metres."""
import math,struct,json,itertools,functools
from pathlib import Path
from math import sin,cos,pi
out=Path(__file__).resolve().parents[1]/'assets/models'
out.mkdir(exist_ok=True,parents=True)
def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,n):return tuple(n*x for x in a)
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def cross(a,b):return (a[1]*b[2]-b[1]*a[2],a[2]*b[0]-b[2]*a[0],a[0]*b[1]-a[1]*b[0])
def length(a):return math.sqrt(dot(a,a))
def unit(a):return mul(a,1/max(1e-10,length(a)))
def mid(pts):return tuple(sum(c)/len(pts) for c in zip(*pts))
@functools.lru_cache(maxsize=None)
def rgb(h):
    h=h.strip('#')
    if len(h)==3:h=''.join(ch*2 for ch in h)
    return tuple(((v/255+.055)/1.055)**2.4 if v>10 else v/3294.6 for v in bytes.fromhex(h[:6]))
def transform(c,r):
    if not any(r):return lambda p:add(c,p)
    a,b,d=map(math.radians,r)
    u,v,k,l,j,h=cos(a),sin(a),cos(b),sin(b),cos(d),sin(d)
    def t(p):
        x,y,z=p
        y,z=u*y-v*z,v*y+u*z
        x,z=k*x+l*z,k*z-l*x
        return (c[0]+j*x-h*y,c[1]+h*x+j*y,c[2]+z)
    return t
letters={'A':'0e11111f111111','B':'1e11111e11111e','C':'0f10101010100f','D':'1e11111111111e','E':'1f10101e10101f','F':'1f10101e101010','G':'0f10101311110f','H':'1111111f111111','I':'0e04040404040e','J':'0702020212120c','K':'11121418141211','L':'1010101010101f','M':'111b1515111111','N':'11191915131311','O':'0e11111111110e','P':'1e11111e101010','Q':'0e11111115120d','R':'1e11111e141211','S':'0f10100e01011e','T':'1f040404040404','U':'1111111111110e','V':'11111111110a04','W':'1111111515150a','X':'11110a040a1111','Y':'11110a04040404','Z':'1f01020408101f','+':'0004041f040400','&':'0c12140c15120d','-':'0000000e000000','0':'0e11131519110e','1':'040c040404040e','2':'0e11010204081f','3':'1e01010e01011e','4':'02060a121f0202','5':'1f10101e01011e','6':'0e10101e11110e','7':'1f010204080808','8':'0e11110e11110e','9':'0e11110f01010e'}
class Model:
    def __init__(self):
        self.verts=[]; self.indices=[]; self.cache={}
    def tri(self,a,b,c,color):self.poly((a,b,c),color)
    def quad(self,a,b,c,d,color):self.poly((a,b,c,d),color)
    def poly(self,points,color):
        pts=list(points)
        if len(pts)<3:return
        n=cross(sub(pts[1],pts[0]),sub(pts[2],pts[0]))
        if length(n)<1e-9:
            if len(pts)>3:self.poly([pts[0]]+pts[2:],color)
            return
        n=unit(n)
        col=rgb(color) if isinstance(color,str) else color
        ids=[]
        for p in pts:
            key=tuple(p)+n+tuple(col[:3])
            if key not in self.cache:
                self.cache[key]=len(self.verts)
                self.verts.append(key)
            ids.append(self.cache[key])
        for i in range(1,len(ids)-1):self.indices.extend((ids[0],ids[i],ids[i+1]))
    def face(self,pts,center,color):
        if dot(cross(sub(pts[1],pts[0]),sub(pts[2],pts[0])),sub(mid(pts),center))<0:pts=pts[::-1]
        self.poly(pts,color)
    def box(self,center,size,color,rot=(0,0,0),bevel=0):
        t=transform(center,rot)
        dims=mul(size,.5)
        b=min(min(dims)*.95,bevel)
        def coord(s,axis):
            return t(tuple(s[k]*(dims[k]-(0 if k==axis else b)) for k in range(3)))
        for i in range(3):
            j,k=(i+1)%3,(i+2)%3
            for sign in (-1,1):
                s=[0,0,0];s[i]=sign
                pts=[]
                for s[j],s[k] in ((1,1),(-1,1),(-1,-1),(1,-1)):pts.append(coord(s,i))
                self.poly(pts if sign==1 else pts[::-1],color)
            if b:
                for a,d in itertools.product((-1,1),repeat=2):
                    s=[1,1,1];s[j]=a;s[k]=d
                    p=[coord(s,j),coord(s,k)]
                    s[i]=-1
                    self.face(p+[coord(s,k),coord(s,j)],center,color)
        if b:
            for s in itertools.product((-1,1),repeat=3):
                self.face([coord(s,i) for i in range(3)],center,color)
    def cyl(self,center,radius,height,color,sides=10,top=None,rot=(0,0,0)):
        t=transform(center,rot)
        top=radius if top is None else top
        def ring(y,r):
            return [t((r*cos(a*2*pi/sides),y,-r*sin(a*2*pi/sides))) for a in range(sides)]
        a,b=ring(-height*.5,radius),ring(height*.5,top)
        if top:self.poly(b,color)
        if radius:self.poly(a[::-1],color)
        for i in range(sides):
            j=(i+1)%sides
            if top==0:self.tri(a[i],a[j],b[i],color)
            elif radius==0:self.tri(a[i],b[j],b[i],color)
            else:self.quad(a[i],a[j],b[j],b[i],color)
    def ball(self,center,radii,color,sides=10,rings=6,rot=(0,0,0)):
        t=transform(center,rot)
        x,y,z=(radii,)*3 if isinstance(radii,(float,int)) else radii
        for row in range(rings+1):
            h=pi*(row/rings-.5)
            a=[t((x*cos(h)*cos(i*2*pi/sides),y*sin(h),-z*cos(h)*sin(i*2*pi/sides))) for i in range(sides)]
            if row:
                for i in range(sides):
                    j=(i+1)%sides
                    if row==1:self.tri(last[i],a[j],a[i],color)
                    elif row==rings:self.tri(last[i],last[j],a[i],color)
                    else:self.quad(last[i],last[j],a[j],a[i],color)
            last=a
    def beam(self,a,b,radius,color,sides=8):
        x,y,z=d=sub(b,a)
        self.cyl(mid([a,b]),radius,length(d),color,sides,rot=(math.degrees(math.atan2(math.hypot(x,z),y)),math.degrees(math.atan2(x,z)),0))
    def text(self,text,center,height,color,depth=.055):
        x,y,z=center
        step=height*.82
        for k,ch in enumerate(text.upper()):
            cx=x+(k-(len(text)-1)*.5)*step
            rows=bytes.fromhex(letters.get(ch,''))
            for r,val in enumerate(rows):
                i=0
                while i<5:
                    if not (val & (16>>i)):i+=1;continue
                    j=i
                    while i<5 and val&(16>>i):i+=1
                    self.box((cx+((j+i-1)/2-2)*height*.138,y+(3-r)*height/7,z),((i-j)*height*.14,height/6.95,depth),color)
    def save(self,name):
        if not self.verts:raise ValueError(name)
        raw=b''.join(struct.pack('<9f',*v) for v in self.verts)
        idx=struct.pack('<%dI'%len(self.indices),*self.indices)
        chunk=raw+idx
        acc=[dict(bufferView=0,byteOffset=k*12,count=len(self.verts),type='VEC3',componentType=5126) for k in range(3)]
        acc[0].update(min=[min(v[i] for v in self.verts) for i in range(3)],max=[max(v[i] for v in self.verts) for i in range(3)])
        acc.append(dict(bufferView=1,count=len(self.indices),componentType=5125,type='SCALAR'))
        data=dict(asset={'version':'2.0','generator':'Maple Bay art kit'},scene=0,scenes=[dict(nodes=[0])],nodes=[dict(name=name,mesh=0)],
          materials=[dict(name='Matte',pbrMetallicRoughness={'roughnessFactor':.89,'metallicFactor':0})],
          meshes=[dict(name=name,primitives=[dict(attributes={'POSITION':0,'NORMAL':1,'COLOR_0':2},indices=3,material=0)])],
          accessors=acc,bufferViews=[dict(buffer=0,byteOffset=0,byteLength=len(raw),byteStride=36,target=34962),dict(buffer=0,byteOffset=len(raw),byteLength=len(idx),target=34963)],buffers=[dict(byteLength=len(chunk))])
        src=json.dumps(data,separators=(',',':')).encode()
        src+=b' '*(-len(src)%4)
        path=out/(name+'.glb')
        path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(src)+len(chunk),len(src),b'JSON')+src+struct.pack('<I4s',len(chunk),b'BIN\x00')+chunk)
        return len(self.indices)//3
