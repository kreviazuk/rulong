"""Ruby's seashore bedroom. Coordinates in metres, Y up, +Z toward the open wall."""
from math import sin, cos, tau, pi, sqrt, copysign, exp, radians, isfinite
from pathlib import Path
from random import Random
import mesh
from mesh import add, sub, mul, dot, cross, unit, length, rgb, transform

OAK='DCAC78'
EDGE='F2CC98'
HONEY='B27A4B'
SHADE='855738'
PAPER='FFF3D8'
SHELL='F6E5CB'
PEACH='F79E81'
ROSE='CB6564'
RUST='AC5150'
MINT='83BDA9'
LAGOON='397A7A'
INDIGO='274558'
GOLD='DA9D4D'
ESPRESSO='4A312A'
Y=(0,1,0)
Z=(0,0,1)
X=(1,0,0)
BED_X=4.68


def tint(c,d):
    return tuple(min(1,max(0,t*d)) for t in (rgb(c) if isinstance(c,str) else c))


def surface(m,rows,wrap=False,flip=False):
    """Rows of (position, linear RGB). Shared normals follow fabric creases."""
    base=len(m.verts)
    h,w=len(rows),len(rows[0])
    for i,row in enumerate(rows):
        for j,(p,c) in enumerate(row):
            a=(j-1)%w if wrap else max(0,j-1)
            b=(j+1)%w if wrap else min(w-1,j+1)
            dx=sub(row[b][0],row[a][0])
            dy=sub(rows[min(i+1,h-1)][j][0],rows[max(0,i-1)][j][0])
            n=unit(cross(dx,dy) if flip else cross(dy,dx))
            m.verts.append((*p,*n,*c))
            if i==h-1 or (not wrap and j==w-1):continue
            k=base+i*w+j
            q=base+i*w+b
            m.indices.extend((k,q,q+w,k,q+w,k+w) if flip else (k,k+w,q+w,k,q+w,q))


