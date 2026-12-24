"""Small café façade additions for a close-up. Origin and axes match shop.glb."""
from pathlib import Path
from random import Random
from math import ceil, cos, pi, sin
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / 'art'))
import mesh
from mesh import add, sub, mul, dot, cross, length, unit, rgb

mesh.out = HERE
m = mesh.Model()
rng = Random(377451)
Y = (0, 1, 0)
Z = (0, 0, 1)
X = (1, 0, 0)
LEFT = (-1, 0, 0)
leaf_count = flower_count = 0
branches = []

def mix(a, b, t):
    return add(mul(a, 1-t), mul(b, t))

def position(p,u,a,v,b,w=Z,c=0):
    return add(add(add(p,mul(u,a)),mul(v,b)),mul(w,c))

def curve(points, spacing):
    """Catmull-Rom through wall anchors. Sample close to uniform arc length."""
    result = [points[0]]
    for j in range(len(points)-1):
        a,b,c,d = (points[max(0,min(len(points)-1,i))] for i in range(j-1,j+3))
        n = max(2,ceil(length(sub(c,b))/spacing))
        for k in range(1,n+1):
            t = k/n
            p = mix(b,c,t*t*(3-2*t))
            p = add(p,mul(sub(c,a),.5*t*(t-1)**2))
            result.append(add(p,mul(sub(d,b),.5*t*t*(t-1))))
    return result

def stem(points, thickness, shade, tip=.0018, sides=5):
    """Continuous swept stem. The ring at each joint is shared by both segments."""
    ref = unit(sub(points[1],points[0]))
    u = unit(cross(ref, Z if abs(ref[2])<.84 else Y))
    cols = [mul(rgb(shade),.88+.2*sin(i*2*pi/sides)) for i in range(sides)]
    for j,p in enumerate(points):
        tangent = unit(sub(points[min(j+1,len(points)-1)],points[max(0,j-1)]))
        u = unit(sub(u,mul(tangent,dot(tangent,u))))
        v = unit(cross(tangent,u))
        r = tip+(thickness-tip)*(1-j/(len(points)-1))**.81
        ring = [position(p,u,r*cos(i*2*pi/sides),v,r*sin(i*2*pi/sides)) for i in range(sides)]
        if j:
            for k in range(sides):
                m.quad(last[k-1],last[k],ring[k],ring[k-1],cols[k])
        last = ring

def patch(root, a, b, normal, shade):
    if dot(cross(sub(a,root),sub(b,root)),normal)<0:
        a,b=b,a
    m.tri(root,a,b,shade)

# Hue variation follows exposure and age. New tips are brighter, old leaves
# deeper blue-green where they grow against the shaded masonry.
dark = ['294635','345939','34523C','335334','32533F','476036']
light = ['567432','70873E','728343','63853D','537C42','688645','49733A']
fresh = ['8CA352','719946','97AC53','899F48','A5AF56']

def leaf(p, reach, facing, h, exposure):
    global leaf_count
    leaf_count+=1
    v=unit(reach)
    u=unit(cross(v,facing))
    n=cross(u,v)
    curl=rng.uniform(-.17,.24)
    width=rng.uniform(.73,1.08)
    bend=rng.uniform(-.125,.125)
    def uv(a,b,t=0):
        rise=t+.13*sin(b*pi)+curl*b*b-abs(a)*.28
        return position(p,u,h*(width*a+b*b*bend),v,b*h,n,h*rise)
    tone = rgb(rng.choice(fresh if exposure>.89 else light if exposure>.33 else dark))
    vein = mix(tone,rgb('C9CC76'),rng.uniform(.22,.42))
    # Two folded halves with a lobed, slightly asymmetric margin.
    core=uv(0,.328)
    for side in (-1,1):
        s=side*rng.uniform(.89,1.02)
        margin=[uv(0,0),uv(s*.265,-.065),uv(s*.379,.047),uv(s*.254,.234),
                uv(s*.488,.385),uv(s*.217,.419),uv(0,1.)]
        factor = .83 if side==-1 else 1.02
        for j in range(len(margin)-1):
            patch(core,margin[j],margin[j+1],n,mul(tone,factor*(.79+.067*j)))
        # The light veins are lifted a fraction above the blade.
        patch(uv(.012*side,.321,.008),uv(.006*side,.285,.01),
              uv(.414*s,.371,.014),n,vein)
    patch(uv(-.014,.33,.009),uv(.014,.33,.009),uv(0,1.,.002),n,vein)
    patch(uv(-.015,.33,.009),uv(.015,.33,.009),uv(0,0,.007),n,vein)

