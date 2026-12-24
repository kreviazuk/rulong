"""Painted oak kitchen, a table for two and mutually exclusive chore props.
Y-up, metres. The four meshes share the home floor plan and have no offsets.
"""
from math import cos, sin, pi, tau, radians
from random import Random
import mesh
from mesh import add, mul, mid, sub, cross, unit, rgb

# Calibrated sRGB swatches. mesh.Model writes linear colours in COLOR_0.
SAGE, LEAF, DEEP, EDEN = '99B4A0','7E9E8A','506E63','AAC4AA'
MINT, WHITE, IVORY, CREAM = 'BBD4C5','FFFDF4','F7EED9','EADABD'
DARK, WALNUT, OAK, MAPLE, PINE = '583D31','926041','BC885A','D6A477','EDC799'
BRASS, GOLD = 'AF7642','DBAA61'
IRON, BLACK, STEEL, SILVER = '364546','20292B','8C9B9B','D6DEDB'
BLUE, TEAL, SALMON = '285C70','407F80','D96850'
TWINS=(-1,1)
TX,TZ,TOP=-4.38,.35,.765

def box(x,y,z,w,h,d,col,bevel=0,rot=(0,0,0)):
    m.box((x,y,z),(w,h,d),col,rot=rot,bevel=bevel)

def ball(x,y,z,r,col,n=9,h=5,rot=(0,0,0)):
    m.ball((x,y,z),r,col,n,h,rot=rot)

def cylinder(x,y,z,r,h,col,n=12,top=None,rot=(0,0,0)):
    m.cyl((x,y,z),r,h,col,sides=n,top=top,rot=rot)

def disk(x,y,z,r,h,col,n=12):
    cylinder(x,y,z,r,h,col,n,rot=(90,0,0))

def tube(points,r,col,n=7):
    for a,b in zip(points,points[1:]):
        m.beam(a,b,r,col,n)

def path_band(rings,colors,cap=True):
    for k,ring in enumerate(rings):
        if k:
            for i in range(len(ring)):
                m.quad(prev[i-1],prev[i],ring[i],ring[i-1],colors[k-1])
        prev=ring
    if cap:
        m.poly(rings[0][::-1],colors[0])
        m.poly(rings[-1],colors[-1])

def turned(x,y,z,r,profile,n=16,rot=(0,0,0),wobble=0.):
    """Profile is height, radius and the glaze between this and the next ring."""
    trans=mesh.transform((x,y,z),rot)
    rings=[]
    for level,rad,col in profile:
        points=[]
        for k in range(n):
            a=k*tau/n
            radius=rad*(1+wobble*(sin(3*a)+.79*cos(5*a+.46)))
            points.append(trans((r*radius*cos(a),r*level,-r*radius*sin(a))))
        rings.append(points)
    path_band(rings,[row[2] for row in profile],cap=not wobble)
    if wobble:
        for k in [0,-1]:
            center=mid(rings[k])
            for i in range(n):
                a,b=rings[k][i-1],rings[k][i]
                m.tri(center,b if k==0 else a,a if k==0 else b,profile[k][2])

def rounded(x,y,z,w,h,d,r,col,edge=None,rot=(0,0,0),n=4):
    trans=mesh.transform((x,y,z),rot)
    edge=edge or col
    def ring(v,shrink):
        values=[]
        for j in range(4):
            cx=(w/2-r)*(1 if j in (0,3) else -1)
            cz=(d/2-r)*(-1 if j<2 else 1)
            for i in range(n+1):
                a=(j+i/n)*pi/2
                values.append(trans((cx+cos(a)*(r-shrink),v,cz-sin(a)*(r-shrink))))
        return values
    b=min(.009,h*.22,r*.25)
    path_band([ring(-h/2,b),ring(-h/2+b,0),ring(h/2-b,0),ring(h/2,b)],
              [edge,col,col])

def leaf(a,b,wide,hue,roll):
    along=unit(sub(b,a))
    side=mul(unit(cross(along,(cos(roll),.1,sin(roll)))),wide)
    up=mul(unit(cross(along,side)),wide*.31)
    core=add(mid((a,b)),up)
    ring=[a,add(mid((a,a,b)),side),add(mid((b,b,a)),mul(side,.83)),b,
          sub(mid((a,b,b)),mul(side,.83)),sub(mid((a,a,b)),side)]
    for j in range(6):
        m.tri(core,ring[j-1],ring[j],mul(rgb(hue),.87 if j<3 else 1.05))

