"""Maple Bay family room. Static furniture and three interchangeable props.
All placements are in house space. A model can be swapped at the origin.
"""
from collections import defaultdict
from math import cos, pi, radians, sin, sqrt, tau

import mesh
from mesh import Model, add, dot, mid, mul, sub, transform, unit

OAK, HONEY, EDGE, WALNUT = 'C78E58', 'DBA76F', 'B77F4F', '825233'
BRASS, GOLD = 'B1834C', 'E4BA76'
CREAM, LINEN, SEAM = 'EEE2CE', 'E5D6BD', 'C6B59C'
TEAL, CORAL, MUSTARD = '3E8987', 'D9734D', 'E7AF52'
RUG_TOP = .020
TABLE_TOP = .392


def finish(m, name):
    """Blend adjacent normals on upholstery and turned wood, keeping sharp edges."""
    groups = defaultdict(set)
    for v in m.verts:
        groups[tuple(round(a, 6) for a in v[:3])].add(v[3:6])
    remap, vertices, ids = [], [], {}
    for v in m.verts:
        pool = groups[tuple(round(a, 6) for a in v[:3])]
        normals = [n for n in pool if dot(v[3:6], n) > .70]
        key = v[:3] + unit(tuple(map(sum, zip(*normals)))) + v[6:]
        if key not in ids:
            ids[key] = len(vertices)
            vertices.append(key)
        remap.append(ids[key])
    m.indices = [remap[i] for i in m.indices]
    m.verts = vertices
    assert len(vertices) <= 65000
    return m.save(name)


def join(m, a, b, color):
    """Join two loops in -Z winding, progressing from bottom to top."""
    for i in range(len(a)):
        m.quad(a[i-1], a[i], b[i], b[i-1], color)


def lathe(m, origin, profile, sides=32, flutes=0):
    """(height, radius, incoming color) from the foot to the lip and back inside."""
    last = None
    for y, r, c in profile:
        loop = []
        for i in range(sides):
            a = i*tau/sides
            radius = r - (i % 2)*flutes
            loop.append(add(origin, (radius*cos(a), y, -radius*sin(a))))
        if last:
            join(m, last, loop, c)
        else:
            m.poly(loop[::-1], c)
        last = loop
    m.poly(last, profile[-1][-1])


def cushion(m, center, dims, color, trim, rot=(0, 0, 0), exponent=.33, motif=False):
    # Compressed superellipsoid with a welt on the outer shoulder. The decorative
    # cushion has a woven starburst integrated into the fabric surface.
    t = transform(center, rot)
    x, y, z = mul(dims, .5)
    n = 32 if motif else 24

    def power(f):
        return (1 if f > 0 else -1) * abs(f)**exponent if abs(f) > 1e-8 else 0

    def ring(b, swell=0, petals=0):
        loop = []
        for i in range(n):
            a = tau*i/n
            u = radians(b + petals*(i % 2))
            r = power(cos(u)) + swell
            loop.append(t((x*r*power(cos(a)), y*power(sin(u)), -z*r*power(sin(a)))))
        return loop

    low, high = t((0, -y, 0)), t((0, y, 0))
    last = ring(-80)
    for i in range(n):
        m.tri(low, last[i], last[i-1], color)
    for b in (-60, -40, -22, -7, 0, 7, 14, 17, 20, 29, 43, 62, 80):
        loop = ring(b, .009 if b == 17 else 0)
        join(m, last, loop, trim if b in (17, 20) else color)
        last = loop
        if motif and b == 29:
            break
    if motif:
        for b, offset, c in [(38, 0, TEAL), (46, 0, color), (51, 0, MUSTARD),
                             (58, 21, color), (67, 15, CORAL), (75, 9, color),
                             (83, 2, TEAL), (87, 0, color)]:
            loop = ring(b, petals=offset)
            join(m, last, loop, c)
            last = loop
        color = MUSTARD
    for i in range(n):
        m.tri(last[i-1], last[i], high, color)