def blossom(p,facing,r):
    global flower_count
    flower_count+=1
    n=unit(add(facing,(rng.uniform(-.28,.28),rng.uniform(-.07,.53),rng.uniform(0,.32))))
    u=unit(cross(Y,n))
    v=cross(n,u)
    petals=rng.choice(['FFF2D9','FFFAE8','FDF6D9','FBDFC6','F6BF9E'])
    light=rgb(petals)
    shade=mix(light,rgb('D58E41'),.21)
    phase=rng.random()*pi
    for j in range(5):
        a=phase+j*2*pi/5
        t=add(mul(u,cos(a)),mul(v,sin(a)))
        s=cross(n,t)
        w=r*rng.uniform(.88,1.08)
        def f(x,y,z):
            return position(p,t,x*w,s,y*w,n,z*w)
        mid=f(.53,.025,.23)
        rim=[f(.02,0,0),f(.42,-.22,.13),f(.86,-.24,.29),f(1.,.07,.31),
             f(.887,.32,.235),f(.49,.34,.084)]
        for k in range(6):
            patch(mid,rim[k-1],rim[k],n,shade if k in (0,1) else light)
    center=add(p,mul(n,.176*r))
    for j in range(7):
        def pt(i):
            a=i*2*pi/7
            return position(p,u,.215*r*cos(a),v,.215*r*sin(a),n,.105*r)
        patch(center,pt(j),pt(j+1),n,'F0A730' if j%2 else 'FFC347')

def clear(p,h):
    # Leave both wall sconces unobstructed and the type centred on the fascia.
    x,y,z=p
    if abs(x)<1.62+h:return False
    if 1.633-h<y<2.236+h and abs(abs(x)-3.025)<.167+h:return False
    return z<2.44 or abs(x)>3.28 or y>3.

def join(p):
    """Join each side shoot to the closest point on the woody parent."""
    if p[1] < .1:
        return (p[0],-.004,p[2])
    def project(a,b):
        d=sub(b,a)
        return mix(a,b,max(0.,min(1.,dot(sub(p,a),d)/dot(d,d))))
    points=(project(a,b) for branch in branches for a,b in zip(branch,branch[1:]))
    anchor=min(points,key=lambda q:length(sub(q,p)))
    assert length(sub(anchor,p))<.05
    return anchor

def ivy(points, base=.009, scale=1., density=1., face=Z, flowers=.12):
    path=curve(points,.078*scale/density)
    path[0]=join(path[0])
    branches.append(path)
    stem(path,base,'66482B' if base>.008 else '52612C',tip=.0024,sides=6 if base>.01 else 4)
    state=rng.uniform(-1.,1.)
    for j,p in enumerate(path):
        progress=j/(len(path)-1)
        direction=unit(sub(path[min(j+1,len(path)-1)],path[max(j-1,0)]))
        across=unit(cross(direction,face))
        state=.7*state+.3*rng.uniform(-1,1)
        for k in range(1+int(rng.random()<.51)):
            side=(1 if (j+k)%2 else -1)*rng.uniform(.47,1.15)
            tilt=add(mul(direction,rng.uniform(-.25,.81)),mul(across,side))
            angle=unit(add(tilt,mul(face,rng.uniform(.17,.86))))
            h=rng.uniform(.092,.161)*scale*(1.-.42*progress**5)
            root=add(p,mul(angle,h*rng.uniform(.22,.58)))
            front=unit(add(face,(rng.uniform(-.36,.36),rng.uniform(.05,.58),rng.uniform(.08,.41))))
            vec=unit(add(add(tilt,mul(Y,rng.uniform(-.81,.18))),mul(face,rng.uniform(-.19,.29))))
            center=add(root,mul(vec,h*.48))
            if not clear(center,h*.54):continue
            stem([p,root],.0026,'778139',.0017,3)
            exposure=.25*progress+.57*rng.random()+.16*state
            if progress>.86:exposure+=.30
            leaf(root,vec,front,h,exposure)
        if rng.random()<flowers and clear(p,.094):
            q=position(p,face,rng.uniform(.075,.121),across,rng.uniform(-.045,.045))
            stem([p,q],.0028,'718534',.0018,3)
            blossom(q,face,rng.uniform(.029,.053)*scale)
            if rng.random()<.42:
                twig=position(q,Y,.056,across,.059)
                stem([mix(p,q,.69),twig],.0021,'81943D',.0017,3)
                blossom(twig,face,rng.uniform(.022,.035)*scale)

