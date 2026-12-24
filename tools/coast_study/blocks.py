"""Seafront architecture, metres, Y up, entrance faces +Z."""
from math import cos,sin,pi,atan2,degrees,hypot
from pathlib import Path
from random import Random
import sys
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parents[1]/"art"))
import mesh
mesh.out=HERE
rng=Random(7131)
blush='E6A29E'
coral='BC706E'
rose='F4BBB1'
stone='CDAE99'
cream='F4E1C8'
milk='FFF3DC'
silver='B6C6BD'
teal='407C77'
shadow='18343D'
brass='C09265'
ink='253D45'
pink='FF427D'
aqua='4AFFF2'
honey='FFE2A0'
cold=['224358','366176','548396']
warm=['F1B473','FFE2A8']
sides=(-1,1)

def b(x,y,z,w,h,d,col,r=0,bevel=0):
    m.box((x,y,z),(w,h,d),col,(0,r,0),bevel=bevel)

def glass(chance=.22):
    return rng.choice(warm if rng.random()<chance else cold)

def raised(points,y):
    return [(x,y,z) for x,z in points]

def band(points,y,h,col,solid=False,reverse=False):
    low=raised(points,y-h*.5)
    high=raised(points,y+h*.5)
    for j in range(1,len(points)):
        q=[low[j-1],low[j],high[j],high[j-1]]
        m.poly(q[::-1] if reverse else q,col)
    if solid:
        m.face(high[:-1],(0,y,0),col)
        m.face(low[:-1],(0,y,0),col)

def streamline(hx,z,back,r,n=9):
    # Clockwise from the left rear corner as seen from above.
    path=[(-hx,back)]
    for side in sides:
        for j in range(n+1):
            a=(j/n if side>0 else 1-j/n)*pi/2
            path.append((side*(hx-r+r*sin(a)),z-r+r*cos(a)))
    return path+[(hx,back),path[0]]

def post(x,z,t,h,w,col):
    b(x,t+h*.5,z,w,h,w,col)