def sofa(m):
    for x in (-1.17, 1.17):
        for z in (-3.09, -2.39):
            m.cyl((x, .081, z), .042, .16, WALNUT, 12, top=.065)
            m.cyl((x, .04, z), .046, .016, BRASS, 12)
    cushion(m, (0, .22, -2.75), (2.65, .205, .95), 'DBC9AF', SEAM, exponent=.26)
    cushion(m, (0, .565, -3.124), (2.61, .74, .232), LINEN, SEAM, exponent=.26)
    for side in (-1, 1):
        cushion(m, (1.224*side, .433, -2.741), (.252, .555, .997), LINEN, SEAM,
                exponent=.30)
        cushion(m, (.554*side, .407, -2.665), (1.104, .202, .837), CREAM, SEAM)
        cushion(m, (.553*side, .709, -2.964), (1.121, .28, .602), CREAM, SEAM,
                (77, side*1.2, 0), .41)
    cushion(m, (-.872, .713, -2.656), (.486, .219, .473), 'D9774C', 'F8B177',
            (69, 17, -12), .56)
    cushion(m, (.87, .735, -2.671), (.501, .225, .491), '458C86', '87BCAC',
            (67, -15, 12), .55)
    cushion(m, (.535, .648, -2.516), (.427, .18, .379), 'F8E6C7', 'A77743',
            (64, -8, -9), .57, motif=True)
    throw(m)


def throw(m):
    # A striped wool throw cascading from the left seat. Increase fold depth
    # towards the free edge, with individual tassels following the hem.
    profile = [(-2.71, .529), (-2.58, .528), (-2.43, .535), (-2.345, .53),
               (-2.282, .515), (-2.244, .493), (-2.217, .452), (-2.206, .397),
               (-2.201, .317), (-2.20, .263), (-2.196, .253), (-2.193, .233),
               (-2.192, .221), (-2.19, .206), (-2.186, .185), (-2.183, .159)]
    n = 28
    for k, (z, y) in enumerate(profile):
        row = []
        fall = min(1., max(0., (k-4)/3))
        for j in range(n+1):
            u = j/n
            x = -.99 + u*.525 + k*.01 + .012*sin(8*u + k*.32)
            ridge = .018*cos(29*u + k*.14) + .009*sin(48*u - k*.11) + .009*cos(u*9)
            row.append((x, y + (1-fall)*max(-.016,ridge) + .026*(u-.5)*fall,
                        z + fall*ridge))
        if k:
            for j in range(n):
                c = '69A29A' if j in (0, n-1) or k in (10, 13) else '386E72'
                if j in (2, n-3) or k in (11, 14):
                    c = 'E8D9B8'
                m.quad(last[j], row[j], row[j+1], last[j+1], c)
        last = row
    for i, p in enumerate(last):
        m.beam(p, add(p, (.008*sin(i), -.05+.008*cos(i*3), .005)), .005, 'E8D9B8', 4)


