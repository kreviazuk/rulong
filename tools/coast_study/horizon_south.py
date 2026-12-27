"""Southern strait beyond the playable quay, in world metres. Y up, sea at -0.84."""
from math import cos, radians, sin, tau
from random import Random

# The two headlands taper down into the strait. Each station describes
# X, shore Z, ridge Z, ridge height, and the height of the lower terrace.
WEST = [
    (-213, 153, 184,  6, 1), (-205, 142, 179, 12, 3),
    (-197, 141, 184, 17, 4), (-186, 152, 187, 11, 2),
    (-176, 154, 174, 10, 2), (-166, 142, 166, 16, 5),
    (-159, 136, 165, 18, 7), (-153, 143, 169, 14, 4),
    (-144, 155, 171, 10, 4), (-137, 160, 168,  6, 2),
    (-132, 168, 177,  3, 1), (-129, 178, 189,  1, .5),
]
EAST = [
    (-19, 178, 190, 2, 1), (-13, 170, 185,  7, 2),
    ( -4, 169, 184, 10, 1), (  5, 169, 186, 12, 2),
    ( 14, 169, 192, 13, 3), ( 20, 150, 184,  9, 2),
    ( 27, 138, 174, 12, 3), ( 38, 132, 169, 16, 6),
    ( 47, 125, 174, 19, 8), ( 57, 131, 178, 16, 6),
    ( 67, 144, 182, 13, 4), ( 77, 151, 185, 10, 2),
    ( 87, 155, 189,  8, 2), ( 97, 155, 190,  7, 2),
    (112, 154, 189,  9, 2), (123, 149, 184, 10, 2),
    (132, 144, 188, 12, 3), (143, 139, 192, 17, 4),
    (155, 133, 185, 15, 5), (166, 143, 184,  8, 3),
    (175, 151, 186,  4, 1),
]
ROTORS = [(38, 29, 167.4), (57, 31, 176.4), (77, 24, 183.4)]
WARM, GOLD, BEACON = 'ffe7a6', 'ffcd73', 'ff6045'
RED, RUST, SALMON = 'cd5140', '933e37', 'ee7750'
LEAVES = ('41746a', '486d56', '35665b', '67936a', '77995b', '517f5d')


def rotor(m):
    """One shared, three-bladed rotor. Drive around local Z in the scene."""
    for i in range(3):
        angle = i * tau / 3
        def point(x, y, z):
            return (x*cos(angle) - y*sin(angle), x*sin(angle) + y*cos(angle), z)
        # Broad root and swept tip with a short vermilion warning stripe.
        bands = [(-.21, .21, .12), (-.63, .42, 2.1), (-.21, .28, 6.3), (.02, .27, 7.6)]
        for j, ((a, b, y), (c, d, h)) in enumerate(zip(bands, bands[1:])):
            m.quad(point(a,y,0), point(c,h,0), point(d,h,0), point(b,y,0),
                   SALMON if j == 2 else 'fff9df')
    m.ball((0,0,-.13), (.75,.75,.6), 'fff1ca', 8, 4)


