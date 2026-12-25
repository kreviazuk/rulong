"""Maple Café. A cutaway room, looking north from the south entrance (+Z).

Keep the till, pastry case and first table fixed for the indoor tasks.
The walking surface and furniture footprints are in cafe_floor.gd.
"""
from math import sin, cos, tau
from random import Random
from mesh import Model

BARK='462b33'
WOOD='794033'
OAK='ab623d'
HONEY='e49453'
CREAM='ffe8b5'
WHITE='fffae3'
INK='263141'
BRASS='f2ad42'
PINE='144c49'
TEAL='207b70'
MINT='54baa4'
CHALK='224342'
SEAFOAM='a6e2c9'
ROSE='ef634c'
LEAVES=('287457','3a945b','85be47','aedc59')
m=Model()
rng=Random(311)

def b(x,y,z,w,h,d,c,bevel=0,rot=(0,0,0)):
    m.box((x,y,z),(w,h,d),c,rot=rot,bevel=bevel)
def cyl(x,y,z,r,h,c,n=10,top=None):
    m.cyl((x,y,z),r,h,c,n,top)
def orb(x,y,z,w,h,d,c,n=8,rot=(0,0,0)):
    m.ball((x,y,z),(w,h,d),c,n,4,rot=rot)
def face(x,y,z,w,h,c,ang=0):
    a=tau*ang/360
    m.quad(*[(x+u*w*cos(a)-v*h*sin(a),y+u*w*sin(a)+v*h*cos(a),z)
             for u,v in ((-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5))],c)
def oval(x,y,z,w,h,c,n=12,ang=0):
    pts=[]
    a=tau*ang/360
    for j in range(n):
        u,v=w*cos(j*tau/n),h*sin(j*tau/n)
        pts.append((x+u*cos(a)-v*sin(a),y+u*sin(a)+v*cos(a),z))
    m.poly(pts,c)
def flat(x,y,z,w,d,c,n=12):
    m.poly([(x+w*sin(tau*j/n),y,z+d*cos(tau*j/n)) for j in range(n)],c)
def shadow(x,z,w,d):
    flat(x,.002,z,w,d,'b7754d')
def paint(x,y,z,w,d,c):
    m.quad((x-w/2,y,z+d/2),(x+w/2,y,z+d/2),(x+w/2,y,z-d/2),(x-w/2,y,z-d/2),c)

class Lettering:
    def box(self,center,size,color,**kwargs):
        face(*center,*size[:2],color)
def sign(s,x,y,z,h,c):
    Model.text(Lettering(),s,(x,y,z),h,c)