def letter(char,x,y,z):
    strokes={
      'H':[[(-.36,-.54),(-.36,.54)],[(.36,-.54),(.36,.54)],[(-.36,0),(.36,0)]],
      'O':[[((-.18 if j//4 in (1,2) else .18)+.208*cos(pi*(j//4+j%4/3)/2),
             (.342 if j//4<2 else -.342)+.208*sin(pi*(j//4+j%4/3)/2)) for j in range(16)]],
      'T':[[(-.414,.534),(.414,.534)],[(0,.534),(0,-.54)]],
      'E':[[ (.35,.534),(-.345,.534),(-.345,-.534),(.35,-.534)],[(-.34,0),(.253,0)]],
      'L':[[(-.33,.54),(-.33,-.534),(.335,-.534)]]
    }
    for stroke in strokes[char]:
        if char=='O':stroke.append(stroke[0])
        for j,(u,v) in enumerate(stroke):
            if j:
                a,c=stroke[j-1]
                xx,yy=x+(a+u)/2,y+(c+v)/2
                m.box((xx,yy,z-.082),(hypot(u-a,v-c)+.142,.158,.179),cream,
                      (0,0,degrees(atan2(v-c,u-a))),bevel=.017)
                m.beam((x+a,y+c,z+.033),(x+u,y+v,z+.033),.046,pink,9)
            m.cyl((x+u,y+v,z+.033),.045,.062,pink,9,rot=(90,0,0))

def hotel():
    outline=streamline(8.91,5.775,-5.93,1.73)
    band(outline,6.668,13.336,blush,True)
    band(streamline(9,5.84,-6,1.80),.182,.364,stone,True)
    # Full height corner glazing and pairs of recessed balcony doors.
    for j,(base,h) in enumerate([(0.35,3.485),(4.09,2.82),(7.22,2.82),(10.35,2.82)]):
        mid=base+h/2
        for s in sides:
            arc=[(s*(7.18+1.762*sin(k*pi/24)),4.045+1.762*cos(k*pi/24)) for k in range(13)]
            band(arc,mid,h-.18,glass(.13),reverse=s<0)
            for x,z in arc[::3]:
                post(x,z,base,h,.064,cream)
            # Three glass doors with deep reveals and applied metal trim.
            for k in range(3):
                x=s*(2.978+1.654*k)
                b(x,mid,5.806,1.548,h-.09,.111,coral)
                b(x,mid,5.865,1.382,h-.217,.053,glass(.39))
                for dx in [-.703,0,.703]:
                    b(x+dx,mid,5.918,.049,h-.158,.057,milk)
                b(x,base+h-.515,5.914,1.422,.049,.065,silver)
                b(x,base+.036,5.947,1.542,.109,.294,cream)
            for i in range(5):
                z=3.059-i*1.94
                b(s*8.935,mid,z,.081,h-.31,1.689,cream)
                b(s*8.987,mid,z,.035,h-.44,1.557,glass())
                b(s*9.013,mid,z,.035,h-.414,.044,silver)
            for i in range(4):
                b(s*(1.14+i*2.163),mid,-5.969,1.657,h-.49,.088,glass())
        if j:
            # Thin bronze guardrails floating above a rounded concrete parapet.
            rail=streamline(9.354,6.63,3.493,2.19)
            rail=rail[:-1]
            band(rail,base+.207,.414,rose)
            band(rail,base+.415,.084,cream)
            band(rail,base+1.009,.06,brass)
            for t in [.615,.799]:
                band(rail,base+t,.023,silver)
            for x,z in rail[1:-1:2]:
                post(x,z,base,.999,.039,silver)
            for i in range(-17,18):
                if abs(i)<5:continue
                post(.414*i,6.636,base,1.012,.029,silver)
    # White stepped 'speed lines', pink and mint neon concealed under the lip.
    for i,t in enumerate([3.933,7.068,10.198,13.338]):
        lip=streamline(9.45,6.80,-6.048,2.284,12)
        band(lip,t,.229,cream,True)
        band(streamline(9.46,6.81,-6.058,2.294,12),t-.067,.038,coral)
        band(streamline(9.466,6.816,-6.064,2.30,12),t-.023,.032,aqua if i in (0,3) else pink)
    band(streamline(9.37,6.72,-6,2.23),13.551,.145,milk,True)
    band(streamline(8.959,5.824,-5.97,1.78),13.881,.638,rose,True)
    band(streamline(9.12,5.979,-6.055,1.936),14.184,.11,cream,True)
    band(streamline(9.127,5.986,-6.062,1.943),14.184,.045,pink)
    # Stepped central fin with internally illuminated flutes.
    for s in sides:
        b(1.736*s,7.64,5.875,.664,15.28,1.918,rose,bevel=.041)
        b(1.199*s,8.089,6.045,.511,16.178,1.946,cream,bevel=.041)
        for dx in [1.064,1.242,1.419]:
            b(dx*s,10.164,7.037,.049,11.806,.067,stone)
            b(dx*s,10.166,7.075,.023,11.746,.023,aqua)
        b(1.724*s,9.748,6.858,.335,10.7,.088,coral)
        b(1.724*s,9.751,6.907,.144,10.465,.032,cream)
        for i in range(3):
            b(1.734*s,14.84+i*.154,6.017,.763,.087,1.827,cream)
    b(0,8.592,5.998,1.996,17.184,2.487,rose,bevel=.063)
    b(0,9.982,7.247,1.563,11.364,.238,coral,bevel=.051)
    b(0,10.206,7.394,1.378,10.677,.106,teal,bevel=.051)
    b(0,10.213,7.459,1.226,10.52,.035,ink)
    for s in sides:
        b(.639*s,10.199,7.474,.039,10.613,.044,honey)
    for i,ch in enumerate("HOTEL"):
        letter(ch,0,13.601-i*1.683,7.643)
    for i in range(4):
        b(0,16.233+i*.228,6.149,2.214,.124,2.402,milk)
        b(0,16.213+i*.228,7.36,2.07,.036,.028,pink)
    b(0,17.373,6.12,1.137,.712,1.994,cream,bevel=.037)
    b(0,17.662,6.12,.616,.576,1.46,rose,bevel=.031)
    # Revolving-door lobby, streamline canopy, brass skirting and opal globes.
    b(0,1.864,7.253,3.893,3.645,.137,stone)
    for i in range(4):
        x=(i-1.5)*.867
        b(x,1.715,7.348,.837,2.991,.08,glass(.69))
        b(x,2.785,7.405,.859,.06,.072,brass)
        b(x,.34,7.412,.85,.233,.073,brass)
        b(x-.394,1.718,7.412,.044,2.973,.074,brass)
    for s in sides:
        post(s*1.763,7.384,.1,3.457,.147,brass)
        post(s*.108,7.505,.87,.793,.047,brass)
        m.cyl((2.082*s,1.832,7.845),.117,3.44,cream,20)
        for y in (.266,3.472):
            m.cyl((2.082*s,y,7.845),.146,.209,brass,20)
        m.ball((1.861*s,2.787,7.563),.154,honey,14,8)
        m.beam((1.861*s,2.787,7.266),(1.861*s,2.787,7.56),.058,brass)
    for y,w,z,h,col in [(3.631,2.51,8.32,.261,rose),(3.786,2.556,8.352,.109,cream),
                        (3.666,2.523,8.329,.049,honey),(3.479,2.371,8.191,.063,cream),
                        (.084,2.52,8.401,.168,cream)]:
        band(streamline(w,z,5.808,.56),y,h,col,True)
    # Roof access and a pair of low ventilator boxes.
    b(0,14.568,-.241,4.26,1.52,4.632,rose,bevel=.058)
    b(0,15.328,-.241,4.527,.125,4.896,cream)
    for s in sides:
        b(s*4.346,14.219,-3.425,2.082,1.152,2.356,stone)
        for i in range(6):
            b(s*4.346,13.933+i*.139,-2.235,1.884,.061,.082,ink)

def save(name,fn):
    global m
    m=mesh.Model()
    fn()
    print(name,m.save(name),'triangles')
if __name__=='__main__':
    save('hotel',hotel)

def facade(axis,z,x,y,w,h,col,flip):
    a,b=x-w/2,x+w/2
    lo,hi=y-h/2,y+h/2
    p=[(a,lo,z),(b,lo,z),(b,hi,z),(a,hi,z)]
    if axis:p=[(k,j,i) for i,j,k in p]
    m.poly(p[::-1] if (flip!=axis) else p,col)

def panes(cx,cz,hx,hz,base,floor,nx,nz,ratio=.915,day=.16):
    for s in sides:
        for axis,width,distance,n in [(False,hx*2,hz,nx),(True,hz*2,hx,nz)]:
            for i in range(n):
                u=width*((i+.5)/n-.5)+(cz if axis else cx)
                v=(distance+.018)*s+(cx if axis else cz)
                facade(axis,v,u,base+.516*floor,width/n*ratio,floor*.821,glass(day),s<0)

def lobby(hx,hz,h):
    b(0,h*.5,0,hx*2-.33,h,hz*2-.33,shadow)
    panes(0,0,hx-.165,hz-.165,0,h,10,7,day=.36)
    for i in range(-3,4):
        for s in sides:
            post(i*(hx-.61)/3,s*(hz-.187),0,h,.358,cream)
    b(0,h,0,hx*2,.36,hz*2,cream)

def roof_box(cx,cy,cz,w,d,h):
    b(cx,cy+h*.5,cz,w,h,d,'A1A69D')
    b(cx,cy+h,cz,w+.38,.226,d+.39,'E3E5D6')
    for i in range(4):
        b(cx,cy+h*.66+i*h*.062,cz+d/2+.03,w*.77,h*.03,.06,ink)

def tower_a():
    # Horizontal yacht-deck balconies with a sea-green balustrade.
    lobby(11,9,4.272)
    b(0,30.1,0,18.36,51.65,14.12,'61828A')
    for j in range(16):
        y=4.3+3.23*j
        panes(0,0,9.18,7.06,y,3.23,9,7,ratio=.963,day=.185)
        band(streamline(10.956,8.976,-8.75,2.446,6),y+.092,.239,'F4EAE0',True)
        rail=streamline(10.58,8.631,-8.46,2.171,6)
        band(rail,y+.736,.924,'4E7D86')
        band(rail,y+1.202,.061,silver)
        for x in (-7.7,-5.53,-3.61,-1.82,0,1.82,3.61,5.53,7.7):
            facade(False,8.668,x,y+.727,.04,1.006,silver,False)
    for s in sides:
        for z in (-5.602,.098):
            b(9.56*s,30.105,z,2.671,51.79,1.31,'F2E5D4')
        b(s*3.891,30.105,7.562,.33,51.79,1.16,'E9DFCC')
        b(s*9.804,30.105,4.05,.364,51.79,.364,cream)
    band(streamline(11,9,-8.91,2.506,7),56.104,.629,'F2E6CF',True)
    band(streamline(10.946,8.931,-8.811,2.491,7),56.633,.322,milk,True)
    roof_box(-.33,56.697,-1.81,8.16,7.39,3.192)
    roof_box(6.442,56.683,-1.01,3.63,6.11,1.421)

def tower_b():
    # Offset glass blades sharing a concrete core and a lighted rooftop crown.
    lobby(9.5,8.5,4.311)
    b(-1.574,39.524,.846,14.688,70.531,14.218,'203844')
    for j in range(22):
        panes(-1.574,.846,7.344,7.109,4.318+j*3.205,3.205,10,10,.969,.115)
        b(-1.574,4.349+j*3.205,.846,14.805,.122,14.357,'55737B')
    b(6.153,35.12,-1.165,6.257,61.54,14.211,'2F454C')
    for j in range(19):
        panes(6.153,-1.165,3.129,7.106,4.307+j*3.228,3.228,4,8,.954,.192)
    for side in sides:
        for x in (-8.93,-4.448,1.431,5.76):
            b(x,39.577,.846+side*7.196,.241,70.512,.315,silver)
        for z in (-6.,-1.26,3.299,7.972):
            b(-1.574+side*7.393,39.577,z,.223,70.512,.275,silver)
        b(9.273,35.019,-1.165+side*7.061,.36,61.49,.551,cream)
    b(6.109,65.772,-1.158,6.76,.316,14.634,cream)
    b(-1.574,74.924,.846,15.015,.367,14.462,cream)
    b(-1.574,76.247,.846,14.403,2.468,13.51,'345363')
    for j in range(3):
        b(-1.574,75.361+j*.815,.846,14.577,.135,13.758,aqua if j==2 else silver)
    roof_box(-1.63,77.41,.518,9.16,8.287,.463)

def tower_c():
    # Terraced apartments, separate penthouses and deep shadowed loggias.
    lobby(14,9,4.266)
    for i,(x,z,w,d,floors) in enumerate([(-8.562,-1.153,4.55,6.90,10),
                                          (0,.806,4.37,6.92,13),
                                          (8.514,-1.386,4.29,6.98,11)]):
        h=3.149*floors
        b(x,4.28+h*.5,z,w*2,h,d*2,'BE9C87' if i!=1 else 'EAD1BC')
        for j in range(floors):
            y=4.28+j*3.149
            panes(x,z,w,d,y,3.149,5,6,.861,.29)
            for s in sides:
                b(x,y+.116,z+s*(d+.497),w*2+.417,.245,1.039,cream)
                b(x,y+.492,z+s*(d+.93),w*2+.25,.574,.124,rose if i!=1 else cream)
                b(x,y+1.209,z+s*(d+.93),w*2+.25,.065,.14,silver)
                b(x,y+.953,z+s*(d+.92),w*2+.21,.383,.046,'577D81')
        for s in sides:
            for u in (-w,w):
                b(x+u,4.28+h*.5,z+s*(d+.372),.431,h,1.181,'F2D3B7')
        b(x,4.296+h,z,w*2+.602,.45,d*2+2.25,milk)
        roof_box(x-.25,4.511+h,z-.993,w*1.2,d*1.2,2.413)
        for s in sides:
            b(x+w*s,4.953+h,z+d+.19,.255,.986,.391,cream)
        b(x,5.417+h,z+d+.195,w*2+.326,.21,.4,cream)

if __name__=='__main__':
    for fn in (tower_a,tower_b,tower_c):
        save(fn.__name__,fn)
