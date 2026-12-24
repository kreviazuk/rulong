"""Hero bistro furniture and pâtisserie. Units: metres, Y up, diner faces +Z."""
from math import pi, sin, cos, sqrt, exp, radians
from pathlib import Path
from random import Random
from collections import defaultdict
import sys

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parents[1]/'art'), str(HERE.parent/'cafe_study')]
import mesh
from mesh import Model, unit, dot, mul, sub, add, cross, transform
from furniture import turn, tube, IRON, RIM, BRASS, NUT, TAU
mesh.out = HERE
rng = Random(889)

PORCELAIN, CREAM, BASE = 'FCF8EB','F8F0D8','E7DCC1'
TEAL, SAGE, JADE = '375C64','6D9793','7AB9B3'
SILVER, GOLD, BRONZE = 'BDD0CC','DBB46F','AF8744'
OAK = ['AB6037','BC7949','BD7340','B56539','AE673E','C77D48']
m = Model()


def smooth():
    # Average normals around shared curved edges. Keep folds, opposite sides of
    # leaves and hard transitions, irrespective of whether the paint changes.
    normals=defaultdict(set)
    def point(v):
        return tuple(round(k,7) for k in v[:3])
    for v in m.verts:
        normals[point(v)].add(v[3:6])
    cache={}
    remap=[]
    verts=[]
    for v in m.verts:
        n=v[3:6]
        ns=[other for other in normals[point(v)] if dot(n,other)>.78]
        replacement=v[:3]+unit(tuple(map(sum,zip(*ns))))+v[6:]
        if replacement not in cache:
            cache[replacement]=len(verts)
            verts.append(replacement)
        remap.append(cache[replacement])
    m.verts=verts
    m.indices=[remap[i] for i in m.indices]


def segment(points, steps=12):
    """Sample a Bezier segment of arbitrary degree."""
    out=[]
    for i in range(steps+1):
        t=i/steps
        pts=points
        while len(pts)>1:
            pts=[add(mul(a,1-t),mul(b,t)) for a,b in zip(pts,pts[1:])]
        out.append(pts[0])
    return out


def slats(origin, radius, y, count, height, gap):
    # The seat planks have real round ends, a shallow edge chamfer and gaps.
    for k in range(count):
        a=radius*(2*k/count-1)+gap/2
        b=radius*(2*(k+1)/count-1)-gap/2
        outline=[]
        for s in [1,-1]:
            for j in range(8):
                z=a+(b-a)*(j/7 if s<0 else 1-j/7)
                outline.append((s*sqrt(radius*radius-z*z),z))
        bevel=height*.13
        top=[origin((x*.995,y,z*.94+(a+b)*.03)) for x,z in outline]
        edge=[origin((x,y-bevel,z)) for x,z in outline]
        bottom=[origin((x,y-height,z)) for x,z in outline]
        paint=OAK[(k*5+2)%len(OAK)]
        m.poly(top,paint)
        m.poly(bottom[::-1],NUT)
        for i in range(len(top)):
            m.quad(bottom[i-1],bottom[i],edge[i],edge[i-1],NUT)
            m.quad(edge[i-1],edge[i],top[i],top[i-1],paint)


