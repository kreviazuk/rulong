"""Rigged neighbours for the bay. Run with python3 tools/coast_study/make_residents.py."""
from math import cos, sin, pi, tau

import walkers as w
from mesh import Model, add, cross, transform, unit
from make_actors import Rig, OUT, faces, hands, wardrobe

shell, strap = wardrobe.shell, wardrobe.strap
IVORY, GOLD, LEATHER = 'FFF0CF', 'E8BC6B', '8F5333'
PETAL, LEAF, NAVY = 'CF5452', '3E7D68', '243956'
BLUE, DENIM = '2768A3', '34435B'


def hair_material(m,start):
    for i in range(start,len(m.verts)):
        m.verts[i]=m.verts[i][:9]+(faces.HAIR,0.)


def millinery(m):
    """Coiled straw brim, soft crown and a large side bow."""
    last = None
    for r, y, c in [(.095,1.611,'C39458'),(.205,1.59,'DFAF65'),(.217,1.59,'AE743D'),
                    (.219,1.596,'EECD8B'),(.202,1.598,'D8AE6A'),(.191,1.601,'EFC583'),
                    (.181,1.605,'E3B96F'),(.146,1.614,'F1CB86'),(.116,1.617,'EBBD74'),
                    (.115,1.622,'953837'),(.112,1.651,PETAL),(.111,1.655,'F68367'),
                    (.107,1.68,'E2B570'),(.094,1.698,'E7C483'),(.066,1.706,'F3D597')]:
        loop = []
        for i in range(44):
            a = i*tau/44
            rise = max(0., r-.116)*(.068*sin(3*a)+.13*sin(a))
            loop.append((r*cos(a),y+rise,-.033-1.06*r*sin(a)))
        if last:
            for i in range(44):
                m.quad(last[i-1],last[i],loop[i],loop[i-1],c)
        last=loop
    m.poly(last,'EACC8C')
    for side in w.both:
        m.ball((-.089+.031*side,1.642+.009*side,-.128-.024*side),
               (.044,.027,.014),PETAL,11,6,(0,37,14*side))
        m.box((-.09+.018*side,1.618,-.137-.015*side),
              (.022,.056,.006),'AB343F',(0,37,side*28))
        m.ball((.087*side,1.512,-.052),(.006,.011,.006),GOLD,8,5)
    m.ball((-.095,1.641,-.14),(.015,.018,.016),'EE7566',9,6)


def beret(m):
    last = None
    for y,shift,rx,rz,c in [(1.706,0,.094,.111,'192433'),(1.724,0,.104,.118,'263750'),
                            (1.737,-.009,.122,.133,'862E35'),(1.759,-.017,.131,.136,'AC3942'),
                            (1.784,-.021,.122,.124,'BE4950'),(1.805,-.016,.08,.079,'B84048'),
                            (1.811,-.013,.023,.023,'AC3942')]:
        loop=[]
        for i in range(28):
            a = i*tau/28
            loop.append((shift+rx*cos(a),y+rx*(.13*cos(a)+.024*sin(5*a)),-.044-rz*sin(a)))
        if last:
            for i in range(28):
                m.quad(last[i-1],last[i],loop[i],loop[i-1],c)
        last=loop
    m.poly(last,'A43539')
    m.beam((-.012,1.808,-.045),(-.018,1.829,-.04),.006,'862E35',8)
    # Loose curls emerge below the back of the beret.
    start=len(m.verts)
    for i in range(11):
        a = -.19+i*.352
        m.ball((.092*cos(a),1.626+.012*cos(3*i),-.042+.096*sin(a)),
               (.022,.054,.027),('865031','6B3D2A','744027')[i%3],9,6,(16,0,10*cos(a)))
    hair_material(m,start)


