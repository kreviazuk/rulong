"""Deterministic flowering border for the close-up. Units are metres, Y up."""
import sys
from pathlib import Path
from random import Random
from math import cos, sin, pi, tau, sqrt, isfinite

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parents[1]/'art'))
import mesh
from mesh import unit, dot, add, sub, mul, cross, rgb, length

mesh.out = HERE
rng = Random()
u, pick = rng.uniform, rng.choice
up = (0,1,0)
golden = pi*(3-sqrt(5))
greens = [('224835','4a8a3d','93b947'),('173f35','3a7d49','67a54a'),
          ('2d5227','578f34','a8bf4b'),('21432a','548741','86b757')]


def blend(a,b,f):
    return add(a,mul(sub(b,a),f))


def radial(a,r=1,y=0):
    return (r*cos(a),y,r*sin(a))


def circle(frame,angle):
    e,f = frame
    return add(mul(e,cos(angle)),mul(f,sin(angle)))


def basis(n):
    e = unit(cross(n, (1,0,0) if abs(n[0])<.91 else (0,1,0)))
    return e,cross(n,e)


def offset(p,d,t):
    return add(p,mul(d,t))


def strip(m,rows,closed=False):
    """Shared vertices; finite differences preserve rolled surfaces in smooth shading."""
    h,w = len(rows),len(rows[0])
    base = len(m.verts)
    for i,row in enumerate(rows):
        for j,(p,c) in enumerate(row):
            a = j-1 if closed else max(0,j-1)
            b = (j+1)%w if closed else min(w-1,j+1)
            dx = sub(row[b][0],row[a][0])
            dy = sub(rows[min(i+1,h-1)][j][0],rows[max(0,i-1)][j][0])
            normal = unit(cross(dx,dy) if closed else cross(dy,dx))
            m.verts.append((*p,*normal,*(min(1.,max(0.,k)) for k in c)))
            if i==h-1 or (not closed and j==w-1):
                continue
            x = base+i*w+j
            y = base+i*w+b
            if closed:
                m.indices.extend((x,y,y+w,x,y+w,x+w))
            else:
                m.indices.extend((x,x+w,y+w,x,y+w,y))


def stem(m,points,radii,colors,sides=6):
    rows = []
    e = basis(unit(sub(points[1],points[0])))[0]
    for i,p in enumerate(points):
        n = unit(sub(points[min(i+1,len(points)-1)],points[max(0,i-1)]))
        e = unit(offset(e,n,-dot(n,e)))
        frame = e,cross(n,e)
        rows.append([(offset(p,circle(frame,j*tau/sides),radii[i]),
                      mul(colors[i],.94+.06*cos(3*j*tau/sides)))
                     for j in range(sides)])
    strip(m,rows,True)


def profile(m,p,n,sections,sides=10):
    frame = basis(n)
    strip(m,[[(offset(offset(p,n,y),circle(frame,j*tau/sides),r),c)
              for j in range(sides)] for y,r,c in sections],True)


def shoot(m,end,radius,segments=7):
    # Slender curved stems with a mild upward turn and a darker base.
    x,y,z = end
    a = blend((u(-.046,.046),0,u(-.046,.046)),(x,0,z),.23)
    bend = (x*.83+u(-.052,.052),y*.41,z*.83+u(-.052,.052))
    rows = []
    for i in range(segments+1):
        t = i/segments
        rows.append(blend(blend(a,bend,t),blend(bend,end,t),t))
    stem(m,rows,[radius*(1-.44*i/segments) for i in range(segments+1)],
         [blend(rgb('2f5830'),rgb('82a343'),i/segments) for i in range(segments+1)])
    return rows


