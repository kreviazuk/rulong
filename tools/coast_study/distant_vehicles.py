"""Rebuild the single-draw traffic meshes used beyond the close-up range.
Run with python3 -B tools/coast_study/distant_vehicles.py. All dimensions
follow the full-detail generators: +Y up, -Z forward, bottom at Y=0.
"""
from pathlib import Path
from math import cos, sin, sqrt, pi
import sys

sys.dont_write_bytecode = True
import coupe
import suv
import mesh
from coupe import (BLACK, TIRE, TREAD, CHROME, STEEL, GOLD, GLASS, SKY, RED,
                   SMOKE, BRAKE, AMBER, HEAD, PAINT, DEEP, box, belt)
from suv import SAND, SHADE, PEARL, GREY

OUT = Path(__file__).resolve().parents[2]/'assets/coast/mesh'


def panel(x,y,z,w,h,col):
    # A single planar face for each bezel, reflector, or bright lens.
    a,b=w*.5,h*.5
    m.face([(x-a,y-b,z),(x+a,y-b,z),(x+a,y+b,z),(x-a,y+b,z)],(0,y,0),col)


def wheel(s,z,truck):
    r=suv.Y if truck else .342
    center=.823 if truck else .816
    outer=.142 if truck else .125
    n=12
    def at(dx,rad,a):
        return (s*(center+dx),r+rad*cos(a),z+rad*sin(a))
    prev=None
    for dx,rad,colour in [(-outer*.82,r,TREAD),(outer*.75,r,TREAD),
                          (outer,r*.84,TIRE),(outer,.219,TIRE),
                          (outer+.002,.186,CHROME)]:
        ring=[at(dx,rad,j*2*pi/n) for j in range(n)]
        if prev is not None:
            for j in range(n):
                pts=[prev[j-1],prev[j],ring[j],ring[j-1]]
                m.poly(pts if s>0 else pts[::-1],colour)
        else:
            m.poly(ring[::-1] if s>0 else ring,BLACK)
        prev=ring
    m.poly(ring if s>0 else ring[::-1],BLACK)
    for j in range(6):
        a=j*pi/3
        m.face([at(outer+.009,.018,a-.48),at(outer+.008,.193,a-.206),
                at(outer+.008,.193,a+.154),at(outer+.009,.018,a+.48)], (0,r,z),STEEL if truck else CHROME)
    m.face([at(outer+.013,.066,j*pi/3) for j in range(6)],(0,r,z),CHROME if truck else STEEL)


def shell(truck):
    width=suv.width if truck else coupe.width
    height=suv.top if truck else coupe.height
    axles=suv.AXLES if truck else coupe.HUBS
    radius=.427 if truck else .395
    bottom=.312 if truck else .168
    color=SAND if truck else PAINT
    stations=([-2.391,-2.25,-.926,.31,2.32,2.397] if truck else
              [-2.36,-2.17,-.78,.19,.92,2.22,2.36])
    for hub in axles:
        stations.extend([hub-radius-.024,hub+radius+.024])
        stations.extend(hub+radius*cos(j*pi/6) for j in range(7))
    stations.sort()
    box(0,bottom+.165,0,1.51,.355,4.58,BLACK)
    ref=(0,.63,0)
    for s in [-1,1]:
        prev=None
        for z in stations:
            d=min(abs(z-hub) for hub in axles)
            w,h=width(z),height(z)
            arch=d<=radius+.00001
            low=(suv.Y if truck else .343)+sqrt(max(0,radius**2-d*d)) if arch else bottom
            x=w+(.024 if truck and arch else -.019)
            row=[(s*.742,low,z),(s*x,low,z),(s*w,h-.076,z),
                 (s*(w-.065),h,z),(0,h+(.041 if truck else .013),z)]
            if prev:
                belt(prev,row,ref,[BLACK,color,color,color])
            if z in (stations[0],stations[-1]):
                m.face(row[1:]+[(0,low,z)],ref,color)
            prev=row
        for hub in axles:
            wheel(s,hub,truck)
        def side(x,y,z,h,d,c):
            m.face([(s*x,y+hh,z+dd) for hh,dd in
                    [(-h/2,-d/2),(h/2,-d/2),(h/2,d/2),(-h/2,d/2)]],ref,c)
        for q in ([-.053,.886] if truck else [.53]):
            y=1.008 if truck else .696
            side(width(q)+.009,y,q,.056,.181,BLACK)
            side(width(q)+.012,y+.006,q,.019,.151,CHROME)
        if truck:
            side(.949,.833,-2.294,.16,.138,AMBER)
            for j,c in enumerate([SMOKE,SMOKE,SMOKE,STEEL,AMBER]):
                side(.951,.663+j*.106,2.324,.097,.146,c)
            box(.943*s,.282,-.019,.201,.081,1.935,BLACK)
            box(.967*s,.485,-.022,.036,.25,1.939,GREY)
            box(.99*s,.594,-.022,.018,.018,1.934,STEEL)
        else:
            for z,col in [(-2.059,AMBER),(2.033,BRAKE)]:
                side(width(z)+.01,.49,z,.044,.12,col)
            box(.876*s,.196,0,.078,.089,2.073,DEEP)
            box(.903*s,.431,0,.026,.051,2.036,BLACK)
        # Pinstripe and beltline broken at the same body shoulders as the hero vehicles.
        pts=[stations[1],axles[0],-.735,.21,.816,axles[1],stations[-2]]
        for a,b in zip(pts,pts[1:]):
            def stripe(z,dy):
                return (s*(width(z)+.004),height(z)-.076+dy,z)
            m.face([stripe(a,0),stripe(a,.014),stripe(b,.014),stripe(b,0)],ref,GOLD)