def jacket(m, courier):
    # A brushed cotton overshirt or a Breton jersey with continuous knitted bands.
    rows = [(.92,.188,.129,.002),(.93,.194,.135,.003),(.963,.192,.136,.003),
            (1.05,.177,.118,-.004),(1.118,.178,.12,-.007),(1.22,.19,.13,-.016),
            (1.32,.207,.137,-.021),(1.404,.21,.126,-.026),(1.46,.184,.11,-.025),
            (1.49,.138,.089,-.03),(1.513,.078,.069,-.032)]
    if courier:
        shell(rows,24,['1B4476','2E79AB']+[BLUE]*8,.886)
        strap([(0,1.507,-.111),(0,1.458,-.14),(0,1.321,-.162),(0,1.219,-.151),
               (0,1.05,-.126),(0,.96,-.139)],.016,.008,NAVY)
        for s in w.both:
            m.box((s*.062,1.471,-.131),(.065,.093,.017),'205181',(15,-s*12,-s*31),.008)
        for y,z in [(1.421,-.157),(1.33,-.168),(1.237,-.158),(1.142,-.139),(1.044,-.131)]:
            m.cyl((0,y,z),.005,.005,GOLD,8,rot=(90,0,0))
        m.box((-.087,1.316,-.15),(.099,.082,.014),'174D81',(0,16,0),.006)
        m.box((-.087,1.35,-.155),(.103,.022,.018),'509BC5',(0,16,0),.005)
        # Gold wing insignia.
        for i in range(3):
            m.box((-.087,1.317-i*.009,-.159),(.06-.012*i,.005,.005),GOLD,(0,16,0))
        strap([(-.18,1.001,.05),(-.04,1.15,.123),(.086,1.304,.119),
               (.148,1.439,.052),(.126,1.49,-.02),(.118,1.472,-.104),
               (.06,1.376,-.163),(.026,1.321,-.172),(-.025,1.235,-.163),
               (-.087,1.15,-.137),(-.153,1.064,-.099),
               (-.181,1.006,-.067)],.041,.012,LEATHER)
        m.box((-.183,.96,.031),(.09,.197,.23),'78402B',bevel=.018)
        m.box((-.219,.977,.029),(.037,.142,.238),'A9663F',bevel=.015)
        m.box((-.238,.94,.027),(.008,.03,.043),GOLD,bevel=.003)
    else:
        cuts=sorted({p[0] for p in rows}|{1.015+.026*i for i in range(16)})
        ring=[]
        for h in cuts:
            for a,b in zip(rows,rows[1:]):
                if a[0]<=h<=b[0]:
                    ring.append(w.tween(a,b,(h-a[0])/(b[0]-a[0])))
                    break
        colors=[NAVY if 1.015<=a[0]<1.405 and int((a[0]-1.015)/.026+.001)%2==0
                else IVORY for a in ring[:-1]]
        shell(ring,24,colors,.91)
        shell([(1.491,.119,.102,-.031),(1.514,.091,.088,-.032),
               (1.535,.074,.073,-.032)],20,['9D3037','C44841'])
        for s in w.both:
            m.box((s*.024,1.453,-.141),(.036,.106,.012),
                  'C44841' if s<0 else 'A83132',(13,0,s*26),.005)
        m.ball((0,1.497,-.134),(.027,.023,.023),'CE4F40',10,6)


def dress(m):
    # Full skirt with pleated hem, pale blouse, and a crossed linen pinafore.
    def pleats(a,y):
        d = max(0.,1.05-y)
        return 1+d*.088*cos(12*a),.009*d*sin(5*a)
    shell([(.528,.265,.234,-.026),(.542,.263,.234,-.025),(.563,.259,.226,-.024),
           (.574,.258,.224,-.023),(.731,.228,.194,-.007),(.91,.189,.137,.009),
           (1.028,.144,.112,0),(1.065,.137,.106,0)],48,
          ['204F46',IVORY,'D69756']+[LEAF]*4,drape=pleats)
    shell([(1.045,.135,.108,0),(1.21,.169,.127,-.023),(1.328,.171,.105,-.027),
           (1.391,.126,.075,-.025),(1.414,.053,.062,-.027)],18,IVORY)
    shell([(1.031,.146,.116,0),(1.075,.144,.117,0)],20,'C6834B')
    for s in w.both:
        strap([(s*.095,1.079,-.105),(s*.099,1.221,-.138),(s*.103,1.334,-.117),
               (s*.095,1.377,-.09),(s*.094,1.393,-.045),(s*.096,1.385,.02),
               (s*.102,1.332,.055),(s*.015,1.213,.116),(-s*.087,1.056,.101)],
              .037,.011,LEAF)
        path=[(s*.056,1.403,-.071),(s*.039,1.382,-.102),(s*.012,1.36,-.125)]
        strap(path,.015,.008,'F6CE88')
    m.box((0,1.158,-.139),(.219,.18,.024),LEAF,(-10,0,0),.008)
    for s in w.both:
        m.cyl((s*.096,1.225,-.165),.01,.006,GOLD,9,rot=(90,0,0))
    m.box((-.103,.908,-.112),(.118,.113,.016),'2A675B',(11,28,-6),.008)
    for i in range(5):
        a=i*tau/5
        m.ball((-.106+.017*cos(a),.909+.017*sin(a),-.127-.008*cos(a)),
               (.011,.011,.006),IVORY,7,4)
    m.ball((-.106,.909,-.131),.009,GOLD,8,4)


