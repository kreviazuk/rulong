"""Street silhouettes, in metres. Camera behind walkers looks down -Z."""
from math import cos,sin,pi
from pathlib import Path
import sys
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parents[1]/'art'))
import mesh
from mesh import unit,sub,add,mul,mid,cross,dot
mesh.out=HERE

X,Y,Z=(1,0,0),(0,1,0),(0,0,1)
ink='202629'
milk='F5EEDB'
denim='38516C'
tan='AE6849'
skin='D59367'
peach='F3B88D'
hair='271E1C'
brown='603629'
red='BD3136'
coral='E96A69'
mint='268278'
mustard='D79932'
both=(-1,1)

def ball(p,h,col,rot=(0,0,0),n=10,r=6):
    m.ball(p,h,col,n,r,rot)
def seam(a,b,r,c):
    m.beam(a,b,r,c,6)
def tween(a,b,f):
    return add(a,mul(sub(b,a),f))
def ellipse(p,u,v,a,b,n,flutes=0):
    pts=[]
    for i in range(n):
        t=i*pi*2/n
        radius=1+flutes*cos(t*8)
        pts.append(add(p,add(mul(u,radius*a*cos(t)),mul(v,radius*b*sin(t)))))
    return pts

def loft(rows,col,n=12,flutes=0,level=False):
    # Sections are (centre, transverse radius, depth).
    for j,(p,a,b) in enumerate(rows):
        axis=Y if level else unit(sub(rows[min(j+1,len(rows)-1)][0],rows[max(j-1,0)][0]))
        if j:
            u=unit(sub(u,mul(axis,dot(u,axis))))
        else:
            u=unit(cross(axis,Z if abs(axis[2])<.93 else X))
        v=cross(axis,u)
        ring=ellipse(p,u,v,a,b,n,flutes)
        if not j:
            for i in range(n):m.tri(p,ring[i],ring[i-1],col)
        else:
            for i in range(n):
                a,b,c,d=last[i-1],last[i],ring[i],ring[i-1]
                for edge in ([a,b,c],[a,c,d]):
                    m.face(edge,tween(rows[j-1][0],p,.5),col)
        last=ring
    for i in range(n):m.tri(p,ring[i-1],ring[i],col)

def torso(rows,col,n=14,flutes=0):
    loft([((0,y,z),w,d) for y,w,d,z in rows],col,n,flutes,True)

def limb(a,b,marks,col,n=10):
    loft([(tween(a,b,f),w,d) for f,w,d in marks],col,n)

def hand(wrist,p,col,width):
    midpt=tween(wrist,p,.67)
    tip=add(p,mul(unit(sub(p,wrist)),width*.67))
    loft([(wrist,width*.69,width*.67),(midpt,width,width*.77),
          (p,width*.94,width*.63),(tip,width*.62,width*.46)],col,9)
    ball(add(midpt,(0,.002,-.7*width)),(width*.39,width*.71,width*.43),col,n=7,r=4)

def shoe(x,z,s,lift,col,trim):
    def pt(y,v):
        return (x,(y+lift*(.78+v*4.3))*s,z+v*s)
    for base,h,w,c in [(0,.036,.060,trim),(.031,.075,.059,col)]:
        ring=[]
        for k in range(13):
            a=2*pi*k/13
            ring.append((x+w*s*cos(a),.138*sin(a)-.043))
        def vertex(i,y,scale):
            u,v=ring[i]
            p=pt(y,v*scale)
            return (x+(u-x)*scale,p[1],p[2])
        prev=[vertex(i,base,1.) for i in range(13)]
        m.poly(prev,c)
        for t,y in [(1.,base+h*.38),(.79,base+h)]:
            top=[vertex(i,y,t) for i in range(13)]
            for k in range(13):
                m.quad(prev[k],prev[k-1],top[k-1],top[k],c)
            prev=top
        m.poly(top[::-1],c)
    for k in range(3):
        p=pt(.107,-.098+k*.023)
        seam(add(p,(-.029*s,0,0)),add(p,(.029*s,0,0)),.004*s,trim)

