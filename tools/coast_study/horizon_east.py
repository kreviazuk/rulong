"""Model the opposite bank. Baked into the coast panorama, never a walkable district."""
from math import cos, sin, pi
from random import Random

# Materials shared with the horizon shader.
GOLD, IVORY, BEACON = 'ffcd73', 'ffe7a6', 'ff6045'
IRON, COPPER, TRIM = '34535d', '378384', 'f4d9ac'


def _bank(z):
    # Low bluffs curve away into the foothills at both ends.
    end = max(0., (abs(z + 53) - 150) / 24)
    return 206 + 5.9*sin((z+16)*.051) + 3*cos(z*.116) - 2.4*cos(z*.018) + 34*end**2


def _land(m):
    last = None
    for z in range(-227, 122, 4):
        x = _bank(z)
        edge = 1.25 + .15*cos(z*.13)
        section = [(x-2.8, -3, z), (x-.6, .23, z), (x, .86, z),
                   (x+1, edge, z), (x+4, 1.35, z), (232, 1.35, z),
                   (260, 7.5, z), (277, 10, z), (277, -3, z)]
        # The terrace narrows at the ends where the coast curls inland.
        section[5] = (max(x+5, 232), 1.35, z)
        if last:
            for i, tint in enumerate(('596868', 'b39b7a', 'd9bc8e', 'b3ba79',
                                      '83995f', '658663', '51736a', '526562')):
                m.quad(last[i], section[i], section[i+1], last[i+1], tint)
        if z in (-227, 121):
            for a, b in zip(section, section[1:]):
                if a[0] != b[0]:
                    cap = [a, b, (b[0], -3, z)]
                    if a[1] > -3:
                        cap.append((a[0], -3, z))
                    m.face(cap, (250, 0, -50), '7d846c')
        last = section


def _house(m, rng, x, z, width, floors, roof, yaw=0):
    """Close-set pastel houses below the stepped hotels on the ridge."""
    depth = 8.2 if roof else 12
    y = 1.35 + max(0, x-232)*.21
    h = floors*3.05
    a = yaw*pi/180
    wall = rng.choice(('edc496','cf8b72','e4d3ac','a1c5b0','efcfaa','d29a78') if roof else
                      ('accbd0','f1d8bc','9db4b9','d4cebd','9bbfbf','d5bc9a'))
    def at(u,v,w):
        return x+u*cos(a)+w*sin(a), y+v, z+w*cos(a)-u*sin(a)
    def block(u,v,w,d,b,l,tint):
        m.box(at(u,v,w), (d,b,l), tint, (0,yaw,0))
    block(0,h*.5-1,0, depth,h+2,width,wall)
    block(0,h-.24,0, depth+.45,.45,width+.48,TRIM)
    if roof:
        # Hipped roofs make a continuous broken silhouette from oblique angles.
        tile = rng.choice(('a35341','c76e48','955a50','387276','526977'))
        e = depth*.5+.48
        s = width*.5+.48
        ridge = [at(0,h+2.8,k*(s-2.8)) for k in (-1,1)]
        for sign, tip in zip((-1,1), ridge):
            m.face([at(-e,h,sign*s), at(e,h,sign*s), tip], at(0,h,0), tile)
            m.face([at(sign*e,h,-s), at(sign*e,h,s), *reversed(ridge)], at(0,h,0), tile)
        block(1,h+2,s-2.2,1.1,2.6,1.2,'e0b38a')
        block(1,h+3.4,s-2.2,1.35,.34,1.45,IRON)
        if floors > 1:
            block(-depth*.5-.65,2.6,0,1.6,.42,width*.76,rng.choice((COPPER,'b95e44','da944f')))
    else:
        block(.5,h+1.14,0,depth*.68,2.27,width*.69,wall)
        block(.5,h+2.32,0,depth*.72,.25,width*.76,TRIM)
        if floors >= 6:
            block(.8,h+2.95,1,4,1.2,4,IRON)
    # Only faces overlooking the water need panes. Use one polygon per pane.
    for row in range(floors):
        t = row*3.05 + 1.47
        for side in (0,-1,1):
            span = depth if side else width
            count = (2 if side else 3) if roof else (3 if side else 4)
            for col in range(count):
                offset = ((col+.5)/count-.5)*span
                w = span/count*(.23 if roof else .39)
                paint = rng.choice((GOLD, IVORY)) if rng.random()<.29 else rng.choice(('476674','456778','6b99a6'))
                pane = []
                for u,v in ((-w,-.8),(-w,.8),(w,.8),(w,-.8)):
                    if side:
                        pane.append(at(offset+u,t+v,side*(width*.5+.12)))
                    else:
                        pane.append(at(-depth*.5-.12,t+v,offset+u))
                m.face(pane, at(0,t,0), paint)


