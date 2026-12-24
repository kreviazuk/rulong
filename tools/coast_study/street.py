"""Coastal streetscape props, in metres with +Y up, traffic arriving from +Z."""
from pathlib import Path
from math import sin,cos,sqrt,tau,pi,isfinite
import sys

HERE=Path(__file__).resolve().parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(HERE.parents[1]/'art'))
import mesh
from mesh import unit,mul,add,sub,dot,cross,length
mesh.out=HERE
UP=(0,1,0)
Z=(0,0,1)
X=(1,0,0)
ALLOY='aeb8bc'
RIM='d6dad3'
STEEL='838d91'
GREY='5b6369'
DARK='22292d'


def cylinder(m,p,axis,r,h,c,n=16,top=None):
    # The arbitrary axis is also useful for bolts and casting collars.
    d=unit(axis)
    side=unit(cross(d,Z if abs(d[2])<.8 else UP))
    other=cross(d,side)
    def ring(t,w):
        return [add(add(p,mul(d,t)),mul(add(mul(side,cos(j*tau/n)),mul(other,sin(j*tau/n))),w))
                for j in range(n)]
    a=ring(-h/2,r)
    b=ring(h/2,r if top is None else top)
    m.poly(a[::-1],c)
    m.poly(b,c)
    for j in range(n):m.quad(a[j-1],a[j],b[j],b[j-1],c)


def tubing(m,pts,r,c,sides=12):
    """Round tubing with mitred bends and a continuous radial profile."""
    e=unit(cross(sub(pts[1],pts[0]),Z))
    for i,p in enumerate(pts):
        axis=unit(sub(pts[min(i+1,len(pts)-1)],pts[max(0,i-1)]))
        e=unit(sub(e,mul(axis,dot(e,axis))))
        b=cross(axis,e)
        w=r if isinstance(r,float) else r[i]
        row=[add(p,mul(add(mul(e,cos(j*tau/sides)),mul(b,sin(j*tau/sides))),w)) for j in range(sides)]
        if i:
            for j in range(sides):m.quad(prev[j-1],prev[j],row[j],row[j-1],c)
        else:m.poly(row[::-1],c)
        prev=row
    m.poly(prev,c)


def bolt(m,p,axis,w=.012):
    cylinder(m,p,axis,w*1.33,w*.27,GREY,10)
    cylinder(m,add(p,mul(axis,w*.49)),axis,w,w, RIM,6)


def stanchion(m,h,base,tip):
    m.box((0,.05,0),(base*3.14,.1,base*3.14),'938f84',bevel=.018)
    m.box((0,.128,0),(base*2.87,.059,base*2.87),STEEL,bevel=.009)
    for x in [-base*1.12,base*1.12]:
        for z in [-base*1.12,base*1.12]:
            bolt(m,(x,.16,z),UP,.034)
    m.cyl((0,(h+.16)/2,0),base,h-.16,ALLOY,16,tip)
    for y,w,dy,c in [(.191,base*1.21,.066,GREY),(.24,base*1.13,.037,STEEL),
                     (h-.035,tip*1.12,.056,STEEL),(h,tip*1.16,.026,RIM)]:
        m.cyl((0,y,0),w,dy,c,16)
    m.cyl((0,h+.027,0),tip,.032,ALLOY,16,tip*.38)
    m.box((0,.648,base*.924),(.139,.365,.022),GREY,bevel=.01)
    m.box((0,.648,base*.946),(.127,.351,.027),STEEL,bevel=.01)
    for y in (.503,.793):bolt(m,(0,y,base*.946+.013),Z,.0078)
    m.box((0,1.52,base*.91),(.064,.11,.007),DARK)
    for i in range(3):
        m.box((0,1.55-i*.024,base*.91+.004),(.046,.008,.004),RIM)


