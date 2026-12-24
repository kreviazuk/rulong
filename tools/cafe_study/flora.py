"""Regenerate the four café plants. Run python3 -B flora.py (no dependencies)."""
import math
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / 'art'))
sys.dont_write_bytecode = True
import mesh
from mesh import add, sub, mul, unit, mid, cross, dot, rgb
from math import cos, sin, pi

mesh.out = HERE
rng = random.Random()
R, pick = rng.uniform, rng.choice
UP = (0, 1, 0)
GOLDEN = pi * (3 - math.sqrt(5))


def radial(angle, r=1., h=0.):
    return r*cos(angle), h, r*sin(angle)


def mix(a, b, f):
    return add(a, mul(sub(b, a), f))


def clamp(v):
    return min(1., max(0., v))


def ramp(colors, t):
    k = clamp(t) * (len(colors)-1)
    i = min(int(k), len(colors)-2)
    return mix(rgb(colors[i]), rgb(colors[i+1]), k-i)


def patch(m, points, normals, colors, indices):
    first = len(m.verts)
    for p, n, c in zip(points, normals, colors):
        m.verts.append((*p, *unit(n), *(clamp(v) for v in c)))
    m.indices.extend(first+i for i in indices)


def twig(m, a, b, w, color):
    right = mul(unit(cross(sub(a, b), radial(R(0, 6.28)))), w)
    m.tri(add(a, right), sub(a, right), b, color)


def limb(m, points, radii, sides):
    """Continuous hand-tapered bark with flutes carried around each elbow."""
    bark = [mul(rgb(pick(('76523c', '805937', '78543d', '795437'))), R(.84, 1.1))
            for _ in range(sides)]
    flutes = [R(.86, 1.1) for _ in bark]
    ref = (1, 0, 0)
    for i, (p, radius) in enumerate(zip(points, radii)):
        axis = unit(sub(points[min(len(points)-1, i+1)], points[max(0, i-1)]))
        ref = unit(sub(ref, mul(axis, dot(ref, axis))))
        tangent = cross(axis, ref)
        ring = []
        for k in range(sides):
            angle = k*2*pi/sides + .08*i
            side = add(mul(ref, cos(angle)), mul(tangent, sin(angle)))
            ring.append(add(p, mul(side, radius*flutes[k])))
        if i:
            for k, c in enumerate(bark):
                j = (k+1) % sides
                m.quad(prev[k], prev[j], ring[j], ring[k], mul(c, .57+.43*clamp(p[1]*1.7)))
        prev = ring


def blade(m, a, delta, width, hue, light, fold=.062, roll=0., edge=.68):
    """Pointed, slightly twisted lamina. Baked occlusion fades from root to tip."""
    tangent = unit(delta)
    across = unit(cross(tangent, UP))
    face = cross(across, tangent)
    axis = add(mul(across, cos(roll)), mul(face, sin(roll)))
    lift = mul(cross(axis, tangent), mesh.length(delta)*fold)
    p = add(add(a, mul(delta, .32)), lift)
    q = add(add(a, mul(delta, .64)), lift)
    w, v = mul(axis, width*.5), mul(axis, width*.41)
    n0, n1 = add(light, mul(axis, .31)), sub(light, mul(axis, .31))
    colors = [mul(hue, edge), mul(hue, .90), hue, mul(hue, 1.21), mul(hue, 1.06), hue]
    patch(m, [a, add(p, w), add(q, v), add(a, delta), sub(q, v), sub(p, w)],
          [add(light, lift), n0, n0, add(light, mul(tangent, .32)), n1, n1],
          colors, (0, 1, 5, 1, 2, 5, 5, 2, 4, 2, 3, 4))