def _clock(m, x, z):
    # Ferry hall with a patinated copper lantern and a clock facing each channel.
    m.box((x,5,z), (11,9,28), 'c77451')
    m.box((x,9.6,z), (12,.65,29), TRIM)
    m.box((x,10.2,z), (10,.65,27), COPPER)
    for side in (-1,1):
        for j in (6,9,12):
            m.box((x-5.6,5,z+side*j), (.32,5.9,1.96), IRON)
            m.box((x-5.87,5.9,z+side*j), (.27,2.9,1.35), GOLD if j==9 else IVORY)
    m.box((x,15.8,z), (9,30,9), 'e8b875', bevel=.52)
    for dx in (-4.1,4.1):
        for dz in (-4.1,4.1):
            m.box((x+dx,17,z+dz), (.85,28,.85), TRIM)
    for y, size, tint in ((12,10.3,COPPER),(22.4,10,TRIM),(30.7,10.4,IRON),(31.3,11,TRIM)):
        m.box((x,y,z),(size,.6,size),tint)
    for dx,dz in ((-1,0),(0,1),(0,-1)):
        # Clock axes along the local surface and up. The game supplies both moving hands.
        def point(d, u=0, v=0):
            return x+d*dx+u*dz, 26.55+v, z+d*dz-u*dx
        for d,r,tint in ((4.55,3.34,IRON),(4.84,2.87,IVORY)):
            m.cyl(point(d),r,.32,tint,16,rot=(90,0,0) if dz else (0,0,90))
        for i in range(12):
            a = i*pi/6
            size = .23 if i%3 == 0 else .13
            m.box(point(5.05,2.52*cos(a),2.52*sin(a)),(size,size,size),IRON)
        m.ball(point(5.28),.33,IRON,6,3)
        for u in (-1,1):
            m.box(point(4.56,u*1.27,-9.15), (1 if dz else .3,6,.3 if dz else 1), IRON)
    for y,r,h,t,tint in ((33.4,7.55,3.8,3.3,COPPER),(35.45,3.5,.42,3.5,IRON),
                          (37,2.65,3.1,2.65,GOLD),(38.73,3.7,.6,3.7,IRON),
                          (41.3,4.1,4.7,.9,COPPER),(45,.34,3,.23,IRON)):
        m.cyl((x,y,z),r,h,tint,8,top=t,rot=(0,22.5,0))
    for i in range(8):
        m.box((x+2.65*cos(i*pi/4),37,z+2.65*sin(i*pi/4)),(.35,3.2,.35),IRON)
    m.ball((x,46.7,z),.58,BEACON,6,3)


def _pier(m, z):
    # Piles and a pair of beacon caps punctuate the bays between the trees.
    end = _bank(z)-11
    m.box((end+8,.63,z),(16,.62,3.6),'aa7955')
    for i in range(4):
        for sign in (-1,1):
            x = end+.56+4*i
            m.box((x,-.47,z+1.6*sign),(.55,3.4,.55),'5b5248')
            if i==0:
                m.box((x,2,z+1.6*sign),(.33,2.9,.33),IRON)
                m.box((x,3.5,z+1.6*sign),(.65,.76,.65),GOLD)


def build(m):
    rng = Random(6941)
    _land(m)
    for z in (-193,-180,-154,-142,-128,-101,-88,-73,-57,-6,8,21,37,52,64,82,96):
        x = max(_bank(z+q) for q in (-6,0,6))+rng.uniform(9,12)
        _house(m,rng,x,z,rng.uniform(8.5,11),rng.choice((1,2,2,3)),True,rng.uniform(-12,12))
    # Leave a breathing space around the clock. Vary heights in groups,
    # with a lower, tree-lined saddle between the two main clusters.
    for z, floors in ((-193,3),(-168,4),(-148,5),(-130,7),(-109,5),(-82,3),
                      (-62,5),(-44,4),(-16,3),(2,5),(22,7),(40,6),(60,4),(90,2)):
        _house(m,rng,241+rng.uniform(-1,2),z,rng.uniform(12,16),floors,False,rng.uniform(-8,8))
    for z,floors in ((-176,4),(-153,6),(-119,7),(-98,6),(-67,4),(-10,4),(13,6),(34,7),(72,3)):
        _house(m,rng,260,z,rng.uniform(13,17),floors,False)
    # The spire should clear the two cottages without clipping the street view.
    first = len(m.verts)
    _clock(m,221,-29)
    for i in range(first,len(m.verts)):
        x,y,z,*rest = m.verts[i]
        m.verts[i] = (221+(x-221)*.72, y*.72, -29+(z+29)*.72, *rest)
    for z in (-161,-113,1,42):
        _pier(m,z)
    for row in range(2):
        for i in range(72):
            z = -211+i*4.5+rng.uniform(-1,1)
            if not row and any(abs(z-q)<3 for q in (-161,-113,-29,1,42)):
                continue
            x = 230+rng.uniform(-2,1) if row else _bank(z)+rng.uniform(2.3,4)
            size = rng.uniform(2.2,4.6) if row else rng.uniform(1,2.7)
            color = rng.choice(('38665a','437562','5f8858','8ba757','63895a','347060'))
            if i%7==0:
                m.cyl((x,1+size*1.5,z),size*.66,size*3.2,color,6,top=.2)
            else:
                m.ball((x,1.1+size*.69,z),(size,size*1.15,size*1.12),color,6,3)
