"""Cocos nucifera, Y up, metre units. Regenerate using python3 -B palms.py."""
from pathlib import Path
import sys, random
from math import pi,tau,sin,cos,exp,sqrt,isfinite

here=Path(__file__).resolve().parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(here.parents[1]/'art'))
import mesh
from mesh import unit,add,sub,mul,cross,dot,rgb,length
mesh.out=here
rng=random.Random()
R,C=rng.uniform,rng.choice
UP=(0,1,0)
golden=pi*(3-sqrt(5))


def mix(a,b,t): return add(a,mul(sub(b,a),t))
def sat(t): return min(1,max(0,t))
def radial(a,r=1,h=0):return (r*cos(a),h,r*sin(a))
def step(p,d,w):return add(p,mul(d,w))


def skin(m,rows,loop=False):
    """Continuous vertex normals over the trunk rings and the fold of each pinna."""
    h,w=len(rows),len(rows[0])
    base=len(m.verts)
    for i,row in enumerate(rows):
        for j,(p,c) in enumerate(row):
            a=j-1 if loop else max(j-1,0)
            b=(j+1)%w if loop else min(j+1,w-1)
            dx=sub(row[b][0],row[a][0])
            dy=sub(rows[min(i+1,h-1)][j][0],rows[max(i-1,0)][j][0])
            n=unit(cross(dy,dx))
            m.verts.append((*p,*n,*(sat(k) for k in c)))
            if i==h-1 or (not loop and j==w-1):continue
            x=base+i*w+j
            y=base+i*w+b
            m.indices.extend((x,x+w,y+w,x,y+w,y))


def trunk(m,h,bend,scale):
    def center(t):
        return (bend*(1.55*t*t-.55*t**5)+.085*sin(6.2*t),
                t*h,.24*sin(3.3*t)+.21*t*t)
    # Successive leaf-scar bands, shallow grooves and a flared root collar.
    cuts=13
    flutes=[R(.94,1.065) for _ in range(cuts)]
    rows=[]
    y=-.058
    while y<h:
        height=R(.102,.168)*(.87+.13*scale)
        color=rgb(C(('99816a','a18b75','937d69','a8947c','89715d')))
        dark=mul(color,R(.28,.5))
        for t,w,c in [(0,.963,dark),(.13,1.046,mul(color,1.05)),(.68,1.,color)]:
            f=(y+t*height)/h
            axis=unit(sub(center(f+.003),center(f-.003)))
            x=unit(cross(axis,(0,0,1)))
            z=cross(x,axis)
            r=(.173-.039*f+.124*exp(-abs(f)*29)+.039*sat((f-.89)*10))*(.68+.32*scale)
            row=[]
            for j in range(cuts):
                a=j*tau/cuts
                axis_r=add(mul(x,cos(a)),mul(z,sin(a)))
                point=step(center(f),axis_r,r*w*flutes[j])
                point=step(point,axis,.014*sin(3*a+f*15)+.009*cos(2*a-f*8))
                hue=mul(c,R(.78,1.18)*(.60+.4*sat(f*8)))
                row.append((point,hue))
            rows.append(row)
        y+=height
    skin(m,rows,True)
    return center(1)


def frond(m,base,a,age,scale):
    dry=age>.90
    direction=radial(a)
    across=radial(a+pi*.5)
    yaw=R(-.128,.128)
    torsion=R(-.41,.41)
    # Integrate the bending angle along the rachis. Old fronds hang low.
    size=scale*(2.48+1.92*sin(pi*age)**.82)*R(.9,1.08)
    start=1.51-1.44*age**1.26+R(-.10,.11)
    end=.83-2.52*age**.68+R(-.21,.14)
    bend=start-end
    def trace(t):
        theta=start-t*bend
        p=step(base,direction,size*(sin(start)-sin(theta))/bend)
        p=step(p,UP,size*(cos(theta)-cos(start))/bend)
        p=step(p,across,yaw*size*t*t)
        fwd=unit(add(radial(a,cos(theta),sin(theta)),mul(across,2*yaw*t)))
        up=unit(cross(across,fwd))
        side=add(mul(cross(fwd,up),cos(t*torsion)),mul(up,sin(t*torsion)))
        return p,fwd,side,cross(side,fwd)
    if dry:
        stalk=rgb('8a6436')
        dark=rgb('685134')
        light=rgb('bc9959')
    else:
        stalk=mix(rgb('9baf41'),rgb('6c7634'),age)
        dark=mix(rgb('4e822a'),rgb('123a2d'),sat(age*1.42))
        light=mix(rgb('b1cf50'),rgb('477d35'),age)
    rows=[]
    for j in range(17):
        t=j/16
        p,_,side,up=trace(t)
        w=scale*(.042*(1-t)**1.3+.066*exp(-t*18)+.004)
        row=[]
        for k in range(5):
            angle=-tau*k/5
            d=add(mul(up,cos(angle)),mul(side,sin(angle)))
            row.append((step(p,d,w),mul(stalk,.60+.27*cos(angle)+.16*t)))
        rows.append(row)
    skin(m,rows,True)
    count=round(21+15*sin(age*pi)**.71)
    for sign in (-1,1):
        for j in range(count):
            t=.085+.895*(j+R(.06,.93))/count
            if R(0,1)<(.26 if dry else .019+.033*age):continue
            p,fwd,side,up=trace(t)
            side=mul(side,sign)
            # Blades grow forward along the rachis and separate into split tips.
            spread=.31+.69*sin(pi*t)**.68
            reach=scale*spread*R(.39,.59)*(1-.33*t)
            w=size/count*R(.34,.57)*(.94-.3*t)
            sweep=R(.18,.57)+.31*t
            roll=R(-.73,.8)
            lift=R(.02,.63)+.38*(1-age)
            fall=R(.36,1.19)+.41*age
            if dry:fall+=.58
            basecolor=mix(dark,light,R(.09,.51))
            if not dry and t>.5 and R(0,1)<.07:basecolor=mix(basecolor,rgb('8d8433'),.43)
            rows=[]
            for q in (0,.32,.69,1.):
                point=step(p,side,reach*(q-.25*q*q))
                point=step(point,fwd,reach*(q*sweep+.19*q*q))
                point=step(point,up,reach*lift*sin(1.86*q))
                point=step(point,UP,-reach*fall*q*q)
                width=w*(1-.968*q**2.48)
                tone=mix(basecolor,light,.55*q)
                if q==1 and R(0,1)<.12*age:tone=rgb('98823e')
                row=[]
                for k in (-1,0,1):
                    x=step(point,fwd,width*k)
                    x=step(x,up,width*(k*roll+.28*abs(k)))
                    row.append((x,mul(tone,(1.04 if not k else .93+.095*k)*(.64+.36*sat(q*4)))))
                rows.append(row if sign>0 else row[::-1])
            skin(m,rows)


