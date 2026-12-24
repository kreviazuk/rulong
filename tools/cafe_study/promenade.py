"""Bake the cafe lane's bevelled pavers, planters, leaf litter and tileable grain.
Run from any working directory. Only the local study assets are written.
"""
from pathlib import Path
from math import sin, cos, pi, sqrt
from random import Random
import sys
here = Path(__file__).resolve().parent
sys.path.insert(0,str(here.parents[1]/'art'))
import mesh
mesh.out = here
rng=Random(3859)
u=rng.uniform

def field():
    # Periodic value noise at seven scales, plus independent aggregate grit.
    # Avoid any image or editor dependency; packed linear RGB bytes.
    s=512
    data=[0.]*(s*s)
    for n,mag in [(4,.13),(8,.10),(16,.09),(32,.077),(64,.072),(128,.08),(256,.098)]:
        a=[u(-1.,1.) for i in range(n*n)]
        h=s//n
        ramp=[(i/h)**2*(3.-2.*i/h) for i in range(h)]
        for y in range(s):
            top=y//h*n
            bottom=(top+n)%(n*n)
            t=ramp[y%h]
            row=[a[top+j]*(1.-t)+a[bottom+j]*t for j in range(n)]
            row.append(row[0])
            for x in range(s):
                j=x//h
                data[y*s+x]+=mag*(row[j]+ramp[x%h]*(row[j+1]-row[j]))
    buf=bytearray()
    for f in data:
        buf.extend([max(0,min(255,round(255*(.5+f+u(-.09,.09))))),rng.randrange(256),rng.randrange(256)])
    (here/'grain.rgb').write_bytes(buf)

def street():
    m=mesh.Model()
    def slab(x,y,z,w,h,d,c,bev=.012):
        # Sloped top rim with mild wear at each corner. No unseen bottom.
        v=min(.028,min(w,d)*.11)
        corners=[(-1,-1),(-1,1),(1,1),(1,-1)]
        outline=[]
        for sx,sz in corners:
            cut=u(.45,1.4)*v
            pair=[(sx*(.5*w-cut),sz*.5*d),(sx*.5*w,sz*(.5*d-cut))]
            if sx*sz<0:pair.reverse()
            outline+=pair
        base=[(x+a,y-h,z+b) for a,b in outline]
        edge=[(x+a,y-bev,z+b) for a,b in outline]
        cap=[(x+a*(1-2*bev/w),y,z+b*(1-2*bev/d)) for a,b in outline]
        m.poly(cap,c)
        for i in range(8):
            m.quad(edge[i-1],edge[i],cap[i],cap[i-1],c)
            m.quad(base[i-1],base[i],edge[i],edge[i-1],c)
    m.box((0,.008,1.69),(36,.096,4.27),'74685a')
    for k in range(11):
        z=-.225+.364*k
        x=-18.-u(0.,.5)
        while x<18.:
            w=rng.choice([.46,.57,.7,.7,.82])
            color=rng.choice(['d5c7ab','c7b697','c4b398','cebea3','baa78d','d1c1a7','d6c9ae'])
            if abs(x+w*.5)%11.5>4.1 and abs(x+w*.5)%11.5<7.2:color=rng.choice(['cbb89c','d1be98','beae98'])
            slab(x+w*.5,.071+u(0,.003),z,w-.007,.039,.356,color,.007)
            x+=w
    for k in range(48):
        x=(k-23.5)*.75
        slab(x,.086,3.72,.743,.092,.287,rng.choice(['918878','9e9484','aa9e8c','b6a692']),.017)
        for j in range(3):
            slab(x+(j-1)*.25,.030,3.952,.242,.057,.171,rng.choice(['635e57','746e64','72675b']),.005)
    m.box((0,.004,6.02),(36,.044,4.34),'434955')
    for k in range(-6,7):
        m.box((k*3,.0275,6),(1.36,.004,.072),'ead8a8')
    for x in [-5.75,5.75]:
        for j in range(6):
            m.box((x,.027,4.5+j*.6),(1.87,.005,.235),'ece3c5')
    for x in [-7.81,-2.42,2.45,8.19]:
        m.box((x,.031,3.952),(.58,.013,.162),'393735',bevel=.004)
        for i in range(14):m.box((x+(i-6.5)*.039,.041,3.952),(.015,.008,.136),'696457')
    m.save('lane')
    m=mesh.Model()
    for sign in [-1,1]:
        for x in [4.23,7.32,15.69]:
            m.box((sign*x,.083,-1.14),(1.43,.14,3.79),'554433')
            for k in range(5):
                slab(sign*(x+(k-2)*.327),.234,.773,.322,.194,.177,rng.choice(['907563','af8b71','be9477']))
            for j in [-1,1]:
                for k in range(8):
                    slab(sign*(x+j*.784),.234,.457-k*.45,.166,.194,.436,rng.choice(['9e8066','907863','bb967d']))
    # A few fallen leaves, differently curled at the edges.
    for _ in range(255):
        x=rng.choice([-8,-4,-4,4,4,7])+u(-2.,2.)
        z=u(.86,4.9)
        if abs(x)<2.7 and rng.random()<.9:continue
        if 3.55<z<4.07:continue
        y=.076 if z<3.55 else .031
        a=u(-pi,pi)
        r=u(.018,.074)
        def p(i,j,up):
            return (x+(cos(a)*i-sin(a)*j)*r,y+r*up,z+(sin(a)*i+cos(a)*j)*r)
        col=rng.choice(['af742d','c39b41','93632f','d9902e','839435','6c7835','bc622a','dab962'])
        for k in [-1,1]:
            m.face([p(-.86,0,.12),p(-.12,k*.48,.045),p(1.,0,.29),p(0,0,.23)],(x,y-.05,z),col)
    m.save('border')
if __name__=='__main__':
    field()
    street()