def rug(m):
    # Flatweave with a stepped border, alternating lozenges and a short fringe.
    def perimeter(d, y):
        loop = []
        for k in range(4):
            a = (k+.5)*pi/2
            cx = (1.85-d)*(1 if cos(a) > 0 else -1)
            cz = (-1.84+d)*(1 if sin(a) > 0 else -1)
            for j in range(5):
                b = (k+j/4)*pi/2
                loop.append((cx+.07*cos(b), y, cz-.49-.07*sin(b)))
        return loop
    last = perimeter(0, .002)
    for d, c in [(0, '9A927F'), (.017, 'DFD3BA'), (.031, '7A9F99'),
                 (.054, 'E8DDC3'), (.064, 'B68053'), (.085, 'DCCBA9'),
                 (.243, '91B4A9'), (.264, 'EEE2C7'), (.28, '628F8B'),
                 (.295, 'EFE4CD'), (.308, 'C99B63')]:
        loop = perimeter(d, RUG_TOP)
        join(m, last, loop, c)
        last = loop
    m.poly(last, 'E4D8BD')

    def diamond(x, z, rx, rz, c, y):
        m.quad((x+rx,y,z),(x,y,z-rz),(x-rx,y,z),(x,y,z+rz),c)

    for s in (-1, 1):
        for i in range(18):
            for x, z in [(s*(i-9)*.195, -.49+s*1.746), (s*1.756, -.49+s*(9-i)*.194)]:
                diamond(x,z,.072,.072,'F1E7D1',.021)
                diamond(x,z,.037,.037,'C88054' if i%2 else '538181',.022)
        for i in range(103):
            x, z = (i-51)*.035, -.49 + s*1.90
            end = z+s*(.056 + .009*cos(i*19))
            m.face([(x-.01,.012,z), (x-.014,.007,end), (x+.01,.007,end),
                    (x+.01,.012,z)], (0,-1,z), 'DDC8A6' if i%3 else 'EFDDBD')
    for j in range(-3, 4):
        for i in range(-3, 4):
            x, z = i*.43, -.49+j*.43
            diamond(x,z,.194,.194,'D4C5A5',.0206)
            diamond(x,z,.182,.182,'E4D8BD',.021)
            diamond(x,z,.041,.066,'C5C3A7',.0215)
            diamond(x,z,.018,.033,'F4E5C5',.022)


def lamp(m):
    x, z = -1.87, -2.50
    for i in range(3):
        a = (i+.19)*tau/3
        base = (x+.23*cos(a), .014, z+.23*sin(a))
        top = (x-.052*cos(a), 1.32, z-.052*sin(a))
        m.beam(base, top, .023, '976443', 12)
        m.beam(base, add(base, mul(sub(top, base), .055)), .0245, BRASS, 12)
        m.beam(top, (x, 1.365, z), .016, GOLD, 8)
    lathe(m, (x,0,z), [(1.009,.035,BRASS),(1.024,.046,GOLD),(1.07,.047,BRASS),
                       (1.078,.039,GOLD),(1.091,.039,BRASS)], 16)
    m.cyl((x,1.39,z),.027,.13,BRASS,16)
    m.ball((x,1.501,z),(.064,.081,.064),'FFF1C3',12,8)
    lathe(m, (x,0,z), [(1.314,.305,'FFF1C3'),(1.332,.304,'CCA56D'),
                       (1.36,.3,'F6D393'),(1.646,.206,'FFDF9F'),
                       (1.665,.201,'CCA56D'),(1.665,.192,'F4D296'),
                       (1.642,.196,'FFF1C3')], 80, flutes=.009)
    m.beam((x+.153,1.315,z),(x+.153,1.17,z),.002,BRASS,6)
    m.ball((x+.153,1.166,z),(.012,.021,.012),WALNUT,8,5)


def plant(m):
    base = (1.91,0,-2.54)
    lathe(m, base, [(0,.17,'976348'),(.029,.181,'B16A4F'),(.355,.226,'D9976F'),
                    (.372,.235,'B8704D'),(.417,.235,'DB9D78'),(.425,.225,'EDB58D'),
                    (.42,.205,'D29371'),(.371,.204,'995B40'),(.372,.202,'513926')], 36)
    for i in range(9):
        m.cyl(add(base,(0,.236+i*.012,0)),.211+i*.0017,.003,'E4B58D',36)
    # Broad banana leaves with curling tips, pleated planes and lighter midribs.
    greens = [('326448','4B7953'),('417856','60905B'),('588B54','78A25D'),
              ('3D7755','53895D'),('6F9E60','91AD63')]
    for i in range(16):
        a = i*2.399+.36
        out, across = (cos(a),0,sin(a)), (-sin(a),0,cos(a))
        h = .645 + .056*i + .075*cos(3*i)
        reach = .49-.014*i+.065*cos(i*7)
        root = add(add(base,(0,.361,0)),mul(out,.057+.012*sin(i)))
        start = add(add(base,(0,h,0)),mul(out,.145+.04*sin(i)))
        m.beam(root, start, .0075, '6D8842', 7)
        for k in range(10):
            u = k/9
            arch = u*(.21+.021*i) + (.16-.005*i)*sin(u*pi)
            v = add(add(start,mul(out,reach*u)),(0,arch,0))
            width = (.004 + (.095+.027*cos(i))*sin(u*pi)**.74)
            row = []
            for j in (-1,-.43,0,.43,1):
                curl = width*(.19*abs(j) - .29*j*j + .45*sin(i)*j)
                edge = .83 if abs(j)==1 and (i+j+k*3)%11 == 2 else 1
                p = add(add(v,mul(across,width*j*edge)),(0,curl,0))
                row.append(add(p,mul(out,.014*abs(j)*sin(16*u+i))))
            if k:
                dark, light = greens[i%len(greens)]
                for j in range(4):
                    pts = [last[j],last[j+1],row[j+1],row[j]]
                    m.poly(pts, dark if j<2 else light)
                    m.poly(pts[::-1], dark)
                lift = add(mul(out,-.001),(0,.001,0))
                a0, a1 = add(last[2],lift), add(v,lift)
                m.quad(a0,add(a0,mul(across,.0035)),
                       add(a1,mul(across,.0035)),a1,'A2B566')
            last = row