def mast():
    m=mesh.Model()
    stanchion(m,7.989,.133,.059)
    for y in (6.44,7.21):
        m.cyl((0,y,0),.09,.168,STEEL,16)
        m.box((-.083,y,0),(.075,.186,.151),ALLOY,bevel=.009)
        for offset in (-.054,.054):bolt(m,(-.082,y+offset,.076),Z,.017)
    pts=[(-.08,7.22,0),(-.48,7.48,0),(-.9,7.721,0),(-1.23,7.881,0),
         (-1.52,7.986,0),(-1.78,8.046,0),(-2.05,8.08,0),(-2.41,8.09,0),(-2.95,8.09,0)]
    tubing(m,pts,[.072,.064,.058,.052,.049,.046,.044,.041,.039],ALLOY)
    tubing(m,[(-.083,6.451,0),(-.8,7.05,0),(-1.32,7.49,0),(-1.88,7.87,0),(-2.28,8.073,0)],
           [.042,.038,.035,.031,.028],ALLOY)
    m.beam((-.82,7.08,0),(-.75,7.65,0),.018,STEEL,8)
    m.beam((-1.53,7.637,0),(-1.48,7.962,0),.018,STEEL,8)
    cylinder(m,(-2.741,8.09,0),X,.061,.23,STEEL)
    # Cobra-head shell and inset luminous optic centered exactly at (-3.1,8,0).
    def oval(y,x,r,w):
        return [(x+r*cos(j*tau/28),y,-w*sin(j*tau/28)) for j in range(28)]
    for index,(y,x,r,w,c) in enumerate([
        (8.000,-3.1,.25,.144,'FFF1C1'),(8.018,-3.1,.268,.157,'FFF1C1'),
        (8.031,-3.052,.391,.181,DARK),(8.047,-3.052,.399,.183,STEEL),
        (8.064,-3.052,.394,.179,GREY),(8.075,-3.052,.391,.179,RIM),
        (8.132,-3.029,.357,.167,ALLOY),(8.172,-3.025,.259,.126,ALLOY),
        (8.185,-3.032,.166,.086,ALLOY)]):
        row=oval(y,x,r,w)
        if not index:m.poly(row[::-1],c)
        else:
            for j in range(28):m.quad(last[j-1],last[j],row[j],row[j-1],c)
        last=row
    m.poly(last,ALLOY)
    for j in range(8):m.box((-3.252+j*.056,8.165,0),(.017,.058,.182),STEEL,bevel=.004)
    m.cyl((-2.872,8.195,0),.034,.044,'414753',12)
    return m


def sign(m,cx,y,z):
    # White highway lettering traced as strokes, readable from the approach.
    m.box((cx,y,z),(1.852,.552,.048),ALLOY,bevel=.02)
    m.box((cx,y,z+.021),(1.838,.538,.024),'f1f3e8',bevel=.011)
    m.box((cx,y,z+.032),(1.801,.50,.013),'036c50',bevel=.006)
    def p(x,v):
        return (cx+(.321*x),y+.321*(v-.5),z+.043)
    def stroke(x,points,width=.113):
        pts=[(u+x,v) for u,v in points]
        edges=[]
        for i,(a,b) in enumerate(pts):
            left=pts[max(0,i-1)]
            right=pts[min(len(pts)-1,i+1)]
            normal=unit((left[1]-right[1],right[0]-left[0],0))
            dx,dy,_=mul(normal,width*.5)
            edges.append((p(a-dx,b-dy),p(a+dx,b+dy)))
        for (q,r),(s,t) in zip(edges,edges[1:]):
            m.face([q,s,t,r],(cx,y,z),'fffdf3')
    def loop(x,lo,hi,w=.303):
        mid=(lo+hi)/2
        points=[(0,lo)]
        for j in range(13):
            t=pi*(j/12-.5)
            points.append((w+.264*cos(t),mid+(hi-mid)*sin(t)))
        stroke(x,points+[(0,hi)])
    # BAY RD
    for x in [-2.44,.955,1.868]:stroke(x,[(0,0),(0,1)])
    loop(-2.44,.056,.524)
    loop(-2.44,.524,.944,.279)
    stroke(-1.675,[(0,.02),(.327,.964),(.364,.964),(.687,.02)])
    stroke(-1.675,[(.111,.328),(.574,.328)])
    stroke(-.844,[(0,.981),(.321,.492),(.654,.981)])
    stroke(-.844,[(.321,.502),(.321,0)])
    loop(.955,.485,.944)
    stroke(.955,[(.302,.49),(.593,.021)])
    loop(1.868,.056,.944,.326)