def palm(small):
    rng.seed(832 if small else 1021)
    m=mesh.Model()
    mult=.72 if small else 1.
    crown=trunk(m,4.35 if small else 7.58,-.79 if small else 1.41,mult)
    # Old overlapping leaf bases wrap the stem below the living crown.
    for i in range(26):
        a=golden*i
        y=-.54+i*.025
        p=add(crown,radial(a,.093*mult,y))
        q=add(crown,radial(a,R(.20,.31)*mult,y+R(.05,.21)))
        m.beam(p,q,R(.054,.086)*mult,C(('77552e','6b4b2c','8b652e','a17e4a')),6)
    for i in range(12):
        a=i*golden
        p=add(crown,radial(a,R(.23,.384)*mult,-R(.18,.41)*mult))
        m.beam(step(crown,UP,-.046),p,.021*mult,'62742e',5)
        m.ball(p,mul((.099,.14,.103),mult),C(('87842c','8a9736','677c2a','937a2d')),7,4,(R(-33,33),0,R(-33,33)))
    for i in range(31):
        age=i/30
        a=i*golden+R(-.21,.21)
        base=add(crown,radial(a,.081*mult,(.056-.36*age)*mult))
        frond(m,base,a,age,mult)
    return m


def sea_grape():
    rng.seed(6291)
    m=mesh.Model()
    for i in range(20):
        a=i*golden+R(-.32,.32)
        size=R(.61,.84)*(1-i/34)
        origin=radial(a,R(.018,.159),-.037)
        junction=radial(a,size*.63,.18+.017*i)
        end=radial(a,size,.41+i*.027+R(-.12,.13))
        m.beam(origin,junction,.025,'674531',6)
        m.beam(junction,end,.014,'765039',5)
        for s in range(4):
            b=a+s*golden
            p=mix(junction,end,R(.28,.89))
            q=add(end,radial(b,R(.12,.261),R(.02,.236)))
            m.beam(p,q,.006,'8e5937',4)
            if s==2 and i%5==1:
                stalk=step(q,UP,-.192)
                m.beam(q,stalk,.003,'9e653b',4)
                for j in range(13):
                    fruit=add(mix(q,stalk,.19+j/16),radial(j*golden,.018))
                    m.ball(fruit,R(.013,.022),C(('4f3642','7f4652','8b6333','8a883e')),6,3)
            for k in range(6):
                t=.21+k*.15
                f=b+k*golden
                base=mix(p,q,t)
                slope=R(-.59,.68)+.36*k/6
                axis=unit(radial(f,1,slope))
                side=radial(f-pi/2)
                n=cross(axis,side)
                length_=R(.158,.245)*(1-.052*k)
                curl=R(.06,.34)
                weight=sat(base[1]*.45+t*.28+R(-.25,.18))
                hue=mix(rgb('133d33'),rgb('50833e'),weight)
                if k==5:
                    hue=rgb(C(('57883d','679543','7a983a','a8642d')))
                rows=[]
                for j in range(7):
                    v=j/6
                    center=step(base,axis,length_*v)
                    center=step(center,n,curl*length_*sin(v*pi))
                    w=length_*(.011+.423*sin(pi*v)**.51)
                    row=[]
                    for x in (-1,-.48,-.057,0,.057,.48,1):
                        p1=step(center,side,w*x)
                        p1=step(p1,n,w*(.217*abs(x)+.062*x*sin(v*14+f)))
                        c=mul(hue,.57+.57*v+.085*abs(x))
                        if not x:c=mix(c,rgb('b46638'),.47*(1-v))
                        row.append((p1,c))
                    rows.append(row)
                skin(m,rows)
    return m


def save(name,m):
    assert len(m.indices)//3<=40000
    assert all(isfinite(x) for v in m.verts for x in v)
    assert all(abs(length(v[3:6])-1)<.00001 for v in m.verts)
    print(name,m.save(name),'triangles',[(round(min(c),3),round(max(c),3)) for c in list(zip(*m.verts))[:3]])


if __name__=='__main__':
    save('palm_a',palm(False))
    save('palm_b',palm(True))
    save('coastal_bush',sea_grape())