def cabin(truck):
    # Shared strips form the roof, both side windows and both windscreens.
    # The repeated front and rear rows give the windows painted pillars.
    rows=([(-.981,.886,1.143),(-.936,.888,1.193),(-.418,.795,1.697),
           (-.237,.787,1.807),(.085,.792,1.818),(.155,.792,1.818),
           (1.026,.8,1.823),(1.149,.8,1.822),(2.082,.815,1.814),
           (2.23,.831,1.762),(2.282,.835,1.69),(2.365,.889,1.205),
           (2.378,.89,1.152)] if truck else
          [(-.846,.825,.868),(-.79,.817,.919),(-.309,.705,1.25),
           (-.139,.701,1.299),(.331,.697,1.305),(.403,.698,1.299),
           (.616,.71,1.272),(.709,.714,1.237),(1.402,.803,.939),(1.473,.824,.901)])
    ref=(0,.817,0)
    width=suv.width if truck else coupe.width
    height=suv.top if truck else coupe.height
    paint=SAND if truck else PAINT
    for i,(z,w,h) in enumerate(rows):
        low=height(z)-.014
        sill=width(z)-.064
        row=[(-sill,low,z),(-w,h,z),(-w*.883,h+.008,z),(0,h+.039,z),
             (w*.883,h+.008,z),(w,h,z),(sill,low,z)]
        if i:
            glass=SKY if i==2 else GLASS if i==len(rows)-2 else paint
            side=paint if i==1 or i>=len(rows)-2 else GLASS
            if truck and i in [2,3,4]:side=SKY
            if i==5 or (truck and i==7):side=BLACK
            belt(prev,row,ref,[side,paint,glass,glass,paint,side])
        if i in [0,len(rows)-1]:
            m.face(row,ref,paint)
        prev=row
    for s in [-1,1]:
        if truck:
            box(.68*s,1.915,.934,.064,.058,2.309,BLACK)
            for z in [-.163,2.013]:
                box(.68*s,1.858,z,.082,.117,.147,BLACK)
            box(.959*s,1.233,-.73,.197,.049,.058,BLACK)
            box(s*1.078,1.301,-.735,.227,.17,.133,BLACK)
        else:
            box(.902*s,.931,-.627,.202,.049,.046,BLACK)
            box(s*1.004,.975,-.633,.184,.118,.13,PAINT)
    if truck:
        for z in [.057,1.821]:
            box(0,1.927,z,1.41,.053,.079,GREY)


def plate(y,z):
    panel(0,y,z,.548,.204,BLACK)
    panel(0,y,z+.003,.511,.169,'F2E8C7')
    # At 12 metres the characters project to just a handful of pixels.
    for j in [-2,-1,0,1,2]:
        panel(j*.081,y,z+.006,.052,.091,'162F40')


