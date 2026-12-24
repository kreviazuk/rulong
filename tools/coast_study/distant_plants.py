"""Low-detail coast foliage. Reuse the near plants' random stream and silhouettes.
Run python3 -B tools/coast_study/distant_plants.py. Only far_*.glb are written.
"""
import sys
from math import cos, sin, pi, tau, isfinite
from pathlib import Path
from contextlib import contextmanager
from random import Random
sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'cafe_study'))
import palms as p
import flora as f
import mesh
from mesh import sub, add, mul, unit, mid, rgb, cross, dot, length
from palms import mix, radial, UP
OUT=HERE.parents[1]/'assets'/'coast'/'mesh'

@contextmanager
def hook(module,name,fn):
    old=getattr(module,name)
    setattr(module,name,fn)
    try:yield old
    finally:setattr(module,name,old)

def tri(m,a,b,c,tone):
    if length(cross(sub(b,a),sub(c,a)))>1.e-8:
        m.tri(a,b,c,tone)

def band(m,pts,cols):
    # Face the normal along the geometric patch, including the folded tips.
    a,b,c,d=pts
    n=unit(cross(sub(b,a),sub(c,a)))
    if length(n)>.98:
        f.patch(m,pts,[n]*4,cols,(0,1,2,0,2,3))

def palm(small):
    # Sample each original pinna where its curve bends. Keep all 31 fronds:
    # groups of neighbouring blades share the same feather-shaped patch.
    stem=[]
    sprays=[]
    def sample(m,rows,loop=False):
        if loop and len(rows)>17:stem.extend(rows)
        elif len(rows)==17:
            sprays.append(([mid([v[0] for v in row]) for row in rows],[],[]))
        else:
            path,left,right=sprays[-1]
            root=rows[0][1][0]
            closest=min(range(16),key=lambda i:length(sub(root,path[i])))
            facing=dot(sub(rows[0][2][0],rows[0][0][0]),sub(path[closest+1],path[closest]))
            (left if facing<0 else right).append(rows)
    with hook(p,'skin',sample):p.palm(small)
    m=mesh.Model()
    # Eight rings preserve the flared base, two bends and the swollen crown.
    levels=[0,.024,.09,.25,.43,.605,.764,.923,1.]
    p.skin(m,[[stem[round(t*(len(stem)-1))][k] for k in (0,2,4,6,9,11)] for t in levels],True)
    for index,(path,left,right) in enumerate(sprays):
        count=7 if index not in (0,1,28,29,30) else 5
        for side,sprigs in enumerate((left,right)):
            for i in range(count):
                first=round(i*len(sprigs)/count)
                last=round((i+1)*len(sprigs)/count)-1
                a=sprigs[first]
                b=sprigs[last]
                # Compact strips follow the curving midrib. Their split tips
                # deliberately leave small, uneven gaps against the sky.
                u,v=round(16*i/count),round(16*(i+1)/count)
                start,end=path[u],path[v]
                low=mix(a[2][1][0],a[3][1][0],.44)
                high=b[3][1][0]
                base=mid([leaf[1][1][1] for leaf in sprigs[first:last+1]])
                cols=[mul(base,.68),base,b[3][1][1],a[2][1][1]]
                points=[start,end,high,low]
                if not side:
                    points.reverse()
                    cols.reverse()
                band(m,points,cols)
    crown=stem[-1]
    heart=mid([a for a,b in crown])
    k=.725 if small else 1.
    m.ball(add(heart,(0,-.211*k,0)),mul((.35,.383,.35),k),'6C662D',7,4)
    return m

def bush():
    blades=[]
    def sample(m,rows,loop=False):blades.append(rows)
    with hook(p,'skin',sample):p.sea_grape()
    m=mesh.Model()
    for i in range(20):
        group=blades[24*i:24*(i+1)]
        fork=mid([leaf[0][3][0] for leaf in group[::6]])
        tri(m,(0,0,0),mul(radial(i*p.golden),.11),fork,'6C5033')
        for j in range(4):
            first=group[6*j][0][3][0]
            last=group[6*j+5][0][3][0]
            tri(m,fork,add(first,(0,.023,0)),last,'6B653A')
        for j,leaf in enumerate(group):
            if j in (2,14):continue
            pts=[leaf[r][k] for r,k in [(0,3),(3,0),(6,3),(3,6)]]
            center=mid([v for v,c in pts])
            band(m,[mix(center,v,1.181) for v,c in pts],[c for v,c in pts])
    return m

def tree():
    # Retain exact branching angles. Form each tuft from the source spray's
    # extreme leaves and interpolate its original normals and colour gradient.
    main=[]
    sprays=[]
    def branch(model,points,radii,sides):
        if sides in (6,10):main.append((points,radii))
        if sides==4:sprays.append([])
        original(model,points,radii,sides)
    def gather(model,points,normals,colors,indices):
        if len(points)==6:sprays[-1].extend(zip(points,normals,colors))
    with hook(f,'limb',branch) as original,hook(f,'patch',gather):f.tree(0)
    m=mesh.Model()
    f.rng.seed(10218)
    for points,radii in main:
        if len(points)>4:
            f.limb(m,points[:-2],radii[:-2],6)
        else:
            f.limb(m,[points[i] for i in (0,1,3)],[radii[i] for i in (0,1,3)],3)
    for j,spray in enumerate(sprays):
        center=mid([pt for pt,n,c in spray])
        col=mid([c for pt,n,c in spray])
        def end(axis):
            # Outermost tips on the same branch, not a generic billboard.
            pt,n,c=max(spray,key=lambda item:dot(sub(item[0],center),axis))
            # A single diagonal leaf can be the highest and widest tip.
            # Pull a little towards the sample axis to keep a rounded crown.
            guide=add(center,mul(axis,dot(sub(pt,center),axis)))
            return mix(center,mix(pt,guide,.39),1.083),unit(add(mul(n,.91),axis)),mix(col,c,.84)
        ring=[end(radial(j*2.4+i*pi/2)) for i in range(4)]
        for s in (1,-1):
            pole=end((0,s,0))
            for i in range(4):
                pts,norms,cols=zip(pole,ring[i],ring[i-1])
                f.patch(m,pts,norms,cols,(0,1,2) if s>0 else (0,2,1))
    return m