def leaf(m,start,angle,size,width,lift,colors,detail=False):
    """Arched lamina. Rows curve toward the apex to carry the lateral veins."""
    base,green,tip = map(rgb,colors)
    side = radial(angle-pi*.5)
    face = unit(radial(angle,-lift,1))
    bow = u(.14,.39)
    bend = u(-.35,.35)
    turn = u(-.93,.93)
    tilt = u(-.3,.3)
    coords = (-1,-.59,-.065,0,.065,.59,1) if detail else (-1,-.25,0,.25,1)
    levels = 12 if detail else 7
    rows = []
    for j in range(levels+1):
        row=[]
        v = j/levels
        for x in coords:
            # Avoid a pinched normal at the last row.
            t = v+.076*abs(x)*sin(pi*v)
            middle = sin(pi*t)
            d = size*(t+bend*.26*middle)
            y = size*(lift*t+bow*middle)
            axis = offset(add(start,radial(angle,d,y)),side,bend*size*t*t)
            w = width*(.023+.977*max(0,middle)**.71)*(1-.32*t)
            roll = tilt+turn*t
            across = add(mul(side,cos(roll)),mul(face,sin(roll)))
            surface = add(mul(side,-sin(roll)),mul(face,cos(roll)))
            raised = (.21*abs(x)**1.2+.075*(x==0)+.042*sin(17*t+2*x)*x*x)
            edge = 1+.045*sin(39*v+1.2*x)*x*x
            point = offset(offset(axis,across,w*x*edge),surface,w*raised)
            shade = blend(base,green,min(1,2.25*t))
            shade = blend(shade,tip,.39*t+.09*abs(x))
            if x==0:
                shade = blend(shade,tip,.64 if detail else .22)
            elif j%2==0 and detail:
                shade = blend(shade,tip,.092*(1-abs(x)))
            row.append((point,shade))
        rows.append(row)
    strip(m,rows)


def pollen(m,center,n,radius,cream):
    # A domed disc and small tubular florets on a sunflower spiral.
    frame = basis(n)
    core = rgb('ef9c14' if cream else 'a7490e')
    edge = rgb('ffcb25' if cream else 'fb9e13')
    sections=[]
    for i in range(5):
        f=i/4
        sections.append((radius*(.42-.53*f*f),radius*max(.04,f),blend(core,edge,f)))
    profile(m,center,n,list(reversed(sections)),16)
    for i in range(42):
        f=sqrt((i+.32)/42)
        ray=circle(frame,golden*i)
        pos=offset(offset(center,n,radius*(.371-.53*f*f)),ray,radius*f)
        axis=unit(offset(n,ray,.66*f))
        scale=radius*u(.088,.14)
        depth=radius*u(.107,.235)
        base=blend(core,edge,f)
        cap=blend(base,rgb('ffe15a'),u(.15,.91)*(.52+.48*f))
        profile(m,pos,axis,[(-scale,scale*.68,mul(base,.53)),
                            (depth,scale,base),(depth+scale*.69,scale*.32,cap)],5)


def blossom(m,point,n,radius,cream):
    frame=basis(n)
    count=pick((17,18,19,20)) if cream else 8
    star=rgb('ffcd43' if cream else 'cc4010')
    body=rgb(pick(('fff9e6','fffef4','fffbe6')) if cream else pick(('ff812b','ff6f20','fb6620')))
    rim=rgb('fffff5' if cream else pick(('ffc152','ffae4c','ffad54')))
    for k in range(count):
        angle=tau*(k+u(-.12,.12))/count
        d=circle(frame,angle)
        side=cross(n,d)
        extent=radius*u(.91,1.06)
        height=u(-.22,.098)+.125*(k%2) if cream else u(-.1,.19)+.13*(k%2)
        span=tau*.557/count*u(.91,1.06)
        twist=u(-.46,.46)
        wind=u(-.13,.13)
        arch=u(.035,.157)
        rows=[]
        cuts=6 if cream else 12
        for j in range(11):
            t=j/10
            row=[]
            for l in range(cuts+1):
                x=l*2/cuts-1
                # A cupped base, fine radial pleats and a scalloped lip.
                notch = ((.035 if cream else .056)*abs(x)**3+
                         (.008 if cream else .014)*cos(2*pi*x))*(t**5)
                r=.105+.895*t-notch
                width=span*(.082+.91*sin(pi*(t*.77+.026))**.8)*(.46+.8*t)
                if cream:width*=1.-.25*t**5
                rise = height*t + arch*sin(pi*t) - (.065 if cream else .13)*sin(pi*t*1.55)
                rise += width*(.32*x*x+(.042 if cream else .059)*cos(9*x)+twist*x*t)
                rise += .018*sin(x*7+angle*2)*t**4
                p=offset(point,d,extent*r)
                p=offset(p,side,extent*(x*width+wind*t*t))
                p=offset(p,n,extent*rise)
                tint=blend(star,body,min(1,t*3.22))
                tint=blend(tint,rim,t*t)
                tint=mul(tint, .963+.037*cos(12.3*x)+.021*x)
                row.append((p,tint))
            rows.append(row)
        strip(m,rows)
    # Sepals behind the disc are visible in the side and rear views.
    profile(m,point,n,[(-.23*radius,.056*radius,rgb('527334')),
                       (-.105*radius,.232*radius,rgb('6b9c37')),
                       (.01*radius,.169*radius,rgb('98ae3f'))],10)
    for i in range(9):
        d=circle(frame,golden*i)
        side=cross(n,d)
        rows=[]
        for t,w in [(0,.02),(.62,.076),(1,.004)]:
            p=offset(offset(point,d,radius*(.03+t*.31)),n,radius*(-.208+t*.157))
            rows.append([(offset(p,side,radius*w*x),rgb('699431' if x else '85a63d')) for x in (-1,0,1)])
        strip(m,rows)
    pollen(m,offset(point,n,.042*radius),n,radius*(.26 if cream else .22),cream)


