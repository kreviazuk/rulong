"""Bake the non-playable coast in world metres. Run with python3 -B from any path."""
import sys
from math import cos, sin, tau, exp, hypot
from pathlib import Path
from random import Random

import horizon_east
import horizon_south

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art"))
import mesh

mesh.out = ROOT / "assets/coast/mesh"
PINES = ("215755", "39685b", "4f805f", "6a945d", "307369")


def fir(m, rng, x, y, z, h, distant=False):
    # Clumps on the distant ridgeline have a simpler silhouette.
    if distant:
        m.cyl((x, y + h*.31, z), h*.32, h*1.18, rng.choice(PINES[:3]), 4, 0)
    else:
        m.cyl((x, y + h*.16, z), h*.052, h*.43, "714d39", 5)
        m.cyl((x, y + h*.43, z), h*.269, h*.56, rng.choice(PINES[:3]), 6, h*.049)
        m.cyl((x, y + h*.72, z), h*.203, h*.62, rng.choice(PINES[1:]), 6, 0)


def ranges(m, far):
    """Two continuous, out-of-phase contours. Angles run east from north."""
    rng = Random(4308 if far else 117)
    count = 256 if far else 208
    strips = [[] for _ in range(5)]
    for i in range(count):
        a = (i + rng.uniform(-.24, .24))*tau/count
        def peak(angle, width):
            return exp((cos(a-angle)-1)*2/width**2)
        # Gentle valleys along the sea lanes. Snowfields high in the north.
        if far:
            radius = 410 + 13*sin(4*a) + 9*cos(12*a)
            h = (29 + 42*peak(-.28, .56) + 41*peak(-.28, .115)
                 + 44*peak(.56, .19) + 34*peak(1.25, .33)
                 + 26*peak(2.45, .36) + 25*peak(4.02, .38) + 38*peak(5.12, .37)
                 + 10*sin(11*a) + 6*cos(23*a) + 4*sin(47*a))
            h *= rng.uniform(.966, 1.044)
            palette = ("558295", "548197", "5a809b", "687e96")
        else:
            radius = 324 + 11*cos(5*a) + 9*sin(13*a)
            h = (19 + 37*peak(-.6, .44) + 28*peak(.26, .33) + 21*peak(1.71, .18)
                 + 13*peak(2.72, .24) + 23*peak(4.46, .29) + 16*peak(5.18, .22)
                 + 10*sin(8*a) + 4*cos(19*a) + 1.9*sin(37*a))
            h *= rng.uniform(.88, 1.12)
            palette = ("426e6d", "417874", "497f77", "5a8678")
        # Leave sky under the main cables and a low pass at the sea arch.
        h *= (1 - .77*peak(3.43, .56))*(1 - .34*peak(4.56, .49))
        for row, (depth, height) in enumerate(((0, 0), (.34, .26), (.63, .62), (.84, .8), (1, 1))):
            u = a + rng.uniform(-.007, .007)
            scale = (abs(sin(u))**3.2 + abs(cos(u))**3.2)**(-1/3.2)
            r = (radius + rng.uniform(-6, 6) - (100 if far else 61)*(1-depth))*scale
            y = -4 if row == 0 else h*height*rng.uniform(.968, 1.035)
            strips[row].append((r*sin(u), y, -53-r*cos(u)))
    for row, (low, high) in enumerate(zip(strips, strips[1:])):
        for i in range(count):
            a, b, c, d = low[i-1], low[i], high[i], high[i-1]
            for face in ((a, b, d), (b, c, d)):
                col = palette[row]
                if far and mesh.mid(face)[1] > rng.uniform(61, 79):
                    col = rng.choice(("dfebe9", "c4dde5", "e4eeef"))
                m.face(list(face), (0, 50, -53), col)
            if not far and row == 3 and c[1] > 12 and rng.random() < .48:
                for _ in range(rng.randint(2, 6)):
                    x, y, z = mesh.add(c, mesh.mul(mesh.sub(d,c), rng.random()))
                    fir(m, rng, x, y-.6, z, rng.uniform(3, 8), True)