def signal():
    m=mesh.Model()
    yellow='edab1a'
    stanchion(m,6.505,.191,.132)
    for y in (6.03,6.366):m.cyl((0,y,0),.155,.094,STEEL,16)
    m.box((-.183,6.198,0),(.123,.493,.397),STEEL,bevel=.016)
    for side in (-1,1):
        for height in (6.05,6.333):
            bolt(m,(-.184,height,.201*side),(0,0,side),.027)
    tubing(m,[(-.193,6.21,0),(-2.9,6.317,0),(-6,6.379,0)],[.135,.105,.077],ALLOY,12)
    cylinder(m,(-5.98,6.379,0),X,.085,.066,STEEL)
    for x in (-1.18,-2.44):
        cylinder(m,(x,6.21-.036*x,0),X,.136,.076,GREY)
        m.box((x,6.037,.116),(.062,.639,.051),ALLOY,bevel=.005)
    sign(m,-1.81,5.99,.16)
    x=-4.85
    cylinder(m,(x,6.355,0),X,.121,.236,STEEL)
    cylinder(m,(x,6.195,.017),UP,.051,.31,GREY)
    m.box((x,6.137,.058),(.122,.084,.287),DARK,bevel=.012)
    m.box((x,5.46,.018),(.588,1.418,.079),yellow,bevel=.035)
    m.box((x,5.46,.045),(.548,1.38,.064),'252829',bevel=.029)
    for j in range(3):
        y=5.05+j*.41
        m.box((x,y,.148),(.425,.407,.233),yellow,bevel=.029)
        m.box((x,y,.255),(.397,.393,.049),'ffbb22',bevel=.019)
        for s in (-1,1):
            for h in (-1,1):
                bolt(m,(x+s*.165,y+h*.157,.281),Z,.010)
        cylinder(m,(x,y,.278),Z,.171,.026,DARK,32)
        cylinder(m,(x,y,.29),Z,.157,.014,'13191a',32)
        tint=('39FF98','512b13','491416')[j]
        cylinder(m,(x,y,.301),Z,.149,.018,tint,32,.145)
        # The lower lip recedes to keep the signal visible from close below.
        for k in range(23):
            a=-.17+(pi+.34)*k/22
            def hood(r,front):
                return (x+r*cos(a),y+r*sin(a),.281+front*(.093+.129*sin(a)))
            ring=[hood(.164,0),hood(.174,0),hood(.174,1),hood(.164,1)]
            if k:
                for i,c in enumerate((DARK,yellow,yellow,yellow)):
                    m.quad(last[i-1],ring[i-1],ring[i],last[i],c)
            last=ring
    # Rear terminal, conduit and pole maintenance box.
    m.box((x,5.57,-.086),(.236,.968,.165),GREY,bevel=.022)
    tubing(m,[(x+.075,6.39,-.103),(x+.26,6.284,-.172),
              (x+.193,6.073,-.173),(x+.08,6.023,-.136)],.013,DARK,6)
    m.box((.211,1.157,0),(.218,.448,.284),STEEL,bevel=.015)
    m.box((.305,1.157,0),(.048,.441,.272),ALLOY,bevel=.012)
    m.box((.33,1.157,.077),(.026,.095,.024),DARK,bevel=.008)
    return m


def hydrant():
    m=mesh.Model()
    red='bf231e'
    coat='da3423'
    edge='ec4831'
    aged='8d1c17'
    def band(y,r,h,c,top=None,n=24):
        m.cyl((0,y,0),r,h,c,n,top)
    # Cast-iron barrel, base flange, bonnet gasket and pentagonal operating nut.
    band(.035,.125,.07,aged)
    band(.062,.172,.033,red,.171)
    band(.081,.166,.011,edge,.151)
    band(.094,.135,.042,coat,.109)
    band(.367,.111,.533,red,.115)
    band(.172,.114,.021,coat)
    band(.204,.114,.007,edge)
    band(.288,.116,.015,aged)
    band(.304,.118,.021,coat)
    band(.595,.116,.078,'e2dcc8')
    band(.621,.127,.023,coat)
    band(.644,.153,.03,red)
    band(.661,.151,.008,'453e38')
    band(.676,.153,.024,coat)
    band(.692,.149,.014,edge,.126)
    for i in range(8):
        a=tau*i/8+pi/8
        bolt(m,(.148*cos(a),.086,.148*sin(a)),UP,.013)
        bolt(m,(.132*cos(a),.695,.132*sin(a)),UP,.012)
        m.box((.106*cos(a),.122,.106*sin(a)),(.05,.059,.013),red,
              rot=(0,-a*180/pi,0),bevel=.005)
    for i in range(7):
        a,b=1.437*i/7,1.437*(i+1)/7
        p=.693+.107*sin(a)
        q=.693+.107*sin(b)
        band((p+q)*.5,.121*cos(a),q-p,coat,.121*cos(b))
    band(.797,.049,.022,aged)
    band(.815,.043,.023,red,.032)
    band(.846,.026,.043,'5d5047',n=5)
    band(.869,.025,.009,'9e907d',.023,5)

    for direction,r,z in [(Z,.089,.249),(X,.067,.213),((-1,0,0),.067,.213)]:
        axis=unit(cross(UP,direction))
        def nozzle(at,w,h,c,top=None,n=18):
            p=add((0,.453,0),mul(direction,at))
            cylinder(m,p,direction,w,h,c,n,top)
        nozzle(.126,r*.98,.091,coat,r*.82)
        nozzle(z-.079,r*.92,.021,aged)
        nozzle(z-.064,r,.018,'b08a54')
        nozzle(z-.054,r,.009,DARK)
        nozzle(z-.037,r*1.07,.031,coat)
        nozzle(z-.014,r*1.018,.023,red,r*.878)
        nozzle(z+.004,r*.877,.015,coat,r*.77)
        nozzle(z+.029,r*.416,.047,aged,r*.41,5)
        nozzle(z+.055,r*.403,.009,edge,r*.38,5)
        for i in range(10):
            a=tau*i/10
            p=add((0,.453,0),mul(direction,z-.034))
            p=add(p,add(mul(axis,cos(a)*r*1.025),mul(UP,sin(a)*r*1.025)))
            m.beam(sub(p,mul(direction,.014)),add(p,mul(direction,.016)),r*.087,edge,6)
        # Hanging chain made of interlocking links between casting and cap.
        def line(t):
            d=.127+(z-.163)*t
            return add(add((0,.385-.052*t-.145*sin(pi*t),0),mul(direction,d)),
                       mul(axis,.036+.027*sin(t*pi)))
        path=[line(k/60) for k in range(61)]
        limits=[0.]
        for a,b in zip(path,path[1:]):limits.append(limits[-1]+length(sub(a,b)))
        count=round(limits[-1]/.014)
        seg=0
        for j in range(count+1):
            dist=limits[-1]*j/count
            while seg<59 and limits[seg+1]<dist:seg+=1
            frac=(dist-limits[seg])/(limits[seg+1]-limits[seg])
            point=mix3(path[seg],path[seg+1],frac)
            along=unit(sub(path[seg+1],path[seg]))
            right=unit(cross(along,axis))
            if j%2:right=cross(right,along)
            loop=[add(point,add(mul(along,.0105*cos(k*tau/8)),mul(right,.0057*sin(k*tau/8)))) for k in range(9)]
            for a,b in zip(loop,loop[1:]):m.beam(a,b,.00166,'554840',5)
        for at,loc in [(line(0),.106),(line(1),z-.041)]:
            m.beam(at,add((0,.426,0),mul(direction,loc)),.005,'664534',6)
    return m