def viola(m,start,angle,size):
    n=unit(radial(angle,u(.41,.98),u(.5,1.)))
    point=offset(start,n,size*1.06)
    stem(m,[start,point],[.00077,.00062],[rgb('577334'),rgb('95ae53')],4)
    frame=basis(n)
    outer=rgb(pick(('b18bf1','ccacf9','b6a2f4','a58af0')))
    for k in range(5):
        ray=circle(frame,tau*k/5)
        side=cross(n,ray)
        rows=[]
        for t,width in [(0,.06),(.3,.28),(.75,.47),(.94,.36),(1,.075)]:
            row=[]
            for x in (-1,-.35,.35,1):
                p=offset(point,ray,t*size)
                p=offset(p,side,width*x*size)
                p=offset(p,n,size*(.25*sin(t*1.91)+x*x*width*.32))
                c=blend(rgb('7249aa'),outer,t)
                row.append((p,mul(c,.87+.13*abs(x))))
            rows.append(row)
        strip(m,rows)
    profile(m,point,n,[(.0,.2*size,rgb('fff5cb')),(.29*size,.071*size,rgb('ffce47'))],7)


def bud(m,point,n,radius):
    frame=basis(n)
    for k in range(6):
        d=circle(frame,tau*k/6)
        side=cross(n,d)
        rows=[]
        for i in range(7):
            t=i/6
            p=offset(offset(point,d,radius*(.12+.88*sin(t*2.84))),n,radius*(2.4*t-.22))
            w=radius*(.015+.63*sin(pi*t))
            row=[]
            for x in (-1,-.25,0,.25,1):
                pos=offset(offset(p,side,w*x),d,-w*x*x*.29)
                c=blend(rgb('376d27'),rgb('abbb4a'),t)
                row.append((pos,mul(c,1 if x else 1.29)))
            rows.append(row)
        strip(m,rows)
    profile(m,point,n,[(1.65*radius,.65*radius,rgb('ffc14a')),
                       (2.26*radius,.306*radius,rgb('ffefb3')),
                       (2.35*radius,.042*radius,rgb('fffaf2'))],9)


def fountain_grass(m,angle):
    root=radial(angle,u(.059,.091))
    for i in range(10):
        a=angle+u(-.86,.86)
        span=u(.193,.224)*(1-.69*i/10)
        rise=u(.012,.063)+.287*(i/10)**1.52
        bow=u(.044,.112)
        curl=u(-.035,.035)
        tilt=u(-.86,.86)
        width=u(.0018,.0047)
        side=radial(a-pi*.5)
        hue=rgb(pick(('729834','579244','8aaa3b','56913b')))
        rows=[]
        for j in range(13):
            t=j/12
            d=span*(.21*t+.79*t*t)
            h=rise*t+bow*sin(pi*t)
            p=offset(add(root,radial(a,d,h)),side,curl*t*t)
            n=unit(radial(a,-rise-pi*bow*cos(pi*t),span*(.21+1.58*t)))
            across=add(mul(side,cos(t*tilt)),mul(n,sin(t*tilt)))
            w=width*(1-.986*t*t)
            color=blend(rgb('25442b'),hue,min(1,2*t))
            color=blend(color,rgb('bcd45c'),.58*t**3)
            rows.append([(offset(p,across,-w),color),
                         (offset(p,n,-.44*w),mul(color,1.27)),
                         (offset(p,across,w),color)])
        strip(m,rows)