def _bridge(m):
    # A slight skew separates the two sets of cables in the view from the wheel.
    angle = radians(7)
    def point(u, y, v):
        return (-75 + u*cos(angle) - v*sin(angle), y, 176 + u*sin(angle) + v*cos(angle))
    def box(u, y, v, w, h, d, color):
        m.box(point(u,y,v), (w,h,d), color, (0,-7,0))
    def cable(a, b, radius, color):
        m.beam(point(*a), point(*b), radius, color, 5)

    box(0,8.45,0,165,1.28,7.6,'485963')
    for v in (-3.83, 3.83):
        box(0,8.95,v,165,.78,.44,RED)
        box(0,9.4,v,165,.16,.52,'ffd795')
    for side in (-1, 1):
        x = 36*side
        box(x,.08,0,6.8,3.3,12.6,'687d84')
        box(x,1.75,0,6.3,.65,12.2,'d7cfb4')
        for v in (-4.35, 4.35):
            box(x,7,v,2.65,11,2.4,RUST)
            box(x,20.2,v,2.08,20,2.1,RED)
            box(x,30,v,2.65,.8,2.55,SALMON)
            box(x,30.68,v,1.96,.66,1.96,RUST)
            m.ball(point(x,31.22,v),.41,BEACON,6,3)
            box(x,16.36,v,2.45,.4,2.4,SALMON)
            box(x,25.42,v,2.45,.4,2.4,SALMON)
        for y in (6.9,16.4,25.5,29.24):
            box(x,y,0,1.88,1,8.75,RED)
        for v in (-3.63,3.63):
            cable((x,25.8,v), (x,29,-v), .27, RUST)
        for u in (50,62,74):
            box(u*side,3.3,0,1.75,9.5,6.4,'8c9190')
            box(u*side,7.35,0,2.36,.95,7.75,'b9b8ab')
            box(u*side,-.24,0,3.15,1.96,7.85,'637782')
        box(69*side,9.1,0,5.5,3.5,9.8,'ac9c84')

    for v in (-4.35,4.35):
        for u0,u1,n in ((-69,-36,9),(-36,36,22),(36,69,9)):
            for i in range(n+1):
                t = i/n
                u = u0+(u1-u0)*t
                if u0 == -36:
                    y = 13.1 + 16.9*(2*t-1)**2
                else:
                    d = t if u0 < 0 else 1-t
                    y = 10.6 + 19.4*d*(.36 + .64*d)
                if i:
                    cable(prev, (u,y,v), .25, RED)
                prev = (u,y,v)
                if 0 < i < n:
                    cable((u,9.22,v*.89), (u,y,v), .105, RUST)
                    if i%2 or v < 0:
                        m.ball(point(u,y,v),.32,GOLD,5,2)
    for i in range(-19,20):
        box(i*4,9.65,-3.87,.59,.44,.42,WARM)


def _terrace(stations, x, t):
    """Height between the lower ledge (0) and the wooded crest (1)."""
    for a,b in zip(stations, stations[1:]):
        if a[0] <= x <= b[0]:
            f = (x-a[0])/(b[0]-a[0])
            z,peak,high,low = [p + (q-p)*f for p,q in zip(a[1:],b[1:])]
            return (x, low+(high-low)*t, z+5+(peak-z-5)*t)
    raise ValueError(x)


def _headland(m, stations, rng):
    # Irregular terraces, always running below the water at the perimeter.
    rows = []
    for x,z,peak,high,low in stations:
        rows.append([(x,-3,z-3), (x,-.18,z), (x,low*.88,z+3.7),
                     (x,low,z+5), (x,high,peak), (x,high*.53,peak+13),
                     (x,-3,min(226,peak+31))])
    palette = [('786e64','82776c'), ('ad9476','bba888','b1a38e'), ('9ba95c','97a567'),
               ('709466','668d63','809956'), ('467662','60836a'), ('45715a','396451')]
    for a,b in zip(rows,rows[1:]):
        for j,colors in enumerate(palette):
            m.tri(a[j],a[j+1],b[j],rng.choice(colors))
            m.tri(b[j],a[j+1],b[j+1],rng.choice(colors))
    for row,sign in [(rows[0],1),(rows[-1],-1)]:
        center = (row[0][0]+sign,-5,row[2][2])
        for j in range(1,len(row)-1):
            m.face([row[0],row[j],row[j+1]],center,'607e64')

    for x,z,peak,high,low in stations[1:-1]:
        for _ in range(rng.randrange(1,4)):
            rx,rz = x+rng.uniform(-3,3),z+rng.uniform(-3,2)
            # Keep the last section of the avenue clear of shoreline boulders.
            if -14 < rx < 18:
                rz = max(171,rz)
            m.ball((rx,-.85,rz),
                   (rng.uniform(1.6,3.3),rng.uniform(.9,2.1),rng.uniform(1.4,2.6)),
                   rng.choice(('9b9480','81796f','8c846b')),5,3)
    for t in (.47,.91):
        x = stations[0][0]+4
        while x < stations[-1][0]-3:
            _,y,z = _terrace(stations,x,t+rng.uniform(-.085,.085))
            radius = rng.uniform(2.4,4.7)
            m.ball((x,y+.48,z),(radius,radius*.88,radius*1.1),rng.choice(LEAVES),6,3)
            if rng.random()<.46:
                height = rng.uniform(5.4,9.6)
                m.cyl((x,y+height*.32,z+1),radius*.58,height,rng.choice(LEAVES[:3]),6,top=0)
            x += rng.uniform(2.6,5.2)


