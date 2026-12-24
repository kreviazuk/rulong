"""Original US 1990s-style midsize 4x4, +Y up, -Z forward, metres.
The companion coupe generator supplies the common lens/trim palette and mesh helpers.
"""
from math import sin,cos,sqrt,pi
from pathlib import Path
from coupe import (m, box, rod, strip, belt, finish, smoothstep, CHROME, STEEL, EDGE,
                   GOLD, GLASS, SKY, BLACK, TIRE, TREAD, RED, SMOKE, BRAKE, AMBER,
                   HEAD, TAU)
import mesh
mesh.out=Path(__file__).resolve().parent

SAND, SHADE, PEARL = 'CEBFA7','B3A389','E6DBC6'
GREY='54595A'
AXLES=(-1.47,1.43)
Y=.389

def tire(s,z):
    # Deep-section all-terrain tyre and six-spoke satin alloy rim.
    def p(x,r,a):
        return (s*(.823+x),Y+r*cos(a),z+r*sin(a))
    def disk(x,r,d,col,n=24):
        m.cyl(p(x,0,0),r,d,col,n,rot=(0,0,90))
    prev=None
    for x,r,c in [(-.13,.16,BLACK),(-.13,.329,TIRE),(-.108,.389,TREAD),
                  (.108,.389,TREAD),(.129,.347,TIRE),(.142,.3,TIRE),
                  (.137,.267,TREAD),(.134,.226,TIRE),(.136,.216,CHROME),
                  (.141,.208,EDGE),(.123,.185,STEEL)]:
        ring=[p(x,r,i*TAU/32) for i in range(32)]
        if prev:
            for j in range(32):
                face=[prev[j-1],prev[j],ring[j],ring[j-1]]
                m.poly(face if s>0 else face[::-1],c)
        prev=ring
    disk(.019,.21,.17,BLACK,32)
    disk(.093,.163,.026,GREY)
    for i in range(6):
        a=i*TAU/6
        face=[p(.141,.061,a-.29),p(.127,.194,a-.172),
              p(.127,.194,a+.172),p(.141,.061,a+.29)]
        m.face(face,p(0,0,0),CHROME)
        m.cyl(p(.147,.062,a),.012,.023,BLACK,6,rot=(0,0,90))
    disk(.135,.094,.024,STEEL)
    disk(.151,.045,.023,CHROME)
    disk(.166,.029,.01,BLACK,10)

def width(z):
    return smoothstep([(-2.391,.903),(-2.28,.953),(-1.48,.976),(-.83,.961),
                       (.73,.961),(1.43,.975),(2.32,.956),(2.397,.902)],z)

def top(z):
    return smoothstep([(-2.391,.99),(-2.25,1.063),(-.926,1.151),
                       (-.65,1.142),(2.318,1.177),(2.397,1.153)],z)