def chair(x,z,yaw):
    t=transform((x,0,z),(0,yaw,0))
    def rail(shape,r=.014,col=IRON,n=10):
        tube(m,[t(p) for p in shape],r,col,n)
    turn(m,x,z,[(.413,.182,IRON),(.419,.2,IRON),(.426,.206,RIM),(.448,.206,IRON),
                (.451,.205,BRASS),(.454,.2,IRON),(.454,.195,IRON)],48)
    slats(t,.201,.474,9,.019,.002)
    for s in [-1,1]:
        for f in [-1,1]:
            rail(segment([(s*.167,.012,f*.158),(s*.182,.059,f*.188),
                          (s*.086,.282,f*.076),(s*.128,.431,f*.128)],10))
            foot=t((s*.167,.012,f*.158))
            m.cyl(foot,.02,.024,RIM,10,.016)
            m.cyl(add(foot,(0,.013,0)),.016,.006,BRASS,10)
            m.ball(t((s*.130,.475,f*.132)),(.005,.002,.005),BRASS,8,3)
        rail(segment([(s*.149,.154,-.14),(s*.118,.19,0),(s*.149,.154,.14)],5),.009,RIM,8)
        rail(segment([(s*.111,.454,-.162),(s*.160,.53,-.197),
                      (s*.018,.686,-.242),(s*.135,.784,-.204)],14),.011,IRON,8)
        rail(segment([(s*.108,.453,-.162),(s*.085,.492,-.189),(s*.072,.528,-.192)],5),.016,BRONZE,8)
    # A continuous bent arch with a steam-bent slat and domed screw heads.
    left=segment([(-.128,.415,-.125),(-.16,.475,-.158),(-.187,.695,-.2),(-.184,.793,-.21)])
    arch=[(-.184*cos(j*pi/24),.793+.154*sin(j*pi/24),-.21-.056*sin(j*pi/24)) for j in range(25)]
    rail(left[:-1]+arch+[(-u,y,w) for u,y,w in left[-2::-1]],.017,IRON,12)
    prev=None
    for j in range(23):
        u=j/11-1
        cy,cz=.813-.034*u*u,-.239+.033*u*u
        row=[t((u*.184,cy+v,cz+w)) for v,w in [
            (-.04,.012),(-.044,.009),(-.044,-.009),(-.04,-.012),
            (.04,-.012),(.044,-.009),(.044,.009),(.04,.012)]]
        if prev:
            for k in range(8):
                quad=[prev[k-1],prev[k],row[k],row[k-1]]
                m.face(quad,mesh.mid(prev+row),OAK[1] if k not in [2,6] else OAK[3])
        if j in (0,22):
            m.face(row,t((0,.8,-.23)),NUT)
        prev=row
    for side in [-1,1]:
        for h in [.764,.804]:
            m.ball(t((side*.146,h,-.205)),.007,BRASS,10,5)


def table():
    turn(m,0,0,[(.021,.098,IRON),(.034,.115,IRON),(.053,.107,RIM),(.073,.081,IRON),
        (.109,.063,IRON),(.123,.058,BRONZE),(.131,.063,BRASS),(.146,.061,IRON),
        (.18,.052,IRON),(.23,.041,RIM),(.49,.034,IRON),(.55,.035,IRON),
        (.579,.043,RIM),(.598,.049,IRON),(.61,.049,BRASS),(.622,.048,RIM),
        (.64,.055,IRON),(.664,.092,RIM),(.679,.148,IRON)],32)
    for i in range(4):
        t=transform((0,0,0),(0,45+90*i,0))
        tube(m,[t(p) for p in segment([(0,.109,.054),(0,.12,.16),
               (0,-.006,.202),(0,.024,.275)],13)],.02,IRON,10)
        m.cyl(t((0,.011,.269)),.031,.022,RIM,12)
        tube(m,[t(p) for p in segment([(0,.54,.03),(0,.675,.071),(0,.605,.208),(0,.69,.212)])],.01,RIM,8)
    turn(m,0,0,[(.675,.347,IRON),(.685,.358,IRON),(.697,.373,NUT),
                (.703,.378,RIM),(.71,.378,BRONZE),(.726,.378,IRON),
                (.732,.378,BRASS),(.735,.376,GOLD),(.736,.367,BRONZE)],72)
    slats(lambda v:v,.3668,.741,11,.005,.0014)


def linen(x,z,y,rot):
    # Small hand-sewn scalloped linen coaster underneath each saucer.
    t=transform((x,y,z),(0,rot,0))
    def point(a,r,h=0):
        v=r+.002*cos(28*a)
        return t((v*cos(a),h+.00045*sin(9*a)*(r/.121)**7,-v*sin(a)))
    prev=None
    for radius,h,color in [(.116,0,'B09266'),(.124,.001,'D6B888'),(.124,.0025,'EFD7AA'),
                           (.12,.0027,'F7E9CE'),(.118,.0028,'A77757'),(.1168,.0029,'F4E3BC'),
                           (.111,.003,'F7E9CE'),(.1095,.003,'8B9B82'),(.105,.003,'EFDFBB')]:
        ring=[point(TAU*i/168,radius,h) for i in range(168)]
        if prev:
            for i in range(len(ring)):
                m.quad(prev[i-1],prev[i],ring[i],ring[i-1],color)
        else:
            m.poly([t((.116*cos(TAU*i/84),0,.116*sin(TAU*i/84))) for i in range(84)],color)
        prev=ring
    center=t((0,.003,0))
    for i in range(len(prev)):
        m.tri(prev[i-1],prev[i],center,'EFDFBB')
    for j in range(56):
        a=j*TAU/56
        m.quad(point(a,.114,.0031),point(a+.04,.115,.0031),
               point(a+.069,.114,.0031),point(a+.04,.113,.0031),'B99171')


