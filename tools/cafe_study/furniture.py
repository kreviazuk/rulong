"""Small-scale French terrace furniture. Metres, Y up, +Z faces the street."""
import sys
from pathlib import Path
from math import sin, cos, radians, pi, sqrt

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / 'art'))
import mesh
from mesh import Model, transform, add, sub, mul, cross, unit, mid, dot

mesh.out = HERE
TAU = pi * 2
IRON, RIM, BRASS = '233C37', '3B554C', 'C79B55'
NUT, OAK, HONEY = '784025', 'AA6336', 'CC8954'
CREAM, SAGE, IVORY = 'ECE1BA', '96BB92', 'FFF3DB'


def save(model, name):
    count = model.save(name)
    span = [round(max(v)-min(v), 3) for v in list(zip(*model.verts))[:3]]
    print(name, count, 'triangles, bounds', *span)


def turn(m, x, z, profile, sides=12, phase=0):
    """Turn a painted profile of (y, radius, colour of band below)."""
    previous = None
    for y, r, c in profile:
        ring = [(x+r*cos(phase+TAU*i/sides), y, z-r*sin(phase+TAU*i/sides)) for i in range(sides)]
        if previous is None:
            m.poly(ring[::-1], c)
        else:
            for i in range(sides):
                m.quad(previous[i-1], previous[i], ring[i], ring[i-1], c)
        previous = ring
    m.poly(ring, c)


def tube(m, path, radius, color, sides=6):
    """Bent iron tubing without the overlapping caps of a chain of cylinders."""
    previous = None
    right = (0, 0, 1)
    for j, center in enumerate(path):
        axis = unit(sub(path[min(j+1, len(path)-1)], path[max(j-1, 0)]))
        if abs(dot(right, axis)) > .98:
            right = (1, 0, 0) if abs(axis[0]) < .95 else (0, 1, 0)
        norm = unit(cross(axis, right))
        right = cross(norm, axis)
        ring = [add(center, mul(add(mul(right,cos(TAU*i/sides)),
                                     mul(norm,sin(TAU*i/sides))), radius)) for i in range(sides)]
        if previous:
            for i in range(sides):
                m.quad(previous[i-1],previous[i],ring[i],ring[i-1],color)
        else:
            m.poly(ring[::-1], color)
        previous = ring
    m.poly(ring, color)


def chair(m, x, z, yaw):
    t = transform((x,0,z), (0,yaw,0))
    # Curved slats held in an enamel seat rim.
    turn(m,x,z,[(.418,.18,IRON),(.425,.206,IRON),(.451,.206,RIM),(.456,.195,BRASS)],16)
    for i in range(-3,4):
        w = sqrt(.198**2-(abs(i)*.054+.015)**2)*2
        m.box(t((0,.467,i*.054)),(w,.023,.051),[OAK,'BC7546',HONEY][i%3],(0,yaw,0))
    for s in [-1,1]:
        for f in [-1,1]:
            foot = t((s*.172,.012,f*.169))
            tube(m,[foot, t((s*.154,.092,f*.131)),t((s*.117,.27,f*.103)),
                    t((s*.127,.425,f*.127))],.015,IRON,5)
            m.cyl(foot,.022,.024,RIM,6)
        m.beam(t((s*.14,.19,-.115)),t((s*.14,.19,.115)),.009,RIM,5)
    # Arch bends back slightly above the shoulders.
    spine = [(-.13,.427,-.125),(-.18,.599,-.175),(-.182,.795,-.21)]
    arch = [(-.182*cos(k*pi/10), .795+.132*sin(k*pi/10), -.21-.048*sin(k*pi/10))
            for k in range(11)]
    tube(m,[t(p) for p in spine[:2]+arch+[(.18,.599,-.175),(.13,.427,-.125)]],.0175,IRON)
    # Bow-shaped wooden back rest with brass pins.
    prev = None
    for i in range(9):
        u = i/4-1
        cy,cz = .813-.034*u*u,-.232+.028*u*u
        row = [t((u*.19,cy+v,cz+w)) for v,w in [(-.043,.013),(-.043,-.013),(.043,-.013),(.043,.013)]]
        if prev:
            for j in range(4):
                m.face([prev[j-1],prev[j],row[j],row[j-1]],mid(prev+row),[OAK,NUT,NUT,HONEY][j])
        if i in [0,8]:
            m.face(row,t((0,.8,-.23)),NUT)
        prev=row
    for s in [-1,1]:
        m.ball(t((s*.145,.787,-.194)),.009,BRASS,5,3)
        tube(m,[t((s*.093,.455,-.148)),t((s*.074,.553,-.192)),
                t((s*.115,.681,-.203)),t((s*.098,.77,-.224))],.0085,RIM,5)