def table(m):
    base = (0,0,-.87)
    for i in range(3):
        a = i*tau/3+pi/2
        foot = (.409*cos(a),.037,-.87+.409*sin(a))
        under = (.29*cos(a),.331,-.87+.29*sin(a))
        m.beam(foot, under,.034,EDGE,14)
        m.beam(foot,add(foot,mul(sub(under,foot),.087)),.035,BRASS,14)
        m.beam(under,add(under,mul(sub(foot,under),.45)),.038,OAK,14)
    lathe(m,base,[(.282,.32,WALNUT),(.303,.346,EDGE),(.328,.353,OAK),
                  (.33,.52,EDGE),(.342,.559,OAK),(.352,.569,HONEY),
                  (.375,.57,OAK),(.387,.561,HONEY),(.391,.547,'D09C63')],56)
    # The end grain of the planks follows the circular edge.
    wood = ['D9A66E','D5A169','DAA972','D7A269','D09C63','DBA66E','D7A169']
    t = transform((0,TABLE_TOP,-.87), (0,-18,0))
    for i in range(84):
        a = pi*((i+.5)/84-.5)
        ends = []
        for j in (i,i+1):
            b = pi*(j/84-.5)
            x, z = .546*sin(b), .546*cos(b)
            ends += [t((x,0,-z)),t((x,0,z))]
        color = wood[min(6,int((sin(a)+1)*3.5))]
        m.poly([ends[j] for j in ([0,1,2] if i==83 else [0,1,3,2] if i else [0,3,2])],color)
    for i in range(42):
        x = .012+sin(i*5.01)*.495
        length = sqrt(.545**2-x*x)
        z = length*.51*cos(i*13.7)
        span = (.28+.1*sin(i))*length
        for k in range(9):
            u = k/8
            grain = x+.006*sin(5*u+i)+.003*sin(u*12+i)
            line = [t((grain+d*.0014*sin(pi*u), .0005, z+span*(2*u-1))) for d in (-1,1)]
            if k:
                if k == 1:
                    m.tri(last[0],*line,'E1AF78')
                elif k == 8:
                    m.tri(last[0],line[0],last[1],'E1AF78')
                else:
                    m.quad(last[0],line[0],line[1],last[1],'E1AF78' if i%2 else 'CB955E')
            last=line

    # Stoneware cup on a round cork coaster.
    p = (.347,TABLE_TOP,-.969)
    lathe(m,p,[(0,.082,'A86D43'),(.008,.086,'B77E54'),(.011,.081,'DBAF73'),
               (.012,.066,'EBC88A')],24)
    lathe(m,p,[(.012,.038,'296565'),(.021,.047,'4A8881'),(.059,.054,'71A89D'),
               (.119,.053,'629E97'),(.121,.052,'F3E9C8'),(.122,.047,'FFF3DE'),
               (.098,.047,'ADC8BA'),(.098,.046,'719995'),(.098,.044,'98C4C0')],24)
    for i in range(12):
        b = (i/11-.5)*pi
        v = add(p,(.048+.038*cos(b),.067+.038*sin(b),0))
        if i:
            m.beam(last,v,.0065,'609A95',7)
        last = v
    for y in (.034,.042):
        m.cyl(add(p,(0,y,0)),.052,.003,'EAE1C1',24)
    m.ball(add(p,(-.016,.0986,-.021)),(.018,.0008,.003),'D1E6DD',8,4)

    # Small bud vase with two sprigs. Keep the centre clear for the storybook.
    p = (-.318,TABLE_TOP,-1.149)
    lathe(m,p,[(0,.042,'AD7753'),(.017,.06,'CC976A'),(.069,.071,'E3B37D'),
               (.081,.068,'FAEACF'),(.117,.031,'F2E3C8'),(.142,.024,'F8EBD1'),
               (.144,.019,'DFC5A1'),(.138,.018,'876544')],24,flutes=.002)
    for i in range(3):
        c = add(p,(.066*cos(i*2.3), .237+.035*sin(i*2.4), .056*sin(i*2.3)))
        m.beam(add(p,(0,.134,0)),c,.0027,'778F52',6)
        for s in (-1,1):
            pos = add(mid((add(p,(0,.134,0)),c)),(.019*s,.006,0))
            m.ball(pos,(.024,.008,.011),'629267',7,4,rot=(0,12*i,29*s))
        for k in range(7):
            a = k*tau/7
            m.ball(add(c,(.016*cos(a),.012*sin(a),-.012*sin(a))),(.013,.013,.012),
                   'FFF6D6' if i else 'FFD27C',7,4)
        m.ball(add(c,(0,.008,.009)),.012,'E5A036',9,5)


