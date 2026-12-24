"""Close-up geometry for the street cast, in the film puppets' +Z coordinates."""
from collections import defaultdict
from math import cos, sin, sqrt, tau

from mesh import Model, add, sub, mul, dot, unit, rgb
import people

# Material families above the legacy 0..7 range in actors.gdshader.
AQUA, AMBER, RUBY = range(8,11)
SKIN, CLOTH, HAIR, DETAIL = range(12,16)
EYELINE = 1.294


def interpolate(a,b,t):
    return tuple(x+(y-x)*t for x,y in zip(a,b))


def smooth_profile(rows):
    # Cubic mid-sections round off the jaw and forehead while retaining the
    # film's fitted bangs and ears. Keep y monotonic for fitting the decals.
    profile=[]
    for i,(a,b) in enumerate(zip(rows,rows[1:])):
        left=rows[max(0,i-1)]
        right=rows[min(len(rows)-1,i+2)]
        mid=interpolate(a,b,.5)
        profile.extend([a,(mid[0],)+tuple(m+(x+y-l-r)/16
                       for m,x,y,l,r in zip(mid[1:],a[1:],b[1:],left[1:],right[1:]))])
    profile.append(rows[-1])
    return profile


HEAD=smooth_profile([(*row,*([0]*(5-len(row)))) for row in people.HEAD])


def depth(x,y):
    for a,b in zip(HEAD,HEAD[1:]):
        if y<=b[0]:
            _,w,d,_,z=interpolate(a,b,(y-a[0])/(b[0]-a[0]))
            return z+d*sqrt(max(0.,1.-(x/w)**2))
    raise ValueError('Facial feature outside head profile')


def face(m,index):
    skin,hair,*_=people.CAST[index]
    feminine=index in people.FEMALE
    def finish(start,kind):
        for j in range(start,len(m.verts)):
            m.verts[j]+=kind,
    start=len(m.verts)
    people.form(m,HEAD,skin,40)
    for s in (-1,1):
        m.ball((s*.290,1.269,.011),(.052,.067,.051),skin,12,8)
        m.ball((s*.309,1.262,.048),(.022,.034,.011),people.mix(skin,'e26e4e',.38),10,6)
    m.ball((0,1.237,.277),(.020,.017,.017),people.mix(skin,'ef9174',.29),14,9)
    finish(start,SKIN)

    # Fitted domes sit flush against the cheek. Pigment and catchlights
    # follow the curve of each eye rather than floating on a single plane.
    def stamp(x,y,w,h,z,kind,color,n=20,dome=0.,gradient=None):
        start=len(m.verts)
        eye=kind in (AQUA,AMBER,RUBY)
        rings=6 if eye else (3 if gradient else 2)
        def point(a,r):
            u=x+w*r*cos(a)
            v=y+h*r*sin(a)
            return u,v,depth(u,v)+z+dome*(1.-r*r)**(2 if eye else 1)
        prev=[]
        for k in range(1,rings+1):
            row=[point(tau*j/n,k/rings) for j in range(n)]
            for j in range(n):
                if k==1:m.tri(point(0,0),row[j-1],row[j],color)
                else:m.quad(prev[j-1],row[j-1],row[j],prev[j],color)
            prev=row
        if gradient:
            for j in range(start,len(m.verts)):
                v=m.verts[j]
                m.verts[j]=v[:6]+gradient((v[0]-x)/w,(v[1]-y)/h)
        finish(start,kind)

    def arc(x,y,w,height,thickness,z,color,kind=DETAIL,slope=0.):
        start=len(m.verts)
        strip=[]
        for j in range(-7,8):
            f=j/7
            a=x+w*f
            b=y+f*f*height+f*slope
            r=thickness*(1.-.83*f*f)
            strip.append(((a,b-r,depth(a,b-r)+z),(a,b+r,depth(a,b+r)+z)))
        people.ribbon(m,strip,color)
        finish(start,kind)

    for s in (-1,1):
        if index in (1,11,20):
            m.ball((s*.313,1.219,.046),(.016,.018,.015),people.GOLD,10,5)
        blush=people.mix(skin,'fa565a',.52 if feminine else .39)
        stamp(s*.187,1.225,.046,.022,.0026,SKIN,blush,
              gradient=lambda u,v:interpolate(rgb(blush),rgb(skin),.78*(u*u+v*v)))
        for dx,dy,r in ((-.018,.003,.0045),(.000,-.004,.004),(.013,.006,.0035)):
            stamp(s*(.183+dx),1.227+dy,r,r,.004,DETAIL,people.mix(skin,'92352a',.59),8)
        stamp(s*.163,1.231,.008,.0038,.0043,DETAIL,'ffd1ac',8)
        x,y=.116*s,EYELINE
        # Use a single convex cornea for the iris, lashes and two catchlights.
        # The shader reconstructs local x from the fraction of the UV material
        # tag, y from the blink seam. Keep the real skin colour at the margin.
        kind=RUBY if index==16 else (AQUA if index in (0,13,19) else AMBER)
        start=len(m.verts)
        stamp(x,y,.061,.067,.0017,kind,skin,36,.012)
        for j in range(start,len(m.verts)):
            v=m.verts[j]
            m.verts[j]=v[:9]+(kind+.43*(v[0]-x)/.061,)
        arc(x,y+.083,.044,-.013,.0085,.007,people.mix(hair,'261625',.66),DETAIL,-s*.005)
    mouth=people.mix(skin,'54192d',.85)
    if index in (1,11,16,18):
        stamp(0,1.180,.034,.022,.005,DETAIL,mouth)
        stamp(.001,1.172,.023,.010,.008,DETAIL,'f4786e')
    else:
        arc(0,1.173,.045,.016,.0058,.006,mouth,DETAIL,.003)