def herbs(x,y,z,r,n):
    turned(x,y,z,r,[(0,.69,'89523C'),(.08,.72,'B76846'),(.96,.93,'9C5036'),
                   (1,.995,'CF8056'),(1.19,1.,'DC8963'),(1.21,.876,'633F2C'),(1.13,.84,'563A26')],11)
    for i in range(n):
        a=2.40*i+.19
        v=r*(.51+1.36*i/n)
        h=r*(1.19+1.66*(1-i/n)+.4*sin(7*a))
        shoot=(x+v*cos(a),y+h,z+v*sin(a))
        start=(x,y+1.12*r,z)
        tube([start,shoot],.0027,'6E834B',4)
        for j in range(3):
            angle=a+(j-1)*1.41
            p=add(start,mul(sub(shoot,start),.48+.23*j))
            end=add(p,(.87*r*cos(angle),r*(.64-j*.37),.79*r*sin(angle)))
            leaf(p,end,r*.264,('35654B','629650','78974C','487B46')[i%4],angle+.54)

def cabinet(x,y,z,w,h,face,inside,grip):
    # Mortise-and-tenon rails with an inset panel and a tiny shadow reveal.
    box(x,y,z,w,h,.04,face,.006)
    box(x,y,z+.022,w-.091,h-.094,.011,inside)
    for s in TWINS:
        box(x+(w*.5-.025)*s,y,z+.029,.049,h-.004,.022,face,.003)
        box(x,y+(h*.5-.025)*s,z+.029,w-.098,.048,.022,face,.003)
    if grip==0:
        for s in TWINS:
            disk(x+s*.074,y,z+.064,.012,.052,BRASS,8)
        tube([(x-.087,y,z+.088),(x+.087,y,z+.088)],.009,GOLD,8)
    else:
        px=x+grip*(w*.5-.072)
        disk(px,y+h*.327,z+.051,.016,.04,BRASS,8)
        ball(px,y+h*.327,z+.077,(.022,.022,.016),GOLD,9,4)

def fridge():
    x=-5.552
    box(x,.079,-3.446,.68,.157,.606,IRON,.012)
    box(x,1.032,-3.458,.737,1.969,.634,'B3BDAA',.041)
    box(x,1.035,-3.164,.711,1.912,.099,DEEP,.02)
    for y,h in [(.38,.59),(1.346,1.312)]:
        box(x,y,-3.124,.736,h,.126,'D8E4D3',.041)
    for a,b in [(.244,.573),(.825,1.348)]:
        hx=x+.263
        tube([(hx,a,-3.069),(hx,a+.024,-3.017),(hx,a+.057,-2.994),
              (hx,b-.054,-2.994),(hx,b-.016,-3.019),(hx,b,-3.067)],.013,BRASS,8)
        for y in (a,b):disk(hx,y,-3.056,.023,.019,GOLD,9)
    # Pinned crayon drawing of the bay.
    box(x-.069,1.435,-3.052,.282,.235,.005,IVORY,rot=(0,0,-6))
    box(x-.066,1.384,-3.048,.237,.062,.003,'87BEC1',rot=(0,0,-6))
    m.tri((x-.11,1.41,-3.045),(x-.036,1.403,-3.045),(x-.064,1.495,-3.045),SALMON)
    box(x-.069,1.399,-3.041,.106,.022,.003,BLUE,rot=(0,0,-6))
    disk(x+.008,1.489,-3.044,.025,.005,'F4C25B',11)
    for u,v,t in [(-.152,1.535,SALMON),(.142,1.637,BLUE),(.201,1.515,GOLD)]:
        disk(x+u,v,-3.044,.023,.023,t)
    box(x,1.842,-3.052,.173,.054,.014,BRASS,.005)
    for j in range(3):
        box(x,1.83+j*.012,-3.043,.103-j*.019,.004,.005,IVORY)
    # Woven basket above the refrigerator.
    rounded(x,2.127,-3.452,.51,.219,.382,.051,OAK,WALNUT)
    for j in range(5):
        rounded(x,2.057+j*.037,-3.452,.52,.013,.392,.055,MAPLE,n=2)
    box(x,2.146,-3.25,.113,.027,.013,DARK,.008)
    herbs(x+.10,2.221,-3.477,.089,6)