def chest(m):
    x,z = 1.66,.88
    m.box((x,.077,z),(.74,.068,.53),EDGE,bevel=.013)
    for s in (-1,1):
        for h in (-1,1):
            m.box((x+s*.331,.048,z+h*.23),(.066,.056,.07),WALNUT,bevel=.011)
            m.box((x+s*.356,.256,z+h*.251),(.062,.36,.059),OAK,bevel=.012)
        for k in range(3):
            y = .147+.114*k
            m.box((x,y,z+s*.25),(.709,.114,.039),[HONEY,'D09C67','E0AF78'][k],
                  bevel=.006)
            if k<2:
                m.box((x+s*.357,y,z),(.042,.114,.455),OAK,bevel=.005)
            else:
                # The short ends have open hand holds.
                for d in (-1,1):
                    m.box((x+s*.357,y,z+d*.16),(.042,.114,.149),OAK,bevel=.006)
                m.box((x+s*.357,y-.034,z),(.042,.046,.185),OAK,bevel=.007)
                m.box((x+s*.357,y+.042,z),(.042,.03,.185),OAK,bevel=.007)
        m.box((x,.444,z+.256*s),(.78,.038,.058),'E4B581',bevel=.01)
        m.box((x+.361*s,.444,z),(.058,.038,.485),HONEY,bevel=.01)
        for h in (-1,1):
            for y in (.135,.39):
                m.ball((x+.355*s,y,z+.28*h),(.009,.009,.004),BRASS,8,4)
    # Painted rainbow and clouds on the front panel.
    for i,c in enumerate(['D17755','F3CC73','81AF98','598C91']):
        for j in range(18):
            pair = []
            for r in (.096-.018*i,.081-.018*i):
                for a in (pi*j/18,pi*(j+1)/18):
                    pair.append((x+r*cos(a),.208+r*sin(a),z+.271))
            m.quad(pair[0],pair[1],pair[3],pair[2],c)
    for s in (-1,1):
        for i in range(3):
            m.ball((x+.072*s+.023*(i-1),.21-.011*abs(i-1),z+.272),
                   (.026,.019,.004),'FFF1D6',10,5)
    for s in (-1,1):
        for i in range(3):
            cx, cy = x+s*(.143+.061*i), .242+.056*sin(2*i)
            m.quad((cx+.013,cy,z+.271),(cx,cy+.023,z+.271),
                   (cx-.013,cy,z+.271),(cx,cy-.023,z+.271),'FAE7BF')
    cushion(m,(x,.152,z),(.659,.099,.45),'8DB4A4',TEAL,exponent=.28)