def plate(x,y,z,r,color=PORCELAIN):
    turn(m,x,z,[(y,r*.55,BASE),(y+.003,r*.56,BASE),(y+.006,r*.76,BASE),
            (y+.014,r*.98,color),(y+.017,r,color),(y+.019,r*.993,color),
            (y+.0195,r*.98,GOLD),(y+.019,r*.966,BRASS),(y+.017,r*.933,color),
            (y+.012,r*.8,color),(y+.009,r*.68,color),(y+.009,r*.632,SAGE),
            (y+.009,r*.61,color)],52)


def spoon(x,y,z,rot):
    t=transform((x,y,z),(0,rot,0))
    # Polished oval bowl turning into a widening handle.
    previous=None
    for u,h in [(.16,.001),(.6,.003),(.91,.006),(1.,.008),(.935,.0085),(.56,.004),(.1,.0022)]:
        ring=[t((.024*u*cos(i*TAU/20),h,-.015*u*sin(i*TAU/20))) for i in range(20)]
        if previous:
            for i in range(20):m.quad(previous[i-1],previous[i],ring[i],ring[i-1],SILVER)
        else:m.poly(ring[::-1],SILVER)
        previous=ring
    m.poly(previous,SILVER)
    previous=None
    for a,h,w in [(.021,.007,.003),(.045,.01,.0035),(.067,.011,.004),
                  (.12,.007,.0067),(.13,.006,.008),(.135,.006,.004),(.136,.006,.001)]:
        ring=[t((a,h+.0018*cos(k*TAU/10),w*sin(k*TAU/10))) for k in range(10)]
        if previous:
            for i in range(10):m.quad(previous[i-1],previous[i],ring[i],ring[i-1],SILVER)
        previous=ring
    m.poly(ring,SILVER)


def latte(x,y,z,rot,rosette):
    # Espresso and contrasting microfoam curves are separate, coplanar-in-style
    # decals sitting above the crema. Unit coordinates span the entire cup.
    t=transform((x,y,z),(0,rot,0))
    def line(shape,level=.00018):
        return [t((a*.05,level,b*.05)) for a,b in shape]
    def stripe(path1,path2,h=.00013):
        a,b=line(segment(path1),h),line(segment(path2),h)
        for i in range(1,len(a)):
            m.face([a[i-1],a[i],b[i]],(x,y-1,z),'FFF4D6')
            m.face([a[i-1],b[i],b[i-1]],(x,y-1,z),'FFF4D6')
    if rosette:
        for k in range(7):
            d=-.51+k*.154
            w=.78-.048*k-.16*abs(k-3)/3
            for s in [1,-1]:
                stripe([(0,d+.182),(s*w*.57,d+.183),(w*s*1.08,d+.04),(s*w,d-.19)],
                       [(0,d+.035),(s*w*.23,d+.123),(s*w*.83,d-.004),(s*w*.98,d-.17)])
        stripe([(-.014,-.679),(-.038,-.02),(-.015,.726)],[(.018,-.679),(.013,.02),(.02,.726)],.00024)
    else:
        for i,scale in enumerate([.91,.77,.62,.48]):
            for s in [-1,1]:
                def heart(q):
                    return [(q*a*s,q*b) for a,b in [(0,-.39),(.62,-1.2),(1.43,-.06),(0,.87)]]
                stripe(heart(scale),heart(scale-.093 if i<3 else .01),.0001+i*.00004)
    for _ in range(43):
        a=rng.uniform(0,TAU)
        r=rng.uniform(.043,.0508)
        rad=rng.uniform(.00028,.00091)
        m.poly([t((r*cos(a)+rad*cos(j*TAU/6),.0001,r*sin(a)-rad*sin(j*TAU/6))) for j in range(6)],
               rng.choice(['F5CB8F','A6693A','D79D5F']))


