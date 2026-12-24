"""Continuous face surface and fitted features in mm, looking toward -Z.

Each point carries linear color and a material class. The eye patches also
store the distance to the eyelid seam, so a blink follows the posed head.
"""
from functools import lru_cache
from math import exp, pi, sin, cos, sqrt
import walkers as w
import hairstyles
from mesh import rgb, unit, sub, cross, add, mul, length

CLOTH, SKIN, HAIR, WHITE, IRIS, LASH, GLINT, LIPS = range(8)
# y, transverse radius, front, back
HEAD=[(-116,10,-90,-61),(-113,27,-97,-37),(-108,38,-101,-17),
      (-99,53,-104,3),(-88,65,-103,24),(-79,71,-106,41),(-72,75,-108,54),
      (-64,78,-109,66),(-53,80,-108,77),(-43,84,-106,84),(-34,87,-107,88),
      (-25,89,-107,93),(-13,90,-106,99),(0,90,-106,103),
      (21,91,-106,104),(43,90,-103,103),(62,86,-98,99),
      (77,79,-90,93),(92,70,-76,82),(105,55,-61,66),
      (115,34,-39,44),(120,18,-21,25),(122,3,-2,6)]

def blend(c,d,t):
    return tuple(a+(b-a)*t for a,b in zip(c,d))

def factor(t):
    return max(0.,min(1.,t))

def gauss(v,w):
    return exp(-(v/w)**2)