def grip(m,who,wrist,skin):
    """The stems go through the fist. Packages rest on four cupped fingers."""
    if who=='zoe':
        palm=(.154,1.152,-.265)
        m.beam(wrist,palm,.023,skin,10)
        m.ball(palm,(.027,.043,.029),skin,10,7)
        for j in range(4):
            h=1.129+.014*j
            p=(.167,h,-.274)
            q=(.141,h,-.303)
            r=(.12,h,-.293)
            m.beam(p,q,.008,skin,7)
            m.beam(q,r,.008,skin,7)
            m.ball(q,.008,skin,7,4)
            m.ball(r,.008,skin,7,4)
        m.beam((.15,1.181,-.26),(.112,1.171,-.286),.011,skin,8)
    else:
        center=(.142,1.077,-.255) if who=='theo' else (.16,1.116,-.217)
        m.beam(wrist,center,.026,skin,10)
        m.ball(center,(.053,.024,.043),skin,12,7)
        for i in range(4):
            x=center[0]+.018*(i-1.5)
            p=(x,center[1],center[2]-.014)
            q=(x-.01,p[1]+.006,-.33 if who=='theo' else -.25)
            r=(x-.016,q[1]+.041-.008*abs(i-1),q[2]-.004)
            m.beam(p,q,.009,skin,8)
            m.beam(q,r,.009,skin,8)
            m.ball(q,.009,skin,7,4)
            m.ball(r,.009,skin,7,4)
        m.beam(center,add(center,(.05,.046,.006)),.012,skin,8)