def coffee(x,z,s):
    y=.753
    col=PORCELAIN if s==-1 else SAGE
    linen(x,z,.741,s*13)
    plate(x,.744,z,.101,col)
    turn(m,x,z,[(y,.027,BASE),(y+.004,.031,BASE),(y+.008,.032,BRASS),
            (y+.011,.034,col),(y+.015,.040,col),(y+.022,.046,col),(y+.033,.052,col),
            (y+.045,.056,col),(y+.064,.058,col),(y+.077,.059,col),
            (y+.078,.059,TEAL),(y+.08,.059,GOLD),(y+.082,.058,BRASS),
            (y+.0825,.057,CREAM),(y+.082,.055,CREAM),(y+.08,.054,PORCELAIN),
            (y+.075,.054,CREAM),(y+.0748,.053,'77411F'),(y+.0746,.052,'B86D35'),
            (y+.0744,.0501,'D5975B'),(y+.0743,.049,'AF6D3D'),
            (y+.074,.044,'BB7441')],56)
    # The inner and outer lobes of a porcelain ear handle.
    handle=segment([(.056,.067),(.105,.09),(.092,.035),(.046,.023)],22)
    tube(m,[(x+s*a,y+b,z-.008*sin(k*pi/22)) for k,(a,b) in enumerate(handle)],.006,col,12)
    latte(x,y+.07445,z,-19*s,s==-1)
    spoon(x+s*.008,y+.002,z+.072,178 if s<0 else 8)


def leaf(a,b,w,col,ridge='86A54F',curl=.3):
    axis=unit(sub(b,a))
    right=unit(cross((0,1,0),axis))
    norm=unit(cross(axis,right))
    side=mul(right,w)
    prev=None
    vein=[]
    for j in range(11):
        u=.016+j*.0968
        v=sin(u*pi)
        d=add(add(mul(a,1-u),mul(b,u)),mul(norm,v*w*.43))
        vein.append(d)
        row=[add(add(d,mul(side,s*v*(.96+.058*(-1)**j))),mul(norm,-abs(s)*v*w*(.26+curl*s)))
             for s in [-1,0,1]]
        if prev:
            for i in [0,1]:
                quad=[prev[i],row[i],row[i+1],prev[i+1]]
                m.poly(quad,col)
                m.poly(quad[::-1],col)
        prev=row
    tube(m,vein,.00046,ridge,4)


def strawberry(origin,angle,scale=1):
    t=transform(origin,angle)
    # Inverted berry tucked into the cream. Keep a narrow star-shaped calyx.
    def berry(a,h,inset=0):
        q=sin(h*pi)**.60*(1.-.64*(h-.4))
        r=.0187*q-inset
        return t(mul((cos(a)*r,.043*h,-sin(a)*r),scale))
    seeds=[]
    for i in range(1,7):
        h=i/7.
        n=round(10-3*h)
        for j in range(n):
            a=TAU*(j+.49*(i%2))/n+rng.uniform(-.08,.08)
            seeds.append((a,h+rng.uniform(-.023,.023)))
    prev=None
    for i in range(25):
        h=.004+i*.992/24
        ring=[]
        for j in range(40):
            a=TAU*j/40
            dist=min((cos(u)-cos(a))**2+(sin(u)-sin(a))**2+((v-h)*2.8)**2 for u,v in seeds)
            ring.append(berry(a,h,.0014*exp(-dist/.019)))
        if prev:
            for j in range(40):
                c=rng.choice(['C62928','D12B27','CE2221']) if h<.74 else 'DE392A'
                m.quad(prev[j-1],prev[j],ring[j],ring[j-1],c)
        else:m.poly(ring[::-1],'BB2021')
        prev=ring
    m.poly(ring,'DF4830')
    for a,h in seeds:
        m.ball(berry(a,h,.00062),(.00081,.00122,.00081),'F0BA70',6,4,angle)
    for i in range(6):
        a=i*TAU/6
        leaf(t((0,.003,0)),t((.019*sin(a),.009,.019*cos(a))),.0035,'63863A')


