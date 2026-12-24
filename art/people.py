"""Maple Bay's 21 neighbours. Run with python3 art/people.py.

All pieces share a ground origin, look towards +Z, and use X<0 for L.
Arm pivots at (+/- .218,.953,0), leg pivots at (+/- .100,.507,0).
Scale children at the scene root to keep these pivots in local space.
"""
from math import sin, cos, pi, tau, asin, sqrt, floor
from mesh import Model

MILK='fffaed'
INK='252238'
GOLD='ffba44'
JADE='188c86'
HAIR='292237'
# Skin, hair, shirt, sleeve, bottoms, shoes
CAST = [
    ('ffcb9b','303048','ffb421','ffb421','365775','fdf7e1'), # rambler
    ('ffd3b1','633a37','23816b','fff2d4','473741','974533'), # coffee
    ('e9ab81','d9dad6','f6e2b8','f6e2b8','65705d','694235'), # landlord
    ('c17750','36233a','e9514c','fff6de','355d87','233457'), # market
    ('ffd1aa','943e33','b83d5c','b83d5c','51314e','532d45'), # guesthouse
    ('f5ac78','b46130','fff6e1','fff6e1','ab693b','774136'), # baker
    ('99553f','281d30','f4faff','f4faff','257883','e8f3f8'), # clinic
    ('ffc9a5','442a37','51aaa4','51aaa4','c8773f','733544'), # teacher
    ('ca7950','322637','386989','386989','2c4766','704437'), # mechanic
    ('f2bd95','242136','344268','f2f5ff','2a3859','282735'), # bank
    ('ffcfaa','e4ddd5','92ab72','92ab72','96395c','723942'), # librarian
    ('ffd4ab','bd5148','75ac61','ff8e7a','36796b','bb563e'), # florist
    ('d78c68','3d2b38','333345','333345','272537','291f32'), # restaurant
    ('edac7d','392837','358ccf','358ccf','244a80','392f41'), # postal
    ('a4694c','542b2c','b27a54','b27a54','423342','5b302c'), # curator
    ('f9c194','3e3645','293c59','293c59','21324e','262238'), # rail
    ('ffcea2','713732','fb6a79','ffebd5','ef556f','cb2445'), # school
    ('c58760','e1d4be','eb9226','203f66','cc7427','284854'), # sailor
    ('86503e','2b1f32','40beaa','40beaa','304072','fff8dc'), # runner
    ('ffe0b9','794039','7358af','7358af','35435d','1c2542'), # musician
    ('ecaa86','a13b32','3976a0','fff2dc','336585','8b493c'), # artist
]
FEMALE={1,4,6,7,10,11,13,16,18,20}
SKIRTS={4:.390,7:.315,10:.305,11:.410,16:.395}
SHORTS={0,13,18}
SPECS={2:'5c4050',6:'dc914a',10:'935149',14:'34212f'}

def mix(a,b,t):
    return ''.join(f'{round(int(a[i:i+2],16)*(1-t)+int(b[i:i+2],16)*t):02x}' for i in (0,2,4))

def ring(x,y,z,w,d,n=12):
    return [(x+w*sin(tau*i/n),y,z+d*cos(tau*i/n)) for i in range(n)]

def surface(m,ls,c):
    for k,(a,b) in enumerate(zip(ls,ls[1:])):
        for j in range(len(a)):
            t=c if isinstance(c,str) else c[k]
            m.quad(a[j-1],a[j],b[j],b[j-1],t)

def form(m,rows,c,n=12,closed=True):
    """Turn sections of (height, half-width, half-depth, optional x, z)."""
    rs=[ring(x,y,z,w,d,n) for y,w,d,x,z in [(*v,*([0]*(5-len(v)))) for v in rows]]
    surface(m,rs,c)
    if closed:
        m.poly(rs[0][::-1],c if isinstance(c,str) else c[0])
        m.poly(rs[-1],c if isinstance(c,str) else c[-1])
    return rs