def _village(m, stations, xs, t, rng):
    for x in xs:
        _,y,z = _terrace(stations,x,t)
        w = rng.uniform(4.2,6.4)
        top = y+rng.choice((3.6,4.5,6.3,7.6))
        roof = rng.choice(('a85442','b2603c','486675','417476','994438'))
        wall = rng.choice(('edbb7c','ffdeb0','e2d4b9','eeb095','a9c6bf'))
        m.box((x,(top+y-2)*.5,z),(w,top-y+2,4.6),wall)
        for s in (-1,1):
            m.box((x+s*w*.25,top+.8,z), (w*.61+.23,.37,5.25),
                  roof, (0,0,-s*30))
            front = z+2.3*s
            m.face([(x-w*.5,top,front),(x+w*.5,top,front),(x,top+w*.29,front)],
                   (x,top,z),wall)
        if rng.random()<.65:
            m.box((x+w*.27,top+1.23,z+.83),(.82,2.1,.78),'946953')
        for level in range(2 if top-y>6 else 1):
            for col in (-1,1):
                mid = x+col*w*.23
                base = top-2.35-2.6*level
                m.quad((mid-.62,base,z-2.39),(mid-.62,base+1.45,z-2.39),
                       (mid+.62,base+1.45,z-2.39),(mid+.62,base,z-2.39),
                       rng.choice(('37647b','42696c',WARM,GOLD)))


def build(m):
    rng = Random(88318)
    _bridge(m)
    _headland(m, WEST, rng)
    _headland(m, EAST, rng)
    _village(m, WEST, [-198,-190,-182,-174], .10, rng)
    _village(m, WEST, [-193,-185,-177,-167], .54, rng)
    _village(m, EAST, [23,31,59,67,76,83,91,99,107,115,123,131,140,149,158,166], .07, rng)
    _village(m, EAST, [74,82,101,109,117,125,133,145,153], .64, rng)

    # White turbine towers over the headland. Nacelles meet the moving hubs.
    for x,y,z in ROTORS:
        m.cyl((x,y*.5,z+1.6),1.16,y,'fbf3da',9,top=.53)
        m.box((x,y,z+1.73),(1.67,1.23,3.33),'fff9eb')
        m.box((x,y+.81,z+2.47),(.48,.45,.53),BEACON)

    # Timber finger piers and a pair of small fishing boats in the sheltered inlet.
    for x in (85,105):
        m.box((x,.63,149),(3.75,.74,16),'906d53')
        for z in (142,148,154):
            for dx in (-1.67,1.67):
                m.box((x+dx,.03,z),(.57,3,.57),'5e5452')
                m.box((x+dx,1.58,z),(.59,.3,.59),GOLD if z==142 else 'ebddbc')
    for x,z,band in ((91,143,'245b77'),(113,138,'b44a38')):
        m.box((x,-.53,z),(8.7,1.7,3.2),band,(0,0,0),.42)
        m.box((x,.39,z),(8.1,.33,3.12),'f2e0c5')
        m.box((x-1.1,1.34,z),(3.64,1.76,2.7),'fff0cd')
        m.box((x-1.1,1.68,z),(3.7,.66,2.79),'375368')
        m.box((x-1.1,2.42,z),(4.27,.39,3.13),band)
        m.cyl((x+1.3,3.4,z),.14,6,'86593c',5)
        m.ball((x+1.3,6.51,z),.26,WARM,5,3)