def puff(model):
    """One Phong subdivision pass over locks. Midpoints shared across shades
    avoid cracks between the root shadow and each brightly lit tip."""
    normals=defaultdict(lambda:(0.,0.,0.))
    for v in model.verts:
        normals[v[:3]]=add(normals[v[:3]],v[3:6])
    normals={p:unit(n) for p,n in normals.items()}
    def midpoint(a,b):
        m=mul(add(a,b),.5)
        for p in (a,b):
            n=normals[p]
            m=add(m,mul(n,.170*dot(sub(p,b if p==a else a),n)))
        return m
    result=Model()
    for i in range(0,len(model.indices),3):
        tri=[model.verts[j] for j in model.indices[i:i+3]]
        a,b,c=[v[:3] for v in tri]
        x,y,z=midpoint(a,b),midpoint(b,c),midpoint(c,a)
        for t in [(a,x,z),(b,y,x),(c,z,y),(x,y,z)]:
            result.tri(*t,tri[0][6:9])
    return result


def coat(m,index):
    if index!=0:return
    # Canvas backpack: stitched handle, rolled pocket piping, brass pulls.
    teal='1e6769'
    for s in (-1,1):
        m.beam((s*.063,.977,-.186),(s*.051,1.019,-.186),.012,teal)
        m.box((s*.134,.838,.126),(.057,.049,.019),teal,(0,23*s,0),.004)
        m.ball((s*.063,.946,.163),(.010,.010,.007),'b87830',10,5)
        m.beam((s*.063,.946,.163),(s*.052,.878,.157),.0057,'ffebbf')
        m.cyl((s*.052,.876,.157),.009,.020,'da8931',10)
        m.beam((s*.16,.787,-.328),(s*.16,.873,-.328),.004,teal,6)
    m.beam((-.051,1.019,-.186),(.051,1.019,-.186),.012,teal)
    m.beam((-.129,.763,-.323),(.129,.763,-.323),.005,teal,6)
    for j in range(-6,7):
        x=.017*j
        m.box((x,.626,-.336),(.010,.003,.003),'ffca65')
    m.box((-.069,.688,-.351),(.012,.022,.004),'cf833a',bevel=.001)
    m.box((.001,.902,.163),(.014,.035,.007),'ffbd53',bevel=.002)
    # Two slanted welt pockets below the straps.
    for s in (-1,1):
        m.beam((s*.060,.600,.151),(s*.092,.674,.142),.007,'e18c23',6)


def shoes(m,index,s):
    if index not in (0,16):return
    x=.10*s
    c='188c86' if index==0 else '922039'
    for y,z in ((.129,.102),(.111,.132)):
        m.beam((x-.034,y,z),(x+.034,y,z),.0054,people.MILK,7)
        for side in (-1,1):
            m.ball((x+side*.035,y,z),.0066,c,7,4)
    for side in (-1,1):
        m.beam((x+side*.085,.061,-.019),(x+side*.084,.091,.030),.006,c,6)
    m.box((x,.076,-.101),(.046,.012,.006),'ffc362',bevel=.002)


class Traveller(Model):
    """Close-up pass for Alex's coat, hands and hair core."""
    def ball(self,center,radii,color,sides=10,rings=6,rot=(0,0,0)):
        x,y,z=center
        if y==1.003:
            center=(.96*x,1.003,.038)
            radii=(.094,.076,.145)
            sides,rings=24,14
        elif y==.992:
            sides,rings=22,10
        elif y==1.451:
            # Keep the inner hair cap behind the curved forehead.
            center=(0,1.477,-.058)
            radii=(.309,.203,.262)
        elif .50<y<.70:
            sides,rings=14,9
        super().ball(center,radii,color,sides,rings,rot)


def fringe(hair):
    # Ease front locks into the crown and blend pigment from tips to roots.
    # A light surface relaxation takes the facets out of the swept bangs.
    def point(v):return tuple(round(u,7) for u in v[:3])
    neighbours=defaultdict(set)
    for i in range(0,len(hair.indices),3):
        tri=[point(hair.verts[j]) for j in hair.indices[i:i+3]]
        for j,p in enumerate(tri):
            neighbours[p].update((tri[j-1],tri[(j+1)%3]))
    crown=rgb(people.CAST[0][1])
    def ease(t):
        t=max(0.,min(1.,t))
        return t*t*(3-2*t)
    for i,v in enumerate(hair.verts):
        ring=neighbours[point(v)]
        centre=tuple(sum(col)/len(col) for col in zip(*sorted(ring)))
        x,y,z=interpolate(point(v),centre,.245)
        root=ease((y-1.54)/.131)*ease((z-.10)/.084)
        tint=interpolate(v[6:9],crown,ease((y-1.35)/.25)*.73)
        hair.verts[i]=(x,y-.005*root,z-.014*root)+v[3:6]+tint