def disk(m,x,y,w,h,depth,c,n=10,zfun=None):
    def point(a,b):
        return (a,b,depth+(zfun(a,b) if zfun else 0))
    mid=point(x,y)
    r=[point(x+w*cos(tau*i/n),y+h*sin(tau*i/n)) for i in range(n)]
    for i in range(n):
        m.tri(mid,r[i-1],r[i],c)

def ribbon(m,points,c):
    for (a,b),(d,e) in zip(points,points[1:]):
        m.quad(a,d,e,b,c)

def flower(m,x,y,z,r,c,center=GOLD):
    for j in range(5):
        a=tau*j/5
        disk(m,x+.54*r*sin(a),y+.54*r*cos(a),r*.46,r*.46,z,c,7)
    disk(m,x,y,.41*r,.41*r,z+.002,center,8)

# The front surface doubles as a guide for the curved decals.
HEAD=[(1.072,.071,.098,0,.023),(1.094,.164,.171,0,.024),
      (1.147,.240,.225,0,.016),(1.221,.288,.263,0,.009),
      (1.292,.302,.270,0,.006),(1.388,.298,.264,0,.003),
      (1.465,.279,.246),(1.528,.247,.204),(1.597,.160,.145),(1.626,.082,.082)]
def facez(x,y):
    def at(row):
        y,w,d,_,z=(*row,*([0]*(5-len(row))))
        a=asin(min(.99999,abs(x)/w))
        b=(floor(a*12/pi)+.5)*pi/12
        return z+d*(cos(pi/24)-abs(x/w)*sin(b))/cos(b)
    for lo,hi in zip(HEAD,HEAD[1:]):
        if y<=hi[0]:
            t=(y-lo[0])/(hi[0]-lo[0])
            return at(lo)*(1-t)+at(hi)*t
    return 0