def cream(x,y,z,r):
    # Piped star, narrowing and twisting from the nozzle.
    prev=None
    for j in range(12):
        f=j/11
        section=[]
        for i in range(32):
            a=i*TAU/32
            ang=a+f*1.47
            d=r*(.87+.131*cos(a*8))*(1-f**1.16*.97)
            section.append((x+d*cos(ang)+.38*r*f**4,y+r*f*1.65,z-d*sin(ang)))
        if prev:
            for i in range(32):m.quad(prev[i-1],prev[i],section[i],section[i-1],'FFF5D9')
        prev=section
    m.poly(section,'FFF5D9')


def blueberry(x,y,z,r):
    m.ball((x,y,z),(r,r*.95,r),'394373',14,9)
    m.cyl((x,y+.899*r,z),.37*r,.14*r,'1F253D',8,.31*r)
    for j in range(5):
        a=TAU*j/5
        m.ball((x+.3*r*cos(a),y+r*.95,z+.3*r*sin(a)),(.135*r,.125*r,.14*r),'555473',6,3)


def cake(x,z):
    y=.750
    plate(x,.741,z,.119,TEAL)
    # Fraisier sponge, fruit, whipped cream, jam, more sponge and a glossy top.
    stack=[(0,.062,'C68239'),(.003,.066,'CE7E32'),(.016,.066,'EFB55E'),(.018,.065,'EAA855'),
           (.019,.065,'C13538'),(.023,.066,'C52B3C'),(.025,.065,'F8D8AB'),
           (.052,.065,'FFF1D1'),(.054,.066,'F4CE93'),(.067,.066,'EFB96A'),(.069,.066,'E7A44F'),
           (.071,.0668,'FFF1CE'),(.074,.067,'FFEDD2'),(.076,.065,'FFF9EA'),(.0765,.064,'FFF8E6')]
    turn(m,x,z,[(y+h,r,c) for h,r,c in stack],64)
    # A row of fresh strawberries pressed against the acetate ring.
    for i in range(13):
        a=TAU*i/13
        t=transform((x+.063*sin(a),y+.024,z+.063*cos(a)),(0,a*180/pi,0))
        for offset in [0,.0002]:
            if offset:
                body=[(-.006,.001),(-.006,.006),(0,.016),(.006,.006),(.006,.001)]
                c='FFD09A'
            else:
                body=[(-.012,.001),(-.012,.006),(-.009,.014),(-.003,.024),(0,.025),
                      (.004,.023),(.01,.012),(.012,.005),(.012,.001)]
                c='DA3532'
            m.poly([t((u,v,.0023+offset)) for u,v in body[::-1]],c)
        for j in range(5):
            u=(j-2)*.0045
            m.ball(t((u,.009+.009*(1-abs(j-2)/2),.0025)),(.00063,.001,.00063),'F79957',4,3)
    for i in range(180):
        a=rng.uniform(0,TAU)
        radius=rng.uniform(.00053,.0017)
        h=rng.uniform(.004,.015)+rng.choice([0,.051])
        m.ball((x+.0658*cos(a),y+h,z+.0658*sin(a)),(radius,radius*.66,radius),
               rng.choice(['CA893E','F7D991','EDB867','D69247']),4,2)
    top=y+.076
    for j in range(14):
        a=TAU*j/14
        cream(x+.055*sin(a),top,z+.055*cos(a),.0125)
    strawberry((x-.014,top-.001,z+.008),(-14,-9,24))
    strawberry((x+.009,top,z-.015),(-29,0,-21),.91)
    for u,v,r in [(.022,.018,.012),(.034,.001,.011),(-.036,-.013,.010),(-.002,.033,.009)]:
        blueberry(x+u,top+r*.88,z+v,r)
    for dx,dy,dz in [(.041,.028,.027),(.006,.033,.042),(-.032,.031,.036)]:
        leaf((x,top+.008,z+.014),(x+dx,top+dy,z+dz),.011,'457B31','B4CA54')
    # A few flecks of toasted crumbs left on the saucer.
    for i in range(28):
        a=rng.random()*TAU
        r=rng.uniform(.069,.096)
        h=.75+max(0,r-.08)*.19
        m.ball((x+r*cos(a),h,z+r*sin(a)),rng.uniform(.00075,.0025),'D0A05B',5,3)


