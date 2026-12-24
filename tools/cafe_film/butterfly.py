"""A blue butterfly alighting, +Z forward. Shape coordinates in mm, GLB in m."""
import sys
from pathlib import Path
from math import sin,cos,pi,tau,sqrt,isfinite

HERE=Path(__file__).resolve().parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(HERE.parents[1]/'art'))
import mesh
from mesh import rgb,unit,add,sub,mul,cross,dot,length

mesh.out=HERE
m=mesh.Model()


def mix(a,b,t):
    return add(mul(a,1-t),mul(b,t))


def sat(t):
    return max(0,min(t,1))


def curve(path,t):
    """Catmull-Rom, through hand-drawn outline landmarks."""
    x=sat(t)*(len(path)-1)
    j=min(int(x),len(path)-2)
    u=x-j
    a,b,c,d=path[max(j-1,0)],path[j],path[j+1],path[min(j+2,len(path)-1)]
    return tuple(.5*((2*q)+(r-p)*u+(2*p-5*q+4*r-s)*u*u+
                     (-p+3*q-3*r+s)*u**3) for p,q,r,s in zip(a,b,c,d))


def tube(path,r1,r2,c,sides=6):
    normal=unit(cross(sub(path[1],path[0]),(1,0,0)))
    for i,p in enumerate(path):
        axis=unit(sub(path[min(i+1,len(path)-1)],path[max(i-1,0)]))
        normal=unit(sub(normal,mul(axis,dot(axis,normal))))
        side=cross(axis,normal)
        radius=r1+(r2-r1)*i/(len(path)-1)
        ring=[]
        for k in range(sides):
            a=k*tau/sides
            ring.append(add(p,mul(add(mul(normal,cos(a)),mul(side,sin(a))),radius)))
        if i:
            for j in range(sides):
                k=(j+1)%sides
                m.quad(prev[j],prev[k],ring[k],ring[j],c)
        prev=ring


def arc(points,a,b,color,n=13):
    tube([curve(points,i/n) for i in range(n+1)],a,b,color)


FORE=[(3,10),(12,15),(24,21.9),(36,26.45),(43,26.9),(44.9,23),
      (42.9,16.8),(39.6,10.7),(35.9,5.1),(31.5,.95),(24.5,-2.6),(13.3,-4.7),(3.1,-4.4)]
HIND=[(3.6,4.7),(17.6,5.8),(30.5,4.7),(36,.12),(37.25,-6.5),
      (34.5,-12.6),(30.65,-17.4),(24.5,-21.5),(17.3,-23.1),(11,-21.5),
      (6.2,-17.7),(3.3,-11.7)]
SPOTS=[(.258,.878,.66,1.14),(.311,.866,.96,1.41),(.372,.857,1.34,1.78),
       (.431,.876,1.46,1.93),(.493,.886,1.19,1.64),(.554,.902,.83,1.26),
       (.621,.915,.66,.89),(.705,.929,.55,.62)]


def wing(side,front):
    outline=FORE if front else HIND
    x0,z0=(1.24,5.96) if front else (1.11,-1.22)
    h0=9.42 if front else 8.92
    slope=.593 if front else .48
    def pos(t,r):
        x,z=curve(outline,t)
        # Small scallops become a little deeper toward the hind edge.
        phase=(t-.035)*tau*(11 if front else 12)
        flute=sin(phase*.5)**2
        scallop=(.011 if front else .038)*sat((t-.29)*7)*flute
        w=r*(1-scallop*r**4)
        x=x0+(x-x0)*w
        z=z0+(z-z0)*w
        h=h0+(x-x0)*slope+.029*(z-z0)+1.05*sin(pi*r)*sin(pi*t)
        h+=.19*flute*r*r+.83*sin(4.2*t+.77)*r**3
        return (x*side,h,z)

    def pigment(t,r):
        phase=(t-.035)*pi*(11 if front else 12)
        # Each interveinal panel has a darker valley, then a cyan flash.
        wave=sin(phase)**2
        edge=.832+.042*wave-.14*(sat(1-abs(t-.345)/.286)**.64 if front else 0)
        edge-=.21*sat(1-min(t,1-t)*5.1)
        k=sat(.37+.32*wave+.23*sin(8*t+3*r)+.2*sin(pi*r))
        c=mix(rgb('163bad' if front else '0c4298'),rgb('16d6ed'),k)
        c=mix(rgb('0d1b47'),c,sat(r*2.88))
        c=mix(c,rgb('1d54cc'),.88*sat((r-edge+.16)*6.4))
        c=mix(c,rgb('0b2044'),.86*sat(1-abs(sin(phase))*6.8))
        if r>edge-.013:
            ink=mix(rgb('0a1023'),rgb('20243d'),.7*wave)
            c=mix(c,ink,sat((r-edge+.013)/.026))
        if r>.974:
            c=mix(c,rgb('646780'),.62*wave*sat((r-.974)*44))
        return c

    n=176 if front else 150
    steps=61
    for j in range(n+1):
        t=j/n
        for i in range(steps+1):
            r=.016+.984*i/steps
            p=pos(t,r)
            a=sub(pos(min(1,t+.001),r),pos(max(0,t-.001),r))
            b=sub(pos(t,r+.001),pos(t,r-.001))
            normal=unit(mul(cross(b,a),side))
            c=pigment(t,r)
            m.verts.append((*p,*normal,*c))
            if i and j:
                k=len(m.verts)-1
                ids=[k-steps-2,k-steps-1,k,k-1]
                if side<0:ids.reverse()
                m.indices.extend((ids[0],ids[1],ids[2],ids[0],ids[2],ids[3]))
    # Narrow raised costa and branching veins, tapering as they reach the margin.
    tube([pos(0,i/30) for i in range(31)],.221,.066,'151d37')
    tube([pos(j/n,1) for j in range(n+1)],.079,.07,'1d1e2b',4)
    for i in range(11 if front else 12):
        t=.035+i/(11 if front else 12)
        pts=[add(pos(t,.085+.89*k/16),(0,.035,0)) for k in range(17)]
        tube(pts,.111,.043,'102956',4)
    # White subapical macules on both surfaces, following the local wing plane.
    marks=SPOTS if front else [(.31+.082*i,.913,.49,.67) for i in range(7)]
    for t,r,w,h in marks:
        center=pos(t,r)
        a=unit(sub(pos(t+.004,r),pos(t-.004,r)))
        normal=unit(mul(cross(sub(pos(t,r+.005),pos(t,r-.005)),a),side))
        b=cross(a,normal)
        for sign in (1,-1):
            p=add(center,mul(normal,.105*sign))
            edge=[]
            for j in range(14):
                f=tau*j/14
                edge.append(add(p,add(mul(a,w*cos(f)),mul(b,h*sin(f)))))
            for j in range(14):
                m.tri(p,edge[j-1],edge[j],'fcf7de' if front else 'a7cbdc')