class Resident(Rig):
    def __init__(self,who):
        self.florist=who=='zoe'
        self.courier=who=='theo'
        super().__init__('walker_b' if self.florist else 'walker_a')
        self.name=who
        self.skin={'zoe':w.skin,'theo':w.tan,'finn':w.peach}[who]

    def switch(self,part):
        w.m=self.parts.setdefault(part,Model())
        return w.m

    def weights(self,key,p,palette):
        if self.florist and key=='Shell' and p[1]<.93:
            # The hem moves with both thighs, fading to the fixed waist.
            f=faces.factor((.93-p[1])/.405)
            amount=round(255*.63*f)
            right=round(amount*faces.factor(.5+p[0]/.285))
            return (0,palette.index('LLeg'),palette.index('RLeg'),0,
                    255-amount,amount-right,right,0)
        return super().weights(key,p,palette)

    def lower(self,s,label):
        x=s*(.068 if self.florist else .096)
        ankle=(x,self.ankle,0)
        knee=(x*.94,self.knee,0)
        if self.florist:
            color=self.skin
            rows=[((s*.069,.899,0),.082,.088),(knee,.051,.055),
                  ((x,.35,0),.049,.061),((x,.14,0),.03,.033),(ankle,.031,.034)]
        else:
            color=DENIM if self.courier else 'C0A57A'
            rows=[((x*.94,.932,0),.081,.093),((x,.853,0),.089,.106),
                  ((x,.71,0),.084,.101),((x,.563,0),.068,.077),(knee,.065,.074),
                  ((x,.43,0),.065,.077),((x,.32,0),.061,.069),((x,.16,0),.054,.058),
                  ((x,.128,0),.058,.061),(ankle,.056,.057)]
        self.switch(label+'Leg')
        w.loft(self.leg(label,rows),color,14)
        self.switch(label+'Knee')
        if self.florist:
            w.limb(ankle,knee,[(0,.036,.036),(.19,.035,.037),(.22,.037,.04)],IVORY)
            w.limb(ankle,knee,[(.176,.037,.039),(.20,.037,.04)],PETAL)
        else:
            w.limb(ankle,knee,[(0,.058,.06),(.092,.06,.062)],
                   '465C73' if self.courier else 'D4B888',14)
        self.switch(label+'Foot')
        wardrobe.shoe(x,0,.88 if self.florist else 1.,0,
                      {'zoe':'A95439','theo':'275585','finn':'A43C38'}[self.name],IVORY)

    def arm(self,s,label):
        if self.florist:
            shoulder=(s*.157,1.331,-.023)
            elbow=(.228,1.064,-.022) if s>0 else (-.237,1.064,.019)
            wrist=(.188,1.125,-.223) if s>0 else (-.258,.84,.001)
            size=.824
        else:
            shoulder=(s*.199,1.407,-.021)
            elbow=(.27,1.112,-.014) if s>0 else (-.29,1.115,.012)
            wrist=((.202,1.077,-.22) if self.courier else (.209,1.11,-.187)) if s>0 else (-.29,.852,.012)
            size=1.
        self.bone(label+'Arm','Root',shoulder)
        self.bone(label+'Elbow',label+'Arm',elbow)
        self.switch(label+'Arm')
        w.loft([(p,a*size,b*size) for p,a,b in [
            (shoulder,.057,.065),(w.tween(shoulder,elbow,.54),.056,.057),
            (elbow,.044,.045),(w.tween(elbow,wrist,.28),.049,.046),
            (w.tween(elbow,wrist,.58),.041,.038),(wrist,.028,.025)]],self.skin,12)
        cloth=BLUE if self.courier else IVORY
        w.limb(shoulder,elbow,[(f,a*size,b*size) for f,a,b in [
            (-.168,.034,.039),(-.074,.069,.073),(.045,.078,.081),(.241,.081,.086),
            (.458,.077,.084),(.589,.072,.078),(.638,.071,.077)]],cloth,14)
        if not self.courier and not self.florist:
            for f,r in [(.08,.081),(.24,.083),(.40,.081),(.56,.075)]:
                w.limb(shoulder,elbow,[(f,r,r+.007),(f+.076,r-.001,r+.006)],NAVY,14)
        else:
            w.limb(shoulder,elbow,[(.551,.075*size,.082*size),(.601,.074*size,.081*size)],
                   GOLD if self.florist else '75BCD6',14)
        m=self.switch(label+'Elbow')
        if s<0:
            hands.draw(wrist,add(wrist,(0,-.078*size,-.012)),self.skin,.04*size)
            w.limb(elbow,wrist,[(.82,.04*size,.04*size),(.905,.038*size,.038*size)],
                   GOLD if self.florist else LEATHER,12)
        else:
            grip(m,self.name,wrist,self.skin)
            draw,center,rotation={
                'zoe':(bouquet,(.135,1.15,-.28),(0,0,-6)),
                'theo':(parcel,(.129,1.19,-.252),(0,0,0)),
                'finn':(sketchbook,(.096,1.241,-.215),(10,-7,-9))
            }[self.name]
            item=Model()
            draw(item)
            move=transform(center,rotation)
            rotate=transform((0,0,0),rotation)
            offset=len(m.verts)
            m.verts.extend(move(v[:3])+rotate(v[3:6])+v[6:] for v in item.verts)
            m.indices.extend(offset+j for j in item.indices)

    def construct(self):
        m=self.switch('Shell')
        if self.florist:
            dress(m)
            w.torso([(1.364,.054,.062,-.024),(1.502,.045,.051,-.03)],self.skin,18)
        else:
            w.torso([(.813,.142,.09,0),(.866,.177,.123,0),(.959,.171,.115,0),
                     (.995,.16,.106,0)],DENIM if self.courier else 'C0A57A',16)
            jacket(m,self.courier)
            w.torso([(1.465,.068,.067,-.03),(1.543,.059,.058,-.038),
                     (1.586,.055,.061,-.038)],self.skin,16)
        m=self.switch('Head')
        if self.florist:
            faces.draw(1.55,.924,self.skin,'5A3026','bun')
            millinery(m)
        else:
            faces.draw(1.655,.998,self.skin,'231914' if self.courier else '6C3926','short')
            if self.courier:
                # Small brushed up curls, a high fade and a gold stud.
                start=len(m.verts)
                for i in range(8):
                    a=(i-3.5)*.023
                    m.ball((a,1.77-4*a*a,-.102),(.024,.033,.037),
                           ('291C19','37241E','30211E')[i%3],10,6,(-19,-25,21))
                hair_material(m,start)
                m.ball((-.096,1.616,-.055),.006,GOLD,8,5)
            else:
                beret(m)
        for s,label in [(-1,'L'),(1,'R')]:
            self.lower(s,label)
        for s,label in [(-1,'L'),(1,'R')]:
            self.arm(s,label)
        assert len(self.bones)==12
        self.write()


# Prop builders operate in local hand space. Only the elbow moves them.
def _ring(m, a, b, col, rev=False):
    n = len(a)
    for i in range(n):
        j = (i + 1) % n
        if rev:
            m.quad(a[i], a[j], b[j], b[i], col)
        else:
            m.quad(a[i], b[i], b[j], a[j], col)


def _fquad(m, x0, y0, x1, y1, z, col):
    m.quad((x0, y0, z), (x0, y1, z), (x1, y1, z), (x1, y0, z), col)