def head(y,scale,col,haircol,style,z=-.041):
    def loc(x,h,w):
        return (x*scale,y+h*scale,z+w*scale)
    def hball(x,h,w,a,b,d,c,rot=(0,0,0),n=12):
        ball(loc(x,h,w),(a*scale,b*scale,d*scale),c,rot,n)
    loft([(loc(0,-.115,-.032),.042*scale,.054*scale),
          (loc(0,-.07,-.025),.077*scale,.084*scale),
          (loc(0,-.012,-.007),.087*scale,.102*scale),
          (loc(0,.069,.003),.087*scale,.09*scale),
          (loc(0,.104,.003),.058*scale,.06*scale)],col,14)
    for a in both:
        hball(a*.086,-.021,-.002,.016,.028,.014,col,n=8)
        hball(a*.032,-.012,-.101,.012,.0035,.0035,haircol,n=7)
    hball(0,-.036,-.105,.011,.016,.013,col,n=8)
    hball(0,-.07,-.105,.021,.002,.003,'AE6555',n=7)
    hball(0,.047,.006,.096,.087,.119,haircol,n=16)
    hball(0,.006,.048,.088,.098,.077,haircol,n=14)
    for a in both:
        hball(.082*a,.016,-.018,.014,.042,.052,haircol)
    hball(-.032,.083,-.049,.064,.05,.074,haircol,(0,14,21))
    if style in ('pony','bun'):
        for a in both:
            hball(.069*a,-.035,.044,.029,.072,.071,haircol,(24,0,0))
        hball(0,.051 if style=='pony' else -.012,.138,.054,.052,.05,haircol)
        if style=='pony':
            loft([(loc(.0,.062,.125),.037,.036),(loc(-.012,.041,.179),.04,.036),
                  (loc(-.024,-.019,.207),.046,.041),(loc(-.011,-.109,.209),.043,.035),
                  (loc(.026,-.185,.217),.02,.015),(loc(.038,-.21,.207),.007,.005)],haircol,12)
            for a in both:
                hball(.041*a,.072,.162,.047,.035,.025,'E1393D',(8,0,a*21))
                m.box(loc(.032*a,.018,.198),(.023,.076,.013),red,rot=(21,0,a*31))
            hball(0,.064,.186,.021,.021,.021,red)
    if style=='cap':
        hball(0,.063,.003,.104,.079,.12,'7B3B2D')
        hball(0,.042,-.113,.104,.012,.091,'803426',(8,0,0))

def jeans(side,knee,ankle,col):
    hip=(side*.091,.932,.001)
    loft([(hip,.092,.111),(tween(hip,knee,.225),.091,.108),
          (tween(hip,knee,.541),.081,.091),(tween(hip,knee,.862),.063,.067),
          (knee,.064,.072),(tween(knee,ankle,.19),.062,.076),
          (tween(knee,ankle,.65),.053,.056),(tween(knee,ankle,.94),.053,.054),
          (ankle,.057,.057)],col,12)
    limb(ankle,knee,[(0,.059,.059),(.071,.058,.061)],'597088' if col==denim else col)

def pack():
    # Lobed padded canvas daypack, dark piping, zipper pulls and tan webbing.
    teal='1C675F'
    for a in both:
        seam((a*.126,1.423,-.119),(a*.16,1.234,-.098),.022,teal)
        seam((a*.126,1.423,-.119),(a*.135,1.486,-.033),.024,teal)
        seam((a*.135,1.486,-.033),(a*.122,1.39,.164),.023,teal)
        seam((a*.16,1.234,-.098),(a*.162,1.114,.136),.021,teal)
        m.box((a*.082,1.253,.22),(.033,.228,.032),'AE713E',bevel=.005)
        m.box((a*.082,1.195,.239),(.042,.041,.021),'E5BA6E',bevel=.005)
    m.box((0,1.26,.143),(.304,.392,.167),teal,bevel=.052)
    m.box((0,1.252,.159),(.282,.368,.166),mint,bevel=.048)
    m.box((0,1.374,.207),(.272,.145,.112),'3D9989',bevel=.028)
    m.box((0,1.163,.235),(.236,.121,.08),teal,bevel=.022)
    m.box((0,1.192,.279),(.205,.01,.011),'D3AF74',bevel=.003)
    m.box((0,1.376,.266),(.063,.063,.014),'BE8042',rot=(0,0,45),bevel=.004)
    for a in both:
        m.box((a*.012,1.376,.275),(.005,.025,.006),ink)
    m.box((.093,1.175,.286),(.011,.035,.008),milk)
    seam((-.062,1.446,.134),(-.038,1.485,.149),.008,teal)
    seam((-.038,1.485,.149),(.038,1.485,.149),.008,teal)
    seam((.038,1.485,.149),(.062,1.446,.134),.008,teal)