def body():
    # Segmented abdomen, short blue collar and two glossy compound eyes.
    m.ball((0,8.86,-5.87),(1.59,1.53,8.85),'131525',13,10)
    for i in range(7):
        z=-12.44+i*1.88
        r=1.69*sqrt(1-((z+5.87)/8.98)**2)
        m.ball((0,8.87,z),(r,r,1.31),'1b2536' if i%2 else '172c46',12,6)
    m.ball((0,9.05,3.4),(2.49,2.55,5.32),'171826',16,10)
    m.ball((0,10.67,3.84),(1.59,1.01,4.03),'123c67',14,8)
    m.ball((0,9.91,9.47),(2.25,2.17,2.48),'211c26',14,9)
    for s in (-1,1):
        m.ball((s*1.58,10.46,10.57),(.98,1.38,1.08),'080d17',12,9)
        m.ball((s*1.83,11.25,11.37),(.259,.257,.212),'a9deeb',7,4)
        m.ball((s*.56,9.01,11.37),(.55,.94,.75),'68412e',8,5)
        tip=(s*10.65,16.47,26.19)
        arc([(s*.79,11.35,10.09),(s*2.43,13.16,13.58),
             (s*6.72,15.45,20.01),(s*9.75,16.22,24.31),tip],.162,.106,'191726',24)
        arc([(s*9.76,16.23,24.32),tip,(s*10.89,16.69,26.89)],.14,.354,'1b1924',9)
        m.ball((s*10.89,16.69,26.89),(.36,.36,.48),'efb455',8,5)
        # All six tarsi meet y=0; a short curved toe follows each foot.
        for z,d in [(7.12,5.9),(3.2,-1.52),(.23,-9.63)]:
            foot=(s*6.55,.132,z+d)
            knee=(s*4.92,6.23,z+d*.28)
            tube([(s*1.07,8.16,z),(s*2.7,6.17,z+d*.14),knee],.39,.24,'1e1821')
            tube([knee,(s*6.29,1.66,z+d*.88),foot],.25,.14,'211a1f')
            arc([foot,(s*7.14,.12,z+d*1.04),(s*7.77,.062,z+d*1.1)],.126,.049,'261c23',5)
    curl=[(0,8.87,11.35),(0,7.68,11.88),(0,7.23,12.42)]
    curl += [(0,5.57+(1.53-i*.025)*cos(i*.295),
              13.06+(1.53-i*.025)*sin(i*.295)) for i in range(36)]
    tube(curl,.148,.059,'402821')


if __name__=='__main__':
    for s in [-1,1]:
        wing(s,False)
        wing(s,True)
    body()
    m.verts=[(*mul(v[:3],.001),*v[3:]) for v in m.verts]
    assert all(isfinite(ch) for v in m.verts for ch in v)
    assert all(abs(length(v[3:6])-1)<1e-5 for v in m.verts)
    assert max(m.indices)<len(m.verts)
    print(m.save('butterfly'),'triangles',[(round(min(d),6),round(max(d),6)) for d in list(zip(*m.verts))[:3]])
