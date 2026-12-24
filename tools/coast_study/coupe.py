"""Maple Bay '82 touring coupe. Road level Y=0, nose points to -Z."""
from math import sin, cos, pi, sqrt
from collections import defaultdict
import sys
from pathlib import Path
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parents[1]/'art'))
import mesh
from mesh import Model, add, sub, mul, mid, cross, dot, unit
mesh.out=HERE
m=Model()
PAINT,DEEP,LIT='126268','0B464D','237980'
CHROME,STEEL,EDGE,GOLD='CBD3D2','8E9B9D','F0F5F1','D6B06B'
GLASS,SKY='1B303B','294452'
BLACK,TIRE,TREAD='101A1E','191A1E','27282A'
RED,SMOKE,BRAKE,AMBER,HEAD='FF3425','901421','BF1B1A','FF972D','FFF3D4'
HUBS=(-1.45,1.45)
TAU=pi*2

def box(x,y,z,w,h,d,c,bevel=0,rot=(0,0,0)):
    m.box((x,y,z),(w,h,d),c,rot=rot,bevel=bevel)
def rod(a,b,r,c): m.beam(a,b,r,c,8)
def strip(path,r,c):
    for a,b in zip(path,path[1:]):rod(a,b,r,c)
def belt(a,b,ref,colors):
    for j in range(len(a)-1):
        m.face([a[j],a[j+1],b[j+1],b[j]],ref,colors[j%len(colors)])
def smoothstep(table,z):
    for (v,a),(w,b) in zip(table,table[1:]):
        if z<=w:return a+(b-a)*(z-v)/(w-v)
    return table[-1][1]
def width(z):
    return smoothstep([(-2.36,.805),(-2.28,.867),(-2.08,.902),(-1.72,.926),(-1.45,.947),(-1.15,.93),
        (-.78,.894),(.1,.887),(.81,.91),(1.34,.956),(1.64,.954),(2.22,.918),(2.36,.859)],z)
def height(z):
    return smoothstep([(-2.36,.665),(-2.15,.733),(-1.82,.79),(-1.45,.829),(-.97,.846),(-.78,.86),
        (.19,.832),(.92,.868),(1.4,.893),(1.83,.911),(2.24,.897),(2.36,.867)],z)
def lower(z):
    delta=min(abs(z-a) for a in HUBS)
    return .343+sqrt(max(0.,.395**2-delta**2)) if delta<=.3951 else .168