def father(family=True):
    col=skin if family else tan
    cloth=mustard if family else '3E797E'
    trouser=denim if family else 'C3A780'
    for s in both:
        front=s==(-1 if family else 1)
        z=-.243 if front else .251
        ankle=(s*.096,.087 if front else .142,z)
        knee=(s*.092,.497,-.183 if front else .027)
        jeans(s,knee,ankle,trouser)
        shoe(s*.096,z,1.,0 if front else .089,'8F5C38' if family else 'E1E0D8',milk)
    torso([(.813,.146,.099,0),(.87,.18,.129,0),(.986,.165,.105,0)],trouser)
    torso([(.924,.182,.126,.01),(.973,.19,.134,.001),(1.102,.17,.111,-.004),
           (1.318,.202,.136,-.019),(1.414,.212,.121,-.026),(1.478,.167,.096,-.029),
           (1.514,.077,.074,-.032)],cloth)
    torso([(1.465,.068,.067,-.03),(1.583,.055,.061,-.038)],col)
    torso([(1.495,.091,.084,-.032),(1.519,.082,.078,-.032)],'B77921' if family else '234D5C')
    head(1.655,.998,col,hair,'short' if family else 'cap')
    for a in both:
        shoulder=(.199*a,1.407,-.021)
        meet=family and a==1
        elbow=(.307,1.092,.018) if meet else (.266*a,1.115,.152 if a==-1 else -.173)
        wrist=(.417,.827,.013) if meet else (.24*a,.84,.188 if a==-1 else -.332)
        fingers=(.456,.772,.006) if meet else (.239*a,.745,.159 if a==-1 else -.358)
        loft([(shoulder,.068,.064),(tween(shoulder,elbow,.666),.053,.054),(elbow,.043,.045),
              (tween(elbow,wrist,.293),.047,.044),(wrist,.031,.025)],col)
        limb(shoulder,elbow,[(-.16,.043,.047),(-.038,.075,.081),(.34,.081,.085),(.697,.072,.078)],cloth,12)
        if a==-1:limb(elbow,wrist,[(.837,.039,.039),(.915,.038,.038)],ink)
        hand(wrist,fingers,col,.042)
    if family:pack()

def ruby():
    for a in both:
        front=a==1
        z=-.169 if front else .164
        hip=(a*.063,.552,0)
        knee=(a*.06,.311,-.119 if front else .012)
        ankle=(a*.064,.053 if front else .091,z)
        loft([(hip,.059,.064),(knee,.036,.042),(tween(knee,ankle,.29),.039,.041),
              (ankle,.023,.027)],peach)
        limb(knee,ankle,[(.622,.036,.038),(.71,.034,.036),(1.03,.029,.029)],milk)
        limb(knee,ankle,[(.665,.036,.039),(.693,.036,.039)],coral)
        shoe(.064*a,z,.692,0 if front else .052,red,milk)
        shoulder=(a*.112,.851,-.015)
        elbow=(-.276,.781,-.006) if a<0 else (.165,.69,.072)
        wrist=(-.39,.773,.009) if a<0 else (.172,.532,.086)
        fingers=(-.439,.768,.007) if a<0 else (.169,.483,.069)
        loft([(shoulder,.038,.039),(elbow,.029,.03),(wrist,.02,.019)],peach)
        limb(shoulder,elbow,[(-.143,.026,.033),(.062,.061,.061),
              (.362,.055,.054),(.56,.048,.046)],milk,12)
        hand(wrist,fingers,peach,.027)
    torso([(.637,.103,.078,0),(.775,.112,.081,-.012),(.857,.134,.072,-.014),
           (.888,.102,.064,-.017),(.921,.043,.045,-.018)],milk)
    torso([(.883,.041,.042,-.02),(.982,.039,.038,-.023)],peach)
    torso([(.398,.189,.151,.022),(.456,.176,.145,.019),(.569,.143,.119,.011),
           (.676,.111,.093,0),(.703,.112,.091,-.007)],coral,32,.069)
    torso([(.409,.189,.153,.022),(.426,.186,.152,.021)],'FFAD91',32,.069)
    torso([(.661,.12,.10,.001),(.695,.117,.101,-.005)],'BE494C')
    m.box((0,.748,-.092),(.169,.144,.027),coral,bevel=.012)
    for a in both:
        points=[(.067*a,.732,-.088),(.076*a,.849,-.078),(.074*a,.911,-.027),
                (.073*a,.89,.044),(.06*a,.853,.058),(-.068*a,.677,.089)]
        for p,q in zip(points,points[1:]):seam(p,q,.014,coral)
        ball((a*.068,.702,.093),.011,'FFD490',n=8,r=4)
        ball((a*.067,.799,-.109),.01,'FFD490',n=8,r=4)
    head(1.035,.846,peach,brown,'pony',z=-.021)