def bouquet():
    rng.seed(615)
    m=mesh.Model()
    flowers=[
        # x y z, normal, radius, white vs tangerine
        (-.103,.426,.089,(-.3,.66,.69),.059,False),
        (.094,.398,-.129,(.59,.73,-.72),.061,False),
        (.179,.312,.081,(.57,.64,.69),.056,False),
        (-.171,.331,-.079,(-.79,.78,-.21),.052,False),
        (-.019,.466,-.045,(-.22,.99,.31),.049,True),
        (.078,.419,.067,(.08,.57,.83),.051,True),
        (.193,.381,-.029,(.79,.59,.17),.043,True),
        (-.195,.302,.084,(-.69,.36,.61),.044,True),
        (-.043,.337,.172,(-.23,.57,.91),.049,True),
        (.029,.302,-.188,(.18,.69,-.77),.04,True),
        (-.094,.385,-.149,(-.41,.78,-.71),.041,True)]
    for i,(x,y,z,n,size,cream) in enumerate(flowers):
        stem_points=shoot(m,(x,y,z),.0038 if cream else .0043)
        for k in range(1,6):
            leaf(m,stem_points[k],i+k*golden,u(.051,.092),u(.01,.024),u(.34,1.04),pick(greens))
        blossom(m,(x,y,z),unit(n),size,cream)
    for i in range(7):
        a=i*golden+.38
        tip=radial(a,u(.095,.21),u(.276,.455))
        # Leave the large petals clear of the new buds.
        tip={1:(-.17,.396,.025),2:(.04,.361,-.201),
             4:(-.116,.285,-.125),6:(-.015,.398,.11)}.get(i,tip)
        stems=shoot(m,tip,.0024)
        bud(m,tip,unit(radial(a,.49,1)),u(.007,.011))
        for k in [3,5]:
            leaf(m,stems[k],a+k*golden,.057,.011,.81,pick(greens))
    for i in range(7):
        a=i*tau/7+.25
        tip=radial(a,u(.157,.205),u(.263,.348))
        stems=shoot(m,tip,.002,9)
        for k in range(5):
            b=a+k*golden
            viola(m,stems[k+5],b,u(.012,.019))
            leaf(m,stems[k+2],b,.048,.012,.59,pick(greens))
    # Rosettes step down in height outward from the center of the pot.
    for i in range(10):
        angle=i*golden
        colors=pick(greens)
        root=radial(angle,u(.047,.088))
        for k in range(10):
            a=angle+u(-1.4,1.4)
            size=u(.127,.217)
            lift=.10+k*.124
            leaf(m,root,a,size,size*u(.137,.231),lift,colors,True)
    for i in range(12):
        fountain_grass(m,i*golden)
    for point,n,size,cream in [
        ((.074,.237,.178),(.34,.64,.84),.035,True),
        ((-.118,.266,.148),(-.19,.51,.86),.039,False),
        ((-.159,.242,-.17),(-.27,.62,-.78),.033,True)]:
        stems=shoot(m,point,.0025)
        for k in [2,3,4]:
            leaf(m,stems[k],k*golden,.063,.014,.54,pick(greens))
        blossom(m,point,unit(n),size,cream)
    return m


if __name__=='__main__':
    model=bouquet()
    assert all(isfinite(i) for v in model.verts for i in v)
    assert all(abs(length(v[3:6])-1)<.00001 for v in model.verts)
    assert max(model.indices)<len(model.verts) and len(model.indices)%3==0
    assert 50000 <= len(model.indices)//3 <= 90000
    bounds=[(round(min(d),4),round(max(d),4)) for d in list(zip(*model.verts))[:3]]
    print(model.save('flowers'),'triangles',len(model.verts),'vertices',bounds)