def sport_trim():
    box(0,.344,-2.315,1.805,.19,.17,PAINT)
    box(0,.215,-2.328,1.825,.093,.148,BLACK)
    panel(0,.389,-2.405,1.776,.047,BLACK)
    panel(0,.547,-2.369,1.659,.196,BLACK)
    for j in range(4):
        panel(0,.488+j*.04,-2.377,.772,.014,STEEL)
    box(0,.352,2.304,1.842,.24,.19,DEEP)
    panel(0,.421,2.404,1.792,.057,BLACK)
    panel(0,.438,2.406,1.705,.009,CHROME)
    panel(0,.264,2.402,1.761,.08,BLACK)
    panel(0,.659,2.372,1.747,.34,BLACK)
    plate(.653,2.387)
    box(0,1.016,2.153,1.732,.045,.217,PAINT,rot=(-5,0,0))
    panel(0,1.011,2.267,.398,.019,RED)
    for s in (-1,1):
        for x in [.516,.708]:
            panel(s*x,.552,-2.392,.168,.122,HEAD)
        panel(s*.678,.319,-2.405,.212,.062,AMBER)
        panel(s*.439,.246,-2.4065,.161,.061,HEAD)
        panel(s*.2,.745,2.397,.043,.008,HEAD)
        box(s*.638,.956,2.112,.057,.109,.126,BLACK)
        panel(s*.585,.67,2.392,.55,.216,STEEL)
        panel(s*.585,.67,2.395,.532,.198,SMOKE)
        for k in range(4):
            for j in range(3):
                c=AMBER if k==3 else CHROME if k==0 and j==0 else RED
                panel(s*(.392+k*.13),.614+j*.056,2.41,.1,.038,c)
        panel(s*.648,.18,2.321,.174,.082,STEEL)
        panel(s*.648,.18,2.324,.142,.061,BLACK)


def wagon_trim():
    box(0,.828,-2.37,1.828,.375,.074,CHROME)
    panel(0,.834,-2.426,.958,.331,BLACK)
    for j in range(-5,6):
        panel(j*.081,.832,-2.431,.035,.29,STEEL)
    panel(0,.848,-2.435,.925,.022,CHROME)
    panel(0,.84,-2.441,.136,.067,GOLD)
    box(0,.506,-2.385,1.947,.206,.198,CHROME)
    box(0,.365,-2.371,1.861,.159,.188,GREY)
    panel(0,.577,-2.492,1.951,.081,BLACK)
    panel(0,.394,-2.488,.85,.104,BLACK)
    box(0,.484,2.386,1.951,.248,.208,GREY)
    panel(0,.558,2.4985,1.87,.054,BLACK)
    panel(0,.481,2.497,1.762,.027,CHROME)
    panel(0,.869,2.419,1.463,.513,SHADE)
    panel(0,.868,2.433,1.438,.483,SAND)
    plate(.885,2.448)
    panel(0,1.042,2.443,.23,.042,BLACK)
    panel(0,1.789,2.286,.39,.024,RED)
    for s in [-1,1]:
        panel(s*.695,.834,-2.413,.408,.328,BLACK)
        panel(s*.65,.871,-2.426,.294,.151,HEAD)
        panel(s*.65,.742,-2.425,.294,.066,AMBER)
        panel(s*.851,.834,-2.425,.058,.244,AMBER)
        panel(s*.697,.392,-2.491,.218,.073,HEAD)
        panel(s*.497,.517,-2.5105,.101,.215,BLACK)
        box(s*.836,.875,2.38,.193,.576,.085,BLACK)
        for j,c in enumerate([BRAKE,RED,RED,STEEL,AMBER]):
            panel(s*.836,.663+j*.106,2.438,.155,.097,c)
        panel(s*.789,.388,2.495,.164,.045,BRAKE)


def export(truck):
    global m
    m=coupe.m=mesh.Model()
    shell(truck)
    cabin(truck)
    if truck:wagon_trim()
    else:sport_trim()
    coupe.finish()
    count=len(m.indices)//3
    name='far_suv' if truck else 'far_coupe'
    assert 1000 <= count <= 2000, (name,count)
    mesh.out=OUT
    m.save(name)
    print(name,count,'triangles',len(m.verts),'vertices')


if __name__=='__main__':
    export(False)
    export(True)