def sink():
    # Real opening in the worktop, a recessed basin, lip and central drain.
    x,z=-3.22,-3.418
    left,right,back,front=x-.282,x+.282,z-.204,z+.204
    for a,b,c,d in [(-5.171,left,-3.775,-3.046),(right,-2.522,-3.775,-3.046),
                    (left,right,-3.775,back),(left,right,front,-3.046)]:
        box((a+b)*.5,.886,(c+d)*.5,b-a,.056,d-c,'F2E8D3')
    box(-3.846,.883,-3.045,2.649,.041,.014,CREAM,.005)
    box(x,.762,z,.574,.016,.425,'778E90')
    cylinder(x,.775,z,.045,.012,IRON,14)
    cylinder(x,.782,z,.027,.004,STEEL,10)
    for i in TWINS:
        for a,b,w,d in [(x+i*.278,z,.017,.43),(x,z+i*.203,.579,.017)]:
            box(a,.843,b,w,.15,d,STEEL)
            box(a,.917,b,w+.016,.008,d+.016,SILVER,.003)
    # Arched nickel tap and quarter-turn lever.
    cylinder(x,.939,-3.697,.033,.051,STEEL,14)
    arc=[(x,.95,-3.697),(x,1.166,-3.697)]
    for k in range(1,10):
        a=pi*k/9
        arc.append((x,1.166+.095*sin(a),-3.602-.095*cos(a)))
    arc.append((x,1.119,-3.507))
    tube(arc,.0145,SILVER,8)
    cylinder(x,1.117,-3.507,.02,.043,STEEL,12)
    tube([(x,.962,-3.697),(x+.058,.962,-3.697),(x+.091,1.04,-3.681)],.01,STEEL)
    # An empty bamboo plate rack is present before and after washing.
    x=-2.732
    rounded(x,.925,z,.382,.021,.389,.031,DEEP,n=2)
    for j in range(8):
        box(x-.153+.044*j,.946,z,.033,.022,.359,MAPLE,.003)
    for s in TWINS:
        box(x,.974,z+s*.149,.365,.048,.019,OAK,.004)
        for j in range(6):
            tube([(x-.129+.05*j,.951,z+s*.099),
                  (x-.102+.05*j,1.051,z+s*.137)],.006,BRASS,5)
    # Small wash pump in a stoneware dish.
    rounded(-3.64,.924,-3.637,.187,.018,.139,.024,TEAL,n=2)
    turned(-3.665,.932,-3.631,.045,[(0,.84,DEEP),(.19,1.,TEAL),(2.26,1.,TEAL),
           (2.61,.56,TEAL),(2.69,.39,BRASS),(3.05,.39,BRASS)],11)
    tube([(-3.665,1.064,-3.631),(-3.665,1.087,-3.631),(-3.609,1.087,-3.631)],.007,BRASS)

def crockery(x,y,z,r,col,handle=True,n=12):
    turned(x,y,z,r,[(0,.69,col),(.095,.86,col),(1.53,.999,col),
                   (1.564,.947,CREAM),(1.36,.92,CREAM)],n)
    if handle:
        path=[]
        for k in range(8):
            a=pi*(k/7-.5)
            path.append((x+r*(.89+.624*cos(a)),y+r*(.8+.51*sin(a)),z))
        tube(path,r*.108,col,5)