def face(m,i):
    sk,hc,*_=CAST[i]
    form(m,HEAD,sk,24)
    fem=i in FEMALE
    elder=i in (2,10,17)
    blush=mix(sk,'f4464d',.41 if fem else .29)
    nose=mix(sk,'e97854',.27)
    mouth=mix(sk,'51172a',.90 if i in (6,14,18) else .79)
    edge=mix(hc,'25162a',.63 if not elder else .73)
    ey=1.294 if not elder else 1.29
    def stamp(x,y,w,h,z,c,n=10):
        disk(m,x,y,w,h,z,c,n,facez)
    def arc(x,y,w,rise,t,z,c,up=0):
        strip=[]
        for u in [-1,-.76,-.41,0,.41,.76,1]:
            a=x+u*w
            b=y+u*u*rise+up*u
            r=t*(1-.66*u*u)
            strip.append(((a,b-r,facez(a,b-r)+z),(a,b+r,facez(a,b+r)+z)))
        ribbon(m,strip,c)
    for s in (-1,1):
        m.ball((s*.290,1.269,.011),(.052,.067,.051),sk,8,5)
        m.ball((s*.309,1.262,.048),(.022,.034,.011),blush,7,4)
        if i in (1,4,7,10,11,20):
            m.ball((s*.313,1.219,.046),(.016,.018,.015),GOLD if i in (1,11,20) else MILK,6,3)
        x=.116*s
        stamp(s*.184,1.226,.046 if fem else .038,.020,.0034,blush,12)
        if i in (0,1,3,5,16,20):
            for dx,dy in ((-.019,.002),(.001,-.005),(.012,.006)):
                stamp(s*(.177+dx),1.230+dy,.0045,.0044,.006,mix(sk,'94392a',.57),6)
        if i in (5,10,17):
            arc(x,ey+.007,.037,-.021,.008,.008,edge)
        else:
            w=.034 if i in (0,1,4,6,7,11,16,18,20) else .031
            h=.050 if i in (0,1,11,16) else .044
            stamp(x,ey,w+.007,h+.004,.0047,mix(sk,'ffffff',.83),14)
            stamp(x-.001*s,ey+.002,w,h,.0078,'241b2e',16)
            iris='905141' if i not in (0,7,13,16,19) else '29637a'
            stamp(x,ey-.014,w*.82,h*.56,.010,iris,12)
            stamp(x,ey+.006,w*.81,h*.77,.012,'251c2d',12)
            stamp(x-.009,ey+.020,.0115,.0127,.015,'fffef9',9)
            stamp(x+.010,ey-.019,.005,.005,.015,'fff0cc',6)
            if fem:
                arc(x,ey+h-.004,w*1.12,-.017,.006,.014,'21182c',.009*s)
        brow=.014 if i in (2,8,9,12,15,17) else .008
        arc(x,ey+.083,.042,-.011,brow,.008,edge,-s*.005 if i not in (8,9,15) else s*.007)
        if i in SPECS:
            r=.072
            a=[]
            for k in range(17):
                ang=tau*k/16
                pair=[]
                for rw in (r+.006,r-.006):
                    u,v=x+rw*cos(ang),ey+.006+rw*.90*sin(ang)
                    pair.append((u,v,facez(u,v)+.019))
                a.append(pair)
            ribbon(m,a,SPECS[i])
            m.beam((s*.188,ey+.006,facez(.188,ey)+.015),(s*.307,1.294,.016),.006,SPECS[i],5)
    if i in SPECS:
        arc(0,ey+.013,.043,-.007,.006,.022,SPECS[i])
    m.ball((0,1.239,.2745),(.020,.016,.014),nose,8,4)
    if i in (1,5,11,16,18):
        stamp(0,1.180,.035,.022,.006,mouth,14)
        stamp(.001,1.172,.024,.011,.010,'f4786e',10)
    else:
        arc(0,1.173,.045 if i!=9 else .035,.016,.0057,.007,mouth,.004 if i in (0,3,13) else 0)
    if i in (2,8,12,15,17):
        for s in (-1,1):
            m.ball((s*.044,1.205,.261),(.057,.020 if i==15 else .028,.022),
                   hc,8,4,rot=(0,s*11,-s*13))
        if i in (12,17):
            m.ball((0,1.102,.18),(.115,.054,.054),hc,10,4)
    if i in (8,14):
        for j in range(-4,5):
            stamp(.021*j,1.128+.002*abs(j),.004,.006,.005,mix(hc,sk,.5),6)