def shell():
    zs=[-2.391,-2.28,-2.25,-1.48,-.926,-.830,-.65,.32,.73,1.43,2.318,2.32,2.397]
    for c in AXLES:
        zs += [c+.427*cos(i*pi/20) for i in range(21)]+[c-.442,c+.442]
    zs=sorted(set(round(z,5) for z in zs))
    box(0,.501,0,1.50,.505,4.71,BLACK,.075)
    ref=(0,.673,0)
    for s in (-1,1):
        prev=None
        for z in zs:
            w,h=width(z),top(z)
            d=min(abs(z-c) for c in AXLES)
            y=Y+sqrt(max(0.,.427**2-d*d)) if d<.4271 else .312
            row=[(s*(w-.228),y,z),(s*(w-.038),y,z),(s*(w-.014),y+.043,z),
                 (s*w,.891,z),(s*w,h-.108,z),(s*(w-.012),h-.025,z),
                 (s*(w-.055),h,z),(s*.708,h+.009,z),(s*.615,h+.029,z),(0,h+.041,z)]
            if prev:
                belt(prev,row,ref,[BLACK,GREY,SHADE,SAND,SAND,PEARL,SAND,SAND,SAND])
            if z in (zs[0],zs[-1]):
                m.face(row[1:]+[(0,y,z)],ref,SAND)
            prev=row
        # Body-coloured fender flares with a narrow black rubber lip.
        for c in AXLES:
            prev=None
            for j in range(-1,22):
                a=max(0,min(20,j))*pi/20
                def arch(r,dy,offset):
                    z=c+r*cos(a)
                    return (s*(width(z)+offset),Y+r*sin(a)+dy if j in range(21) else .315,z)
                row=[arch(.415,0.,-.054),arch(.415,.0,.019),arch(.43,.0,.037),
                     arch(.475,.0,.023),arch(.493,.0,-.013)]
                if prev:
                    belt(prev,row,(0,Y,c),[BLACK,BLACK,SHADE,SAND])
                prev=row
        # Lower bodyside mouldings and wagon running boards.
        for center,span in [(0,1.94),(-2.154,.405),(2.127,.42)]:
            x=width(center)
            box(s*(x-.006),.496,center,.049,.26,span,GREY,.018)
            box(s*(x+.021),.582,center,.01,.017,span-.02,STEEL)
            box(s*(x+.023),.607,center,.01,.009,span-.024,BLACK)
        box(s*.943,.282,-.019,.201,.081,1.935,BLACK,.031)
        box(s*1.043,.275,-.019,.016,.033,1.828,CHROME,.006)
        for f in (0,1,2):
            box(s*(.96+f*.028),.322,0,.008,.006,1.811,GREY)
        for q in (-.919,.125,1.063):
            lo=.345 if q<1 else .66
            strip([(s*(width(q)-.011),lo,q),(s*(width(q)+.003),.882,q),
                   (s*(width(q)-.005),top(q)-.058,q),(s*(width(q)-.055),top(q),q)],.005,BLACK)
        for q in (-.053,.886):
            box(s*width(q),1.008,q,.024,.059,.176,BLACK,.009)
            box(s*(width(q)+.018),1.009,q,.017,.019,.143,CHROME,.006)
        strip([(s*(width(z)-.004),top(z)-.077,z) for z in (-2.25,-1.48,-.83,.73,1.43,2.318)],.006,GOLD)
        strip([(s*.52,top(z)+.034,z) for z in (-2.25,-1.48,-.926)],.011,PEARL)
        # Squared, black truck mirrors.
        rod((s*.907,1.204,-.723),(s*1.086,1.271,-.74),.033,BLACK)
        box(s*1.078,1.301,-.735,.227,.17,.133,BLACK,.036)
        box(s*1.078,1.301,-.664,.18,.128,.013,STEEL,.006)

def cabin():
    profiles=[(-.982,.889,1.142),(-.936,.888,1.193),(-.418,.795,1.697),(-.35,.788,1.765),
              (-.239,.787,1.807),(.147,.792,1.818),(1.019,.8,1.823),
              (2.082,.815,1.814),(2.232,.831,1.762),(2.282,.835,1.69),
              (2.365,.889,1.205),(2.378,.89,1.152)]
    ref=(0,1.31,.61)
    prev=None
    for i,(z,w,y) in enumerate(profiles):
        row=[(u*w,y+.042*(1.-u*u),z) for u in [-1,-.956,-.913,-.89,-.52,0,.52,.89,.913,.956,1]]
        if prev:
            c=SKY if i==2 else GLASS
            belt(prev,row,ref,[SAND,BLACK,STEEL,c,c,c,c,STEEL,BLACK,SAND] if i in [2,10] else [SAND])
        prev=row
    def pane_point(s,z,h):
        return (s*(.919-(.112-.014*(z+.5))*h),1.148+.036*((z+1)/3.38)+h*.58,z)
    for s in (-1,1):
        edge=[(s*w,h,z) for z,w,h in profiles[:10]]
        # A continuous black frame behind separate side glazing and pilasters.
        m.face([(s*.895,1.10,-.936),(s*.895,1.10,2.364),
                (s*.891,1.205,2.365)]+edge[::-1],ref,SAND)
        for lo,hi,u,v in [(-.886,.075,-.366,.075),(.159,1.028,.159,1.028),
                          (1.159,2.296,1.159,2.202)]:
            pts=[pane_point(s,lo,.028),pane_point(s,hi,.028),pane_point(s,v,.914),pane_point(s,u,.914)]
            m.face(pts,ref,SKY if lo<0 else GLASS)
            strip(pts+[pts[0]],.016,BLACK)
            rod(pts[0],pts[1],.009,STEEL)
        for z in (.118,1.097):
            box(.857*s,1.44+.012*z,z,.041,.579,.064,BLACK,.006,(0,0,10*s))
        strip(edge[3:9],.015,PEARL)
        # Raised rails, three supports and satin crossbars.
        for z in [-.163,.89,2.013]:
            box(.68*s,1.858,z,.082,.117,.147,BLACK,.019)
        box(s*.68,1.915,.934,.064,.058,2.309,BLACK,.021)
        box(s*.699,1.941,.934,.021,.008,2.244,STEEL)
        for zz in [-.26,.388,.983,1.748]:
            box(s*.263,1.511,zz,.409,.206,.172,BLACK,.053)
    for z in (.057,1.821):
        box(0,1.927,z,1.41,.053,.079,GREY,.018)
    for u in range(-2,3):
        box(.215*u,1.861-.003*u*u,.972,.059,.019,2.064,SAND,.008)
    for x in [-.353,.352]:
        rod((x-.196,1.2,-.951),(x+.217,1.246,-.901),.012,BLACK)
    rod((.205,1.243,2.366),(-.34,1.315,2.357),.012,BLACK)