def bluff(m, rng, x, z, rx, rz, height, wooded=True):
    """Layered rock shelves with a grassy crown and a scalloped waterline."""
    count = 15
    angles = [(i + rng.uniform(-.26, .26))*tau/count for i in range(count)]
    coast = [rng.uniform(.84, 1.15) for _ in angles]
    projections = [rng.uniform(.65, 1.06) for _ in angles]
    last = []
    for j, (scale, y, tone) in enumerate(((1.18, -3, "475659"), (1.1, .35, "6f7470"),
                                         (.9, height*.62, "938a76"), (.79, height*.89, "ac9b78"),
                                         (.63, height, "759450"))):
        ring = []
        for i, angle in enumerate(angles):
            amp = scale*coast[i]*rng.uniform(.94, 1.04)
            point = (x + rx*cos(angle)*amp, y*(projections[i] if j > 1 else 1), z+rz*sin(angle)*amp)
            ring.append(point)
        if last:
            for i in range(count):
                a,b,c,d = last[i-1], last[i], ring[i], ring[i-1]
                m.face([a,b,c], (x,0,z), tone)
                m.face([c,d,a], (x,0,z), tone)
        last = ring
    for i in range(count):
        m.tri((x, height, z), ring[i], ring[i-1], "87a555")
    if wooded:
        for _ in range(int((rx+rz)*.65)):
            angle = rng.choice(angles)
            offset = rng.random()*.52
            fir(m, rng, x+rx*cos(angle)*offset, height*(1-.56*offset)-.3,
                z+rz*sin(angle)*offset, rng.uniform(3.7, 8.3))


def arch(m, rng):
    # An eroded arch. Each vertical slice goes from the soffit to the grass.
    # The gap through the stone is open to the ridges behind it.
    profile = [(-24,-4,3),(-19,-4,10),(-15,-4,16),(-11,-4,17),(-8,-4,16),
               (-8,4,16.2),(-6,8,17),(-2,10,16),(4,9,16.9),(8,6,19),
               (9,3,21),(8,-4,23),(14,-4,22),(19,-4,15),(25,-4,6),(30,-4,2)]
    previous = []
    for i, (dz, floor, top) in enumerate(profile):
        x, z = -221+dz*.18, 28+dz
        depth = rng.uniform(4.8, 8.4)
        side = []
        for k, (u, v) in enumerate(((.64, 0),(1,.32),(.88,.73),(.56,.94),
                                    (.21,1),(-.68,.96),(-1,.5),(-.74,0))):
            side.append((x+u*depth, floor+(top-floor)*v, z+rng.uniform(-.54,.54)))
        if previous:
            for k, color in enumerate(("685c53","81735f","a28469","bfaa82",
                                       "7d9f54","8dab59","877c71","675951")):
                a,b,c,d = previous[k-1],previous[k],side[k],side[k-1]
                m.tri(a,b,c,color)
                m.tri(c,d,a,color)
        if i in (0, len(profile)-1):
            m.face(side,(-213,0,13),"81735f")
        if i in (2,3,9,10,11,12,13):
            fir(m,rng,x,top-.75,z,rng.uniform(3.6,6.7))
        previous = side