def soft(m,p,xyz,c,rot=(0,0,0),square=.48,steps=18,rings=10):
    """A lightly pinched cotton cushion or stuffed toy section."""
    t=transform(p,rot)
    def signed(x):return copysign(abs(x)**square,x)
    rows=[]
    for i in range(rings+1):
        h=(i/rings-.5)*(pi-.0001)
        dy=signed(sin(h))
        cross_section=signed(cos(h))
        row=[]
        for j in range(steps):
            a=j*tau/steps
            fold=1.-.046*exp(-abs(dy)*12) if square<.8 else 1.
            x=xyz[0]*signed(cos(a))*cross_section*fold
            z=xyz[2]*signed(sin(a))*cross_section*fold
            point=t((x,dy*xyz[1],z))
            row.append((point,tint(c,.93+.07*dy-.055*(i==rings//2))))
        rows.append(row)
    surface(m,rows,True)
    for row in (rows[0],rows[-1]):
        m.face([v[0] for v in row],p,c)


def tube(m,points,r,c,n=6):
    prev=None
    for i,p in enumerate(points):
        axis=unit(sub(points[min(i+1,len(points)-1)],points[max(0,i-1)]))
        ref=(Y if abs(axis[1])<.9 else Z) if prev is None else u
        u=unit(sub(ref,mul(axis,dot(ref,axis))))
        v=cross(u,axis)
        ring=[add(p,mul(add(mul(u,cos(j*tau/n)),mul(v,sin(j*tau/n))),r)) for j in range(n)]
        if prev:
            for k in range(n):m.quad(prev[k-1],ring[k-1],ring[k],prev[k],c)
        prev=ring


def ring(m,center,a,b,outer,inner,c,n=28):
    def pt(i,r):
        return add(center,mul(add(mul(a,cos(i*tau/n)),mul(b,sin(i*tau/n))),r))
    for i in range(n):
        m.quad(pt(i,inner),pt(i,outer),pt(i+1,outer),pt(i+1,inner),c)


def disk(m,p,r,c,n=20):
    m.cyl(p,r,.005,c,n,rot=(90,0,0))


def bed(m):
    x=BED_X
    for s in (-1,1):
        for z in (-3.538,-1.395):
            m.cyl((x+s*.765,.112,z),.041,.224,HONEY,10,.06)
        m.box((x+s*.819,.234,-2.47),(.082,.205,2.31),OAK,bevel=.014)
        m.box((x+s*.821,.321,-2.47),(.085,.031,2.31),EDGE,bevel=.007)
        # Thin reveal for the storage drawers under the mattress.
        for z in (-1.901,-2.983):
            m.box((x+s*.861,.223,z),(.018,.145,1.003),EDGE,bevel=.006)
            m.box((x+s*.874,.231,z),(.025,.027,.151),HONEY,bevel=.006)
    m.box((x,.254,-2.47),(1.618,.122,2.24),SHADE,bevel=.022)
    m.box((x,.222,-1.342),(1.713,.218,.082),OAK,bevel=.024)
    m.box((x,.226,-1.293),(1.488,.139,.024),EDGE,bevel=.011)
    m.box((x,.442,-2.452),(1.626,.236,2.206),SHELL,bevel=.049)
    m.box((x,.506,-2.452),(1.632,.014,2.207),'DBBF9D',bevel=.006)
    # Steam-bent oak arch, cream padded inset and upholstered ribs.
    m.box((x,.594,-3.586),(1.713,.832,.126),OAK,bevel=.041)
    for s in (-1,1):
        m.cyl((x+s*.808,.614,-3.587),.054,.945,HONEY,10)
        m.ball((x+s*.808,1.105,-3.587),.062,EDGE,10,6)
    crown=[(x+.81*cos(t),.981+.236*sin(t),-3.589) for t in (k*pi/20 for k in range(21))]
    m.poly(crown,OAK)
    tube(m,crown,.034,EDGE,7)
    for i in range(-4,5):
        h=.475+.14*(1.-(i/4.15)**2)
        soft(m,(x+i*.168,.547+h/2,-3.506),(.084,h/2,.043),'EECDA5',square=.55,steps=10,rings=6)
    # Offset shams at the head of the bed.
    for s in (-1,1):
        pos=(x+.378*s,.69,-3.232)
        rot=(22+2*s,4*s,3*s)
        soft(m,pos,(.36,.111,.252),'FFF6E9',rot,.46,22,12)
        t=transform(pos,rot)
        for edge in (-1,1):
            pts=[t((edge*.266,.1+.009*cos(2*k*pi/8-pi),-.162+.324*k/8)) for k in range(9)]
            tube(m,pts,.004,'CEA28D',4)
    soft(m,(5.12,.727,-3.014),(.214,.166,.084),MINT,(-12,-11,-6),.56)
    for s in (-1,1):
        m.ball((5.12+s*.086,.752,-2.938),(.01,.014,.009),INDIGO,7,4)
    tube(m,[(5.09,.737,-2.928),(5.119,.721,-2.928),(5.148,.739,-2.928)],.004,INDIGO,5)


def bunny(m):
    """A sit-up rabbit with two floppy ears, stitched muzzle and a neck bow."""
    t=transform((4.32,.582,-2.984),(1,16,-3))
    fur='F4DCB8'
    def ell(p,size,c,rot=0,n=12):
        soft(m,t(p),size,c,(0,16,rot),.95,n,8 if n>10 else 6)
    ell((0,.136,.007),(.112,.148,.105),'CEA176',n=16)
    ell((0,.116,.062),(.083,.103,.058),PAPER)
    for s in (-1,1):
        ell((.086*s,.048,.084),(.058,.062,.089),fur,-s*10)
        ell((.089*s,.046,.153),(.039,.036,.023),'D18F7F',n=8)
        ell((.103*s,.14,.03),(.042,.083,.045),fur,s*22)
        angle=-s*(24 if s<0 else 12)
        ell((s*.077,.439,-.011),(.043,.133,.033),fur,angle)
        ell((s*.08,.454,.014),(.024,.096,.016),'ECA49D',angle,n=10)
    ell((0,.304,.014),(.15,.13,.122),fur,n=18)
    ell((0,.274,.117),(.066,.047,.031),PAPER)
    ell((0,.291,.146),(.017,.012,.009),'905449',n=9)
    for s in (-1,1):
        ell((s*.056,.32,.127),(.012,.014,.009),ESPRESSO,n=10)
        ell((s*.056-.003,.325,.134),(.004,.004,.003),'FFFFFF',n=6)
        ell((s*.088,.284,.113),(.019,.011,.006),'E69786',n=8)
        tube(m,[t((0,.284,.148)),t((s*.005,.268,.148)),t((s*.022,.269,.146))],.0027,ESPRESSO,4)
        ell((s*.031,.202,.104),(.034,.022,.018),LAGOON,s*17,n=9)
    ell((0,.202,.122),(.015,.015,.011),MINT,n=8)


def table(m):
    x,z=3.35,-3.28
    for s in (-1,1):
        for t in (-1,1):m.cyl((x+.227*s,.077,z+.178*t),.026,.154,HONEY,8,.035)
        m.box((x+s*.268,.342,z),(.046,.466,.459),OAK,bevel=.009)
    m.box((x,.131,z),(.554,.051,.461),OAK,bevel=.01)
    m.box((x,.342,z-.214),(.513,.436,.027),SHADE)
    m.box((x,.447,z),(.504,.203,.463),'C68E5C',bevel=.013)
    m.box((x,.449,z+.224),(.49,.174,.047),EDGE,bevel=.012)
    m.ball((x,.451,z+.265),.028,GOLD,10,5)
    m.box((x,.578,z),(.622,.061,.529),OAK,bevel=.018)
    for j,col in enumerate((LAGOON,PEACH,'E5BD5A')):
        m.box((x-.044+j*.012,.177+j*.044,z+.012),(.304-j*.013,.039,.316),col,bevel=.007)
        m.box((x-.044+j*.012,.177+j*.044,z+.172),(.123,.012,.005),PAPER)
    # Pleated lampshade and turned porcelain base.
    x-=.091
    z-=.031
    m.cyl((x,.617,z),.099,.019,GOLD,20)
    soft(m,(x,.728,z),(.102,.117,.102),'78AAA1',square=.874,steps=16)
    m.cyl((x,.843,z),.021,.143,GOLD,10)
    rows=[]
    for y,r in ((.841,.185),(.852,.185),(1.116,.118),(1.125,.118)):
        rows.append([((x+(r-.006*(i%2))*cos(i*tau/52),y,z+(r-.006*(i%2))*sin(i*tau/52)),
                       rgb('FFF1C1' if i%2 else 'FADDA4')) for i in range(52)])
    surface(m,rows,True)
    for y,r in ((.845,.185),(1.121,.118)):m.cyl((x,y,z),r,.012,'D9A66D',26)
    m.ball((x,1.136,z),.021,GOLD,10,4)
    tube(m,[(x+.113,.851,z+.044),(x+.113,.773,z+.044)],.002,HONEY,4)
    m.ball((x+.113,.768,z+.044),.008,GOLD,6,4)
    # Little travel clock.
    x,z=3.512,-3.151
    m.cyl((x,.717,z),.094,.06,ROSE,22,rot=(90,0,0))
    disk(m,(x,.717,z+.032),.081,PAPER)
    for i in range(12):
        a=i*tau/12
        disk(m,(x+.068*cos(a),.717+.068*sin(a),z+.036),.0048,INDIGO,5)
    for a in (.37,2.0):m.beam((x,.717,z+.043),(x+.05*cos(a),.717+.05*sin(a),z+.043),.0045,INDIGO,5)
    for s in (-1,1):
        m.beam((x+s*.037,.653,z),(x+s*.059,.607,z),.009,GOLD,6)
        m.ball((x+s*.066,.798,z),(.034,.022,.027),GOLD,8,4,(0,0,-26*s))


def pictures(m):
    # Framed pastel seascape and a small rainbow print.
    for x,y,w,h in [(4.707,1.94,1.236,.797),(3.48,1.736,.497,.628)]:
        m.box((x,y,-3.757),(w,h,.058),HONEY,bevel=.012)
        m.box((x,y,-3.727),(w-.033,h-.033,.029),EDGE,bevel=.008)
        m.box((x,y,-3.715),(w-.064,h-.064,.025),'FFFAE7')
    x,y=4.707,1.94
    m.box((x,y,-3.701),(1.045,.611,.008),'F8C7A1')
    disk(m,(x+.184,2.019,-3.692),.128,'FFF0B1',22)
    for i,col in enumerate(('DEA795','578D85','346675')):
        z=-3.683+i*.006
        for j in range(18):
            def edge(k):
                return (x-.522+1.044*k/18,y+.046*sin(k*.63+i)-.067*i+.053*cos(k*.342+2*i),z)
            a,b=edge(j),edge(j+1)
            m.quad((a[0],1.67,z),(b[0],1.67,z),b,a,col)
    m.box((x,1.742,-3.662),(1.045,.215,.01),'64B3B3')
    for j in range(16):
        m.box((x+.361*sin(j*1.91),1.648+j*.011,-3.653),(.058+.074*(j%3),.007,.003),
              'ABDDCF' if j%3 else 'F9D691')
    m.tri((x-.284,1.795,-3.647),(x-.11,1.795,-3.647),(x-.117,2.033,-3.647),PAPER)
    m.tri((x-.089,1.795,-3.647),(x+.034,1.795,-3.647),(x-.09,2.009,-3.647),'F48767')
    m.quad((x-.246,1.742,-3.641),(x+.005,1.742,-3.641),(x+.069,1.781,-3.641),(x-.291,1.781,-3.641),INDIGO)
    for j in range(3):
        p=(x-.302+j*.122,2.09+.037*(j%2),-3.655)
        tube(m,[add(p,(-.042,.019,0)),p,add(p,(.041,.022,0))],.006,LAGOON,4)
    for j,c in enumerate((ROSE,PEACH,'F7C259',MINT,LAGOON)):
        r=.173-j*.033
        pts=[(3.48-r,1.589,-3.681)]
        pts.extend((3.48-r*cos(k*pi/15),1.691+r*sin(k*pi/15),-3.681) for k in range(16))
        pts.append((3.48+r,1.589,-3.681))
        tube(m,pts,.014,c,6)
    disk(m,(3.574,1.922,-3.681),.033,'FCB84D',10)


def rug(m):
    # Oval braided jute, with concentric woven checks and edge tassels.
    x,z=4.19,-1.298
    cols=84
    def pt(r,j,h):
        a=tau*j/cols
        return (x+1.414*r*cos(a),h,z-.879*r*sin(a))
    m.poly([pt(.392,j,.013) for j in range(cols)],'DDB889')
    for k,col in enumerate(('E4B77D','F1D7AA','DAA871','E6C396','F7E4BF','DAB284',
                            '86AF9F','518981','F3DBB5','CCA072','EAC997','F2D8A9')):
        outer=.392+.608*(k+1)/12
        inner=.392+.608*k/12
        for j in range(cols):
            p,q=pt(inner,j,.014),pt(outer,j,.014)
            c=tint(col,.93+.06*((j+k)%3))
            if k==8 and j%4==0:c=rgb('70A190')
            m.quad(p,q,pt(outer,j+1,.014),pt(inner,j+1,.014),c)
    for j in range(cols):
        a=pt(.998,j,.011)
        b=pt(1.043,j+.32,.01)
        m.beam(a,b,.009,'E6C798',4)


def duvet(m,tidy):
    # A puffed cover with a rounded mattress return on the sides and foot.
    # Creases in the untidy version gather toward the lower right corner.
    cols,rows=40,36
    grid=[]
    for j in range(rows+1):
        v=j/rows
        line=[]
        for i in range(cols+1):
            u=i/cols*2-1
            edge=max(0.,(abs(u)-.85)/.15)
            foot=max(0.,(v-.888)/.112)
            x=BED_X+.946*u-.077*u*edge*edge
            z=-2.937+1.767*v-.089*foot*foot
            w=.5+.5*sin(12*u+7*v)
            loft=.015*sin(pi*5*u)**2*sin(pi*8*v)**2
            y=.635+.007*w+loft-.235*edge*edge-.231*foot*foot+.127*(edge*foot)**2
            shade=1.-.164*edge-.113*foot+.062*(w-.5)
            if tidy:
                y+=.008*sin(10*u+3*v)*cos(17*v)
                y+=.025*exp(-((v-.064)*27)**2)
            else:
                pull=exp(-((u+.483)/.725)**2)
                z+=(1-v)**1.54*(.15+.614*pull+.079*sin(7*u+9*v))
                x+=.043*sin(13*v+2*u)+.203*(1-v)**2-.118*u*(1-v)
                crease=sin(12*u-9*v+.97*sin(5*v))
                secondary=sin(24*v+4*u+1.7*cos(8*u))
                y+=.027+.025*sin(9*u+7*v)+.032*secondary+.089*max(0,crease)**2
                y+=.083*exp(-((v-.083)*19)**2)+.038*edge*sin(v*15)
                shade*=.909+.103*crease+.034*secondary
            c='F2A188'
            if j<4:c=('F4DEC5','FFF0D7','FFECD3','D97864')[j]
            if j==4:c='F4CEAE'
            line.append(((x,y,z),tint(c,shade)))
        grid.append(line)
    surface(m,grid)
    # Bind the open edges and expose the backing at the gathered folds.
    perimeter=grid[0]+[a[-1] for a in grid[1:]]+grid[-1][-2::-1]+[a[0] for a in grid[-2:0:-1]]
    hem=[]
    for h,c,scale in [(0,'F8AB92',1),(-.011,'FFE7C1',1.005),(-.027,'D96E65',1),(-.056,'B95E59',.979)]:
        hem.append([((BED_X+(x-BED_X)*scale,y+h,-2.1+(z+2.1)*scale),rgb(c)) for (x,y,z),_ in perimeter])
    surface(m,hem,True,True)
    # Place each embroidered motif directly on the triangles of the cover.
    def material_point(a,b,h=.004):
        i,j=int(a),int(b)
        s,t=a-i,b-j
        p=grid[j][i][0]
        d=grid[j+1][i+1][0]
        q=grid[j+1][i][0] if s<t else grid[j][i+1][0]
        v=add(mul(p,1-max(s,t)),add(mul(d,min(s,t)),mul(q,abs(s-t))))
        return add(v,(0,h,0))
    for j in range(6):
        for i in range(6):
            a=4+i*5.9+(j%2)*1.7
            b=6.56+j*4.55
            def star(k):
                angle=k*pi/5+j*.49+i*.82
                r=.479 if k%2 else .934
                return material_point(a+cos(angle)*r,b-sin(angle)*r)
            for k in range(10):
                m.tri(material_point(a,b),star(k),star(k+1),'FFEAD2' if (i+j)%4 else 'FED282')
    # Folded striped throw; the loose version slides diagonally to one side.
    throw=[]
    for j,c in enumerate(('37787C','E1DFBF','59998E','75B6A9','78B8A9','86C0AE','87BCAB','71B19E','F7DFB3','498C89','35746D')):
        row=[]
        for i in range(cols):
            y=23+j*.83
            if not tidy:y+=2.4*sin(i*.155)+.082*i-.149*j
            h=.023+.023*sin(pi*j/10)+.012*cos(i*.82)*sin(pi*j/10)
            if not tidy:h+=.039*(.5+.5*sin(i*.74+j*.46))
            row.append((material_point(i+.45,y,h),rgb(c)))
        throw.append(row)
    surface(m,throw)
    for i in range(1,cols-1):
        a=throw[-1][i][0]
        p=grid[33][i][0] if tidy else add(a,(.009*cos(i),-.061,.072))
        m.beam(a,p,.006,'FBE5B7',4)


def washer(m):
    # Local +Z is the circular door. Point it into the room at -X/+Z.
    t=transform((5.48,0,.62),(0,-67,0))
    def box(x,y,z,w,h,d,c,r=0):
        m.box(t((x,y,z)),(w,h,d),c,(0,-67,0),r)
    def wheel(x,y,z,r,d,c,n=32):
        m.cyl(t((x,y,z)),r,d,c,n,rot=(90,-67,0))
    for a in (-1,1):
        for b in (-1,1):box(a*.247,.033,b*.237,.071,.066,.087,'41474D',.009)
    box(0,.478,0,.663,.887,.689,'E6E8DF',.024)
    box(0,.922,0,.674,.056,.706,'F8F7ED',.012)
    box(0,.83,.334,.647,.135,.032,'C7D3D1',.006)
    box(-.212,.827,.35,.198,.117,.024,'F8F7ED',.005)
    box(-.211,.851,.367,.133,.021,.012,'7D9198',.005)
    wheel(-.022,.835,.364,.056,.052,'637580')
    wheel(-.022,.835,.395,.048,.026,'F2F3EF')
    box(-.022,.869,.409,.008,.026,.011,'607786')
    box(.189,.838,.357,.227,.082,.022,'273942',.009)
    for i in range(3):
        x=.131+i*.049
        for y in [.818,.856]:box(x,y,.37,.028,.006,.004,'86F1DE')
        for s in [-1,1]:box(x+s*.014,.837,.37,.006,.034,.004,'86F1DE')
    wheel(.286,.84,.369,.011,.009,'9EE6C7',10)
    for z,r,d,c in [(.347,.264,.047,'A0AEAF'),(.369,.252,.048,'FCFAF1'),
                    (.395,.228,.026,'6B7F89'),(.408,.209,.019,'C1CCCA'),(.42,.196,.018,'162933'),
                    (.428,.165,.016,'203C51'),(.433,.133,.012,'294E61')]:
        wheel(0,.456,z,r,d,c,38)
    for radius,start,stop,col in [(.146,.34,2.13,'7D9BA6'),(.126,.55,1.29,'9FBFC5'),(.138,3.57,5.63,'142E3B')]:
        pts=[t((radius*cos(a),.456+radius*sin(a),.443)) for a in [start+(stop-start)*j/12 for j in range(13)]]
        tube(m,pts,.007,col,5)
    box(.233,.456,.412,.034,.127,.03,'F8F9F4',.011)
    box(0,.135,.341,.639,.014,.015,'A6B5B5')
    box(.216,.088,.346,.119,.051,.013,'C7CFCA',.005)
    # Wall shelf and two tall bottles; leave the machine top open for folded laundry.
    m.box((5.787,1.578,.585),(.319,.056,.949),OAK,bevel=.009)
    for s in (-1,1):
        m.beam((5.928,1.325,.585+s*.313),(5.666,1.553,.585+s*.313),.017,HONEY,6)
    for z,h,c,label in [(.342,.294,'5E9B91','ECDAB4'),(.548,.226,'F0C293','A2634F')]:
        x=5.758
        m.cyl((x,1.61+h*.38,z),.078,h*.76,c,14)
        m.cyl((x,1.61+h*.82,z),.078,h*.12,c,14,.038)
        m.cyl((x,1.61+h*.94,z),.036,h*.12,PAPER,12)
        m.cyl((x,1.61+h*.392,z),.079,h*.26,label,14)
    m.cyl((5.786,1.678,.876),.071,.144,'D17F56',14,.094)
    m.cyl((5.786,1.75,.876),.087,.01,SHADE,14)
    for j in range(12):
        a=j*2.4
        tip=(5.78+.082*cos(a),1.864+.08*sin(j*.66),.876+.113*sin(a))
        m.beam((5.786,1.744,.876),tip,.004,'507D41',4)
        m.ball(tip,(.032,.058,.026),('438359','72A55F','A5BD5F')[j%3],7,4,(22,j*73,32))


def basket(m):
    x,z=4.69,.92
    def coord(k,y,w=0.):
        a=k*tau/40
        r=.205+.137*y+w
        return (x+r*cos(a),y,z+.878*r*sin(a))
    m.cyl((x,.024,z),.182,.038,HONEY,20)
    rows=[]
    for j in range(22):
        y=.016+j*.018
        row=[]
        for i in range(40):
            f=(-1)**(i+j//2)
            d=.004*f-.004*(j%2)
            row.append((coord(i,y,d),tint('DBAE72',.87+.084*f+.06*(j%2))))
        rows.append(row)
    surface(m,rows,True)
    for y in (.033,.394):
        tube(m,[coord(i,y) for i in range(41)],.014,'BF8B56',6)
    for i in range(0,40,2):
        m.beam(coord(i,.021,.002),coord(i,.392,.002),.006,'EDD1A1',4)
    for s in (-1,1):
        tube(m,[(x+.255*s,.393+.09*sin(j*pi/12),z+.091*cos(j*pi/12)) for j in range(13)],.011,HONEY,7)


def laundry(m,folded):
    if folded:
        t=transform((5.478,.954,.617),(0,-67,0))
        for i,c in enumerate(('549A9C','F4C789','E38175','FAECDD')):
            y=.043+i*.077
            x=.009*sin(16*i)
            w=.227-.014*i
            soft(m,t((x,y,0)),(w,.046,.166),c,(0,-67,0),.301,22,10)
            for side in (-1,1):
                m.box(t((x+side*w*.667,y,.164)),(.014,.055,.006),
                      PAPER if i<3 else MINT,(0,-67,0))
        for i in (-1,1):
            soft(m,t((i*.042,.347,.039)),(.038,.036,.075),'F49855' if i>0 else 'F7BE65',(0,-67,0),.61,14,8)
    else:
        r=Random(875)
        for i in range(8):
            a=2.4*i
            base=(4.69+.121*cos(a),.312+.022*i,.92+.087*sin(a))
            col=('619DB5','EDB671','EB9278','F3CC9A','588A92','E87875','9AC9B3','FFE4AD')[i]
            soft(m,base,(.134,.081,.104),col,(r.uniform(-28,28),96*i,r.uniform(-22,22)),.64,16,8)
        # One small striped sock and a shirt sleeve spill over the front rim.
        for k in range(2):
            origin=(4.623+k*.159,.478,.92)
            cloth=[]
            for j in range(14):
                q=j/13
                y=.051*sin(q*pi)-.254*max(0,q-.38)**.81
                z=.258*sin(2.*q)
                c=('F3B460' if k else 'FEF0DC')
                if j in [7,9]:c=ROSE if not k else PAPER
                row=[]
                for i in range(7):
                    f=(i-3)/3
                    x=f*(.052 if k==0 else .069)+.012*sin(8*q)
                    row.append((add(origin,(x,y+.015*cos(f*6)+.01*k,z+.02*q+.015*sin(4*f))),rgb(c)))
                cloth.append(row)
            surface(m,cloth)
            soft(m,add(origin,(.016,-.16,.258)),(.061,.033,.034),ROSE if not k else 'F3B460',(0,2,11),.68,12,6)


def build(out):
    mesh.out=Path(out)
    static=mesh.Model()
    for item in (bed,bunny,table,pictures,rug,washer,basket):item(static)
    models={'bedroom':static}
    for key,fn,flag in [('sheets_messy',duvet,False),('sheets_neat',duvet,True),
                        ('laundry_floor',laundry,False),('laundry_fold',laundry,True)]:
        part=mesh.Model()
        fn(part,flag)
        models[key]=part
    assert sum(len(m.indices)//3 for m in models.values())<50000
    for key,m in models.items():
        assert len(m.verts)<65000 and max(m.indices)<len(m.verts)
        assert all(isfinite(k) for v in m.verts for k in v)
        assert all(abs(length(v[3:6])-1)<.001 for v in m.verts)
        print(key,m.save(key),'triangles /',len(m.verts),'vertices')