def tabletop(m):
    turn(m,0,0,[(.022,.11,IRON),(.044,.118,IRON),(.086,.067,RIM),
                (.118,.057,IRON),(.135,.064,BRASS),(.156,.055,IRON),
                (.206,.042,IRON),(.56,.035,RIM),(.595,.049,IRON),
                (.616,.048,BRASS),(.646,.055,IRON),(.689,.148,IRON)],12)
    for i in range(4):
        t=transform((0,0,0),(0,45+90*i,0))
        tube(m,[t((0,.12,.049)),t((0,.098,.12)),t((0,.048,.192)),
                t((0,.026,.224)),t((0,.019,.277))],.019,IRON)
        m.cyl(t((0,.012,.275)),.032,.024,RIM,7)
    turn(m,0,0,[(.678,.341,IRON),(.698,.368,NUT),(.705,.378,RIM),(.731,.378,IRON),(.736,.37,BRASS)],28)
    # Quarter sawn ash top. Cut each board to the circular perimeter.
    for i in range(-5,6):
        a,b=i*.0667-.0325,i*.0667+.0325
        outline=[]
        for s in [1,-1]:
            for k in range(4):
                z=a+(b-a)*(k/3 if s<0 else 1-k/3)
                outline.append((s*sqrt(.3668**2-z*z),.741,z))
        m.poly(outline,['BD7E50','BC7240','B97648','CB8650'][i%4])


def coffee(m,x,z,sign):
    turn(m,x,z,[(.742,.054,'C4B593'),(.749,.084,CREAM),(.755,.089,IVORY),(.758,.081,IVORY)],12)
    turn(m,x,z,[(.758,.03,CREAM),(.768,.036,CREAM),(.798,.051,IVORY),
                (.827,.054,IVORY),(.83,.048,CREAM),(.823,.045,'6F3C25')],12)
    tube(m,[(x+sign*(.047+.025*sin(k*pi/7)),.798+.019*cos(k*pi/7),z)
            for k in range(8)],.0053,IVORY,5)
    m.cyl((x,.824,z),.03,.001,'C48D5D',10)
    for s in [-1,1]:
        m.ball((x+.006*s,.825,z),(.009,.0015,.015),IVORY,6,3,(0,s*23,0))


def bouquet(m,x,z):
    turn(m,x,z,[(.742,.031,'6D9684'),(.75,.034,'9FC7AF'),(.8,.042,'9EC6B4'),(.836,.023,'A6D0BB'),
                (.843,.016,'7B9F8E'),(.868,.015,'B6DDCD'),(.876,.02,'C0DCCA')],9)
    for i in range(6):
        a=i*2.4
        center=(x+.048*cos(a),.938+i%3*.029,z+.05*sin(a))
        m.beam((x,.859,z),center,.0026,'728449',4)
        m.ball((x+.04*cos(a),.906+i%2*.014,z+.04*sin(a)),(.011,.027,.01),'578858',5,3,(0,-i*137,-48))
        for j in range(5):
            d=j*TAU/5
            p=add(center,(.012*cos(d),.009*sin(d),.008*sin(d)))
            m.ball(p,(.012,.009,.009),[IVORY,'EF9A75','EAAE63'][i%3],4,2)
        m.ball(add(center,(0,.006,.005)),.008,'C88736',5,3)


def bistro():
    m=Model()
    chair(m,-.691,.095,108)
    chair(m,.682,-.079,-76)
    tabletop(m)
    coffee(m,-.215,.057,-1)
    coffee(m,.211,-.012,1)
    bouquet(m,-.036,-.179)
    # A butter crescent on a blue stoneware plate.
    turn(m,.012,.173,[(.742,.067,'668A87'),(.753,.096,'86ABA3'),(.759,.098,'ADC5B1')],14)
    for i in range(-3,4):
        m.ball((.012+i*.018,.773,.154+i*i*.004),
               (.017,.024-.004*abs(i),.034-.006*abs(i)),
               ['CF7D33','E7A452','D88232'][i%3],7,4,(0,-i*13,0))
    save(m,'bistro')