def foliage():
    # Main climbing stem goes around the left lamp, up to the moulding and
    # across the edge of the roof. Slightly shorter shoots tumble from it.
    ivy([(-3.16,.04,2.092),(-3.104,.39,2.138),(-3.2,.78,2.114),
         (-3.109,1.14,2.099),(-3.251,1.57,2.143),(-3.35,1.94,2.174),
         (-3.287,2.26,2.189),(-3.38,2.56,2.229),(-3.328,2.96,2.267),
         (-3.256,3.21,2.211),(-3.34,3.52,2.232),(-3.197,3.929,2.338),
         (-2.94,3.983,2.341),(-2.48,3.921,2.38),(-2.12,3.977,2.343),
         (-1.79,3.891,2.372)],.022,1.12,1.43,flowers=.17)
    ivy([(-3.12,.378,2.124),(-2.985,.688,2.14),(-2.904,1.08,2.13),
         (-2.736,1.178,2.116),(-2.584,1.43,2.111)],.009,.79,1.13,flowers=.20)
    ivy([(-3.24,1.546,2.145),(-3.078,1.503,2.141),(-2.93,1.372,2.165),
         (-2.816,1.432,2.163)],.006,.73,1.08,flowers=.32)
    ivy([(-3.338,3.54,2.217),(-3.369,3.668,2.015),(-3.368,3.781,1.698),
         (-3.41,3.707,1.113),(-3.387,3.808,.631),(-3.376,3.68,.317)],
        .011,.96,1.31,LEFT,.15)
    ivy([(-3.407,3.723,1.122),(-3.363,3.51,1.206),(-3.391,3.13,1.11),
         (-3.365,2.869,1.21),(-3.407,2.624,1.038)],.006,.86,1.15,LEFT,.11)
    ivy([(-3.18,.759,2.12),(-3.357,.968,1.962),(-3.366,1.371,1.922),
         (-3.42,1.729,1.671),(-3.42,2.12,1.625),(-3.362,2.407,1.355),
         (-3.37,2.89,1.459)],.012,1.01,1.38,LEFT,.09)
    # Irregular trailing tips remain well clear of the gilded wordmark.
    for x,y,d,scale in [(-3.207,3.91,.878,1.05),(-3.007,3.947,.65,.84),
                        (-2.834,3.962,.354,.85),(-2.616,3.934,.257,.83),
                        (-2.392,3.951,.569,.89),(-2.134,3.969,.215,.71)]:
        ivy([(x,y,2.344),(x+.093,y-d*.31,2.386),(x+.026,y-d*.76,2.296),
             (x+.117,y-d,2.372)],.008,scale,1.37,flowers=.20)
    # A few new runners on the opposite pier, with no matching upper mass.
    ivy([(3.215,.03,2.095),(3.166,.393,2.124),(3.235,.88,2.102),
         (3.181,1.266,2.129),(3.298,1.604,2.163),(3.354,1.926,2.113),
         (3.311,2.204,2.176),(3.382,2.48,2.163)],.014,.94,1.13,flowers=.12)
    ivy([(3.201,.763,2.119),(3.038,.86,2.128),(2.961,1.112,2.123),
         (2.688,1.252,2.107)],.007,.8,.96,flowers=.21)
    ivy([(3.223,.82,2.126),(3.412,1.032,1.817),(3.412,1.266,1.678),
         (3.422,1.478,1.474)],.008,.93,1.23,X,.12)

brass = 'BC8645'
gold = 'E8B662'
metal = '383F38'
pine = '254E44'
cream = 'FFF1CE'

def ring(p,u,v,radius,wire,tone,N=38,M=6):
    """A circular chain link or bead of metal, in the local u/v plane."""
    w=cross(u,v)
    for j in range(N+1):
        a=2*pi*(j%N)/N
        h=add(mul(u,cos(a)),mul(v,sin(a)))
        circle=[position(p,h,radius+wire*cos(2*pi*k/M),w,wire*sin(2*pi*k/M)) for k in range(M)]
        if j:
            for k in range(M):
                m.quad(last[k-1],circle[k-1],circle[k],last[k],tone)
        last=circle

def bean(center,tilt,side,scale):
    """Two raised porcelain halves interrupted by the curved split of a bean."""
    u=(cos(tilt)*side,sin(tilt),0)
    v=(-sin(tilt)*side,cos(tilt),0)
    n=(0,0,side)
    for k in (-1,1):
        for j in range(25):
            a=pi*j/24
            z=-cos(a)
            w=sin(a)
            crease=.022*sin(3.75*z)*w
            def pt(s,h):
                x=crease*(1.-s)+k*w*(.006+.059*s)
                return position(center,u,scale*x,v,z*.123*scale,n,scale*h*w)
            section=[pt(0,.009),pt(.23,.026),pt(.59,.032),pt(.90,.022),pt(1.,.007)]
            if j:
                for i in range(4):
                    shade=cream if i in (1,2) else 'E6B976'
                    if j>1:
                        patch(last[i],last[i+1],section[i+1],n,shade)
                    if j<24:
                        patch(last[i],section[i+1],section[i],n,shade)
                for i in (0,-1):
                    depth=mul(n,-.012)
                    m.face([last[i],section[i],add(section[i],depth),add(last[i],depth)],center,brass)
            last=section