def spray(m, base, angle, length, canopy, palette, tone, species):
    """A single shoot carries alternating leaf pairs and a terminal leaf."""
    direction = radial(angle, length, R(-.18, .27))
    tip = add(base, direction)
    twig(m, base, tip, .005, '6b6b2c')
    # Bias normals out of the local foliage, keeping the undersides translucent.
    outward = unit(sub(tip, canopy))
    light = add(add(mul(outward, .75), radial(angle, .33)), (0, .83, 0))
    shade = tone + outward[1]*.13 + R(-.11, .1)
    for k in range(9):
        along = (k+R(.15, .8))/9
        turn = (-1 if k % 2 else 1) * R(.86, 1.63) * (1-.50*along)
        bearing = angle+turn if k < 8 else angle
        size = R(.156, .248) * (1-.29*along) * (1+.16*species)
        delta = radial(bearing, size, size*R(-.74, .72))
        color = ramp(palette, shade+.12*along+R(-.06, .06))
        blade(m, mix(base, tip, along), delta, size*R(.46, .69)*(1-.18*species),
              color, add(light, radial(bearing, .26)), roll=R(-1.12, 1.12))


def tree(species):
    rng.seed(8462+species*110)
    m = mesh.Model()
    palette = (('13483b', '236448', '4a893b', '7fb038', 'accc47', 'd4e965'),
               ('134642', '21694e', '368451', '62a644', '95c547', 'bfde59'))[species]
    trunk = [(0,-.04,0), (.015,.135,-.02), (.055,.5,0), (.02,.94,.05),
             (-.11,1.53,.085), (-.09,2.03,.01), (.05,2.58,-.045),
             (.08,3.06,-.025), (-.045,3.57,.025), (-.08,4.08,.11)]
    if species:
        trunk = [(z*1.4, y, -x*1.3) for x,y,z in trunk]
    limb(m, trunk, [.22,.167,.122,.109,.103,.088,.066,.051,.031,.013], 10)
    for k in range(7):
        angle = k*GOLDEN
        limb(m, [trunk[2], radial(angle,.119,.105), radial(angle,R(.29,.48),-.015)],
             [.06, .074, .008], 5)
    # Tier height, reach and branch lift vary independently around the crown.
    for i in range(13):
        phase = i/12
        angle = i*GOLDEN + .5 + species*1.63 + R(-.19,.19)
        ring = 4 + min(4,int(i*.405))
        root = mix(trunk[ring-1], trunk[ring], R(.54,1.0))
        height = 2.45 + 1.76*phase + R(-.14,.14) + species*.07
        reach = (1.17 + .15*sin(phase*2*pi) - .98*phase**3) * R(.83,1.08)
        center = radial(angle, reach, height)
        elbow = add(mix(root, center,.44), radial(angle+pi/2,R(-.11,.14),-.16))
        fork = add(mix(elbow,center,.57), radial(angle-pi/2,.07,-.075))
        weight = (1-phase*.56)*R(.93,1.1)
        limb(m,[root,elbow,fork,center],[weight*r for r in (.061,.046,.03,.014)], 6)
        for j in range(7):
            bearing = angle + j*GOLDEN + R(-.41,.41)
            start = [center,fork,fork,elbow,fork,center,elbow][j]
            offset = radial(bearing, R(.14,.38), R(-.07,.30))
            joint = add(mix(start,center,.21 if j==6 else .6), mul(offset,.42))
            end = add(mix(start,center,.31 if j==6 else .82), offset)
            limb(m,[start,joint,end],[.021,.015,.006],4)
            radius = math.hypot(end[0],end[2])
            light = .12+.34*phase+.25*min(radius/1.53,1)+.24*offset[1]+R(-.11,.11)
            for k in range(5):
                a = bearing+k*GOLDEN+R(-.45,.45)
                base = mix(joint,end,R(.25,1.))
                spray(m,base,a,R(.17,.36),center,palette,light,species)
    return m


GRASS = ('174838','326436','679632','9ebd43','c0d450')
HOSTA = ('174737','266442','3b8b46','76ad41','accc4f')
CREEPER = ('234f3b','408139','7cae33','b6d43e')


def foliage(m, base, radius, count, palette, grass=False):
    # Fan out in a shallow spiral; longer blades arch above shorter stalks.
    phase = R(0,6.28)
    shade = R(.13,.5)
    for k in range(count):
        age = (k+.5)/count
        a = phase + k*GOLDEN + R(-.25,.25)
        w = radius*R(.045,.108) if grass else radius*R(.21,.46)
        size = radius*R(.65,1.22)
        delta = radial(a, (.19+.84*age)*size, size*(1.42-1.18*age))
        start = add(base,radial(a, age*.18*radius))
        light = radial(a,.47+age*.43,1.-age*.55)
        color = ramp(palette, shade+.34*(1-age)+R(-.15,.14))
        if grass:
            side = radial(a+pi/2,w*.5)
            tip = add(start,delta)
            p = add(mix(start,tip,.52),(0,size*.21,0))
            patch(m,[sub(start,side),add(start,side),add(p,side),sub(p,side),tip],
                [light,light,light,light,UP],
                [mul(color,.24)]*2+[color]*2+[mul(color,1.54)],
                (0,1,2,0,2,3,2,3,4))
        else:
            blade(m,start,delta,w,color,light,.19,R(-.38,.38),.25)