def daisy(center,angle,r,col):
    # Curl each ray floret along its central vein and bend its tip toward the sky.
    t=transform(center,angle)
    for i in range(17):
        a=TAU*i/17
        L=r*rng.uniform(.8,1.07)
        slope=rng.uniform(-.16,.32)
        prev=None
        for j in range(7):
            u=.06+j*.155
            row=[]
            for s in [-1,0,1]:
                w=s*L*.146*(.12+sin(u*pi)**.57)
                dx=L*(.12+u)
                h=L*(.19*u**3+(slope-.125)*u+.045*abs(s))
                row.append(t((cos(a)*dx+sin(a)*w,h,-sin(a)*dx+cos(a)*w)))
            if prev:
                for idx in [0,1]:
                    pts=[prev[idx],row[idx],row[idx+1],prev[idx+1]]
                    m.poly(pts,col if j>1 else 'FFCB71')
                    m.poly(pts[::-1],col)
            prev=row
    m.ball(center,(r*.30,r*.16,r*.30),'D18D27',14,6,angle)
    for i in range(42):
        a=2.4*i
        q=.268*sqrt(i/42)
        pt=t((r*cos(a)*q,r*.16*sqrt(1-(q/.3)**2),r*sin(a)*q))
        m.ball(pt,.00119,rng.choice(['F6BE42','D29419','FFDD72']),5,3)


def bouquet(x,z):
    y=.741
    turn(m,x,z,[(y,.026,TEAL),(y+.004,.032,TEAL),(y+.009,.033,JADE),
                (y+.018,.037,JADE),(y+.037,.042,JADE),(y+.054,.043,JADE),
                (y+.071,.039,JADE),(y+.091,.029,JADE),(y+.10,.021,JADE),
                (y+.113,.016,JADE),(y+.135,.015,JADE),(y+.139,.018,JADE),
                (y+.142,.018,GOLD),(y+.144,.017,JADE),(y+.144,.013,TEAL),
                (y+.113,.012,TEAL)],44)
    for i in range(18):
        a=TAU*i/18
        tube(m,[(x+r*cos(a),y+h,z+r*sin(a)) for h,r in [(.014,.035),(.034,.041),(.054,.0425),(.07,.0385),
                 (.09,.0285),(.103,.018)]],.0013,JADE,5)
    for k,(dx,dy,dz,rot,r,col) in enumerate([
        (.032,.303,-.005,(54,0,-15),.039,'FFF9E9'),
        (-.049,.248,.021,(67,-20,0),.034,'ED9863'),
        (-.024,.277,-.039,(7,-21,19),.029,'FFF1D2')]):
        center=(x+dx,y+dy,z+dz)
        stem=segment([(x,y+.119,z),(x+dx*.08,y+.189,z),
                      (x+dx*.82,y+dy-.053,z+dz*.46),center],15)
        tube(m,stem,.0025,'587934',7)
        daisy(center,rot,r,col)
        for j in range(3):
            a=j*TAU/3+k*.9
            p=stem[j*3+3]
            leaf(p,add(p,(.055*cos(a),.033+.011*cos(a),.053*sin(a))),.012,'588645','B4BD69')
    for j in range(2):
        a=j*3.81+.72
        tip=(x+.072*cos(a),y+.209+j*.061,z+.053*sin(a))
        tube(m,segment([(x,y+.118,z),(x,y+.171,z),tip],9),.0017,'65874C',6)
        m.ball(tip,(.007,.014,.009),'E7AF62',10,7)
        m.ball(add(tip,(0,-.006,0)),(.008,.008,.009),'69853D',9,5)


if __name__=='__main__':
    chair(-.691,.095,108)
    chair(.682,-.079,-76)
    table()
    coffee(-.197,.045,-1)
    coffee(.184,-.044,1)
    cake(.045,.192)
    bouquet(-.043,-.213)
    smooth()
    assert len(m.indices) < 300000
    print('tea',m.save('tea'),'triangles')
    print('bounds',[(round(min(k),3),round(max(k),3)) for k in list(zip(*m.verts))[:3]])