def bracket():
    x,y,z=-3.831,2.369,1.773
    # Fixed iron wall plate and square bar with a scrolled support.
    m.box((-3.291,2.87,z),(.106,.508,.148),metal,bevel=.015)
    m.box((-3.349,2.87,z),(.035,.432,.113),brass,bevel=.012)
    for j in (-1,1):
        for k in (-1,1):
            m.ball((-3.377,2.87+j*.172,z+k*.031),(.015,.018,.018),gold,8,4)
    m.box((-3.792,2.957,z),(.899,.04,.045),metal,bevel=.006)
    m.box((-3.796,2.984,z),(.898,.014,.043),brass,bevel=.004)
    m.ball((-4.241,2.963,z),.048,brass,14,8)
    m.beam((-4.255,2.963,z),(-4.338,2.963,z),.017,metal,10)
    m.ball((-4.342,2.963,z),.024,gold,10,6)
    scroll=[(-3.345,2.649,z),(-3.436,2.667,z),(-3.549,2.763,z),(-3.705,2.872,z),
            (-3.876,2.935,z),(-4.041,2.907,z),(-4.113,2.813,z),(-4.056,2.761,z),
            (-3.978,2.808,z),(-4.015,2.849,z)]
    stem(curve(scroll,.017),.018,metal,.010,8)
    m.ball(scroll[-1],.022,gold,10,5)
    scroll=[(-3.414,2.944,z),(-3.487,2.91,z),(-3.516,2.835,z),(-3.471,2.79,z),
            (-3.424,2.811,z),(-3.438,2.848,z)]
    stem(curve(scroll,.013),.012,metal,.009,8)
    m.ball(scroll[-1],.018,brass,10,5)
    for j in (-1,1):
        xx=x+.139*j
        m.box((xx,2.96,z),(.042,.076,.065),brass,bevel=.007)
        for i in range(8):
            ring((xx,2.918-i*.0436,z),X if i%2==0 else Z,Y,.027,.0055,
                 brass if i in (0,7) else metal,16,5)
        m.beam((xx,2.564,z),(xx,2.616,z),.016,gold,10)
    center=(x,y,z)
    # Rounded spun brass rim around a dark green enamel disc.
    m.cyl(center,.282,.079,metal,64,rot=(90,0,0))
    m.cyl(center,.271,.088,brass,64,rot=(90,0,0))
    m.cyl(center,.251,.093,pine,64,rot=(90,0,0))
    for s in (-1,1):
        ring((x,y,z+s*.041),X,Y,.266,.009,gold,64,7)
        ring((x,y,z+s*.047),X,Y,.233,.0035,brass,64,5)
        for k in (-1,1):
            m.ball((x+.206*k,y,z+s*.048),(.009,.009,.006),gold,9,5)
        # Antique bean motif and two small four-point crest ornaments.
        bean((x-.072*s,y+.015,z+s*.048),.52,s,.966)
        bean((x+.075*s,y-.024,z+s*.048),-.621,s,.87)
        for k in (-1,1):
            p=(x,y+.17*k,z+s*.051)
            for a in (-1,1):
                for d in (-1,1):
                    u=add(p,(a*.031,0,0))
                    v=add(p,(0,d*.037,0))
                    mid=add(p,(a*.008,d*.009,s*.003))
                    peak=add(p,(0,0,s*.009))
                    patch(peak,u,mid,Z if s==1 else mul(Z,-1),gold)
                    patch(peak,mid,v,Z if s==1 else mul(Z,-1),gold)
    m.cyl((x,y-.291,z),.021,.028,metal,14)
    m.ball((x,y-.313,z),(.021,.029,.021),gold,12,6)

def build():
    foliage()
    bracket()
    count=len(m.indices)//3
    assert count<=50000
    assert all(abs(length(p[3:6])-1.)<1e-6 and all(0<=c<=1 for c in p[6:]) for p in m.verts)
    for i,j,k in zip(*[iter(m.indices)]*3):
        a,b,c=(m.verts[t] for t in (i,j,k))
        assert dot(cross(sub(b,a),sub(c,a)),a[3:6])>0
    print(m.save('accents'),'triangles,',leaf_count,'ivy leaves,',flower_count,'flowers')

if __name__=='__main__':
    build()