def west(m):
    rng = Random(1109)
    arch(m, rng)
    for params in [(-234,75,21,18,10), (-249,99,36,32,27), (-221,113,11,15,6),
                   (-216,-111,17,23,11), (-246,-100,22,41,14),
                   (-272,-71,31,34,20), (-256,-49,21,23,11),
                   (-195,-25,6,6,3,False),(-199,-31,4,6,5,False),(-192,-37,3,4,2,False),
                   (-211,41,6,7,5,False), (-205,50,4,4,2,False)]:
        bluff(m,rng,*params)
    # Fishing village terraces descend to a small lamp-lit breakwater.
    for tier, (x, start, count, y) in enumerate([(-225,-103,8,2),(-236,-106,8,7),(-247,-97,7,12)]):
        for i in range(count):
            z = start+i*8
            sx = x+rng.uniform(-2,2)
            h = rng.choice((4.1, 5.2, 6.3))
            tint = rng.choice(("ffd59d", "f9e4c2", "d78058", "fff3da", "9dc9be"))
            roof = rng.choice(("b44d32", "d4633a", "267076", "964938"))
            m.box((sx-5, (y-3)*.5, z),(18,y+3,8.04),"988d75")
            m.box((sx, y+h*.5, z),(5,h,6.3),tint)
            def panel(at, bottom, width, height, tint, depth=2.62):
                face = sx+depth
                left, right = at-width/2, at+width/2
                m.quad((face,bottom,left), (face,bottom+height,left),
                       (face,bottom+height,right), (face,bottom,right), tint)
            panel(z,y,1.08,2.27,"315861")
            if (i+tier)%3:
                m.box((sx+.88,y+h+1.1,z+1.81),(.85,2.22,.72),"b57758")
            if (i+tier)%2 == 0:
                m.box((sx+2.97,y+2.39,z),(1.04,.23,2.),roof,(0,0,-12))
            for sign in (-1,1):
                m.box((sx, y+h+.67, z+1.68*sign), (6,.5,3.95), roof, (24*sign,0,0))
                mid = z+sign*1.68
                base = y+h*.62-.82
                panel(mid,base-.16,1.93,1.93,"36615e")
                panel(mid,base,1.18,1.66,rng.choice(("ffcd73","ffe7a6","295065","295065")),2.72)
                panel(mid,base-.22,1.61,.22,"ffe3ba",2.78)
                m.tri((sx+2.5*sign,y+h,z-3.15),(sx+2.5*sign,y+h,z+3.15),
                      (sx+2.5*sign,y+h+1.58,z),tint)
            if i%3 == tier:
                fir(m,rng,sx+1,y,z+3.84,rng.uniform(5.,10.))
    # Cream masonry and copper spire above the red roofs.
    x, z = -249,-81
    m.box((x,21,z),(5,18,5),"ffe6b9")
    for y, r in ((24,5.6), (30,6.1)):
        m.box((x,y,z),(r,.7,r),"b5754e")
    m.box((x+2.52,27,z),(.12,3,1.8),"ffe7a6")
    m.cyl((x,34,z),4.4,8,"28666b",4,.42,(0,45,0))
    m.cyl((x,39,z),.18,3,"eeb336",5)
    m.ball((x,40.4,z),.55,"ff6045",6,3)
    m.box((-218,-.7,-77),(2,2,52),"786659")
    for k in range(7):
        m.cyl((-218,1.6,-101+k*8),.17,3,"435156",5)
        m.ball((-218,3.2,-101+k*8),.45,"ffcd73",5,3)


def bake(name, build):
    model = mesh.Model()
    build(model)
    for i in range(0,len(model.indices),3):
        tri = [model.verts[j][:3] for j in model.indices[i:i+3]]
        a,b,c = tri
        assert mesh.length(mesh.cross(mesh.sub(b,a),mesh.sub(c,a))) > 1e-7, (name, tri)
        if name != 'rotor':
            assert any(max(p[k]*s for p in tri) < bound for k,s,bound in
                       ((0,1,-163),(0,-1,-148),(2,1,-190),(2,-1,-58))), (name,tri)
            assert max(hypot(abs(p[0])+175,abs(p[2]+66)+135) for p in tri) < 760, (name,tri)
    print(name, model.save("vista_"+name), "triangles")


if __name__ == "__main__":
    bake("east", horizon_east.build)
    bake("south", horizon_south.build)
    bake("rotor", horizon_south.rotor)
    bake("west", west)
    bake("foothills", lambda m: ranges(m, False))
    bake("peaks", lambda m: ranges(m, True))