def shell():
    zs=[-2.36,-2.28,-2.15,-2.08,-1.82,-1.72,-1.45,-1.15,-.97,-.78,-.26,.1,.19,.81,.92,1.34,1.4,1.64,1.83,2.10,2.22,2.24,2.32,2.36]
    for z in HUBS:
        zs += [z+.395*cos(i*pi/36) for i in range(37)]+[z-.408,z+.408]
    zs=sorted(set(round(q,6) for q in zs))
    box(0,.388,0,1.536,.44,4.43,BLACK,.06)
    ref=(0,.55,0)
    half=[]
    for s in [-1,1]:
        outside=[]
        for z in zs:
            w,h,l=width(z),height(z),lower(z)
            t=h-.053
            row=[(s*(w-.145),l+.008,z),(s*(w-.026),l,z),
                 (s*(w-.009),min(t-.016,l+.06),z),(s*w,t,z),(s*(w-.016),h-.025,z),
                 (s*(w-.057),h,z),(s*(w-.165),h+.008,z),(s*(w-.207),h-.004,z),
                 (s*.34,h+.009,z),(0,h+.013,z)]
            if outside:
                belt(outside[-1],row,ref,[BLACK,DEEP,PAINT,PAINT,PAINT,PAINT,DEEP,PAINT,PAINT])
            outside.append(row)
        for row in [outside[0],outside[-1]]:
            m.face(row[1:]+[(0,row[1][1],row[1][2])],ref,PAINT)
        for z0 in HUBS:
            pts=[(s*(width(z)+.001),lower(z)+.006,z) for z in zs if abs(z-z0)<=.396]
            strip(pts,.012,DEEP)
            strip(pts,.005,STEEL)
        for i,z in enumerate(zs[1:],1):
            p=zs[i-1]
            for rise,thick,dx,col in [(-.047,.008,.004,GOLD),(-.062,.003,.004,GOLD),(-.424,.052,-.001,BLACK),(-.408,.006,.003,STEEL)]:
                if min(height(q)+rise-lower(q) for q in [p,z])<thick:continue
                def f(q,k):return (s*(width(q)+dx),height(q)+rise+k,q)
                m.face([f(p,0),f(p,thick),f(z,thick),f(z,0)],ref,col)
        box(.876*s,.181,0,.078,.083,2.073,DEEP,.017)
        box(.918*s,.195,0,.008,.012,2.054,CHROME)
        for z in [-.775,.685]:
            strip([(s*(width(z)-.022),.19,z),(s*width(z),.41,z),
                   (s*(width(z)+.002),height(z)-.047,z),(s*(width(z)-.037),height(z),z)],.004,BLACK)
        box(s*(width(.53)+.005),.696,.53,.019,.052,.197,BLACK,.008)
        box(s*(width(.53)+.017),.703,.53,.018,.024,.168,CHROME,.006)
        for z in [-2.059,2.033]:
            box(s*width(z),.49,z,.028,.05,.138,BLACK,.008)
            box(s*(width(z)+.011),.49,z,.019,.034,.12,AMBER if z<0 else BRAKE,.006)
        # Long hood pressings and cowl vents.
        strip([(s*(.28+.051*(z+2.3)),height(z)+.011,z) for z in zs if z<-.78],.005,DEEP)
        for j in range(12):
            box(s*(.098+.04*j),height(-.948)+.013,-.948,.024,.006,.101,BLACK,.002)
        box(s*.605,.749,-2.008,.359,.015,.24,DEEP,.006,(-9,0,0))
        # Quarter-panel louvres.
        for j in range(4):
            z=.808+j*.045
            box(s*width(z),.601,z,.018,.157,.019,BLACK,.006,(-12,0,0))

def roof():
    rows=[(-.846,.825,.868),(-.79,.817,.919),(-.309,.705,1.25),(-.235,.70,1.285),
          (-.139,.701,1.299),(.23,.697,1.305),(.52,.701,1.295),(.616,.71,1.272),
          (.709,.714,1.237),(1.402,.803,.939),(1.473,.824,.901)]
    ref=(0,.8,0)
    prev=None
    for k,(z,w,y) in enumerate(rows):
        u=[-1,-.972,-.929,-.888,-.858,-.73,-.47,-.26,0,.26,.47,.73,.858,.888,.929,.972,1]
        row=[(i*w,y+.039*(1-i*i),z) for i in u]
        if prev:
            tint=GLASS if k==9 else SKY
            belt(prev,row,ref,[PAINT,PAINT,BLACK,STEEL]+[tint]*8+[STEEL,BLACK,PAINT,PAINT]
                 if k in [2,9] else [PAINT])
        if k==0 or k==len(rows)-1:
            # Close the base of the sloping screen into the cowl and deck.
            skirt=[(x,height(z)-.015,z) for x,y,z in row]
            belt(skirt,row,ref,[PAINT])
            strip([(i*w,y+.039*(1-i*i)+.002,z) for i in u[3:-3]],.005,BLACK)
        prev=row
    for s in [-1,1]:
        edge=[(s*w,h,z) for z,w,h in rows]
        sill=[(s*(width(z)-.077),height(z),z) for z,w,h in rows]
        for i in range(1,len(rows)):
            color=PAINT if i<2 or i>8 else GLASS
            m.face([sill[i-1],sill[i],edge[i],edge[i-1]],ref,color)
        strip(edge,.013,PAINT)
        strip(sill,.012,CHROME)
        strip([edge[1],edge[2],edge[3]],.028,PAINT)
        strip([sill[1],edge[2]],.014,STEEL)
        for z,w,zt in [(.404,.704,.334),(.46,.705,.396)]:
            rod((s*.833,.85,z),(s*w,1.297,zt),.022,BLACK)
        rod((s*.836,.856,.72),(s*.716,1.241,.695),.034,PAINT)
        for dz in [-.024,.024]:
            rod((s*.839,.856,.72+dz),(s*.716,1.232,.695+dz),.006,STEEL)
        rod((s*.819,.892,-.622),(s*.984,.955,-.627),.033,BLACK)
        box(s*1.004,.975,-.633,.184,.118,.13,PAINT,.035)
        box(s*1.004,.975,-.566,.151,.088,.01,STEEL,.004)
        box(s*.397,.894,.366,.46,.452,.21,BLACK,.07,(-11,0,0))
        box(s*.397,1.104,.462,.287,.168,.152,TREAD,.037)
    # Defroster traces follow the compound rear windscreen.
    for j in range(1,10):
        f=j/10
        w=.714+.089*f
        h=1.237-.298*f
        z=.709+.693*f
        strip([(u*w,h+.039*(1-u*u)+.0015,z) for u in (-.858,-.73,-.47,-.26,0,.26,.47,.73,.858)],.00092,'694D36')

