"""Batched distant scenery for the town. Metres, Y up, harbour facing +Z."""
from math import sin, cos, pi
from random import Random
from mesh import Model, mid

def build_islands():
    rnd = Random(503)
    m = Model()
    def island(x,z,w,d,h,trees=0):
        # Asymmetric shoulders, a sloping treeline and a thin warm beach.
        count=15
        phase=rnd.uniform(-pi,pi)
        outline=[(i*2*pi/count, rnd.uniform(.83,1.17)) for i in range(count)]
        last=[]
        for level, (y,radius,palette) in enumerate([
            (-1.85,1.06,()),
            (-1.15,1.,('efd198','f7dab1')),
            (-.68,.9,('c89668','dfba84')),
            (.12*h,.79,('65b083','6eb785','79bc7a')),
            (.62*h,.46,('4d9972','559d78','498e71')),
            (h,.155,('68ae76','58a36c','78b16f'))]):
            ridge=[]
            for a,r in outline:
                shift=sin(phase)*level*.05
                ry=y if level<3 else y+h*(.09*sin(3*a+phase)+rnd.uniform(-.09,.09))
                ridge.append((x+w*(radius*r*cos(a)+shift),ry,z-d*(radius*r*sin(a)+shift*.45)))
            if last:
                for j in range(count):
                    i=j-1
                    m.tri(last[i],last[j],ridge[i],rnd.choice(palette))
                    m.tri(ridge[i],last[j],ridge[j],rnd.choice(palette))
            last=ridge
        for j in range(count):m.tri(ridge[j-1],ridge[j],mid(ridge),'8bbe79')
        for i in range(trees):
            a=rnd.uniform(0,2*pi)
            radius=rnd.uniform(.25,.74)
            px=x+w*(cos(a)*radius+sin(phase)*.18)
            pz=z+d*(-sin(a)*radius-sin(phase)*.09)
            py=h*(.97-radius*1.28)-.3
            size=rnd.uniform(1.3,3.1)
            m.cyl((px,py+size*.48,pz),size*.38,size*1.35,rnd.choice(('276559','327461','3b8864')),6,0)
            m.cyl((px,py+size*.93,pz),size*.285,size,rnd.choice(('449367','60a36b')),6,0)
    # Leave open channels, especially through the middle of the south bay.
    for data in [
        (-80,-71,39,27,13),(-48,-91,47,23,18),(-5,-114,38,19,10),
        (53,-85,27,17,12),(72,-77,23,22,9),(107,-21,26,29,12),
        (88,63,32,21,10),(56,95,23,14,6),
        (-64,83,28,18,9),(-101,43,20,27,14),(-98,-20,28,20,7),
        (4,-67,21,12,5,21),(18,-63,12,9,3,9),(-54,-27,12,17,6,18),
        (65,13,16,14,4,12),(43,59,10,8,3,9),(-30,60,10,7,3,11),
    ]:island(*data)
    # The lantern has its own warm vertex colour, read by the island shader.
    x,z=-20,61
    island(x,z,8,6,2.3)
    def band(y,h,r,top,color):
        m.cyl((x,y+h/2,z),r,h,color,12,top)
    band(1.55,1.4,2.2,2.1,'6e7581')
    band(2.9,2.1,1.71,1.5,'fff4dc')
    band(5.,1.65,1.5,1.33,'e44838')
    band(6.65,1.8,1.33,1.15,'fff4dc')
    band(8.45,.32,1.55,1.55,'263854')
    band(8.77,1.28,.97,.97,'ffda39')
    for i in range(8):
        a=i*pi/4
        m.cyl((x+cos(a)*.96,9.41,z+sin(a)*.96),.062,1.3,'2e3c57',5)
    band(10.05,.98,1.42,.18,'d7342d')
    band(11.03,.65,.065,.065,'263854')
    m.ball((x,11.68,z),.15,'ffb932',6,4)
    for h in [3.95,7.5]:
        m.box((x,h,z-(1.65 if h<5 else 1.26)),(.46,.72,.12),'27455b')
    m.save('hills')

def build_clouds():
    # Flat bases and clustered lobes. R carries relative height for the warm edge.
    rnd=Random(562)
    m=Model()
    for belt, (amount,low,high) in enumerate(((15,7,17),(11,24,44),(9,51,74))):
        for k in range(amount):
            a=(k+rnd.uniform(-.25,.25))*2*pi/amount
            depth=151 if belt==0 else 141
            level=rnd.uniform(low,high)
            size=rnd.uniform(3.4,7.2) if belt==0 else rnd.uniform(6.4,11.)
            def puff(offset,height,radius,rise,front):
                r=depth+front*size
                x,z=sin(a)*r+cos(a)*offset*size,cos(a)*r-sin(a)*offset*size
                m.ball((x,level+size*height,z),(radius*size,rise*size,radius*.62*size),
                       (0.,0.,0.),10,6,rot=(0,a*180/pi,0))
            first=len(m.verts)
            # Large asymmetric crowns with smaller, staggered lobes below.
            peak=rnd.uniform(-.85,.85)
            height=rnd.uniform(.74,1.38)
            puff(peak,.40*height,.96,.79*height,.19)
            for i in range(6):
                dx=(i-2.5)*.64
                radius=rnd.uniform(.48,.81)
                rise=radius*max(.38,1.1-abs(dx-peak)*.27)*height
                puff(dx,rise*.21,radius,rise*.79,rnd.uniform(-.58,.12))
            if rnd.random()<.46:
                puff(rnd.choice((-1,1))*rnd.uniform(2.24,3.2),.01,.46,.18,.03)
            for j in range(first,len(m.verts)):
                v=m.verts[j]
                m.verts[j]=v[:6]+(max(0.,min(1.,((v[1]-level)/size+.48)*.70)),belt*.48,0.)
    m.save('clouds')

if __name__ == '__main__':
    build_islands()
    build_clouds()