def plant(x,y,z,s,pot=ROSE,flowers=False):
    cyl(x,y+s*.15,z,s*.157,s*.30,pot,9,s*.209)
    cyl(x,y+s*.273,z,s*.222,s*.061,pot,9)
    cyl(x,y+s*.30,z,s*.224,s*.015,CREAM,9)
    flat(x,y+s*.310,z,s*.181,s*.181,WOOD,9)
    for j in range(9):
        a=tau*j/9
        w=s*(.26 if j%2 else .34)
        h=s*(.78 if j%2 else .54)*rng.uniform(.72,1.09)
        u,v=sin(a),cos(a)
        root=(x,y+s*.26,z)
        tip=(x+w*u,y+s*.26+h,z+w*v)
        ridge=(x+w*u*.43,y+s*.31+h*.64,z+w*v*.43)
        ww=s*(.076 if j%2 else .108)
        for t in (-1,1):
            side=(x+w*u*.52+t*ww*v,y+s*.26+h*.53,z+w*v*.52-t*ww*u)
            col=LEAVES[(j+(t+1)//2)%4]
            for p,q in [(root,ridge),(ridge,tip)]:
                m.tri(p,q,side,col)
                m.tri(p,side,q,col)
        if flowers and j%2:
            xx,yy,zz=tip
            orb(xx,yy,zz,s*.083,s*.086,s*.081,'ff9f42' if j<4 else 'f55d4a',6)
            cyl(xx,yy+s*.072,zz,s*.045,s*.023,CREAM,6)

def coffee(x,y,z,c=CREAM,r=.10,full=True):
    cyl(x,y+.012,z,r*1.48,.024,c,12,1.55*r)
    cyl(x,y+r*.72,z,.70*r,1.19*r,c,10,r)
    orb(x+r,y+r*.76,z,r*.46,r*.42,r*.19,c,7)
    if full:
        flat(x,y+1.329*r,z,.86*r,.86*r,'88462b')
        for t in (-1,1):
            flat(x+t*r*.14,y+1.356*r,z-.10*r,.226*r,.256*r,WHITE,7)
        flat(x,y+1.359*r,z+.104*r,.25*r,.29*r,WHITE,7)
def pastry(x,y,z,c='e89138',frost='ffebc9',r=.135):
    orb(x,y+r*.45,z,r,r*.6,r,c,9)
    cyl(x,y+r*.83,z,r*.83,r*.20,frost,9,r*.74)
    orb(x,y+r*1.08,z,r*.29,r*.31,r*.29,'cc2e3f',6)
def maple(x,y,z,s,c):
    shape=[(0,.52),(.13,.29),(.27,.36),(.215,.10),(.43,.225),(.412,.047),(.54,-.011),
           (.271,-.22),(.305,-.316),(.04,-.27),(.029,-.485)]
    boundary=shape+[(-u,v) for u,v in reversed(shape[1:])]
    pts=[(x+s*u,y+s*v,z) for u,v in boundary]
    for j in range(len(pts)):
        m.tri((x,y,z),pts[j],pts[j-1],c)

def windows(x):
    z=-3.852
    b(x,2.205,z,2.369,2.175,.108,WOOD)
    face(x,2.197,z+.059,2.231,2.041,'94dbe6')
    face(x,1.69,z+.062,2.23,1.044,'bce8d0')
    for j in range(-3,4):
        oval(x+j*.281,1.834+j*.013,z+.064+j*.0002,.269,.309+.156*sin(j*4),'7fbf68',9)
    face(x,1.514,z+.067,2.229,.62,'55b6ad')
    for j in (-1,1):
        oval(x+.495*j,2.616+.16*j,z+.069,.215,.087,WHITE)
        oval(x+.495*j,2.659+.16*j,z+.07,.132,.122,WHITE)
        for k in (0,1):
            face(x+.68*j+.16*k,2.407,z+.073,.093-.047*k,1.221,'d6f6e7',-21)
    for u in (-1.11,0,1.11):
        b(x+u,2.207,z+.086,.070,2.118,.068,CREAM)
    for yy in (1.196,2.275,3.229):
        b(x,yy,z+.091,2.289,.073,.068,CREAM)
    b(x,1.088,z+.120,2.51,.127,.395,OAK,.024)
    for j in range(-5,6):
        c=TEAL if j%2 else SEAFOAM
        b(x+.216*j,3.175,z+.141,.216,.209,.192,c)
        oval(x+.216*j,3.074,z+.239,.108,.116,c,10)
    b(x,3.303,z+.146,2.523,.079,.246,OAK)
    plant(x-.75,1.159,-3.662,.527,WHITE,True)
    plant(x+.77,1.159,-3.662,.431,TEAL)
    for side in (-1,1):
        u=x+side*.806
        for k in range(2):
            start=u+.081*k
            for j in range(4+k):
                t=start+side*.064*sin(1.74*j+2.03*k)
                v=1.263-j*.105
                m.beam((start,v+.122,-3.479),(t,v,-3.47),.012,'3c7d45',5)
                orb(t,v,-3.449,.070,.104,.029,LEAVES[(j+k)%4],6,rot=(0,0,29*(-1)**j))
                start=t

def architecture():
    b(0,-.166,2,17.4,.29,12,WOOD)
    tones=('e0a367','dfa064','e7ac71','e9aa69','eeb379','eca96a')
    for k in range(29):
        a=-8.7
        while a<8.69:
            n=a+rng.uniform(1.1,3.6)
            if n>8.1:n=8.7
            b((a+n)/2,-.021,8-(k+.5)*12/29,n-a-.012,.042,12/29-.013,rng.choice(tones))
            a=n
    b(0,-.05,8.008,17.436,.137,.085,'b16a42')
    b(0,1.896,-3.962,17.4,3.806,.108,'ffe1a3')
    b(0,.502,-3.850,17.27,1.025,.123,TEAL)
    b(0,1.021,-3.838,17.27,.102,.185,OAK)
    for s in (-1,1):
        x=s*8.653
        b(x,1.887,-2.029,.11,3.807,3.929,'ffe1a3')
        b(x,.261,3.966,.115,.542,8.060,TEAL)
        b(x,.593,-2,.152,1.205,3.974,'69bba0')
        b(s*8.56,1.187,-2,.121,.086,4.029,WOOD)
        b(x,.551,3.969,.183,.1,8.028,HONEY,.02)
        for j in range(-5,6):
            b(x-s*.088,.584,-1.987+j*.327,.047,1.16,.067,TEAL)
        for j in range(23):
            b(x-s*.056,.276,.15+j*.35,.07,.484,.071,MINT)
        for zz in (-3.871,-.097):
            b(s*8.578,1.892,zz,.218,3.842,.22,WOOD)
        b(x,3.664,-1.984,.235,.204,4.045,WOOD)
        b(x-s*.088,3.495,-1.984,.116,.09,4.047,BRASS)
        b(s*8.726,1.187,-2,.086,.124,4.022,HONEY)
        b(s*8.740,3.429,-2,.088,.131,4.022,HONEY)
        for zz in (-3.899,-.109):
            b(s*8.735,1.892,zz,.122,3.772,.174,WOOD)
        for v in (3.96,7.09):
            windows(s*v)
        for v in (2.579,5.50):
            b(s*v,1.824,-3.860,.165,3.657,.174,OAK)
    b(0,3.672,-3.880,17.431,.221,.231,WOOD)
    b(0,3.525,-3.741,17.324,.102,.091,HONEY)
    for j in range(9):
        b((j-4)*.541,1.430,-3.888,.523,.734,.079,'ffefcc' if j%2 else 'ffdfa2')
    # Woven mat. No solid furniture inside the playable aisle.
    for j,(w,d,c) in enumerate([(4.90,2.995,'b67547'),(4.831,2.932,'f9d788'),
                              (4.712,2.818,TEAL),(4.467,2.598,'f8cf73'),(4.395,2.533,'3b9986')]):
        paint(0,.003+j*.002,1.567,w,d,c)
    for s in (-1,1):
        for j in range(21):
            paint(2.490*s,.003,.2+j*.136,.138,.071,'ffe8ae')
        for j in range(-3,4):
            u,v=s*2.044,1.56+j*.326
            m.quad((u,.013,v+.108),(u+.081,.013,v),(u,.013,v-.108),(u-.081,.013,v),'aae5b3')
    for j in range(-4,5):
        for t in (-1,1):
            u,v=.36*j,1.568+t*1.094
            paint(u,.013,v,.165,.044,'83c8a0')

def menu():
    b(0,2.524,-3.815,4.932,1.734,.188,WOOD,.055)
    b(0,2.524,-3.702,4.725,1.527,.064,'df9b57',.022)
    face(0,2.524,-3.662,4.626,1.433,CHALK)
    face(0,2.524,-3.656,4.445,1.271,'658065')
    face(0,2.524,-3.651,4.41,1.237,CHALK)
    z=-3.614
    sign('MAPLE CAFE',0,2.876,z,.298,CREAM)
    for s in (-1,1):
        maple(s*1.472,2.862,z,.343,'ff9b47')
        face(1.903*s,2.859,z,.295,.019,BRASS)
    face(0,2.618,z,4.016,.017,'abcda9')
    sign('LATTE',-1.244,2.398,z,.19,WHITE)
    sign('MOCHA',-1.244,2.097,z,.19,WHITE)
    sign('TEA',1.239,2.398,z,.183,WHITE)
    sign('COLD BREW',1.239,2.097,z,.159,WHITE)
    for s in (-1,1):
        for t in (0,1):
            oval(1.986*s,2.099+.300*t,z,.038,.038,BRASS,6)
    m.poly([(-.149,2.039,z),(.127,2.039,z),(.207,2.334,z),(-.229,2.334,z)],WHITE)
    oval(.186,2.228,z-.005,.115,.100,WHITE)
    oval(.193,2.234,z-.004,.069,.057,CHALK)
    oval(0,2.034,z-.001,.31,.035,BRASS)
    oval(-.011,2.333,z+.004,.216,.036,'bf7753',12)
    for k in (-1,0,1):
        oval(.108*k,2.462,z,.019,.063 if k else .084,WHITE,6,-18)

def lamps():
    for s in (-1,1):
        for x,y,z in [(s*2.79,2.785,-2.645),(s*4.32,2.681,-1.98),(s*6.9,2.776,-2.036)]:
            m.beam((x,3.737,-3.879),(x,3.737,z),.033,BARK,6)
            cyl(x,(3.722+y)/2,z,.018,3.735-y,BARK,6)
            cyl(x,y+.26,z,.078,.108,BRASS,8)
            cyl(x,y+.135,z,.126,.172,TEAL,12,.102)
            cyl(x,y+.041,z,.334,.131,PINE,12,.127)
            cyl(x,y-.025,z,.346,.043,BRASS,12)
            orb(x,y-.048,z,.192,.135,.192,'ffdd76',10)

def espresso(x,y,z):
    b(x,y+.270,z-.055,1.10,.510,.351,'aa3c32',.050)
    b(x,y+.063,z+.075,1.11,.119,.677,BARK,.021)
    b(x,y+.128,z+.246,.968,.029,.280,'95a49f')
    for j in range(-5,6):
        b(x+j*.080,y+.147,z+.258,.041,.014,.220,INK)
    b(x,y+.535,z,1.18,.274,.597,'c44c39',.052)
    b(x,y+.447,z+.220,1.097,.070,.197,BRASS)
    b(x,y+.685,z,1.091,.048,.566,INK)
    for s in (-1,1):
        b(x+s*.475,y+.297,z+.125,.104,.389,.211,ROSE,.022)
        cyl(x+.224*s,y+.357,z+.196,.078,.127,INK,8)
        m.beam((x+.224*s,y+.366,z+.226),(x+.320*s,y+.358,z+.396),.028,WOOD,7)
        coffee(x+.217*s,y+.151,z+.213,WHITE,.093)
        for j in range(3):
            oval(x+s*(.251+.087*j),y+.567,z+.301,.028,.028,(BRASS,MINT,WHITE)[j],8)
        cyl(x+s*.193,y+.770,z,.097,.130,WHITE,9,.071)
    oval(x,y+.556,z+.306,.109,.109,INK,12)
    oval(x,y+.556,z+.309,.083,.083,CREAM,12)
    face(x+.01,y+.577,z+.313,.014,.064,ROSE,-32)

def backbar():
    b(0,.455,-3.382,6.063,.907,.750,TEAL)
    b(0,.894,-3.372,6.168,.128,.909,OAK,.033)
    for j in range(-3,4):
        x=j*.852
        b(x,.453,-3.005,.754,.709,.069,MINT)
        b(x,.453,-2.961,.636,.591,.033,TEAL)
        b(x,.651,-2.921,.221,.038,.038,BRASS)
    espresso(-1.483,.958,-3.243)
    b(-.391,1.128,-3.309,.313,.341,.383,INK,.057)
    cyl(-.391,1.411,-3.362,.099,.254,'8b4d2f',9,.190)
    cyl(-.391,1.562,-3.362,.199,.042,INK)
    cyl(-.399,1.343,-3.207,.084,.143,'6b7373',8)
    coffee(-.389,.962,-3.049,CREAM,.085,False)
    for j in range(4):
        x=.076+.241*j
        h=.232+.063*(j%2)
        cyl(x,.96+h*.5,-3.434,.092,h,(ROSE,'c58041',TEAL,INK)[j])
        cyl(x,.973+h,-3.434,.102,.04,CREAM)
        face(x,.968+.5*h,-3.337,.098,.077,CREAM)
    # Teapots, ceramic cup stacks and boxes.
    for k in range(2):
        x=1.275+.478*k
        orb(x,1.107,-3.311,.163,.166,.168,[CREAM,'db7047'][k])
        cyl(x,1.251,-3.311,.121,.049,BRASS)
        orb(x,1.295,-3.311,.039,.039,.039,BARK,6)
        m.beam((x-.109,1.074,-3.311),(x-.219,1.223,-3.311),.05,[CREAM,'db7047'][k],8)
    for k in range(3):
        x=2.053+k*.277
        h=.31+.067*k
        b(x,.959+h/2,-3.396,.247,h,.273,['eaae65','ffd998','cb7242'][k],.039)
        b(x,.963+h,-3.396,.255,.039,.152,BARK)
        oval(x,1.166,-3.246,.079,.079,PINE)
        maple(x,1.166,-3.242,.12,CREAM)
    for x in (3.397,-3.397):
        plant(x,0,-2.971,1.655,TEAL)
    for s in (-1,1):
        # Side wall frames, with a mountain skyline.
        x=s*8.512
        b(x,2.301,-2.045,.144,1.61,1.915,WOOD)
        b(x-s*.075,2.301,-2.045,.031,1.469,1.774,CREAM)
        b(x-s*.093,2.301,-2.045,.026,1.317,1.622,'ffc377')
        orb(x-s*.117,2.570,-2.386,.022,.179,.179,WHITE,12)
        for j in range(3):
            z=-2.378+j*.345
            b(x-s*(.144+j*.009),2.064,z,.024,.671,.671,['90c56b','408867',TEAL][j],rot=(45,0,0))
        b(x-s*.180,1.817,-2.045,.027,.362,1.623,PINE)

def cabinet(x,y,z):
    b(x,y+.047,z,1.61,.088,.714,WOOD,.027)
    for level in range(2):
        yy=y+.106+level*.312
        b(x,yy,z,1.543,.044,.653,WHITE)
        b(x,yy,z+.334,1.569,.050,.027,BRASS)
        for j in range(-2,3):
            if level==1:
                pastry(x+j*.285,yy+.024,z+.047,'b36932',WHITE if j%2 else 'ffa19a',.130)
            else:
                for s in (-1,1):
                    u,v=x+j*.281,z+.119*s
                    cyl(u,yy+.073,v,.092,.087,'61322b',8,.112)
                    cyl(u,yy+.118,v,.112,.026,CREAM,8)
                    orb(u,yy+.144,v,.106,.050,.106,'8b433d',8)
        for j in (-1,1):
            face(x+j*.434,yy-.036,z+.364,.201,.088,CREAM)
            face(x+j*.434,yy-.036,z+.367,.124,.023,OAK)
    for s in (-1,1):
        for t in (-1,1):
            b(x+s*.742,y+.365,z+.296*t,.044,.621,.044,BRASS)
    b(x,y+.703,z,1.612,.085,.724,PINE,.026)
    b(x,y+.751,z,1.535,.025,.644,HONEY)
    for j in range(3):
        u=x-.513+.322*j
        cyl(u,y+.787,z,.113,.056,INK)
        cyl(u,y+.910,z,.112,.211,(WOOD,HONEY,'975345')[j])
        cyl(u,y+1.029,z,.123,.042,BRASS)
        face(u,y+.907,z+.113,.125,.085,WHITE)

def counter():
    b(0,.442,-.996,6.646,.884,.863,TEAL)
    b(0,.065,-.991,6.784,.113,.932,WOOD)
    for k in range(-15,16):
        x=k*.207
        b(x,.485,-.553,.169,.724,.042,'309989' if k%2 else '379f8b')
    b(0,.201,-.492,6.762,.081,.091,BRASS)
    b(0,.839,-.523,6.753,.098,.111,PINE)
    for s in (-1,1):
        b(3.23*s,.495,-.511,.136,.759,.091,PINE)
        b(1.694*s,.525,-.499,.093,.719,.098,PINE)
    b(0,.914,-.991,6.883,.130,1.094,WOOD,.041)
    b(0,.992,-.991,6.910,.112,1.118,'d88948',.045)
    b(0,1.042,-.991,6.811,.048,1.078,'efaf68',.021)
    for r,d,z,c in [(.359,.062,-.475,BARK),(.336,.027,-.429,BRASS),(.302,.024,-.413,PINE)]:
        m.cyl((0,.531,z),r,d,c,18,rot=(90,0,0))
    maple(0,.533,-.394,.456,'ffbd42')
    for s in (-1,1):
        face(.892*s,.525,-.485,.593,.019,'ffdd86')
        for k in (-1,1):
            face(1.281*s,.533+k*.026,-.487,.122,.038,'ffdd86',k*26*s)
    cabinet(-2.327,1.066,-.984)
    # Low point of sale, kept off-centre for the barista.
    b(1.296,1.125,-1.031,.628,.117,.468,INK,.032)
    b(1.296,1.221,-1.024,.122,.221,.125,BARK)
    b(1.296,1.396,-1.052,.576,.380,.073,PINE,.032,rot=(-11,0,0))
    b(1.296,1.394,-1.007,.519,.314,.024,'8bd4bc',rot=(-11,0,0))
    oval(1.289,1.373,-.952,.103,.103,WHITE,12)
    maple(1.289,1.374,-.949,.166,TEAL)
    for j in range(2):
        x=1.975+j*.350
        cyl(x,1.222,-1.095,.114,.311,CREAM,12,.154)
        cyl(x,1.240,-1.095,.145,.133,TEAL if j else 'c05d31',12)
        cyl(x,1.394,-1.095,.162,.053,WHITE,12)
        cyl(x,1.433,-1.095,.134,.037,WHITE,12)
    plant(2.968,1.068,-1.056,.794,TEAL,True)
    b(-.853,1.097,-.981,.869,.058,.579,OAK,.024)
    for j in range(2):
        coffee(-1.061+.382*j,1.126,-.972,WHITE if j else 'ceeac5',.117)
    # The service bell and its base.
    cyl(.638,1.092,-.836,.134,.050,WOOD,12)
    orb(.638,1.126,-.836,.122,.094,.122,BRASS,10)
    cyl(.638,1.226,-.836,.032,.059,BARK,8)

def table(x,z,idx):
    shadow(x,z,.497,.481)
    cyl(x,.053,z,.396,.094,WOOD,12,.367)
    cyl(x,.122,z,.191,.085,BRASS,10,.120)
    cyl(x,.423,z,.092,.583,PINE)
    cyl(x,.694,z,.142,.164,WOOD,10,.305)
    cyl(x,.742,z,.606,.096,WOOD,18,.627)
    cyl(x,.808,z,.638,.064,HONEY,18,.595)
    flat(x,.844,z,.569,.569,'f5c086',18)
    flat(x,.847,z,.329,.329,CREAM,12)
    plant(x-.062,.848,z-.303,.352,'ee6f52' if idx==0 else MINT,True)
    coffee(x-.223,.848,z+.092,WHITE if idx!=1 else SEAFOAM,.123)
    cyl(x+.193,.864,z+.139,.170,.025,WHITE,12)
    pastry(x+.193,.879,z+.139,r=.126)
def stool(x,z):
    shadow(x,z,.366,.294)
    for s in (-1,1):
        for t in (-1,1):
            m.beam((x+s*.178,.021,z+t*.182),(x+s*.118,.466,z+t*.123),.042,WOOD,6)
    cyl(x,.451,z,.298,.103,OAK,12)
    cyl(x,.512,z,.318,.069,'b76137',12,.289)
    cyl(x,.552,z,.301,.077,'ffb954',12,.263)
def seating():
    for s in (-1,1):
        x=s*8.135
        d=5.46
        z=2.6
        b(x,.191,z,.778,.381,d,WOOD,.061)
        b(x,.461,z,.907,.229,d+.070,'b5463f',.087)
        b(s*8.419,.785,z,.272,.837,d+.040,BARK,.079)
        count=6
        for j in range(count):
            v=z+(j-(count-1)/2)*(d/count)
            b(x,.540,v,.820,.159,d/count-.021,'f77752',.069)
            b(s*8.282,.931,v,.254,.681,d/count-.027,'d95045',.085,rot=(0,0,-s*6))
            orb(s*8.144,.972,v,.026,.041,.041,CREAM,6)
        for j in range(count//2):
            zz=.778+1.821*j
            table(s*7.222,zz,j)
            # Keep a wide path to the cold brew stand beside the task table.
            if j==2 or (j==0 and s<0):stool(s*6.323,zz+.037)
    # Original right-hand table for the receipt and birthday missions.
    table(4.022,.778,0)
    stool(3.123,.815)
    stool(4.90,.815)
    table(-3.858,2.610,1)
    stool(-3.852,3.510)
    for s in (-1,1):
        shadow(s*3.93,-1.367,.421,.393)
        plant(s*3.93,0,-1.367,1.502,ROSE if s==-1 else 'e8994f')
    # Bulletin table and a low fern on the right as a counterweight.
    b(7.478,.336,6.477,1.734,.672,.718,PINE,.042)
    b(7.478,.701,6.477,1.854,.131,.798,OAK,.046)
    b(7.478,.357,6.843,1.534,.487,.051,WOOD)
    for j in range(11):
        h=rng.uniform(.249,.411)
        b(6.852+j*.119,.139+h/2,6.884,.103,h,.161,(ROSE,MINT,BRASS,CREAM,TEAL)[j%5])
        face(6.852+j*.119,.086+h,6.966,.089,.022,'ffd78f')
    plant(7.947,.771,6.482,.948,'fff0c1',True)
    b(7.147,1.091,6.503,.763,.683,.061,BARK,.022,rot=(-12,0,0))
    b(7.147,1.091,6.543,.679,.601,.035,CREAM,rot=(-12,0,0))
    # A seaside sunset in a small walnut frame.
    b(7.147,1.097,6.568,.577,.505,.013,'ffaf57',rot=(-12,0,0))
    orb(7.091,1.120,6.580,.145,.142,.018,'fff2b9',14,rot=(-12,0,0))
    for j,col in enumerate(('387c73','5bc0b0','1f5c5b')):
        b(7.147,.883+.057*j,6.632-.012*j,.577,.064,.014,col,rot=(-12,0,0))
    for j in (0,1):
        for t in (-1,1):
            b(7.294+t*.028-.061*j,1.197+.072*j,6.562-.016*j,.071,.013,.012,BARK,rot=(-12,0,t*17))
    b(7.154,.792,6.559,.862,.068,.234,WOOD)

def display(x,w,label,accent):
    z=-1.52
    b(x,.433,z,w-.164,.863,.883,accent,.036)
    b(x,.082,z,w-.09,.132,.955,WOOD,.022)
    b(x,.803,z,w-.08,.065,.98,BRASS)
    b(x,.89,z,w,.120,1.047,OAK,.036)
    b(x,.966,z,w-.036,.053,1.032,'ffce86',.018)
    for s in (-1,1):
        for j in range(3):
            b(x+s*(w*.5-.20-j*.11),.483,z+.451,.062,.591,.031,HONEY)
    face(x,.467,z+.45,2.04,.515,BRASS)
    face(x,.467,z+.46,1.97,.461,CHALK)
    sign(label,x,.469,z+.47,.206,CREAM)
    # Raised shelf behind a front row of tasting plates.
    b(x,1.102,z-.231,w-.249,.219,.511,accent,.026)
    b(x,1.222,z-.231,w-.164,.055,.549,CREAM,.015)

def bakery():
    x=-5.80
    display(x,3.16,'BAKERY','be563e')
    for j in range(-2,3):
        u=x+j*.533
        z=-1.736
        cyl(u,1.267,z,.247,.035,WHITE,12)
        if j==0:
            # A strawberry sponge with cream between the layers.
            for k in range(2):
                cyl(u,1.335+k*.144,z,.216,.110,'e59740',14)
                cyl(u,1.408+k*.144,z,.222,.041,WHITE,14)
            for k in range(5):
                a=tau*k/5
                orb(u+.146*sin(a),1.605,z+.146*cos(a),.050,.061,.05,ROSE,6)
        elif abs(j)==1:
            # Crescent-shaped butter croissants.
            for k in range(-2,3):
                r=.146-abs(k)*.033
                orb(u+k*.073,1.332,z-.041+.031*k*k,.071,r*.716,r,
                    'ee9b37' if k%2 else 'ffc35e',7,rot=(0,-k*19,0))
        else:
            cyl(u,1.383,z,.122,.199,'9a503e',10,.156)
            orb(u,1.492,z,.187,.109,.183,'f5b857',9)
            for k in range(5):
                orb(u+.099*cos(tau*k/5),1.573,z+.099*sin(tau*k/5),.036,.035,.039,'453964',6)
        # Chocolate chip cookies and glazed cinnamon rolls.
        z=-1.275
        cyl(u,1.014,z,.213,.043,WHITE,12)
        if j%2:
            cyl(u,1.076,z,.174,.081,'e39643',9)
            for k in range(6):
                flat(u+.113*sin(k*5),1.119,z+.096*cos(k*5),.034,.034,BARK,6)
        else:
            cyl(u,1.101,z,.163,.131,'be6232',10,.186)
            flat(u,1.169,z,.174,.174,'f2a851')
            for k in range(18):
                a=k*.563
                r=.012+k*.0083
                paint(u+r*cos(a),1.171+k*.0002,z+r*sin(a),.052,.049,WHITE)

def drinks():
    x=6.26
    display(x,3.42,'COLD BREW',TEAL)
    for j in (-1,0,1):
        # Brass taps on the three dark glass dispensers.
        u=x+j*.693
        cyl(u,1.309,-1.736,.253,.122,PINE,12)
        cyl(u,1.588,-1.736,.184,.440,'753723',12,.201)
        cyl(u,1.798,-1.736,.215,.051,BRASS,12)
        cyl(u,1.846,-1.736,.203,.047,TEAL,12,.099)
        b(u,1.468,-1.503,.062,.069,.172,BRASS)
        cyl(u,1.432,-1.419,.035,.132,BRASS,7)
        oval(u,1.663,-1.537,.105,.110,CREAM,12)
        maple(u,1.667,-1.532,.149,ROSE)
    for s in (-1,1):
        plant(x+1.262*s,1.25,-1.757,.678,ROSE)
    for j in range(-3,4):
        u=x+j*.417
        z=-1.255
        if abs(j)>1:
            coffee(u,.993,z,SEAFOAM if j%2 else WHITE,.129)
            continue
        cyl(u,1.167,z,.102,.348,'824225',10,.142)
        cyl(u,1.189,z,.132,.140,MINT if j else ROSE,10,.141)
        maple(u,1.192,z+.14,.123,CREAM)
        cyl(u,1.341,z,.152,.031,CREAM)
        for k in range(3):
            b(u+.08*sin(k*tau/3),1.367,z+.08*cos(k*tau/3),.075,.060,.070,'ffdeb4',rot=(0,36*k,0))
        m.beam((u,1.35,z),(u+.071,1.593,z),.017,TEAL,6)

def entrance():
    for s in (-1,1):
        table(s*4.27,6.13,1)
        for a in (3.33,5.21):stool(s*a,6.13)
        # Low planters leave the view into the room open from the south.
        u=s*2.19
        b(u,.142,7.67,1.502,.278,.448,WOOD,.036)
        b(u,.267,7.67,1.55,.084,.508,HONEY,.019)
        for j in range(-1,2):
            plant(u+.475*j,.192,7.67,.539,MINT,True)
    shadow(-7.42,6.56,.563,.516)
    plant(-7.42,0,6.56,1.764,TEAL,True)
    for j,(w,d,c) in enumerate([(2.60,1.55,'b67547'),(2.55,1.504,CREAM),
                                (2.43,1.387,TEAL),(2.214,1.174,PINE)]):
        paint(0,.003+j*.002,6.96,w,d,c)
    for j in range(-2,3):
        u=j*.403
        r=.228 if j==0 else .131
        m.quad((u,.012,6.96+r),(u+.7*r,.012,6.96),(u,.012,6.96-r),
               (u-.7*r,.012,6.96),BRASS if j==0 else SEAFOAM)

def room():
    architecture()
    menu()
    lamps()
    backbar()
    counter()
    seating()
    bakery()
    drinks()
    entrance()
    return m

if __name__=='__main__':
    print('Maple Café triangles',room().save('room0'))