def oven():
    x=-4.816
    box(x,.485,-3.13,.674,.755,.144,IRON,.014)
    box(x,.443,-3.057,.631,.551,.027,STEEL,.011)
    box(x,.454,-3.036,.585,.493,.031,BLACK,.009)
    box(x,.439,-3.018,.497,.324,.014,'35474C',.005)
    for j in range(3):
        box(x,.329+j*.078,-3.009,.462,.009,.005,'59605A')
    box(x,.786,-3.042,.654,.123,.043,SILVER,.007)
    for s in TWINS:
        disk(x+.227*s,.787,-3.009,.04,.043,BLACK)
        disk(x+.227*s,.787,-2.991,.032,.023,STEEL)
        box(x+.227*s,.8,-2.978,.006,.026,.005,BLACK)
        disk(x+.249*s,.664,-3.006,.018,.083,SILVER,8)
    box(x,.785,-3.015,.183,.069,.014,BLACK,.003)
    for j in range(4):
        box(x-.05+j*.031,.789,-3.006,.016,.027,.003,'91C9AF')
    tube([(x-.284,.664,-2.983),(x+.284,.664,-2.983)],.014,SILVER)
    # Linen over the handle, including the reverse fold.
    box(x+.067,.563,-2.969,.189,.229,.011,'DBBD9C',.004)
    for i in range(3):
        box(x+.067,.466+.013*i,-2.962,.188,.006,.003,SALMON)
    rounded(x,.925,-3.411,.623,.022,.505,.026,BLACK,n=3)
    for j in TWINS:
        for k in TWINS:
            cx,cz=x+.142*j,-3.414+.12*k
            cylinder(cx,.946,cz,.092,.022,IRON,12)
            cylinder(cx,.957,cz,.053,.012,BLACK,10)
            for t in [0,90]:
                box(cx,.963,cz,.231,.026,.012,IRON,rot=(0,t,0))
    # A terracotta enamel dutch oven with lid, knob and two brass ears.
    x+=.114
    z=-3.363
    turned(x,.975,z,.123,[(0,.755,'8C3E2C'),(.14,.962,'BC4C34'),
             (.88,1.,SALMON),(.951,1.012,BRASS),(1.,1.022,SALMON),
             (1.05,1.,'C8593C'),(1.23,.57,'DD6345'),(1.258,.185,SALMON)],18)
    for s in TWINS:
        box(x+.143*s,1.069,z,.066,.021,.083,BRASS,.008)
    cylinder(x,1.151,z,.025,.043,IRON,10)
    # Shallow extractor and warm task-light strip.
    x=-4.816
    box(x,2.049,-3.601,.366,.764,.312,SAGE,.021)
    box(x,1.731,-3.536,.666,.144,.454,EDEN,.018)
    box(x,1.66,-3.531,.677,.049,.47,OAK,.009)
    box(x,1.63,-3.468,.543,.017,.238,STEEL)
    box(x,1.618,-3.39,.396,.009,.042,'FFF0A9')
    for j in range(3):
        disk(x+.164+j*.04,1.715,-3.304,.011,.008,BRASS,8)

def shelves():
    # Running-bond tile slips with narrow sand-coloured grout lines.
    box(-3.846,1.319,-3.759,2.626,.841,.022,'BEBAAC')
    for j in range(7):
        a=-5.151
        for k in range(13):
            if a>=-2.541:break
            b=min(a+(.111 if not k and j%2 else .222),-2.537)
            color=rng.choice(['ECECE0','DFE8DF','F4F2E5','EEEEE1','E8ECE2'])
            box((a+b)/2,.975+.115*j,-3.737,b-a-.005,.111,.022,color,.003)
            a=b
    box(-3.953,2.014,-3.614,.962,.726,.324,DEEP,.004)
    for s in TWINS:
        cabinet(-3.956+.239*s,2.014,-3.438,.47,.711,SAGE,LEAF,-s)
    for y in [1.638,2.391]:
        box(-3.953,y,-3.594,1.005,.038,.391,MAPLE,.006)
    for y in [1.634,2.011]:
        box(-2.99,y,-3.608,.938,.041,.32,OAK,.008)
        for s in TWINS:
            x=-2.99+.329*s
            box(x,y-.07,-3.726,.026,.157,.037,BRASS)
            tube([(x,y-.139,-3.71),(x,y-.027,-3.529)],.011,BRASS,5)
    for i in range(3):
        x=-3.341+i*.182
        height=[.199,.156,.18][i]
        cylinder(x,1.656+.5*height,-3.586,.066,height,[IVORY,EDEN,IVORY][i],14)
        cylinder(x,1.659+height,-3.586,.072,.026,OAK,14)
        ball(x,1.685+height,-3.586,.015,GOLD,7,4)
        disk(x,1.743,-3.522,.029,.009,CREAM)
    crockery(-2.692,1.656,-3.59,.062,SALMON)
    herbs(-2.755,2.033,-3.583,.092,10)
    for j,col in enumerate([MAPLE,TEAL,IVORY,SALMON,BLUE]):
        x=-3.362+j*.063
        h=[.233,.278,.261,.276,.212][j]
        box(x,2.03+.5*h,-3.571,.054,h,.184,col,.005)
        for y in [.038,.161]:
            box(x,2.031+y,-3.477,.05,.009,.006,CREAM)
    # Cup hooks and a small frame rail.
    tube([(-4.368,1.568,-3.523),(-3.541,1.568,-3.523)],.011,BRASS)
    for i in range(4):
        x=-4.279+.202*i
        tube([(x,1.646,-3.532),(x,1.526,-3.532),(x+.028,1.49,-3.528)],.007,BRASS,5)
        crockery(x-.07,1.395,-3.533,.057,[TEAL,IVORY,BLUE,IVORY][i])
    # Breadboards, spice pots and wooden spoons behind the washing area.
    for j in range(2):
        x=-4.066+.166*j
        rounded(x,1.077-.035*j,-3.679+j*.038,.244,.029,.336-.079*j,.043,
                [OAK,MAPLE][j],rot=(90,0,0),n=3)
        box(x,1.275-j*.075,-3.678+j*.038,.063,.123,.027,[OAK,MAPLE][j],.009)
        disk(x,1.312-j*.075,-3.658+j*.038,.011,.006,DARK,8)
    crockery(-4.342,.914,-3.621,.079,TEAL,False)
    for j in range(4):
        x=-4.342+(j-1.5)*.048
        y=1.24+.056*sin(j*7)
        z=-3.62+.04*cos(j*5)
        tube([(-4.342,.969,-3.623),(x,y,z)],.008,MAPLE,6)
        ball(x,y,z,(.024,.044,.013),OAK,8,4,rot=(0,34,j*8-15))
    for j in range(2):
        x=-4.371+j*.083
        cylinder(x,.97,-3.303,.036,.111,[IVORY,LEAF][j],10)
        cylinder(x,1.031,-3.303,.039,.017,OAK,10)

