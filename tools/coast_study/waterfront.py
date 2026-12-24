"""Street drainage, lane reflectors, marina and distant shore geometry, metres."""
import sys
from pathlib import Path
from random import Random
from math import sin,cos,pi,tau
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here.parents[1]/'art'))
import mesh
mesh.out=here
R=Random(88345)
f=R.uniform
def box(x,y,z,w,h,d,c,angle=0.,bev=0.):
    m.box((x,y,z),(w,h,d),c,(0,angle,0),bevel=bev)
def beam(p,q,r,c,n=8):
    m.beam(p,q,r,c,n)
def steelwork():
    c='524c48'
    iron='3b3932'
    for sign in [-1.,1.]:
        for i in range(-18,76):
            z=-1.36*i
            x=6.511*sign
            box(x,.078,z,.165,.158,1.354,R.choice(['aca393','a29682','a4a092','9f9789']),0,.011)
            if i%4 in (1,2):
                box(6.425*sign,.094,z,.006,.093,1.295,'a55e45')
            if i%10==0:
                x=6.201*sign
                box(x,.004,z,.408,.01,.856,iron)
                for j in range(14):
                    box(x,.015,z-.383+j*.059,.377,.019,.018,'70685c')
                for j in [-1,1]:
                    box(x+.167*j,.018,z,.022,.021,.828,c)
            if i%3==0:
                box(.126*sign,.014,z,.075,.031,.108,'ad7425',0,.008)
                box(.126*sign,.023,z+.055*sign,.063,.016,.005,'ffd277')
        for i in range(6):
            z=-14.47*i+2.58
            x=2.88*sign
            for rad,y,col in [(.452,.003,'292725'),(.435,.006,'645e57'),(.384,.009,'18171b'),(.372,.012,'4a4945'),(.183,.015,'5b5858')]:
                m.cyl((x,y,z),rad,.005,col,32)
            for k in range(3,28):
                a=k*tau/28
                box(x+.274*sin(a),.018,z+.274*cos(a),.014,.005,.149,iron,a*180/pi)
    for i in range(900):
        z=f(-61.,10.)
        x=R.choice([-1.,1.])*(f(5.65,7.21) if i<630 else f(7.,11.1))
        if 6.33<abs(x)<6.71:continue
        y=.154 if abs(x)>6.57 else .007
        d=f(.012,.051)
        a=f(0,tau)
        leaf=R.choice(['c58636','715d27','bdc349','763b1d','9e722e','b05c36','cf8854'])
        def v(s,t,h):return (x+d*(s*cos(a)-t*sin(a)),y+d*h,z+d*(s*sin(a)+t*cos(a)))
        m.quad(v(1,0,.0),v(.15,.41,.077),v(-1,0,.14),v(-.15,-.42,.178),leaf)
    # Hand-laid strips of paving and joints running close to the kerb.
    for sign in (-1,1):
        for i in range(-9,66):
            for s in (-1,1):
                x=sign*(6.922+s*.137)
                box(x,.151,-i*.945,.268,.008,.941,R.choice(['c1b497','a9a196','b6aaa4','c2baae']),0,.003)
def jetty():
    # One pier along the moorings.
    timber='70523d'
    for i in range(136):
        box(.194*i,.071,0,.187,.131,2.11,R.choice(['936c46','896349','936c4f','a6805b']),0,.005)
    for s in (-1,1):
        box(13.,-.082,.899*s,26.54,.253,.155,'524437')
        for j in range(9):
            x=3.23*j
            m.cyl((x,-.468,1.077*s),.124,2.716,timber,12)
            m.cyl((x,.925,1.077*s),.141,.097,'e3dec8',12)
            for k in range(4):m.cyl((x,.762-.046*k,1.077*s),.138,.041,'cbb49a',12)
            if j<8:
                for k in range(9):
                    def q(a):return (x+3.23*a,.683-.295*4*a*(1.-a),1.077*s)
                    beam(q(k/9),q((k+1)/9),.024,'9a8163',5)
    for j in [0,4,8]:
        m.cyl((3.23*j,1.36,.989),.049,1.76,'324145',12)
        m.cyl((3.23*j,2.31,.989),.104,.321,'fff1c1',12)
        m.cyl((3.23*j,2.528,.989),.184,.145,'28505b',12,.044)
def shore():
    # A lower, mixed waterfront district in front of the towers.
    for i in range(49):
        x=(i-24)*12.75;z=f(-185,-176)
        if -166<x<-62:continue
        height=f(4.6,16.76)
        width=f(8.34,12.71)
        color=R.choice(['adb4b3','766e67','8b7763','927463','ad8b74','bf8d61'])
        box(x,height/2,z,width,height,13.,color)
        box(x,height+.128,z,width+.34,.367,13.2,'cab992')
        box(x,height+.562,z+2.,width*.47,.99,5.2,'706354')
        for j in range(round(height/3.2)):
            for r in range(3):box(x+(r-1)*width*.29,2.08+2.89*j,z+6.51,width*.21,1.48,.112,R.choice(['224358','366176','548396','F1B473']))
    for i in range(101):
        x=-305+i*6.1
        if -152<x<-66:continue
        z=f(-167,-162)
        m.ball((x,.49,z),(f(3.5,7.3),f(1.73,4.43),4.9),R.choice(['2f492d','355135','3b5229','243e28']),9,5)
    for x in range(-291,201,18):
        if -152<x<-66:continue
        for k in range(R.randrange(2,6)):
            u=x+f(-6,6)
            box(u,.15,-159,.25,.7,.33,'573932')
            beam((u,.3,-159),(u,f(3.,10.),-159),.056,'514c43',5)
    # Low concrete causeway legs spanning the distant channel.
    for x in range(-163,-56,9):
        m.cyl((x,-.35,-168),.417,4.6,'91897b',10)
        box(x,1.84,-168,9.06,.78,5.46,'aea291')
        if x%3==2:
            beam((x,2.17,-165.9),(x,5.07,-165.9),.068,'4f524d')
            m.ball((x,5.12,-165.9),.13,'fff1c1',8,4)
def gulls():
    for i in range(12):
        x=f(-6,6)
        y=f(-1,2)+abs(x)*.53
        z=f(-4,4)
        s=f(.77,1.26)
        m.ball((x,y,z),(.089*s,.079*s,.259*s),'b8b5a7',7,4)
        for side in [-1,1]:
            h=f(-.14,.31)
            pts=[(x,y,z-.08),(x+.344*s*side,y+h,z-.14),(x+.812*s*side,y+.086+s*h,z+.23),(x+.315*s*side,y+h,z+.116),(x,y,z+.17)]
            m.tri(pts[0],pts[1],pts[3],'c5c5be');m.tri(pts[1],pts[2],pts[3],'575353');m.tri(pts[0],pts[3],pts[4],'aaa9a3')
if __name__=='__main__':
    for fn in (steelwork,jetty,shore,gulls):
        m=mesh.Model()
        fn()
        print(fn.__name__,m.save(fn.__name__))