def lamp():
    m=Model()
    # Bell foot, raised ribs, tapered shaft, collars and hexagonal lantern.
    turn(m,0,0,[(0,.19,IRON),(.039,.19,IRON),(.055,.167,RIM),(.081,.167,IRON),
                (.106,.133,RIM),(.116,.131,BRASS),(.146,.12,RIM),(.185,.106,IRON),
                (.397,.088,IRON),(.445,.074,RIM),(.462,.087,IRON),(.477,.087,BRASS),
                (.508,.071,RIM),(.562,.052,IRON),(1.925,.038,IRON),(1.932,.05,BRASS),
                (1.977,.054,RIM),(2.017,.039,IRON),(2.112,.049,IRON),
                (2.181,.082,RIM),(2.196,.084,BRASS),(2.211,.091,IRON)],16)
    for i in range(12):
        a=i*TAU/12
        m.beam((.102*cos(a),.173,.102*sin(a)),(.082*cos(a),.403,.082*sin(a)),.008,RIM,5)
    for i in range(4):
        a=i*pi*.5+pi*.25
        m.cyl((.157*cos(a),.052,.157*sin(a)),.015,.02,'7D7658',6)
    turn(m,0,0,[(2.2,.084,IRON),(2.235,.138,RIM),(2.263,.181,IRON),
                (2.281,.186,BRASS),(2.298,.177,IRON)],12)
    glow=['EAD6A7','FFE7AD','F5D491','FFE8AF','EDD5A9','FFF1CD']
    for i in range(6):
        a,b=i*pi/3,(i+1)*pi/3
        def at(t,h,r):return (r*cos(t),h,-r*sin(t))
        def panel(y,r):return at(a,y,r),at(b,y,r)
        lo,hi=panel(2.29,.155),panel(2.725,.226)
        m.quad(lo[0],lo[1],hi[1],hi[0],glow[i])
        m.beam(at(a,2.28,.16),at(a,2.735,.232),.015,IRON,6)
        m.beam(at(a,2.316,.166),at(b,2.316,.166),.009,RIM,5)
        m.beam(at(a,2.66,.222),at(b,2.66,.222),.009,BRASS,5)
        # Filigree arch and radiating stays.
        points=[]
        for k in range(11):
            h=.525+.33*sin(k*pi/10)
            t=(1.-cos(k*pi/10))*.5
            y,r=2.29+h*.435,.161+h*.071
            p,q=panel(y,r)
            points.append(add(mul(p,1-t),mul(q,t)))
        tube(m,points,.006,IRON,4)
        m.beam(at(a,2.12,.037),at(a,2.254,.165),.011,IRON,6)
    turn(m,0,0,[(2.717,.238,RIM),(2.733,.25,IRON),(2.746,.257,BRASS),(2.768,.274,IRON),
                (2.79,.236,RIM),(2.846,.142,IRON),(2.934,.063,RIM),(2.952,.058,BRASS),
                (2.974,.051,IRON)],12)
    for i in range(6):
        a=i*pi/3
        tube(m,[(r*cos(a),h,r*sin(a)) for r,h in [(.25,2.773),(.142,2.851),(.062,2.935)]],.006,'638071',5)
    m.ball((0,3.016,0),(.054,.066,.054),BRASS,12,7)
    m.cyl((0,3.106,0),.026,.103,IRON,10,0)
    save(m,'lamp')