def rear():
    # Wrap-around polyurethane bumper, brushed metal trim and inset licence recess.
    box(0,.352,2.304,1.842,.24,.19,DEEP,.058)
    box(0,.421,2.335,1.835,.057,.143,BLACK,.027)
    box(0,.438,2.396,1.714,.009,.023,CHROME,.004)
    box(0,.264,2.321,1.769,.098,.112,BLACK,.026)
    box(0,.659,2.341,1.747,.34,.058,BLACK,.025)
    box(0,.653,2.369,.568,.218,.019,STEEL,.009)
    box(0,.653,2.381,.547,.202,.016,BLACK,.008)
    box(0,.653,2.39,.511,.169,.008,'F2E8C7',.004)
    m.text('MB082',(0,.651,2.395),.106,'162F40',.003)
    for s in [-1,1]:
        for h in [.579,.727]:
            m.cyl((s*.23,h,2.395),.006,.005,STEEL,8,rot=(90,0,0))
        box(s*.585,.67,2.375,.549,.216,.027,STEEL,.013)
        box(s*.585,.67,2.389,.532,.199,.017,BLACK,.008)
        for k in range(4):
            x=s*(.392+k*.13)
            box(x,.67,2.398,.122,.179,.012,SMOKE,.005)
            for j in range(3):
                c=AMBER if k==3 else (CHROME if k==0 and j==0 else RED)
                box(x,.614+j*.056,2.405,.107,.043,.008,c,.003)
                for t in range(-3,4):
                    box(x+t*.014,.614+j*.056,2.409,.003,.042,.002,SMOKE if k!=3 else GOLD)
        # Stainless rolled double exhaust tips.
        for x in [.596,.7]:
            m.cyl((s*x,.177,2.308),.048,.194,CHROME,24,rot=(90,0,0))
            m.cyl((s*x,.177,2.406),.041,.004,BLACK,24,rot=(90,0,0))
        box(s*.638,.956,2.112,.057,.109,.126,BLACK,.014)
        # Two fine creases follow the outer corners of the deck lid.
        strip([(s*(width(z)-.175),height(z)+.011,z) for z in [1.484,1.64,1.83,2.10,2.22,2.24,2.32,2.36]],.0035,BLACK)
        box(s*.695,.844,2.367,.218,.031,.018,DEEP,.005)
        box(s*.2,.745,2.391,.043,.008,.012,HEAD,.003)
        # Independent chrome bumper trim turning into the rear fenders.
        box(s*.881,.428,2.291,.014,.016,.116,STEEL,.004)
    m.text('GT',(.698,.845,2.378),.045,CHROME,.003)
    m.text('MB',(-.698,.845,2.378),.045,CHROME,.003)
    box(0,1.016,2.153,1.732,.045,.217,PAINT,.021,(-5,0,0))
    box(0,1.027,2.245,1.683,.021,.038,DEEP,.009,(-5,0,0))
    box(0,1.011,2.262,.398,.019,.01,RED,.004)
    box(0,.851,2.366,.047,.047,.019,GOLD,.006,(0,0,45))
    box(0,.851,2.378,.024,.024,.006,BLACK,.002,(0,0,45))
    for s in [-1,1]:
        rod((s*.016,.841,2.378),(s*.132,.86,2.378),.005,CHROME)
        rod((s*.03,.853,2.378),(s*.132,.86,2.378),.004,CHROME)
    # A short telescoping aerial at the outer corner, clear of the spoiler.
    m.cyl((-.838,.909,1.86),.026,.029,BLACK,18)
    rod((-.838,.911,1.86),(-.839,1.294,1.91),.0042,STEEL)
    m.ball((-.839,1.294,1.91),.007,BLACK,8,4)