def teddy(m, base, angle):
    t = transform(base,(0,angle,0))
    fur, dark, cream = 'C08751','A2653F','F4D3A4'
    def plush(p,r,c,rot=(0,0,0),n=12,k=7):
        m.ball(t(p),r,c,n,k,rot=(rot[0],angle+rot[1],rot[2]))

    plush((0,.159,0),(.125,.155,.10),fur,n=18,k=11)
    plush((0,.148,.058),(.085,.101,.052),cream)
    for s in (-1,1):
        plush((s*.104,.071,.083),(.066,.069,.117),dark,(-12,s*13,0))
        plush((s*.115,.085,.164),(.068,.078,.055),fur,(-12,s*13,0))
        plush((s*.124,.087,.207),(.043,.051,.014),cream,(-10,s*13,0))
        plush((s*.124,.076,.221),(.021,.019,.005),'D89774',n=8,k=4)
        for i in (-1,0,1):
            plush((s*.123+.018*i,.107-.007*abs(i),.22-.003*i*s),.007,'D89774',n=7,k=4)
        plush((s*.119,.191,.029),(.054,.104,.056),fur,(-30,0,s*21))
        plush((s*.143,.134,.082),(.038,.041,.023),cream)
        plush((s*.111,.422,.001),(.057,.061,.042),fur,(0,s*9,-s*25))
        plush((s*.113,.425,.032),(.035,.038,.016),dark,(0,s*9,-s*25))
        plush((s*.115,.425,.041),(.028,.03,.012),'E9AB82',(0,s*9,-s*25))
    plush((0,.342,.012),(.144,.129,.121),fur,n=20,k=12)
    plush((0,.309,.111),(.076,.054,.047),cream,n=14,k=8)
    plush((0,.329,.154),(.026,.017,.011),'49302A',n=10,k=6)
    m.beam(t((0,.324,.158)),t((0,.305,.158)),.0026,'6A4330',6)
    for s in (-1,1):
        for a,b in [((0,.305,.158),(.012,.298,.157)),((.012,.298,.157),(.022,.302,.155))]:
            m.beam(t((s*a[0],*a[1:])),t((s*b[0],*b[1:])),.0024,'6A4330',5)
        plush((s*.058,.359,.121),.013,'382624',n=9,k=5)
        plush((s*.058-.003,.363,.132),.0035,'FFF6D6',n=6,k=4)
        plush((s*.084,.321,.108),(.019,.009,.007),'D98769',n=8,k=5)
        plush((s*.04,.232,.105),(.048,.031,.02),'B33C36',(0,0,s*13))
        plush((s*.029,.197,.105),(.017,.043,.009),'DB5943',(0,0,s*27))
    plush((0,.231,.12),(.023,.024,.018),'E96248',n=9,k=6)


def car(m, base, angle, pitch):
    t = transform(base,(0,angle,pitch))
    def box(pos,dims,color,r):
        m.box(t(pos), dims, color, rot=(0,angle,pitch),bevel=r)

    box((0,.084,0),(.364,.08,.158),'BD4432',.019)
    box((-.022,.133,0),(.212,.107,.146),'DD633D',.028)
    box((-.023,.189,0),(.19,.023,.15),'FAD799',.009)
    box((.088,.149,0),(.009,.052,.12),'3C656D',.004)
    for s in (-1,1):
        box((-.029,.148,s*.074),(.147,.048,.008),'436469',.004)
        box((-.027,.15,s*.08),(.012,.053,.009),'EB9D63',.004)
        box((.002,.093,s*.081),(.123,.008,.005),'FAD799',.001)
        box((.18*s,.064,0),(.017,.021,.145),'E7B066',.006)
        box((.181,.094,.047*s),(.01,.023,.038),'FFE8A3',.004)
        for i in (-1,1):
            center = t((.116*i,.053,.086*s))
            m.cyl(center,.053,.037,'4C463D',18,rot=(90,angle,0))
            m.cyl(t((.116*i,.053,.105*s)),.037,.009,'EEC68A',16,rot=(90,angle,0))
            m.ball(t((.116*i,.053,.111*s)),(.018,.018,.007),WALNUT,9,5,(0,angle,0))