def locks(m,i):
    c=CAST[i][1]
    shade=mix(c,'160f28',.20)
    lit=mix(c,'f1bc8c' if i not in (0,8,9,13,15,18) else '819ccf',.13)
    length={4:1.005,7:.843,11:1.023,19:1.029,20:1.02}.get(i,1.096)
    high=i in (2,14,17)
    hat=i in (3,5,8,11,12,13,15,17,20)
    lift=.068 if high else 0
    rr=[[] for _ in range(7)]
    for j in range(20):
        a=j*tau/20
        k=min(j,20-j)
        y0=[1.462+lift,1.446+lift,1.461+lift*.9,1.407+lift*.72,1.222,1.302,length+.064,length+.02,length,length,length][k]
        y0+=.014*sin(a*6+.3)
        w=[.297,.297,.304,.311,.310,.311,.285,.263,.246,.245,.244][k]
        if length<1.05 and k>=6:w+=.045
        top=1.643 if hat else 1.723
        for idx,(y,r) in enumerate([(y0+.015,w-.059),(y0,w-.010),
                (y0+(top-y0)*.21,w+.014),(y0+(top-y0)*.53,.338 if k>3 else .302),
                (y0+(top-y0)*.79,.274 if k>3 else .237),(top-.026,.176),(top,.078)]):
            rr[idx].append((r*sin(a),y,r*cos(a)*.958-.017))
    surface(m,rr,[shade,shade,c,c,c,c])
    m.poly(rr[-1],c)
    m.ball((0,1.451,-.038),(.313,.210,.288),c,12,5)
    # Curved locks taper towards their low end.
    def lock(x,y,z,w,h,d,r,cl=c,tilt=0,side=0):
        from mesh import transform
        t=transform((x,y,z),(tilt,side,r))
        rows=[(0,-1,.09),(0,-.52,.70),(0,.08,1),(0,.68,.77),(0,1,.22)]
        ss=[[t(p) for p in ring(x,y*h,0,w*sz,d*sz,6 if z<0 else 8)] for x,y,sz in rows]
        surface(m,ss,[cl]*4)
        m.poly(ss[0][::-1],cl)
        m.poly(ss[-1],cl)
    if i in (0,1,4,7,9,11,13,14,16,19,20):
        s=-1 if i in (1,4,9,11,16,19) else 1
        y=-.039 if hat else 0
        lock(.018*s,1.552+y,.234,.094,.175,.076,-50*s,c,-17,4*s)
        lock(-.125*s,1.497+y,.216,.078,.151,.065,-36*s,lit if i in (0,4,16) else c,-17,-21*s)
        lock(.173*s,1.481+y,.174,.083,.135,.073,35*s,c,-14,37*s)
        if i in (0,7,19):
            lock(-.208*s,1.499,.147,.087,.155,.081,-41*s,c,-8,-37*s)
        if i in (0,19):
            lock(-.059*s,1.655,.101,.112,.180,.091,-62*s,lit,-22)
            lock(.087*s,1.700,-.013,.049,.123,.043,-47*s,c,6)
            lock(-.012*s,1.698,-.018,.035,.092,.039,28*s,c,21)
    elif i in (3,5,6,18,20):
        for j in range(-3,4):
            a=j*.346
            m.ball((.239*sin(a),1.49+.018*cos(a*6),.238*cos(a)),(.096,.087,.082),
                   lit if j%3==0 else c,8,4)
        if i in (6,18):
            for j in range(11):
                a=j*tau/11
                m.ball((.245*sin(a),1.521,.214*cos(a)-.031),(.115,.141,.112),
                       lit if j in (2,8) else c,8,4)
    for s in (-1,1):
        if i not in (2,12,15,17):
            lock(s*.272,1.364,.131,.056,.145,.066,s*5,shade,-10,41*s)
        if length<1.05:
            lock(s*.279,1.23,-.028,.076,1.305-length,.154,s*4,c,-10,12*s)
        if i in (0,3,9,19):
            lock(s*.260,1.380,-.134,.079,.146,.064,s*26,c,10,s*41)
            lock(s*.219,1.273,-.157,.065,.103,.058,s*27,shade,17,0)
    if i in (0,4,7,11,20):
        for k in range(-2,3):
            a=k*.386
            lock(.269*sin(a),length+.143-.012*cos(k*3),-.252*cos(a),
                 .093,.167,.062,-k*3,shade if k==1 else c,14,-k*12)
    if i in (1,10,13):
        m.ball((0,1.558,-.270),(.149,.155,.145),c,12,6)
        if i==1:
            m.ball((0,1.625,-.256),(.122,.115,.127),lit,10,5)
            for s in (-1,1):
                m.ball((s*.100,1.504,-.379),(.083,.044,.026),GOLD,8,4,rot=(0,0,s*17))
            m.ball((0,1.498,-.385),.038,'e29c32',8,4)
        if i==13:
            lock(0,1.351,-.353,.092,.208,.087,6,c,9)
    if i in (16,18):
        for s in (-1,1):
            x,y=.292*s,1.392 if i==16 else 1.587
            m.ball((x,y,-.091),(.126,.143,.137),c,10,5)
            if i==16:
                lock(1.15*x,y-.098,-.086,.079,.143,.079,s*20,lit,-15)
                m.ball((x,y-.062,.035),(.059,.034,.025),GOLD,8,4)
            else:
                m.ball((.96*x,y+.065,-.040),.093,lit,8,4)
    if i in (7,11):
        flower(m,.240,1.457,.253,.060,MILK if i==11 else 'ffab58')
    if i==16:
        for s in (-1,1):
            m.ball((.176+.059*s,1.536,.248),(.072,.050,.036),'eb355c',8,4,rot=(0,0,s*17))
        m.ball((.176,1.536,.273),.032,'fd7281',8,4)