def front():
    box(0,.344,-2.315,1.805,.19,.17,PAINT,.061)
    box(0,.389,-2.338,1.8,.044,.136,BLACK,.019)
    box(0,.215,-2.328,1.825,.093,.148,BLACK,.025)
    box(0,.547,-2.348,1.659,.196,.054,BLACK,.024)
    for i in range(7):
        box(0,.481+.022*i,-2.377,.772,.008,.014,STEEL)
    for s in [-1,1]:
        for x in [.516,.708]:
            box(s*x,.552,-2.372,.184,.145,.037,CHROME,.01)
            box(s*x,.552,-2.392,.162,.116,.015,HEAD,.006)
        box(s*.678,.319,-2.399,.212,.062,.012,AMBER,.004)
        box(s*.439,.246,-2.397,.161,.061,.019,HEAD,.008)

def wheel(z,s):
    cx=.816
    def polar(x,r,a): return (s*(cx+x),.342+r*cos(a),z+r*sin(a))
    def disk(x,r,d,c,n=32):
        m.cyl(polar(x,0,0),r,d,c,n,rot=(0,0,90))
    # Rounded sidewall, four circumferential drainage grooves and rolled rim.
    profile=[(-.103,.206,BLACK),(-.125,.273,TIRE),(-.119,.314,TIRE),(-.103,.336,TREAD),(-.092,.342,TREAD)]
    for x in [-.065,-.026,.026,.065]:
        profile.extend([(x-.004,.342,TREAD),(x-.003,.335,BLACK),(x+.003,.335,BLACK),(x+.004,.342,TREAD)])
    profile.extend([(.092,.342,TREAD),(.102,.339,TREAD),(.111,.331,TIRE),(.121,.309,TIRE),(.128,.274,TIRE),
        (.129,.268,TREAD),(.129,.265,TIRE),(.125,.252,TIRE),(.12,.234,TREAD),(.12,.228,BLACK),
        (.124,.225,CHROME),(.125,.215,EDGE),(.12,.209,STEEL),(.096,.205,CHROME)])
    prev=None
    for x,r,c in profile:
        ring=[polar(x,r,i*TAU/56) for i in range(56)]
        if prev:
            for j in range(56):
                row=[prev[j-1],prev[j],ring[j],ring[j-1]]
                m.poly(row if s==1 else row[::-1],c)
        prev=ring
    disk(.022,.208,.126,BLACK,48)
    disk(.081,.163,.013,STEEL,40)
    disk(.09,.112,.013,BLACK)
    for k in range(10):
        a=TAU*k/10
        for d in [-1,1]:
            u=polar(.119,.056,a+.057*d)
            v=polar(.096,.207,a+.19*d)
            rod(u,v,.011,CHROME)
    disk(.116,.078,.025,STEEL)
    disk(.132,.045,.016,BLACK)
    disk(.142,.029,.008,GOLD)
    for i in range(5):
        m.cyl(polar(.135,.059,TAU*i/5),.009,.014,CHROME,6,rot=(0,0,90))

def finish():
    # Retain sharp folds but allow continuous highlights on curved metal,
    # moulded rubber, glass and radial tyre profiles.
    nearby=defaultdict(set)
    def point(v):return tuple(round(x,6) for x in v[:3])
    for v in m.verts:
        nearby[point(v)].add(v[3:6])
    vertices=[]
    cache={}
    remap=[]
    for v in m.verts:
        normals=[n for n in nearby[point(v)] if dot(v[3:6],n)>.835]
        key=v[:3]+unit(tuple(map(sum,zip(*normals))))+v[6:]
        if key not in cache:
            cache[key]=len(vertices)
            vertices.append(key)
        remap.append(cache[key])
    m.indices=[remap[i] for i in m.indices]
    m.verts=vertices

if __name__=='__main__':
    shell()
    roof()
    front()
    rear()
    for z in HUBS:
        for s in [-1,1]:wheel(z,s)
    finish()
    print(m.save('coupe'),'triangles')