def blocks(m, base, angle, packed):
    t = transform(base,(0,angle,0))
    # A small bridge made of alphabet cubes, a lintel and a cedar roof.
    letters = [
        [(0,0,2,4),(2,4,4,0),(1,1.6,3,1.6)],
        [(0,0,0,4),(0,4,3,4),(3,4,4,3),(4,3,3,2),(3,2,0,2),
         (3,2,4,1),(4,1,3,0),(3,0,0,0)],
        [(4,3.5,3,4),(3,4,1,4),(1,4,0,3),(0,3,0,1),(0,1,1,0),(1,0,3,0),(3,0,4,.5)]]
    cubes = [(-.112,.055,0,0),(.112,.055,0,0),
             (-.06,.202,0,0) if packed else (.286,.055,.023,22)]
    for i,(x,y,z,delta) in enumerate(cubes):
        p = t((x,y,z))
        rot = (0,angle+delta,0)
        tr = transform(p,rot)
        c = [TEAL,MUSTARD,CORAL][i]
        m.box(p,(.11,.11,.11),c,rot,bevel=.008)
        m.box(tr((0,0,.055)),(.086,.086,.004),'FFE5AB',rot,bevel=.001)
        for a,b,d,e in letters[i]:
            start = tr(((a-2)*.012,(b-2)*.013,.057))
            end = tr(((d-2)*.012,(e-2)*.013,.057))
            m.beam(start,end,.005,c,6)
    m.box(t((0,.128,0)),(.333,.036,.111),'D69C5C',(0,angle,0),bevel=.006)
    x = .068 if packed else 0
    r = .057 if packed else .143
    front,back = [[t((x+a,.146+b,z)) for a,b in [(-r,0),(r,0),(0,.09)]]
                  for z in (.055,-.055)]
    m.poly(front,'D7573F')
    m.poly(back[::-1],'B84131')
    for j in range(3):
        m.quad(front[j],front[j-1],back[j-1],back[j],'B33E34' if j else 'CE4B3B')


def toys(packed):
    m = Model()
    if packed:
        teddy(m,(1.505,.201,.811),10)
        car(m,(1.806,.354,.981),-5,9)
        blocks(m,(1.82,.202,.77),8,True)
        # Partially concealed blocks support the car above the rim.
        for i in range(2):
            m.box((1.808,.24+.081*i,.984),(.305,.081,.121),
                  ['CD8657','80A492'][i],bevel=.008)
    else:
        teddy(m,(.083,RUG_TOP,.722),-16)
        car(m,(-.397,RUG_TOP,.936),-24,0)
        blocks(m,(.469,RUG_TOP,.902),-17,False)
    return finish(m,'toys_box' if packed else 'toys_floor')