def cabinets():
    box(-3.838,.091,-3.424,2.625,.167,.564,DARK)
    box(-3.838,.433,-3.411,2.619,.632,.614,DEEP)
    for x,w in [(-4.282,1.771),(-2.722,.391)]:
        box(x,.79,-3.398,w,.14,.622,OAK)
    for y,h in [(.254,.256),(.523,.254),(.754,.194)]:
        cabinet(-4.044,y,-3.098,.849,h,SAGE if y<.7 else MAPLE,LEAF if y<.7 else OAK,0)
    for s in TWINS:
        cabinet(-3.22+.192*s,.49,-3.098,.378,.718,SAGE,LEAF,-s)
    cabinet(-2.674,.49,-3.098,.304,.718,EDEN,SAGE,-1)
    for x in (-4.474,-3.613,-2.838,-2.522):
        box(x,.492,-3.075,.013,.729,.043,OAK)
    box(-2.523,.48,-3.405,.023,.737,.658,OAK,.006)
    fridge()
    sink()
    oven()
    shelves()

def chair(s):
    # Spindle-backed oak chairs. The back is curved towards the seated diner.
    x=TX+s*.927
    for a in TWINS:
        for b in TWINS:
            lower=(x+.197*a,.017,TZ+.184*b)
            upper=(x+.158*a,.437,TZ+.155*b)
            tube([lower,upper],.021,OAK,8)
            cylinder(lower[0],.015,lower[2],.023,.028,WALNUT,8)
        tube([(x+a*.181,.193,TZ-.17),(x+a*.181,.193,TZ+.17)],.013,MAPLE,7)
        tube([(x-.182,.164,TZ+a*.176),(x+.182,.164,TZ+a*.176)],.013,OAK,7)
    rounded(x,.428,TZ,.423,.05,.436,.067,OAK,WALNUT,n=3)
    rounded(x,.468,TZ,.388,.05,.382,.073,EDEN,DEEP,n=4)
    rounded(x,.479,TZ,.389,.008,.384,.07,'C8D3AC',n=3)
    for i in range(-3,4):
        r=.011 if abs(i)<3 else .019
        z=TZ+i*.061
        tube([(x+.174*s,.433,z),(x+s*(.235-.0021*i*i),.865,z)],r,MAPLE,8)
    for y,h in [(.845,.053),(.786,.022)]:
        for i in range(-3,3):
            a=x+s*(.24-.0024*i*i)
            b=x+s*(.24-.0024*(i+1)**2)
            box((a+b)/2,y,TZ+(i+.5)*.067,.036,h,.073,OAK,.004,rot=(0,(b-a)*845,0))