def mix3(a,b,t):return add(mul(a,1-t),mul(b,t))


def bench():
    m=mesh.Model()
    iron='263939'
    trim='43534e'
    plank=['975638','ad6b42','a36036','9a592e','a96338','ac6b3f','90532d']
    for x in (-.72,.72):
        for z in (-.225,.204):
            m.box((x,.018,z),(.154,.121*.29,.122),iron,bevel=.011)
            for dx in (-.052,.052):bolt(m,(x+dx,.036,z),UP,.011)
            m.beam((x,.033,z),(x,.385,z*.72),.032,iron,10)
        # Cast, gently reclined side pieces and curved armrests.
        tubing(m,[(x,.396,.222),(x,.383,.098),(x,.369,-.078),(x,.372,-.199),
                  (x,.411,-.241),(x,.639,-.285),(x,.866,-.365)],.03,iron,10)
        tubing(m,[(x,.365,.138),(x,.516,.188),(x,.574,.204),(x,.607,.191),
                  (x,.633,.141),(x,.647,-.09),(x,.645,-.284)],.022,trim,10)
        m.box((x,.661,-.008),(.066,.031,.315),'935332',bevel=.011)
        m.beam((x,.149,-.182),(x,.149,.169),.017,iron,10)
    for z in (-.157,.171):
        m.beam((-.735,.357,z),(.735,.357,z),.021,iron)
    for i in range(6):
        z=.209-i*.077
        y=.417+.021*(abs(i-3)/3)**2
        m.box((0,y,z),(1.809,.043,.068),plank[i],bevel=.006)
        for x in [-.72,.72]:bolt(m,(x,y+.021,z),UP,.006)
    normal=(0,.244,.97)
    for i in range(5):
        y=.495+i*.088
        z=-.199-i*.022
        m.box((0,y,z),(1.81,.079,.042),plank[6-i],rot=(-14,0,0),bevel=.006)
        for x in [-.72,.72]:
            bolt(m,(x,y+.005,z+.021),normal,.006)
    return m


if __name__=='__main__':
    for creator in (mast,signal,hydrant,bench):
        model=creator()
        assert max(model.indices)<len(model.verts) and len(model.indices)%3==0
        assert all(isfinite(x) for v in model.verts for x in v)
        extents=[(round(min(c),3),round(max(c),3)) for c in list(zip(*model.verts))[:3]]
        print(creator.__name__,model.save(creator.__name__),'triangles',extents)