def draw(y,scale,col,haircol,style,z=-.041):
    m=w.m
    kid=style=='pony'
    adult=style in ('short','cap')
    close=style in ('short','pony')
    k=scale*.001
    skin=rgb(col)
    def loc(x,h,d):
        return x*k,y+h*k,z+d*k
    def profile(h):
        for a,b in zip(HEAD,HEAD[1:]):
            if h<=b[0]:
                r,f,back=blend(a[1:],b[1:],factor((h-a[0])/(b[0]-a[0])))
                if kid:
                    r+=3.4*gauss(h+46,41)-2*gauss(h+102,14)
                    f+=5*gauss(h+100,18)
                return r,f,back
        return HEAD[-1][1:]
    @lru_cache(None)
    def section(h):
        # Round the changes in slope across the cheek, mouth and chin.
        spread=min(9.,(h+116)*.29,(122-h)*.24)
        rows=[profile(h+j*spread) for j in (-2,-1,0,1,2)]
        return tuple((a+4*b+6*c+4*d+e)/16 for a,b,c,d,e in zip(*rows))
    def surface(x,h):
        r,f,b=section(h)
        a=abs(x)
        rad=sqrt(max(0.,1.-(x/r)**2))
        d=(f+b-(b-f)*rad)*.5
        # Sockets, brow ridge, cheekbones and upper lip share one skin mesh.
        d+=gauss(a-34,19)*(2.4*gauss(h+11,14)-2.6*gauss(h-4,12))
        d-=gauss(a-43,32)*gauss(h+36,27)*(3.9 if kid else 3.)
        d-=gauss(a,23)*gauss(h+64,15)*1.3
        end=-37 if kid else -43
        ridge=gauss(h+24,26)*gauss(x,10.)*(7 if kid else 11)
        tip=gauss(h-end,10.5)*gauss(x,11.3)*(9 if kid else 13)
        ala=gauss(h-end+2,6.3)*gauss(a-11,6.1)*4.9
        return d-rad*(ridge+tip+ala)
    def skin_color(x,h,d):
        a=abs(x)
        c=skin
        if d< -55:
            blush=gauss(a-49,23)*gauss(h+36,15)
            c=blend(c,rgb('F48673' if kid else 'CA7556'),blush*(.54 if kid else .34))
            shadow=gauss(h+6,10)*gauss(a-33,20)
            c=blend(c,rgb('834834'),shadow*.32)
            if adult:
                beard=factor((-h-55+max(0,a-28)*.44)/28)
                c=blend(c,rgb('5B4034'),beard*.28)
            c=blend(c,rgb('A95845'),gauss(h+47,4)*gauss(x,16)*.30)
        return mul(c,1.-.19*factor((-h-87)/23)-.14*factor((h-12)/48))
    def vertex(p,color,tag=SKIN,blink=0.):
        return loc(*p),rgb(color) if isinstance(color,str) else color,tag,blink*k
    def quad(verts,back=False):
        if back:verts=verts[::-1]
        for j in range(1,len(verts)-1):
            abc=[verts[i] for i in (0,j,j+1)]
            a,b,c=[v[0] for v in abc]
            normal=cross(sub(b,a),sub(c,a))
            if length(normal)<1e-11:continue
            normal=unit(normal)
            for pt,tint,tag,dv in abc:
                m.indices.append(len(m.verts))
                m.verts.append(pt+normal+tuple(tint)+(tag,dv))
    def join(first,second,flip=False,loop=False):
        for i in range(0 if loop else 1,len(first)):
            quad([first[i-1],first[i],second[i],second[i-1]],flip)
    def mark(first,tag):
        for i in range(first,len(m.verts)):
            m.verts[i]=m.verts[i][:9]+(tag,0.)
    # Non-uniform spacing preserves the narrow nasal bridge in close views.
    heights=[r[0] for r in HEAD]
    fractions=[0,.064,.135,.21,.31,.44,.57,.69,.81,.9,.97,1.]
    if close:
        heights=sorted(set(heights+[-94,-83,-69,-60,-56,-50,-47,-40,-37,-31,-21,-17,-8,-4,4,9,15,32]))
        fractions=[0,.034,.07,.111,.145,.184,.22,.269,.326,.38,.44,.5,.56,.63,.70,.775,.847,.91,.957,.989,1.]
    prev=None
    for h in heights:
        r,f,b=section(h)
        ring=[]
        for t in [-v for v in fractions[:0:-1]]+fractions:
            x=r*t
            d=surface(x,h)
            ring.append(vertex((x,h,d),skin_color(x,h,d)))
        n=14 if close else 9
        for i in range(1,n):
            t=pi*i/n
            ring.append(vertex((r*cos(t),h,(b+f+(b-f)*sin(t))*.5),skin))
        if prev:join(prev,ring,True,True)
        else:quad(ring)
        prev=ring
    quad(prev,True)

    def band(fn,steps=14,tag=SKIN,flip=False):
        prev=None
        for i in range(steps+1):
            t=i*2./steps-1.
            x,h1,h2,gap,c=fn(t)
            strip=[vertex((x,v,surface(x,v)-gap),c,tag) for v in [h1,h2]]
            if prev:join(prev,strip,flip)
            prev=strip
    def dot_at(x,h,r,c,sy=1.,dist=1.2):
        d=surface(x,h)-dist
        m.ball(loc(x,h,d),(k*r,k*r*sy,k*r*.43),c,8,4)

    def eye(side):
        xc=34. if kid else 33.
        a=19. if kid else 16.3
        cy=-13.2 if kid else -11.8
        upper=9.4 if kid else 6.05
        lower=6.8 if kid else 5.
        ri=8.65 if kid else 6.37
        def patch(t,v,color,tag,offset=0,edge=0):
            x=(xc+a*t)*side
            h=cy+v+.95*t
            d=surface(x,h)-1.05-offset-3.35*(1.-t*t)*max(0.,1.-(v/11.2)**2)
            return vertex((x,h,d),color,tag,v+1.9*(1.-t*t)-edge)
        prev=None
        for i in range(21 if close else 11):
            t=i/(10. if close else 5.)-1.
            size=max(.005,1.-t*t)**.76
            hi=upper*size*(1.-t*.14)
            lo=-lower*size
            current=[patch(t,lo+(hi-lo)*j/4.,blend(rgb('F4EFE5'),rgb('C49B81'),.22*t*t+.26*(j==4)),WHITE) for j in range(5)]
            if prev:join(prev,current,side<0)
            prev=current
        # Irises are clipped to both lids, with a darker limbal ring and pupil.
        count=18 if close else 10
        for radius,value,delta in [(ri,'402422',.48),(ri*.84,'724328',.75),(ri*.61,'211819',1.05)]:
            prev=None
            for i in range(count+1):
                t=cos(pi*i/count)
                u=(t*radius-.9)/a
                size=(1-u*u)**.76
                span=sin(pi*i/count)*radius
                top=min(upper*size*(1-u*.14)-.18,1.+span)
                bottom=max(-lower*size+.21,1.-span)
                tone=rgb(value)
                current=[patch(u,bottom+(top-bottom)*j*.25,mul(tone,1.3-.16*j),IRIS,delta) for j in range(5)]
                if prev:join(prev,current,side>0)
                prev=current
        for sign,width,tint in [(1,2.25 if not adult else 1.85,'402623'),(-1,.73,'A66550')]:
            prev=None
            for i in range(19):
                t=i/9.-1
                v=(upper*(1.-t*.14) if sign==1 else -lower)*max(.005,1-t*t)**.76
                # The upper lash travels as a strip and stays visible when closed.
                strip=[patch(t,v+delta,tint,LASH,1.52 if sign>0 else 1.17,
                             delta if sign>0 else .0) for delta in [-.52,width*(1.-.47*t*t)]]
                if prev:join(prev,strip,side<0)
                prev=strip
        for dx,dy,r in [(-2.65,3.,1.65 if kid else 1.29),(1.28,-1.35,.56)]:
            if not close and dy<0:continue
            points=[]
            for i in range(10):
                t=i*pi/5.
                points.append(patch((dx*side-.75+r*cos(t))/a,dy+r*sin(t),'FFF8E3',GLINT,1.49))
            quad(points,side>0)
        def brow(t):
            h=(7.6 if adult else 8.6)+4.2*(1-t*t)-.9*t
            width=(6.6 if adult else 4.5)*(.14+.86*max(0,1-t*t)**.48)*(1-.42*t)
            return side*(35+t*21.3),h-width*.52,h+width*.48,1.85,'51362B' if adult else '79402C'
        band(brow,16,HAIR,side<0)
    for side in (-1,1):
        eye(side)
        start=len(m.verts)
        m.ball(loc(88*side,-21,0),(15*k,29*k,17*k),col,12,8)
        m.ball(loc(93*side,-20,-10),(8*k,19*k,9*k),'CD8065' if kid else 'A86450',9,5)
        m.ball(loc(88*side,-28,-15),(7*k,8*k,7*k),col,8,5)
        mark(start,SKIN)
        dot_at(10*side,-41.5 if kid else -47,2.9,'945746' if kid else '844631',.48,1.02)
        if kid:
            for x,h in [(41,-31),(47,-34),(53,-31)]:dot_at(side*x,h,.82,'CD8566',1.,.93)

    width=23.7 if kid else 25.1
    def lips(t):
        h=(-65 if kid else -71)+t*t*(5.1 if kid else 4.1)
        factor=(1.-t*t)**.81
        return h,factor
    band(lambda t:(width*t,lips(t)[0],lips(t)[0]+.1+lips(t)[1]*(3.1+1.4*gauss(abs(t)-.25,.15)),1.3,'BD6158' if kid else 'AD5C49'),20,LIPS)
    band(lambda t:(width*t,lips(t)[0]-.1-lips(t)[1]*5.,lips(t)[0],1.45,'E58474' if kid else 'CE7864'),20,LIPS)
    band(lambda t:(width*t,lips(t)[0]-1.5*lips(t)[1]-.4,lips(t)[0]+.56,2.2,'793834' if kid else '71352C'),24,LIPS)
    for s in [-1,1]:
        dot_at(s*width,lips(1)[0],1.04,'955440',1.12,1.81)
    start=len(m.verts)
    hairstyles.draw(y,scale,col,haircol,style,z)
    mark(start,HAIR)
    if kid:
        # Only the loose lengths below the ribbon carry sway weight.
        for i in range(start,len(m.verts)):
            v=m.verts[i]
            if (v[2]-z)>131*k:
                sway=factor((y+41*k-v[1])/(251*k))**1.5
                m.verts[i]=v[:10]+(.021*sway,)