def vase():
    x,z=TX,TZ-.316
    turned(x,.77,z,.069,[(0,.61,BLUE),(.17,.82,TEAL),(.72,1.,TEAL),
           (1.33,.94,'4B9087'),(1.94,.489,MINT),(2.34,.413,TEAL),
           (2.39,.487,GOLD),(2.48,.459,DEEP),(2.49,.367,DEEP),(2.21,.334,DEEP)],15)
    for i in range(8):
        a=i*2.4
        start=(x,.916,z)
        tip=add(start,radial(a,.099+.034*sin(i),.112+.112*(cos(i*.93)+1)*.5))
        tube([start,tip],.0029,'437450',5)
        for k in TWINS:
            t=add(start,mul(sub(tip,start),.54+.133*k))
            end=add(t,radial(a+1.046*k,.073,.039))
            leaf(t,end,.017,'659554' if k>0 else '3D7849',a+.17)
        if i%3!=1:
            flower(tip,.039,IVORY if i%2 else 'F4B259')

def radial(a,r,y=0.):
    return r*cos(a),y,r*sin(a)

def flower(p,r,col):
    n=unit((rng.uniform(-.44,.44),rng.uniform(.34,1),rng.uniform(.14,.96)))
    u=unit(cross(n,(1,0,0)))
    v=cross(n,u)
    for j in range(8):
        a=j*pi*.25
        d=mul(add(mul(u,cos(a)),mul(v,sin(a))),r)
        w=mul(cross(n,d),.221)
        q=add(p,d)
        m.quad(sub(mix(p,q,.1),mul(w,.36)),sub(q,w),add(q,w),add(mix(p,q,.1),mul(w,.36)),col)
    ball(*p,.011,'E19029',7,4)

def mix(a,b,t):return add(a,mul(sub(b,a),t))

def table():
    for s in TWINS:
        for a in TWINS:
            x,z=TX+.612*s,TZ+.409*a
            tube([(x+.05*s,.019,z+.044*a),(x,.697,z)],.042,OAK,9)
            cylinder(x+.05*s,.027,z+.044*a,.045,.051,WALNUT,9)
            cylinder(x,.654,z,.05,.102,WALNUT,9)
        box(TX,.641,TZ+.405*s,1.271,.108,.045,OAK,.009)
        box(TX+.607*s,.641,TZ,.047,.108,.829,OAK,.009)
        chair(s)
    rounded(TX,.729,TZ,1.50,.072,1.06,.098,MAPLE,OAK,n=6)
    rounded(TX,.702,TZ,1.48,.033,1.043,.089,OAK,n=5)
    # Slender grain marks on the oak and a woven cotton runner with selvages.
    for j in range(24):
        x=TX+rng.choice(TWINS)*rng.uniform(.17,.589)
        box(x,.7654,TZ+rng.uniform(-.46,.46),rng.uniform(.069,.228),.0006,.0019,
            rng.choice(['C5946B','DEAE84']))
    box(TX,.768,TZ,.366,.005,1.069,'A0BAAA')
    for s in TWINS:
        for dx in [.131,.153,.172]:
            box(TX+dx*s,.771,TZ,.006,.002,1.069,IVORY)
        side=TZ+.535*s
        box(TX,.669,side,.366,.201,.009,'88A897',.002)
        for dx in TWINS:
            for off in [.132,.152,.172]:
                box(TX+dx*off,.669,side+.005*s,.006,.20,.002,IVORY)
        for j in range(22):
            x=TX-.171+j*.0162
            tube([(x,.569,side),(x+.004,.54+.008*sin(j*.71),side+s*.006)],.0038,CREAM,4)
    vase()

def kitchen():
    cabinets()
    table()

def plate(x,y,z,r,glaze=WHITE,edge=TEAL,rot=(0,0,0),n=22):
    turned(x,y,z,r,[(0,.49,'C7D0C9'),(.042,.555,glaze),
          (.089,.825,glaze),(.151,.985,edge),(.174,1.,glaze),
          (.185,.946,glaze),(.165,.895,edge),(.153,.872,glaze),
          (.099,.742,glaze),(.081,.676,glaze)],n,rot)