def save(name,fn):
    global m
    m=mesh.Model()
    fn()
    print(name,m.save(name),tuple((min(p[k] for p in m.verts),max(p[k] for p in m.verts)) for k in range(3)))

def visitor():
    fabric='528789'
    for a in both:
        z=-.189 if a==-1 else .213
        hip=(a*.069,.903,.004)
        knee=(a*.061,.489,-.146 if a==-1 else .056)
        ankle=(a*.068,.072 if a==-1 else .126,z)
        loft([(hip,.085,.088),(knee,.05,.055),(tween(knee,ankle,.328),.049,.061),
              (tween(knee,ankle,.866),.028,.032),(ankle,.03,.035)],tan,11)
        shoe(a*.068,z,.877,0 if a==-1 else .082,'955437','744531')
        shoulder=(a*.157,1.331,-.023)
        elbow=(a*.225,1.064,.106 if a==-1 else -.047)
        wrist=(a*.212,.836,.151) if a==-1 else (.185,1.16,-.245)
        fingers=(a*.209,.759,.134) if a==-1 else (.159,1.191,-.207)
        loft([(shoulder,.044,.047),(tween(shoulder,elbow,.25),.052,.052),
              (elbow,.036,.037),(tween(elbow,wrist,.318),.036,.036),(wrist,.024,.024)],tan,10)
        ball(shoulder,(.056,.06,.061),tan)
        hand(wrist,fingers,tan,.035)
    torso([(.522,.253,.208,.014),(.737,.217,.171,.011),(.912,.186,.138,.009),
           (1.023,.144,.108,0),(1.066,.136,.106,0)],fabric,32,.052)
    for y,w,d in [(.541,.254,.209),(.572,.249,.204)]:
        torso([(y,w,d,.013),(y+.011,w-.003,d-.003,.013)],milk,32,.052)
    torso([(1.044,.134,.11,0),(1.221,.167,.128,-.025),(1.334,.171,.096,-.025),
           (1.39,.126,.072,-.024),(1.411,.055,.063,-.027)],fabric)
    torso([(1.03,.144,.115,0),(1.076,.144,.115,0)],'EEE2C9')
    torso([(1.364,.054,.062,-.024),(1.502,.045,.051,-.03)],tan)
    head(1.55,.924,tan,hair,'bun')
    for y,r,h,c in [(1.605,.226,.022,'E0BD80'),(1.657,.118,.096,'D8AE6C'),
                    (1.696,.109,.037,'E1B474'),(1.637,.121,.033,'863E39')]:
        m.cyl((0,y,-.024),r,h,c,sides=24)
    for z in (-.038,.091):
        seam((.146,1.398,-.021),(.218,1.151,z),.013,'C3905D')
        seam((.218,1.151,z),(.273,1.031,z),.013,'C3905D')
    m.box((.273,.901,.038),(.128,.326,.304),'E4BA79',bevel=.036)
    m.box((.273,.86,.038),(.134,.057,.306),'B56844',bevel=.012)

if __name__=='__main__':
    save('alex',father)
    save('ruby',ruby)
    save('walker_a',lambda:father(False))
    save('walker_b',visitor)