def daisy(m, base, height, diameter, yellow=False):
    face = unit((R(-.56,.56),R(.45,1.),R(-.23,.86)))
    axis = unit(cross(face,(1,0,0)))
    right = cross(face,axis)
    heart = add(base, radial(R(0,6.28),height*R(.13,.53),height))
    twig(m,base,heart,.0052,'629335')
    for k in range(2):
        d = radial(2.9*k,.055,.052)
        blade(m,mix(base,heart,.48+k*.21),d,.022,rgb('75a334'),UP)
    size = diameter*.5
    count = 6 if yellow else 9
    tint = rgb(pick(('ffae15','ffcb27','ffdd34') if yellow else ('fffde9','f6fbff','fffbf1')))
    pollen = rgb('c77108' if yellow else 'ffb310')
    crown = add(heart,mul(face,size*.17))
    for j in range(count):
        a = (j+R(-.029,.029))*2*pi/count
        ray = add(mul(axis,cos(a)),mul(right,sin(a)))
        across = mul(cross(face,ray),size*(.31 if yellow else .23))
        end = add(add(heart,mul(ray,size*R(.85,1.08))),mul(face,size*R(-.18,.13)))
        n = add(face,mul(ray,.23))
        root = add(heart,mul(ray,size*.16))
        base_width = mul(across,.37)
        patch(m,[sub(root,base_width),sub(end,across),add(end,across),
                 add(root,base_width),add(end,mul(ray,.115*size))], [n]*5,
              [mix(tint,pollen,.38),tint,tint,mix(tint,pollen,.38),tint],(0,1,2,0,2,3,1,4,2))
        left = add(heart,mul(ray,size*.32))
        r = add(left,mul(across,.95))
        patch(m,[crown,sub(left,across),r],[face,n,n],
              [rgb('ffe444') if not yellow else rgb('eb8d10'),pollen,pollen],(0,1,2))


def lavender(m,base,height):
    ear = add(base,radial(R(0,6.28),height*R(.12,.38),height))
    twig(m,base,ear,.005,'75985e')
    hue = pick(('565abc','6356bd','636acf','7153a8'))
    for i in range(9):
        a = i*GOLDEN
        f = i/8
        bud = mix(base,ear,.62+.36*f)
        length = height*(.095-.055*f)
        rim = add(bud,radial(a,length,length*.96))
        c = mix(rgb(hue),rgb('ccbbff'),f*.59)
        wing = radial(a+pi/2,length*.56)
        patch(m,[bud,sub(rim,wing),add(rim,(0,length*.68,0)),add(rim,wing)],
              [radial(a,.67,.82)]*4,[mul(c,.52),c,mul(c,1.04),c],(0,1,3,1,2,3))


def border(m, length, half, planter):
    # Moss and mulch with painted contact shading under the trunk.
    nx, nz = (17,5) if planter else (11,25)
    for row in range(nz+1):
        edge = []
        for col in range(nx+1):
            z = (row/nz-.5)*length
            x = (col/nx*2-1)*half
            if not planter and row in (0,nz):x*=.87
            h = R(.0,.014)
            c = ramp(('292518','414328','54662a','6c8238'),R(.03,.37) if planter else R(.19,.74))
            if not planter:
                c = mul(c,.3+.7*clamp(math.hypot(x,z)*1.39))
            edge.append(((x,h,z),c))
        if row:
            for col in range(nx):
                corners = prev[col:col+2]+edge[col:col+2]
                points, colors = zip(*corners)
                patch(m,points,[UP]*4,colors,(0,2,1,2,3,1))
        prev=edge