def storybook():
    m = Model()
    origin = (-.038,TABLE_TOP+.001,-.782)
    rot = (0,10,0)
    t = transform(origin,rot)
    m.box(t((0,.005,0)),(.543,.01,.357),'C65B35',rot,bevel=.004)
    m.box(t((0,.006,.208)),(.022,.003,.066),'C65848',rot,bevel=.001)
    # Every illustration is mapped to the same camber as the paper.
    def page(x,z,layer=0):
        u = abs(x)/.26
        return t((x,.026+.014*(1-(1-u)**6)-.01*u+.00045*layer,z))

    for s in (-1,1):
        for i in range(26):
            x0,x1 = sorted([s*.01*i,s*.01*(i+1)])
            m.quad(page(x0,-.169),page(x0,.169),page(x1,.169),page(x1,-.169),'FFF2CF')
            for d in (-1,1):
                z = .169*d
                corners = [page(x0,z),page(x1,z)]
                for k,c in [(5,'E7C89C'),(8,'FBEDCA'),(12,'E4CB99'),
                            (15,'F5E6BF'),(19,'DEC699'),(24,'F8EAC3')]:
                    lower = [(x,y+(TABLE_TOP+.011-y)*k/24,zz)
                             for x,y,zz in (page(x0,z),page(x1,z))]
                    m.face([*corners,*lower[::-1]],origin,c)
                    corners = lower
            if i==25:
                x=s*.26
                m.face([t((x,.01,-.169)),t((x,.01,.169)),
                        page(x,.169),page(x,-.169)],origin,'E2C693')

    def shape(points,c,layer):
        m.face([page(x,z,layer) for x,z in points],(0,-2,-.782),c)

    def oval(x,z,w,h,c,layer):
        for k in range(20):
            p=[(x+w*cos(j*tau/20),z+h*sin(j*tau/20)) for j in (k,k+1)]
            shape([(x,z),*p],c,layer)

    for s in (-1,1):
        for i in range(22):
            x, end = s*(.023+.01*i),s*(.033+.01*i)
            shape([(x,-.151),(x,.145),(end,.145),(end,-.151)],
                  'A3D9D6' if s==-1 else 'FAD78D',1)
            for k,c in enumerate(('4DAFB7','25868D','236979')):
                a = .055+.034*k+.008*sin(.82*i+k*2)
                b = .055+.034*k+.008*sin(.82*(i+1)+k*2)
                shape([(x,a),(x,.145),(end,.145),(end,b)],c,2+k)
        for i in range(3):
            oval(s*(.056+.021*i),-.104-.01*(i%2),.023,.014,'FFF4D5',5)

    # A spouting humpback on the left, an ochre sail in the sunset on the right.
    navy, milk = '2C5571','FFF3D1'
    oval(-.13,.021,.075,.062,navy,6)
    shape([(-.218,-.03),(-.179,-.005),(-.155,.06),(-.207,.028)],navy,6)
    shape([(-.215,-.012),(-.239,-.049),(-.205,-.042),(-.201,-.01)],navy,6)
    shape([(-.209,-.003),(-.201,-.052),(-.176,-.06),(-.191,-.02)],navy,6)
    oval(-.116,.053,.054,.023,milk,7)
    oval(-.099,.007,.01,.01,milk,8)
    oval(-.096,.007,.006,.006,'192F48',9)
    oval(-.078,.026,.01,.005,'F19374',9)
    shape([(-.132,.018),(-.14,.068),(-.172,.086),(-.154,.021)],'417FA2',8)
    for k in range(3):
        oval(-.149+.024*k,-.059-.02*(k%2),.005,.014,'328BA9',6)
    oval(.176,-.088,.039,.039,'F48952',5)
    shape([(.055,.036),(.218,.036),(.193,.073),(.082,.073)],'B44535',6)
    shape([(.08,.043),(.192,.043),(.189,.051),(.087,.051)],milk,7)
    shape([(.134,-.105),(.14,-.105),(.14,.037),(.134,.037)],navy,7)
    shape([(.126,-.071),(.126,.025),(.054,.025)],milk,8)
    shape([(.148,-.059),(.212,.025),(.148,.025)],'F0643F',8)
    shape([(.14,-.105),(.17,-.093),(.14,-.08)],'E94B35',9)
    for s in (-1,1):
        for k in range(6):
            oval(s*(.056+.031*k),.11+.017*sin(k*2),.012,.0025,'9ACFC4',8)
    return finish(m,'story_open')


def build(out):
    mesh.out = out
    m = Model()
    for part in (rug, sofa, lamp, plant, table, chest):
        part(m)
    count = finish(m,'lounge') + toys(False) + toys(True) + storybook()
    assert count <= 55000
    return count