def headwear(m,i):
    if i in (3,8,13,15):
        col={3:'ec3e40',8:'d1422b',13:'246cb7',15:'283a5a'}[i]
        rim=mix(col,'20152b',.28)
        line=GOLD if i!=3 else MILK
        if i==15:
            form(m,[(1.477,.330,.336),(1.520,.34,.34),(1.541,.348,.348),
                 (1.622,.380,.38),(1.653,.326,.338),(1.666,.185,.197)],
                 [INK,GOLD,col,col,col],16)
            m.ball((0,1.478,.276),(.276,.026,.153),INK,16,4,rot=(-6,0,0))
        else:
            form(m,[(1.475,.327,.338),(1.488,.338,.346),(1.537,.336,.343),
                    (1.635,.292,.313),(1.701,.188,.190),(1.715,.052,.056)],
                 [rim,col,col,col,col],16)
            m.ball((0,1.477,.290),(.271,.026,.166),col,16,4,rot=(7,0,0))
            m.ball((0,1.710,0),(.039,.024,.039),rim,8,4)
        if i==13:
            m.box((0,1.566,.334),(.136,.086,.033),MILK)
            for s in (-1,1):
                m.beam((0,1.555,.353),(.063*s,1.602,.353),.007,'eb5545',5)
        else:
            m.cyl((0,1.580,.362 if i==15 else .317),.044,.040,line,10,rot=(90,0,0))
            disk(m,0,1.580,.023,.023,.384 if i==15 else .339,col,8)
    if i==5:
        form(m,[(1.493,.314,.320),(1.526,.339,.341),(1.682,.326,.315)],['e3d6cc',MILK],16)
        for j in range(7):
            a=tau*j/7
            m.ball((.234*sin(a),1.709,.237*cos(a)),(.166,.145,.156),MILK,9,5)
        m.ball((0,1.76,0),(.237,.146,.227),MILK,10,5)
    if i==11:
        form(m,[(1.514,.438,.454),(1.532,.461,.469),(1.554,.432,.450),
              (1.572,.328,.334),(1.618,.315,.324),(1.722,.251,.246),(1.742,.165,.171)],
             ['b7793d','facc72','facc72','cb4859','f9cd76','ffdb88'],20)
        flower(m,.24,1.578,.302,.066,'f45f6f')
    if i in (12,18):
        form(m,[(1.412,.329,.346),(1.439,.337,.355),(1.487,.341,.350)],
             [GOLD if i==18 else 'd4322d',MILK],18,False)
        for s in (-1,1):
            m.ball((.097*s,1.433,-.361),(.104,.043,.029),MILK,8,4,rot=(0,0,21*s))
    if i==17:
        form(m,[(1.424,.380,.383),(1.442,.374,.377),(1.516,.327,.329),
             (1.537,.328,.330),(1.674,.295,.296),(1.690,.244,.246)],
             ['ae5922','eea032','ac5033','efa53b','ffbf42'],16)
    if i==19:
        for s in (-1,1):
            m.ball((s*.328,1.29,.010),(.062,.132,.128),INK,10,5)
            m.ball((s*.369,1.29,.008),(.039,.097,.100),'4ac5cb',10,5)
            m.ball((s*.389,1.29,.008),(.025,.075,.071),'2a3251',8,4)
        arc=[(.349*cos(a*pi/10),1.337+.382*sin(a*pi/10),-.021) for a in range(11)]
        for a,b in zip(arc,arc[1:]):m.beam(a,b,.026,INK,6)
    if i==20:
        m.ball((-.055,1.635,-.030),(.365,.139,.343),'b72748',16,6,rot=(0,0,10))
        m.cyl((-.090,1.767,-.035),.023,.055,'842846',8,rot=(0,0,16))