def _blade(m, b, ml, mr, tip, m1, m2, c1, c2):
    for p, q, r in ((b, m1, mr), (b, ml, m1), (m1, tip, mr), (m1, ml, tip)):
        m.tri(p, q, r, c1)
    for p, q, r in ((b, mr, m2), (b, m2, ml), (m2, mr, tip), (m2, tip, ml)):
        m.tri(p, q, r, c2)


def bouquet(m):
    n = 16
    def cone(y0, ys, yc, rx, rz, zc=0.0, wav=0.0):
        return [(rx*cos(2*pi*i/n), y0+ys*sin(2*pi*i/n)+yc*cos(2*pi*i/n)**2+wav*cos(10*pi*i/n), zc+rz*sin(2*pi*i/n)) for i in range(n)]
    kr = [cone(-0.045, 0, 0, 0.031, 0.027), cone(0.015, 0, 0, 0.023, 0.021),
          cone(0.115, 0.030, 0.008, 0.074, 0.056, 0.010), cone(0.195, 0.062, 0.012, 0.122, 0.082, 0.018)]
    wr = [cone(0.020, 0, 0, 0.021, 0.019), cone(0.115, 0.030, 0.008, 0.070, 0.052, 0.010),
          cone(0.195, 0.062, 0.012, 0.117, 0.078, 0.018), cone(0.214, 0.066, 0.014, 0.126, 0.085, 0.019, 0.006)]
    for i, c in enumerate(('C2976A', 'CC9F72', 'D3A77A')):
        _ring(m, kr[i], kr[i+1], c)
    for i in range(3):
        _ring(m, wr[i], wr[i+1], 'F8F4EB', True)
    # Place the bow just above Zoe's knuckles.
    _ring(m, cone(.048, 0, 0, .046, .037), cone(.065, 0, 0, .055, .044), 'F45B49')
    ribbon = len(m.verts)
    m.ball((0, 0.015, -0.026), (0.010, 0.009, 0.009), 'E54B3B', 8, 5)
    for sx in (-1, 1):
        lp = [(sx*(0.006+0.044*(0.5-0.5*cos(2*pi*i/8))), 0.015+0.020*sin(2*pi*i/8)+0.006*(1-cos(2*pi*i/8)),
               -0.026-0.016*(0.5-0.5*cos(2*pi*i/8))+0.005*sin(2*pi*i/8)) for i in range(8)]
        _ring(m, [(x, y, z-0.0065) for x, y, z in lp], [(x, y, z+0.0065) for x, y, z in lp], 'F45B49', sx < 0)
        inlp = [(sx*0.028+(x-sx*0.028)*0.92, 0.021+(y-0.021)*0.92, z) for x, y, z in lp]
        _ring(m, [(x, y, z-0.006) for x, y, z in inlp], [(x, y, z+0.006) for x, y, z in inlp], 'D44233', sx > 0)
        tl = [(sx*(0.005+0.011*k), 0.010-0.025*k, -0.027-0.004*k) for k in range(4)]
        for k in range(3):
            x0, y0, z0 = tl[k]; x1, y1, z1 = tl[k+1]; w = 0.0055 + 0.001*k
            m.quad((x1-w, y1, z1), (x0-w, y0, z0), (x0+w, y0, z0), (x1+w, y1, z1), 'F45B49')
            m.quad((x1-w, y1, z1+0.001), (x1+w, y1, z1+0.001), (x0+w, y0, z0+0.001), (x0-w, y0, z0+0.001), 'D44233')
    for i in range(ribbon, len(m.verts)):
        v = m.verts[i]
        m.verts[i] = add(v[:3], (0, .042, -.018)) + v[3:]
    flowers = [
        ((0.005, 0.256, 0.006), (0.0, 0.65, -0.76), 0.043, 'DC3B3E', 'B4222B', 'F2BC38'),
        ((0.072, 0.230, -0.002), (0.38, 0.58, -0.72), 0.040, 'F5BD2C', 'DE9318', '6A3D24'),
        ((-0.070, 0.234, 0.000), (-0.36, 0.60, -0.71), 0.039, 'F89E7E', 'E37456', 'F4CE4A'),
        ((-0.006, 0.188, -0.044), (-0.04, 0.42, -0.91), 0.041, 'FAF1DC', 'E8D7B2', 'E6A532'),
        ((0.086, 0.172, -0.022), (0.50, 0.38, -0.78), 0.034, 'F7AA8A', 'DF785A', 'F2C242'),
        ((-0.085, 0.174, -0.024), (-0.48, 0.40, -0.78), 0.035, 'C92D38', '991C26', 'F4BE38'),
        ((0.036, 0.146, -0.056), (0.22, 0.30, -0.93), 0.032, 'F6C63A', 'DA9618', '734122'),
    ]
    for idx, (p, aim, s, c1, c2, cc) in enumerate(flowers):
        ang = 2 * pi * idx / 7
        sb = (0.015*cos(ang), -0.105, 0.012*sin(ang))
        sw = (0.008*cos(ang), 0.012, 0.007*sin(ang))
        m.beam(sb, sw, 0.0042, '46783C', 5)
        m.beam(sw, (p[0], p[1]-0.015, p[2]+0.008), 0.0040, '3E6C35', 5)
        nm = unit(aim); u = unit(cross((0, 1, 0), nm)); v = cross(nm, u)
        pt = lambda ru, rv, rn: (p[0]+u[0]*ru+v[0]*rv+nm[0]*rn, p[1]+u[1]*ru+v[1]*rv+nm[1]*rn, p[2]+u[2]*ru+v[2]*rv+nm[2]*rn)
        m.ball(pt(0, 0, -0.22*s), (0.34*s, 0.28*s, 0.34*s), '3E6F36', 6, 3)
        m.ball(pt(0, 0, 0.14*s), (0.28*s, 0.28*s, 0.28*s), cc, 7, 4)
        for np, rad, lft, wid, col, off in ((7, 1.0, 0.26, 0.44, c1, 0.0), (5, 0.68, 0.46, 0.34, c2, 0.45)):
            for i in range(np):
                a = 2*pi*i/np + off; ca, sa = cos(a), sin(a)
                b = pt(0.16*s*ca, 0.16*s*sa, 0.02*s)
                ml = pt(s*(0.62*rad*ca+wid*sa), s*(0.62*rad*sa-wid*ca), s*(lft+0.08))
                mr = pt(s*(0.62*rad*ca-wid*sa), s*(0.62*rad*sa+wid*ca), s*(lft+0.08))
                _blade(m, b, ml, mr, pt(s*rad*ca, s*rad*sa, s*(lft+0.04)), pt(s*0.58*rad*ca, s*0.58*rad*sa, s*(lft-0.02)), pt(s*0.58*rad*ca, s*0.58*rad*sa, s*(lft-0.09)), col, c2)
    leaves = [
        ((0.068, 0.200, 0.024), (0.75, 0.55, -0.20), 0.072, 0.024, '458540'),
        ((-0.068, 0.204, 0.022), (-0.75, 0.55, -0.20), 0.072, 0.024, '3B7338'),
        ((0.036, 0.232, 0.036), (0.42, 0.85, 0.22), 0.068, 0.022, '529447'),
        ((-0.038, 0.232, 0.036), (-0.42, 0.85, 0.22), 0.068, 0.022, '458540'),
        ((0.082, 0.150, -0.008), (0.85, 0.18, -0.45), 0.062, 0.021, '3B7338'),
        ((-0.082, 0.152, -0.008), (-0.85, 0.18, -0.45), 0.062, 0.021, '529447'),
        ((0.045, 0.136, -0.044), (0.48, -0.15, -0.86), 0.056, 0.019, '458540'),
        ((-0.046, 0.140, -0.044), (-0.48, -0.12, -0.86), 0.056, 0.019, '3B7338'),
        ((0.000, 0.130, -0.052), (-0.05, -0.28, -0.95), 0.052, 0.018, '529447'),
    ]
    for b, d, ln, w, col in leaves:
        fd = unit(d); rt = unit(cross((0, 1, 0), fd)); up = cross(fd, rt)
        lp = lambda f, r, u: (b[0]+fd[0]*f+rt[0]*r+up[0]*u, b[1]+fd[1]*f+rt[1]*r+up[1]*u, b[2]+fd[2]*f+rt[2]*r+up[2]*u)
        _blade(m, b, lp(0.48*ln, -w, 0.14*ln), lp(0.48*ln, w, 0.14*ln), lp(ln, 0, 0.05*ln), lp(0.48*ln, 0, 0.11*ln), lp(0.48*ln, 0, 0.07*ln), col, '336330')