def menu():
    m=Model()
    a=-12.5
    for sign in [-1,1]:
        yaw=0 if sign==1 else 180
        t=transform((0,.526,.138*sign),(a,yaw,0))
        def slat(x,y,z,w,h,d,color,bevel=0):
            m.box(t((x,y,z)),(w,h,d),color,(a,yaw,0),bevel)
        slat(0,.045,0,.52,.829,.035,'203732',.006)
        for side in [-1,1]:
            slat(.279*side,0,.003,.055,1.066,.051,'A56037',.006)
            slat(.252*side,.047,.025,.009,.767,.014,'D6A26A')
            slat(0,.05+.433*side,.002,.51,.07,.054,'AF6A3C',.006)
            slat(0,.05+.397*side,.029,.514,.012,.016,'DEA66B')
            for y in [.483,-.385]:
                m.ball(t((side*.28,y,.029)),.012,BRASS,6,3)
        slat(0,-.385,.054,.565,.022,.096,NUT,.003)
        slat(.122,-.363,.075,.082,.012,.012,IVORY)
        # Flat chalk curves. The points are on one plane with double-sided strips.
        def chalk(points,ink=IVORY,width=.004,lift=.019):
            for u,v in zip(points,points[1:]):
                dx,dy=v[0]-u[0],v[1]-u[1]
                size=width/max(.00001,sqrt(dx*dx+dy*dy))
                def offset(p,k):
                    return t((p[0]-dy*size*k,p[1]+dx*size*k,lift))
                m.quad(offset(u,-1),offset(v,-1),offset(v,1),offset(u,1),ink)
        def oval(x,y,w,h,col=CREAM):
            chalk([(x+w*cos(j*TAU/28),y+h*sin(j*TAU/28)) for j in range(29)],col,.0036)
        # Hand-painted serif capitals with floral ornaments.
        letters=[
            [[(0,0),(0,1),(.4,.3),(.8,1),(.8,0)], [(-.13,0),(.12,0)],[(.66,0),(.93,0)]],
            [[(.7,.81),(.7,1),(0,1),(0,0),(.69,0),(.69,.18)],[(0,.52),(.52,.52)]],
            [[(0,0),(0,1),(.72,0),(.72,1)], [(-.11,0),(.13,0)],[(.59,1),(.84,1)]],
            [[(0,1),(0,.22),(.09,.06),(.24,0),(.52,0),(.69,.12),(.72,.3),(.72,1)],
             [(-.1,1),(.12,1)],[(.6,1),(.85,1)]]]
        for i,glyph in enumerate(letters):
            for stroke in glyph:
                chalk([(-.159+i*.085+.071*x,.281+y*.094) for x,y in stroke],IVORY,.005)
        for s in [-1,1]:
            chalk([(s*.154,.232),(s*.192,.285),(s*.203,.347)],SAGE)
            for k in range(3):
                y=.266+k*.029
                x=(.177+.011*k)*s
                chalk([(x,y),(x+.029*s,y+.012)],SAGE,.008)
            chalk([(s*.19,.245),(s*.035,.245)],BRASS,.0028)
        chalk([(0,.235),(.01,.245),(0,.255),(-.01,.245),(0,.235)],CREAM)
        # Milk foam rosette, espresso cup, saucer and wisps of steam.
        oval(-.015,.100,.103,.02)
        chalk([(-.118,.099),(-.108,.047),(-.083,.008),(-.052,-.009),(.036,-.009),(.068,.011),(.086,.067),(.089,.1)],IVORY,.006)
        chalk([(.089,.076),(.133,.091),(.151,.065),(.138,.034),(.096,.021),(.063,.023)],CREAM,.0065)
        chalk([(-.159,-.01),(-.103,-.032),(.09,-.032),(.153,-.01)],IVORY,.004)
        for j in range(-1,2):
            chalk([(-.013+j*.049+.013*sin(k*.67),.133+k*.0075)
                   for k in range(12-abs(j)*3)],CREAM,.0038)
        for j in range(4):
            y=-.09-j*.063
            x=-.16
            for i in range(3+j%2):
                w=[.056,.081,.04,.061][(i+j)%4]
                chalk([(x,y),(x+w*.61,y+.002),(x+w,y-.001)],IVORY,.005)
                x+=w+.013
            chalk([(.146,y),(.183,y+.002)],CREAM,.006)
            chalk([(-.188,y-.007),(-.18,y+.005),(-.189,y+.008)],SAGE,.006)
        for side in [-1,1]:
            chalk([(side*.079,-.312),(side*.127,-.306),(side*.162,-.309)],BRASS,.003)
    for x in [-.29,.29]:
        m.beam((x,.426,-.155),(x,.412,.151),.009,BRASS,6)
        m.beam((x,.997,-.034),(x,.997,.034),.012,IRON,6)
    m.beam((-.294,1.035,0),(.294,1.035,0),.021,BRASS)
    save(m,'menu')


if __name__=='__main__':
    bistro()
    menu()
    lamp()