def torso(m,i):
    sk,hc,c,sl,pt,shoe=CAST[i]
    band=mix(c,INK,.18)
    m.cyl((0,1.061,0),.089,.149,sk)
    if i in SKIRTS:
        y=SKIRTS[i]
        form(m,[(y,.238,.184),(y+.029,.243,.182),(.577,.188,.140),(.615,.169,.127)],
                [mix(pt,MILK,.26),pt,pt],14)
    else:
        form(m,[(.422,.153,.103),(.470,.193,.127),(.543,.189,.143),(.577,.159,.12)],pt)
    form(m,[(.520,.182,.138),(.549,.200,.153),(.647,.197,.156),(.825,.182,.138),
          (.938,.206,.132),(.990,.171,.111),(1.025,.093,.093)],
         [band,c,c,c,c,c],12)
    vest={1:'faf0da',2:'e6cb99',3:'f6eed1',4:'fff1dc',5:'bf4934',6:'26aaa5',7:'fff4d9',
          9:'fffaf0',10:'f2e7cf',11:'ffe8ac',12:'db4935',13:'28427b',14:'244d4b',15:'ecebd6',
          16:'fff5d9',17:'253a5b',20:'fcf1c9'}.get(i,band)
    m.cyl((0,1.025,0),.111,.055,vest,12)
    def stripe(x,y,z,X,Y,Z,r,col):
        ribbon(m,[((x-r,y,z),(x+r,y,z)),((X-r,Y,Z),(X+r,Y,Z))][::1 if y>Y else -1],col)
    def front(col,half=.095,tip=.840):
        zmid=(1.015+tip)*.5
        corners=[(-half,1.015,.103),(-half*.50,zmid,.137),(0,tip,.151),
                 (half*.50,zmid,.137),(half,1.015,.103),(0,1.015,.116)]
        for j in range(6):
            m.tri((0,zmid,.141),corners[j-1],corners[j],col)
    def button(x,y,col=GOLD,r=.011):
        disk(m,x,y,r,r,.162 if y<.830 else .155,col,8)
    def badge():
        m.box((.108,.894,.128),(.088,.046,.009),MILK,rot=(0,23,0))
        m.box((.108,.903,.134),(.083,.016,.009),GOLD,rot=(0,23,0))
    def braces(col):
        for s in (-1,1):
            stripe(.135*s,1.0,.097,.110*s,.58,.140,.020,col)
            m.beam((.131*s,1.00,-.074),(.107*s,.563,-.114),.021,col,6)
    if i in (0,18,19):
        if i!=18:
            m.ball((0,.992,-.107),(.243,.087,.134),band,10,5)
            for s in (-1,1):
                m.ball((s*.099,1.003,.033),(.090,.068,.134),mix(c,MILK,.22),8,4,rot=(19,0,-10*s))
        stripe(0,1.040,.147,0,.537,.166,.008,MILK if i!=19 else INK)
        m.box((0,.912,.147),(.026,.049,.030),INK,bevel=.004)
        for s in (-1,1):
            stripe(.075*s,.628,.154,.130*s,.719,.114,.013,band)
        if i==0:
            braces('1b706d')
            m.box((0,.766,-.192),(.393,.440,.210),'117876',bevel=.065)
            m.box((0,.798,-.230),(.360,.340,.167),'27aaa2',bevel=.053)
            m.box((0,.831,-.291),(.340,.152,.080),'36c5b1',bevel=.037)
            m.box((0,.669,-.295),(.263,.126,.084),'1d908d',bevel=.033)
            m.box((0,.703,-.339),(.216,.013,.008),GOLD)
            m.box((-.069,.687,-.344),(.024,.031,.007),'fff6ba')
            m.box((0,.828,-.333),(.080,.080,.014),GOLD,rot=(0,0,45))
            m.box((0,.828,-.342),(.034,.034,.011),'fff3cc',rot=(0,0,45))
            for s in (-1,1):
                m.box((s*.182,.697,-.176),(.069,.163,.119),JADE,bevel=.021)
                m.box((s*.124,.840,.123),(.045,.035,.031),INK,rot=(0,23*s,0))
                m.box((s*.124,.841,.137),(.039,.014,.015),GOLD,rot=(0,23*s,0))
        if i==18:
            m.box((.083,.831,.125),(.121,.033,.014),MILK,rot=(0,21,8))
        if i==19:
            disk(m,.095,.841,.023,.018,.145,GOLD)
            m.box((.112,.873,.139),(.012,.070,.011),GOLD)
            m.box((.127,.901,.138),(.037,.011,.011),GOLD)
    if i in (1,3,11,16,17,20):
        front(vest,.145,.919)
        braces(c)
        for s in (-1,1):button(s*.107,.912)
        m.box((0,.705,.154),(.171,.113,.016),band)
        m.box((0,.765,.155),(.183,.024,.018),mix(c,MILK,.21))
        if i==1:
            disk(m,0,.836,.033,.033,.150,MILK)
            disk(m,0,.836,.016,.022,.153,'865331')
        if i in (3,17):badge()
        if i in (11,16):flower(m,0,.697,.165,.053,MILK)
        if i==20:
            for x,y,t in [(-.03,.706,'ee5244'),(.098,.61,GOLD),(-.072,.855,'6bc565'),(.059,.69,'b589d3')]:
                disk(m,x,y,.016,.019,.166,t,7)
    if i in (2,4,6,7,9,10,14,15):
        front(vest,.111,.813)
        for j in range(3):button(0,.755-.071*j,GOLD if i not in (6,7,10) else 'b59467')
        if i==2:
            braces('7c4e33')
        if i in (4,9,15):
            tie='f9b34b' if i==4 else 'b3293c'
            m.poly([(-.018,.987,.127),(-.025,.890,.150),(0,.857,.154),(.025,.890,.150),(.018,.987,.127)],tie)
            m.box((0,.993,.124),(.048,.042,.033),tie,rot=(0,0,45))
        if i in (4,9,15):badge()
        if i in (7,10):
            for j in range(-3,4):
                t=j*.027
                disk(m,t,.908+(j*j)*.008,.012,.014,.161,MILK,7)
        if i==6:
            for s in (-1,1):
                m.beam((s*.109,.978,.110),(s*.095,.779,.149),.009,INK,6)
            disk(m,-.098,.759,.034,.037,.151,'8899ad')
            disk(m,-.098,.759,.026,.027,.154,MILK)
            m.box((.093,.788,.146),(.07,.056,.014),MILK)
            m.box((.093,.788,.158),(.014,.041,.011),'e63845')
            m.box((.093,.788,.158),(.041,.014,.011),'e63845')
        if i==14:
            m.box((.104,.853,.137),(.07,.027,.015),GOLD,rot=(0,21,9))
    if i in (5,8,12,13):
        if i in (5,12):
            front(vest,.121,.933)
            for s in (-1,1):
                for y in (.67,.766,.861):button(s*.056,y,INK if i==5 else GOLD)
            form(m,[(.456,.228,.161),(.581,.207,.161),(.616,.207,.160)],
                 ['ab7c5d' if i==5 else '973141','e9944b' if i==5 else 'd7453f'])
        if i==8:
            m.box((0,.633,0),(.408,.076,.324),'623735',bevel=.030)
            m.box((0,.634,.164),(.088,.056,.016),GOLD)
            stripe(0,.998,.149,0,.659,.158,.008,INK)
            badge()
        if i==13:
            stripe(-.151,.984,.137,.182,.580,.160,.025,'713636')
            m.box((.123,.574,.133),(.228,.182,.104),'a44c2d',bevel=.030)
            m.box((.123,.609,.176),(.222,.106,.042),'df8037',bevel=.020)
            m.box((.123,.575,.204),(.045,.042,.013),GOLD)