def parcel(m):
    m.box((0, 0, 0), (0.25, 0.18, 0.155), 'B98A5B', bevel=0.004)
    for sy, tc in ((1, 'CFA878'), (-1, 'C29A6C')):
        m.box((0, sy*0.0903, 0), (0.244, 0.001, 0.003), '7B5636')
        m.box((0, sy*0.0908, 0), (0.2516, 0.0012, 0.038), tc)
    for sx in (-1, 1):
        m.box((sx*0.1256, 0.068, 0), (0.0012, 0.046, 0.038), 'CFA878')
        m.box((sx*0.1256, -0.074, 0), (0.0012, 0.034, 0.038), 'C29A6C')
        m.box((sx*0.1253, 0.078, 0), (0.0008, 0.0022, 0.146), '855F3C')
        m.box((sx*0.1253, -0.078, 0), (0.0008, 0.0022, 0.146), '855F3C')
        m.box((sx*0.1253, 0, 0), (0.0008, 0.156, 0.0022), '855F3C')
    for sz in (-1, 1):
        m.box((0, 0.082, sz*0.0778), (0.242, 0.0018, 0.0008), '8A6340')
    yz = [(0, 0.0925, -0.076), (0, 0.0885, -0.080), (0, -0.0885, -0.080), (0, -0.0925, -0.076),
          (0, -0.0925, 0.076), (0, -0.0885, 0.080), (0, 0.0885, 0.080), (0, 0.0925, 0.076)]
    xz = [(0.1235, 0, -0.0805), (0.1275, 0, -0.0765), (0.1275, 0, 0.0765), (0.1235, 0, 0.0805),
          (-0.1235, 0, 0.0805), (-0.1275, 0, 0.0765), (-0.1275, 0, -0.0765), (-0.1235, 0, -0.0805)]
    for loop in (yz, xz):
        for i in range(8):
            m.beam(loop[i], loop[(i+1)%8], 0.0025, 'E3D0AA', 6)
    m.ball((0, 0, -0.081), (0.005, 0.005, 0.004), 'D4BE94', 6, 4)
    m.ball((0, 0.094, 0), (0.007, 0.005, 0.007), 'D4BE94', 7, 4)
    for sx in (-1, 1):
        bp = [(0, 0.094, 0), (sx*0.018, 0.104, -0.008), (sx*0.032, 0.100, 0.002), (sx*0.020, 0.094, 0.010), (0, 0.094, 0)]
        for i in range(4):
            m.beam(bp[i], bp[i+1], 0.0022, 'E3D0AA', 5)
        m.beam((0, 0.093, 0), (sx*0.022, 0.0925, -0.024), 0.0020, 'D4BE94', 5)
        m.beam((sx*0.022, 0.0925, -0.024), (sx*0.036, 0.0922, -0.040), 0.0019, 'D4BE94', 5)
    m.box((0.063, 0.044, -0.0782), (0.098, 0.060, 0.001), 'F7F0E0')
    _fquad(m, 0.018, 0.062, 0.108, 0.070, -0.0790, 'CF4C3C')
    for y, w in ((0.052, 0.064), (0.043, 0.076), (0.034, 0.058), (0.025, 0.046)):
        _fquad(m, 0.024, y, 0.024+w, y+0.0035, -0.0790, '4A4139')
    m.box((-0.092, 0.053, -0.0782), (0.036, 0.042, 0.001), 'FAF7EF')
    _fquad(m, -0.106, 0.036, -0.078, 0.070, -0.0790, '2F7D8A')
    m.tri((-0.106, 0.036, -0.0793), (-0.092, 0.056, -0.0793), (-0.078, 0.036, -0.0793), 'E2634F')
    _fquad(m, -0.088, 0.058, -0.081, 0.065, -0.0793, 'F2BE3B')
    for y in (0.044, 0.050, 0.056):
        _fquad(m, -0.084, y, -0.056, y+0.0018, -0.0796, '3D3935')
    m.box((-0.070, -0.051, -0.0782), (0.076, 0.030, 0.001), 'D95440')
    _fquad(m, -0.102, -0.058, -0.038, -0.044, -0.0790, 'F7EFE0')