def cascade(m,x,depth):
    # Positive Z is the street side of a window box.
    start=(x,.022,.145)
    foot=(x+R(-.08,.08),-depth,R(.26,.31))
    peak=(x+R(-.04,.04),.125,.287)
    last=start
    for i in range(1,13):
        f=i/12
        node=mix(mix(start,peak,f),mix(peak,foot,f),f)
        twig(m,last,node,.004,'577c39')
        size=R(.064,.113)*(1-f*.44)
        d=(size*(1 if i%2 else -1),size*R(-.84,.45),R(.02,.065))
        color=ramp(CREEPER,R(.22,.83))
        blade(m,node,d,size*R(.57,.95),color,(0,.5,1),.23,R(-.9,.9),.42)
        last=node


def garden(planter):
    rng.seed(71865+planter)
    m=mesh.Model()
    if planter:
        border(m,.407,.84,True)
        for i in range(38):
            foliage(m,(R(-.8,.8),.005,R(-.125,.129)),R(.08,.185),9,HOSTA)
        for x in [-.67,-.22,.35,.68]:
            for j in range(3):
                cascade(m,x+R(-.05,.05),R(.081,.215))
        for x in [-.72,-.07,.49]:
            for j in range(6):
                lavender(m,(x+R(-.08,.08),.0,R(-.155,-.04)),R(.205,.334))
        for x in [-.49,-.29,.19,.69]:
            for j in range(8):
                base=(x+R(-.096,.096),.015,R(-.035,.139))
                daisy(m,base,R(.141,.283),R(.07,.112),j<3)
        for i in range(25):
            foliage(m,(R(-.82,.82),.01,R(.10,.19)),R(.064,.13),7,CREEPER)
    else:
        border(m,3.58,.786,False)
        # Plant groupings alternate across the verge, leaving a pocket for roots.
        islands=[(-.37,-1.42),(.49,-1.19),(-.41,-.6),(.57,-.24),
                 (-.49,.32),(.38,.73),(-.25,1.28),(.54,1.53)]
        for i in range(330):
            x,z=R(-.728,.728),R(-1.715,1.715)
            if math.hypot(x,z)<.22:continue
            size=R(.075,.16)*(.85+.24*sin(5.6*z+x*5.1))
            foliage(m,(x,.004,z),size,8,GRASS,True)
        for n,(x,z) in enumerate(islands):
            for j in range(5):
                pos=(x+R(-.16,.16),.01,z+R(-.17,.17))
                foliage(m,pos,R(.13,.294),12,HOSTA if j%3 else GRASS)
            for j in range(3):
                foliage(m,(x+R(-.23,.23),0,z+R(-.16,.16)),R(.21,.315),13,GRASS,True)
            for j in range(10):
                base=(x+R(-.16,.16),.013,z+R(-.17,.13))
                if n in (1,3,6) and j<8:
                    lavender(m,base,R(.28,.46))
                else:
                    daisy(m,base,R(.166,.37),R(.067,.118),n in (0,4,7) and j<6)
        # Cheap, one-triangle fescue fills the gaps between the sculpted blades.
        for i in range(245):
            x,z=R(-.743,.743),R(-1.724,1.724)
            if math.hypot(x,z)<.22:continue
            size=R(.066,.159)
            hue=ramp(GRASS,R(.12,.62))
            for j in range(7):
                a=j*GOLDEN
                base=add((x,.006,z),radial(a,R(.021,.084)))
                tip=add(base,radial(a,size*R(.33,.75),size*R(.6,1.36)))
                width=radial(a+1.57,size*R(.052,.13))
                patch(m,[sub(base,width),add(base,width),tip],[radial(a,.64,1)]*3,
                      [mul(hue,.35),mul(hue,.64),mul(hue,R(1.29,2.28))],(0,1,2))
    return m


def save(name,m):
    assert len(m.indices) % 3 == 0 and max(m.indices) < len(m.verts)
    assert all(math.isfinite(v) for vertex in m.verts for v in vertex)
    bounds = [(round(min(dim),3),round(max(dim),3)) for dim in list(zip(*m.verts))[:3]]
    print(name, m.save(name), 'triangles', bounds)


if __name__=='__main__':
    save('tree_a',tree(0))
    save('tree_b',tree(1))
    save('verge',garden(False))
    save('planter',garden(True))