def arm(m,i,s):
    sk,hc,c,sl,pt,shoe=CAST[i]
    y=.742 if i in (0,1,3,5,8,11,12,13,16,18,20) else .662
    sleeve=mix(sl,INK,.17) if i not in (0,13,17,18) else MILK
    hand=MILK if i==15 else sk
    if y>.7:
        form(m,[(.607,.049,.050,s*.269),(.699,.058,.063,s*.254),(.811,.066,.069,s*.249)],sk,8)
    form(m,[(y,.066,.070,s*.255),(y+.039,.075,.080,s*.254),
            (.874,.079,.083,s*.227),(.945,.084,.085,s*.208),
            (.985,.059,.064,s*.193),(1.004,.027,.033,s*.182)],
         [sleeve,sl,sl,sl,sl],8)
    if i==17:
        m.cyl((s*.241,.792,0),.085,.034,MILK,8)
    m.ball((s*.268,.594,.009),(.069,.085,.070),hand,8,5)
    m.ball((s*.249,.616,.062),(.034,.048,.034),hand,6,3)

def leg(m,i,s):
    sk,hc,c,sl,pt,shoe=CAST[i]
    x=s*.100
    if i in SHORTS or i in SKIRTS:
        form(m,[(.148,.053,.055,x),(.262,.063,.065,x),(.45,.071,.078,x)],sk,8)
        if i in SHORTS:
            form(m,[(.325,.092,.101,x),(.356,.094,.104,x),(.502,.096,.105,x)],
                  [mix(pt,MILK,.20),pt],8)
        else:
            m.cyl((x,.460,0),.077,.155,pt,8)
        form(m,[(.109,.063,.069,x),(.205,.072,.071,x),(.222,.070,.072,x)],
             [MILK,mix(pt,MILK,.25)],8)
    else:
        form(m,[(.103,.073,.085,x),(.167,.082,.095,x),(.243,.078,.087,x),(.502,.096,.110,x)],
             [mix(pt,INK,.21),pt,pt],8)
    sole='f1e6ce' if i not in (2,8,9,12,15,17) else '241d2d'
    form(m,[(0,.085,.123,x,.029),(.025,.092,.131,x,.029),
            (.042,.091,.130,x,.029),(.089,.089,.125,x,.027),
            (.116,.084,.108,x,.017),(.142,.075,.083,x,-.006)],
          [sole,sole,shoe,shoe,shoe],10)
    if i in (0,3,13,16,18,19):
        color=JADE if i==0 else mix(shoe,INK,.34)
        m.box((x,.130,.091),(.080,.015,.025),color,rot=(24,0,0))
        m.box((x,.112,.122),(.071,.015,.017),color,rot=(27,0,0))
        m.box((x,.093,-.096),(.080,.044,.012),color)
    if i in (8,17):
        m.cyl((x,.174,0),.092,.119,shoe,8)
        m.cyl((x,.221,0),.097,.031,GOLD if i==17 else INK,8)

def parts(i):
    m=Model()
    for f in (torso,face,locks,headwear):f(m,i)
    yield 'body',m
    for s,label in [(-1,'L'),(1,'R')]:
        for f in (arm,leg):
            m=Model()
            f(m,i,s)
            yield f.__name__+label,m

if __name__=='__main__':
    for i in range(len(CAST)):
        print(i,sum(m.save(f'p{i}_{name}') for name,m in parts(i)))