def garden(planter):
    # Reconstruct the exact nursery positions, heights and blossom colours
    # while replacing the dense leaf sprays and petals with small fans.
    m=mesh.Model()
    rng=Random(102)
    foliage=[]
    flowers=[]
    trails=[]
    def leaves(source,base,r,count,palette,grass=False):
        foliage.append((base,r,count,palette,grass))
        make_leaves(source,base,r,count,palette,grass)
    def flower(source,base,height,diameter,yellow=False):
        mark=len(source.verts)
        make_flower(source,base,height,diameter,yellow)
        heart=source.verts[mark+2][:3]
        flowers.append((base,heart,diameter,yellow))
    def spike(source,base,height):
        mark=len(source.verts)
        make_spike(source,base,height)
        top=source.verts[mark+2][:3]
        flowers.append((base,top,0,False))
    def trail(source,x,depth):
        mark=len(source.verts)
        make_trail(source,x,depth)
        trails.append([source.verts[mark+9*i+2][:3] for i in range(12)])
    with hook(f,'foliage',leaves) as make_leaves,hook(f,'daisy',flower) as make_flower, \
         hook(f,'lavender',spike) as make_spike,hook(f,'cascade',trail) as make_trail:
        f.garden(planter)
    x,z=(.836,.199) if planter else (.774,1.764)
    m.quad((-x,0,z),(x,0,z),(x,0,-z),(-x,0,-z),'4A5928')
    for j,(base,r,count,palette,grass) in enumerate(foliage):
        if grass and count==8 and j%3:continue
        n=6 if planter else 2 if count==8 else 4
        for i in range(n):
            a=rng.random()*.46+j*2.4+i*tau/n
            spread=r*rng.uniform(.49,1.15)
            end=add(base,radial(a,spread,r*rng.uniform(.55,1.32)))
            side=radial(a+pi/2,r*(.49 if grass else .615))
            hue=f.ramp(palette,rng.uniform(.31,.76))
            f.patch(m,[sub(base,side),add(base,side),end],[radial(a,.6,1)]*3,
                    [mul(hue,.43),mul(hue,.69),mul(hue,1.17)],(0,1,2))
    for j,(base,heart,d,yellow) in enumerate(flowers):
        tri(m,sub(base,(.009,0,0)),add(base,(.009,0,0)),heart,'71933D')
        if not d:
            p=mix(base,heart,.515)
            side=(.028,.006,.011)
            band(m,[p,sub(mix(p,heart,.48),side),heart,add(mix(p,heart,.48),side)],
                 [rgb(k) for k in ('493886','7972B9','BDABEA','8B70CE')])
            continue
        normal=unit((rng.uniform(-.56,.56),1,rng.uniform(.1,.96)))
        u=unit(cross(normal,(1,0,0)))
        v=cross(normal,u)
        points=[add(heart,mul(add(mul(u,cos(a)),mul(v,sin(a))),d*.6))
                for a in (j+k*tau/5 for k in range(5))]
        tint=rgb('FFD13A' if yellow else 'FFFAEB')
        for k in range(5):
            f.patch(m,[heart,points[k-1],points[k]],[normal]*3,
                    [rgb('EDA314'),tint,tint],(0,1,2))
    for nodes in trails:
        for i,(a,b) in enumerate(zip(nodes,nodes[1:])):
            tip=add(a,((1 if i%2 else -1)*.091,-.034,.052))
            tri(m,a,b,tip,f.ramp(f.CREEPER,rng.random()*.56+.31))
    return m

def save(name,m):
    assert 0<len(m.indices)//3<1000 and max(m.indices)<len(m.verts)
    assert all(isfinite(n) for v in m.verts for n in v)
    assert all(abs(length(v[3:6])-1)<.0001 for v in m.verts)
    assert all(0<=n<=1 for v in m.verts for n in v[6:])
    # The foliage shader shades both sides and reverses back-facing normals.
    for i in range(0,len(m.indices),3):
        a,b,c=(m.verts[j] for j in m.indices[i:i+3])
        n=cross(sub(b,a),sub(c,a))
        assert length(n)>1e-9
        if dot(n,a[3:6])<0:
            m.indices[i+1],m.indices[i+2]=m.indices[i+2],m.indices[i+1]
    mesh.out=OUT
    print(name,m.save('far_'+name),'triangles')

if __name__=='__main__':
    OUT.mkdir(exist_ok=True,parents=True)
    save('palm_a',palm(False))
    save('palm_b',palm(True))
    save('coastal_bush',bush())
    save('tree_a',tree())
    save('planter',garden(True))
    save('verge',garden(False))