def sketchbook(m):
    m.box((-0.002, 0, -0.0138), (0.252, 0.205, 0.0044), '2B6F6D', bevel=0.0012)
    m.box((-0.002, 0, 0.0138), (0.252, 0.205, 0.0044), '235C5A', bevel=0.0012)
    m.box((-0.001, 0, 0), (0.244, 0.197, 0.0232), 'F5ECD7', bevel=0.0005)
    for gz in (-0.0075, -0.0025, 0.0025, 0.0075):
        m.box((-0.001, 0, gz), (0.2448, 0.1978, 0.0007), 'DDD1B6')
    _fquad(m, 0.102, -0.101, 0.122, 0.101, -0.0163, '215856')
    sp = [(0.128+0.0128*cos(20*pi*k/70), -0.088+0.176*k/70, 0.019*sin(20*pi*k/70)) for k in range(71)]
    for k in range(70):
        m.beam(sp[k], sp[k+1], 0.0016, 'C7A05A', 5)
    for i in range(10):
        hy = -0.084 + 0.0176 * i
        _fquad(m, 0.113, hy-0.0025, 0.118, hy+0.0025, -0.0165, '163C3B')
    for x0, y0, x1, y1 in ((-0.110, 0.0805, 0.090, 0.084), (-0.110, -0.084, 0.090, -0.0805),
                           (-0.110, -0.0805, -0.1065, 0.0805), (0.0865, -0.0805, 0.090, 0.0805)):
        _fquad(m, x0, y0, x1, y1, -0.0165, 'EDE0C2')
    cx, sy = -0.010, 0.006
    for segs, r, z, col in ((14, 0.036, -0.0166, 'F2BA49'), (12, 0.022, -0.0168, 'E57C52')):
        for i in range(segs):
            a0, a1 = 2*pi*i/segs, 2*pi*(i+1)/segs
            m.tri((cx, sy, z), (cx+r*cos(a1), sy+r*sin(a1), z), (cx+r*cos(a0), sy+r*sin(a0), z), col)
    for i in range(9):
        a = pi*(0.08 + 0.84*i/8); ca, sa = cos(a), sin(a); r1 = 0.064 if i % 2 == 0 else 0.055
        p0 = (cx+0.042*ca+0.0025*sa, sy+0.042*sa-0.0025*ca, -0.0166)
        p1 = (cx+0.042*ca-0.0025*sa, sy+0.042*sa+0.0025*ca, -0.0166)
        p2 = (cx+r1*ca-0.0012*sa, sy+r1*sa+0.0012*ca, -0.0166)
        p3 = (cx+r1*ca+0.0012*sa, sy+r1*sa-0.0012*ca, -0.0166)
        m.quad(p0, p1, p2, p3, 'F4D27A')
    for y0, amp, ph, z, col in ((0.002, 0.012, 0.3, -0.0169, 'DDE8DF'), (-0.022, 0.013, 2.4, -0.0171, '1B4C54'),
                                (-0.048, 0.011, 4.5, -0.0173, '163640')):
        for i in range(16):
            t0, t1 = i/16.0, (i+1)/16.0; x0, x1 = -0.104+0.188*t0, -0.104+0.188*t1
            yt0, yt1 = y0+amp*sin(2.5*pi*t0+ph), y0+amp*sin(2.5*pi*t1+ph)
            m.quad((x0, -0.078, z), (x0, yt0, z), (x1, yt1, z), (x1, -0.078, z), col)
            if col == '1B4C54':
                m.quad((x0, yt0-0.0032, -0.0174), (x0, yt0, -0.0174), (x1, yt1, -0.0174), (x1, yt1-0.0032, -0.0174), 'EFE1C0')
    lp = [(-0.124, -0.0065)] + [(-0.1365-0.006*sin(pi*k/6), -0.006*cos(pi*k/6)) for k in range(7)] + [(-0.124, 0.0065)]
    for i in range(8):
        x0, z0 = lp[i]; x1, z1 = lp[i+1]
        m.quad((x0, -0.013, z0), (x1, -0.013, z1), (x1, 0.013, z1), (x0, 0.013, z0), 'C4814B')
        m.quad((x0+0.001, -0.013, z0*0.86), (x0+0.001, 0.013, z0*0.86), (x1+0.001, 0.013, z1*0.86), (x1+0.001, -0.013, z1*0.86), '9F6437')
    px = -0.1365
    m.beam((px, -0.068, 0), (px, 0.062, 0), 0.0042, 'E5A93B', 6)
    m.beam((px, 0.062, 0), (px, 0.075, 0), 0.0045, 'C9A86A', 8)
    m.ball((px, 0.080, 0), (0.0042, 0.0075, 0.0042), 'E28C84', 8, 4)
    r0 = [(px+0.0042*cos(pi*i/3), -0.068, 0.0042*sin(pi*i/3)) for i in range(6)]
    r1 = [(px+0.0014*cos(pi*i/3), -0.084, 0.0014*sin(pi*i/3)) for i in range(6)]
    _ring(m, r1, r0, 'E6C69C')
    for i in range(6):
        m.tri(r1[i], r1[(i+1)%6], (px, -0.092, 0), '2E3136')


if __name__=='__main__':
    OUT.mkdir(exist_ok=True,parents=True)
    for name in ('zoe','theo','finn'):
        Resident(name).construct()