def grille():
    box(0,.828,-2.37,1.828,.375,.074,CHROME,.029)
    box(0,.834,-2.403,.958,.331,.039,BLACK,.015)
    for j in range(-5,6):
        box(j*.081,.832,-2.428,.035,.29,.022,STEEL,.007)
    box(0,.848,-2.44,.925,.022,.018,CHROME,.004)
    box(0,.834,-2.453,.138,.078,.028,BLACK,.012)
    box(0,.834,-2.47,.091,.034,.012,GOLD,.006)
    for s in [-1,1]:
        box(.695*s,.834,-2.405,.408,.328,.029,BLACK,.012)
        box(.65*s,.871,-2.425,.294,.151,.026,HEAD,.01)
        box(.65*s,.742,-2.424,.294,.066,.019,AMBER,.008)
        box(.851*s,.834,-2.424,.058,.244,.019,AMBER,.007)
        box(.933*s,.833,-2.294,.023,.165,.139,AMBER,.006)
        for j in range(5):
            box((.546+j*.055)*s,.875,-2.44,.006,.134,.007,EDGE)
    box(0,.506,-2.385,1.947,.206,.198,CHROME,.048)
    box(0,.577,-2.391,1.957,.081,.202,BLACK,.027)
    box(0,.365,-2.371,1.861,.159,.188,GREY,.039)
    box(0,.404,-2.475,.85,.11,.024,BLACK,.01)
    for s in [-1,1]:
        box(s*.697,.399,-2.461,.218,.088,.023,HEAD,.01)
        box(s*.497,.517,-2.48,.101,.215,.061,BLACK,.021)

def tailgate():
    box(0,.484,2.386,1.951,.248,.208,GREY,.053)
    box(0,.558,2.423,1.87,.054,.151,BLACK,.024)
    box(0,.481,2.484,1.762,.028,.02,CHROME,.007)
    box(0,.869,2.397,1.463,.513,.039,SHADE,.018)
    box(0,.868,2.413,1.438,.483,.041,SAND,.017)
    box(0,.887,2.432,.56,.235,.029,BLACK,.014)
    box(0,.885,2.448,.503,.164,.011,'F2E8C7',.005)
    m.text('MB637',(0,.885,2.455),.097,'162F40',.003)
    box(0,1.042,2.442,.23,.042,.028,BLACK,.009)
    box(0,1.791,2.261,.442,.049,.048,BLACK,.015)
    box(0,1.789,2.284,.39,.024,.011,RED,.004)
    for s in [-1,1]:
        box(s*.836,.875,2.38,.193,.576,.085,BLACK,.029)
        for j in range(5):
            c=[BRAKE,RED,RED,STEEL,AMBER][j]
            box(s*.836,.663+j*.106,2.423,.155,.097,.028,c,.008)
            box(s*.937,.663+j*.106,2.324,.023,.097,.146,SMOKE if j<3 else c,.007)
        box(s*.789,.388,2.49,.164,.045,.011,BRAKE,.004)
    m.cyl((-.719,.309,2.37),.048,.193,CHROME,16,rot=(90,0,0))
    m.cyl((-.719,.309,2.47),.041,.009,BLACK,16,rot=(90,0,0))

if __name__=='__main__':
    shell()
    cabin()
    grille()
    tailgate()
    for z in AXLES:
        for s in [-1,1]:tire(s,z)
    finish()
    print(m.save('suv'),'triangles')