def fork(x,y,z,angle=0):
    t=mesh.transform((x,y,z),(0,angle,0))
    box(*t((0,0,.019)),.014,.006,.134,SILVER,.002,rot=(0,angle,0))
    box(*t((0,.001,-.048)),.027,.007,.021,STEEL,.002,rot=(0,angle,0))
    for i in range(4):
        box(*t(((i-1.5)*.007,.002,-.074)),.004,.004,.035,SILVER,rot=(0,angle,0))

def breakfast(x,z,s):
    # Hand-thrown breakfast plate and a linen placemat.
    y=TOP+.008
    rounded(x,y-.004,z,.502,.008,.505,.031,'D8BF99',n=3)
    for d in TWINS:
        box(x,y+.0008,z+d*.232,.463,.0013,.004,WALNUT)
    plate(x,y,z,.188,WHITE,BLUE if s<0 else SALMON,n=26)
    # Thick toast. The upper crumb is inset from a toasted crust.
    ax=x+s*.036
    y+=.018
    rounded(ax,y+.018,z-.048,.178,.036,.159,.029,'AB5B24',rot=(0,13*s,0))
    rounded(ax,y+.036,z-.048,.161,.007,.145,.022,'EDB65E',rot=(0,13*s,0))
    for j in range(13):
        px,pz=ax+rng.uniform(-.061,.061),z-.048+rng.uniform(-.054,.054)
        cylinder(px,y+.040,pz,rng.uniform(.002,.006),.001,'D99043',5)
    # Sunny-side-up egg with irregular white and a plump, glossy yolk.
    x0,z0=ax-s*.014,z-.024
    turned(x0,y+.037,z0,.081,[(0,.71,'C2823B'),(.018,1.,'E6B45F'),
          (.057,.964,IVORY),(.095,.948,WHITE),(.146,.658,WHITE)],25,wobble=.068)
    ball(x0+.009,y+.048,z0,(.037,.022,.034),'FFA81C',15,7)
    ball(x0+.004,y+.067,z0-.008,(.009,.002,.006),'FFD65B',8,4)
    # Sliced avocado, tomato and a basil leaf.
    for i in range(3):
        ball(x+s*(.027-i*.031),y+.015+i*.004,z+.09-.006*i,(.022,.014,.047),
             ['81A33A','A4BC49','B4C45D'][i],10,5,rot=(0,-24*s,0))
    for i in range(2):
        u=x-.102*s+i*.032*s
        v=z+.014+.042*i
        ball(u,y+.025,v,.026,['BA3227','EB583A'][i],10,5)
        cylinder(u,y+.051,v,.008,.004,'598038',6)
    leaf((x+.093*s,y+.008,z+.087),(x+.114*s,y+.038,z+.035),.011,'568645',.85)
    # Folded napkin and a fork beside the plate.
    box(x+s*.231,y-.013,z,.067,.011,.217,BLUE if s<0 else SALMON,.005)
    for i in TWINS:
        box(x+s*.231,y-.006,z+.093*i,.063,.003,.006,IVORY)
    fork(x+s*.231,y-.002,z)
    # Milk and a small tumbler of orange juice. Opaque ceramic rims keep
    # these readable in the game's single-surface renderer.
    ax=x+s*.105
    az=z-.35
    cup=TEAL if s<0 else 'CF564B'
    drink='FFA92C' if s<0 else WHITE
    turned(ax,TOP+.001,az,.057,[(0,.83,cup),(.18,.88,cup),
          (1.85,.978,'E1EEE7'),(2.01,.981,cup),(2.25,1.,IVORY),
          (2.28,.918,MINT),(2.04,.88,drink),(2.045,.871,drink)],16)
    cylinder(ax,TOP+.118,az,.05,.002,drink,16)
    if s<0:
        for j in range(3):
            ball(ax+.019*cos(2*j),TOP+.117,az+.019*sin(2*j),(.011,.004,.012),'FFD27C',7,4)
    else:
        tube([(ax,TOP+.079,az),(ax+.044,TOP+.189,az+.014),
              (ax+.083,TOP+.199,az+.018)],.006,SALMON,8)
        for j in range(3):
            cylinder(ax+.019+.007*j,TOP+.127+.017*j,az+.007+.002*j,.0065,.006,WHITE,8,rot=(7,0,-21))

def fruit():
    x,z=TX,TZ+.214
    y=TOP+.006
    turned(x,y,z,.139,[(0,.42,DEEP),(.094,.59,TEAL),(.386,.92,'549A8C'),
           (.629,1.,WHITE),(.668,.981,CREAM),(.647,.915,IVORY),(.32,.753,IVORY),
           (.116,.418,IVORY)],22)
    for i,(u,v,h,r,col) in enumerate([
      (-.071,-.013,.108,.045,'EE9934'),(.054,-.035,.117,.055,'BB3A2B'),
      (-.038,.049,.122,.046,'E25D34'),(.004,-.062,.13,.043,'92AC4C')]):
        ball(x+u,y+h,z+v,(r,r*.96,r),col,13,7)
        tube([(x+u,y+h+.03,z+v),(x+u+.012,y+h+r+.015,z+v)],.003,WALNUT,5)
        if i%2:leaf((x+u,y+h+r,z+v),(x+u-.032,y+h+r+.013,z+v-.019),.013,'5D8C44',1.31)
    for j in range(15):
        a=j*2.4
        radius=.052*(1-j/18)
        ball(x+.048+radius*cos(a),y+.087+.005*j,z+.041+radius*sin(a),.021,
             ['514064','644160','45384B','724A71'][j%4],9,4)
    # Honey pot under the flowers.
    x,z=TX-.074,TZ-.061
    cylinder(x,TOP+.068,z,.055,.122,'BF7727',14)
    cylinder(x,TOP+.112,z,.0555,.024,'D9912A',14)
    cylinder(x,TOP+.14,z,.058,.022,BRASS,14)
    cylinder(x,TOP+.069,z,.056,.057,IVORY,14)
    disk(x,TOP+.07,z+.055,.019,.005,'C4873B',9)

def meal():
    for s in TWINS:breakfast(TX+.411*s,TZ+.041,s)
    fruit()

def dishes():
    x,z=-3.913,-3.331
    # Shift the stack off centre and leave crumbs, a yolk smear and flatware.
    for j in range(4):
        plate(x+.009*sin(j*3.7),.914+.024*j,z+.008*cos(j*4.1),.163,
              'D7D6C3' if j==3 else IVORY,TEAL if j%2 else SALMON,n=18)
    for j in range(22):
        a=j*2.4
        u=rng.uniform(.033,.108)
        ball(x+cos(a)*u,1.003,z+u*sin(a),(.009,.005,.007),
             rng.choice(['B76228','B4792E','8A4329','D69A39']),7,3)
    for i in range(4):
        ball(x-.029+i*.019,1.001,z-.017+i*.011,(.037-i*.004,.003,.015+i*.004),
             ['AC5630','C57436','DA8A38','ECAB47'][i],10,3,rot=(0,-21,0))
    fork(x+.018,1.019,z+.066,64)
    crockery(-3.607,.914,-3.271,.061,'BD664B')
    cylinder(-3.607,1.001,-3.271,.051,.011,'734B2B',12)

def clean():
    # The back feet of all five porcelain plates land on the rack's slats.
    for j in range(5):
        x=-2.846+j*.05
        plate(x,1.088,-3.422,.135,WHITE,'83B6B0',rot=(0,-8,-78),n=22)
    for j in range(2):
        x=-3.751-j*.171
        crockery(x,.914,-3.335,.059,[TEAL,IVORY][j])
        cylinder(x,.9145,-3.335,.062,.001,'B8DAD1',15)

def build(out):
    global m,rng
    out.mkdir(parents=True,exist_ok=True)
    previous=mesh.out
    mesh.out=out
    try:
        total=0
        for fn in (kitchen,meal,dishes,clean):
            m=mesh.Model()
            rng=Random(440)
            fn()
            assert len(m.verts)<65000 and max(m.indices)<len(m.verts)
            assert min(v[0] for v in m.verts)>=-5.94 and max(v[0] for v in m.verts)<=-2.45
            count=m.save(fn.__name__)
            total+=count
            print(fn.__name__,count,'triangles',len(m.verts),'vertices')
        assert total<50000
    finally:
        mesh.out=previous
