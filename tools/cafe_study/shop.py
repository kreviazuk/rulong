"""Maple Bay café study. All dimensions and joins are local metres, front +Z."""
from pathlib import Path
import sys
from math import pi, sin, cos, radians, degrees, atan2, hypot
from random import Random

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / 'art'))
import mesh

mesh.out = HERE
m = mesh.Model()
rand = Random(732)
chalk, stone, mortar, putty = 'F3E3C0', 'CEB998', 'A58B72', 'E2CBA5'
pine, sage, edge, soot = '28534B', '467062', '648774', '192E2D'
nut, oak, dark, iron = '854E36', 'B37346', '51352A', '323832'
gilt, gold, ivory, glow = 'C99450', 'F7CE81', 'FFF1CE', 'FFDF94'
terra = ['BE593E','B65537','C36848','AE4D32','BD5B3D','CB6442','BC5B44']
both = (-1,1)

def b(x,y,z,w,h,d,c,f=0,r=(0,0,0)):
    m.box((x,y,z),(w,h,d),c,rot=r,bevel=f)

def c(x,y,z,r,h,col,n=10,t=None):
    m.cyl((x,y,z),r,h,col,sides=n,top=t)

def disk(x,y,z,r,d,col,n=40):
    m.cyl((x,y,z),r,d,col,sides=n,rot=(90,0,0))

def panel(x,y,z,w,h,col):
    u,v=w*.5,h*.5
    m.quad((x-u,y-v,z),(x+u,y-v,z),(x+u,y+v,z),(x-u,y+v,z),col)

def oval(x,y,z,w,h,col,tilt=0,n=18):
    points=[]
    for j in range(n):
        t=2*pi*j/n
        u,v=w*cos(t),h*sin(t)
        points.append((x+u*cos(tilt)-v*sin(tilt),y+v*cos(tilt)+u*sin(tilt),z))
    m.poly(points,col)

def link(a,b,r,col,n=6):
    m.beam(a,b,r,col,n)

def shell():
    # Window recesses share a common shop interior, with a recessed door.
    b(0,1.98,-.935,6.46,3.96,2.51,chalk)
    b(0,1.5,.34,6,2.9,.1,'5B3025')
    b(0,.305,1.10,6.44,.61,1.64,mortar)
    b(0,3.28,1.1,6.46,1.36,1.68,chalk)
    b(0,.13,-.12,6.54,.26,4.19,'847360',.018)
    b(0,1.38,1.02,1.47,2.50,1.46,dark)
    for s in both:
        b(s*3.035,1.52,1.11,.39,2.24,1.66,chalk)
        b(s*.792,1.56,1.10,.193,2.28,1.68,chalk)
        for x in (s*.795,s*3.025):
            w=.177 if abs(x)<2 else .31
            b(x,1.547,1.966,w,2.55,.095,putty,.008)
            b(x,1.59,2.017,w*.68,2.21,.024,chalk)
            for y,h,clr,extra in [(.315,.39,stone,.032),(.529,.063,putty,.068),
                                  (2.634,.12,stone,.05),(2.727,.088,chalk,.112)]:
                b(x,y,1.992,w+extra,h,.165,clr,.006)
        b(s*1.87,.368,1.97,1.995,.36,.16,pine)
        b(s*1.87,.157,1.976,1.994,.10,.19,soot)
        # Two courses of rusticated stone with corner returns.
        for j in range(8):
            y=.43+.341*j
            for z in (1.80,-2.05):
                b(3.203*s,y,z,.115,.331,.367 if j%2 else .535,putty)
        for z in (-1.02,.717):
            side_window(s,z)
        # Terracotta gable vent, limestone frame and cypress louvres.
        x=s*3.235
        m.face([(x,3.73,-2.18),(x,3.73,1.93),(x,5.22,-.125)],(0,3.86,0),chalk)
        b(x,4.253,-.125,.136,.55,.93,putty)
        b(3.31*s,4.253,-.125,.038,.421,.792,soot)
        for j in range(5):
            b(3.34*s,4.09+j*.08,-.125,.064,.04,.78,sage,r=(0,0,s*18))
        # Rainwater pipe on the return.
        c(3.327*s,1.911,1.515,.046,3.821,'6E6352')
        for y in (.33,1.81,3.52):
            c(3.327*s,y,1.515,.057,.044,iron)
    b(0,3.02,-.13,6.60,.129,4.32,putty)
    b(0,3.757,-.13,6.54,.14,4.27,stone)
    for x in (-2.26,-.78,.78,2.26):
        b(x,1.72,-2.228,1.08,1.75,.11,pine)
        b(x,1.72,-2.29,.925,1.58,.037,'627472')
        b(x,1.72,-2.322,.049,1.58,.043,edge)
        b(x,2.042,-2.33,.925,.064,.057,edge)
        b(x,.85,-2.288,1.21,.113,.22,putty)
    # Limestone doorstep with rounded nosing and brass kick.
    b(0,.05,2.256,1.698,.099,.454,stone,.015)
    b(0,.13,2.119,1.51,.088,.41,putty,.014)
    b(0,.181,2.024,1.36,.018,.196,gilt)
    b(0,.111,2.323,1.399,.023,.01,mortar)

def side_window(s,z):
    x=3.23*s
    b(x,1.696,z,.108,1.937,1.406,putty)
    b(3.286*s,1.684,z,.053,1.784,1.258,pine)
    b(3.312*s,1.706,z,.026,1.62,1.119,'65828A')
    for a in both:
        b(3.336*s,1.7,z+a*.549,.073,1.632,.068,sage)
    b(3.336*s,1.696,z,.066,1.689,.046,sage)
    b(3.34*s,2.051,z,.078,.068,1.088,sage)
    b(3.307*s,.771,z,.286,.113,1.485,stone,.014)
    b(3.303*s,2.625,z,.215,.085,1.541,chalk)

def roof():
    # Two sloping fields of overlapping clay pantiles, with dark cut edges.
    eave, ridge, radius, half = 3.976,5.264,2.39,3.46
    b(0,3.872,-.125,6.813,.143,4.591,dark)
    b(0,3.947,-.125,6.907,.084,4.74,'743C30')
    for s in both:
        z0=-.125+radius*s
        z1=-.125
        m.face([(-half,eave,z0),(half,eave,z0),(half,ridge,z1),(-half,ridge,z1)],(0,3.2,0),'793A2B')
        rows,cols=(8,28) if s==1 else (7,28)
        profile=[(0,.009),(.17,.061),(.32,.042),(.464,.002),(.88,.002),(1,.009)] if s==1 else [(0,.01),(.19,.052),(.525,.002),(1,.01)]
        for j in range(rows):
            lo,hi=j/rows,(j+1)/rows
            def pt(x,t,h):
                return (x,eave+(ridge-eave)*t+h+.006,z0-s*radius*t)
            for i in range(cols):
                if s==1 and j<5 and abs((i+.5)/cols-.5)<(.121-.019*j):continue
                col=rand.choice(terra)
                last=None
                for u,h in profile:
                    x=half*(2*(i+u)/cols-1)
                    a,d=pt(x,lo,h+.036),pt(x,hi,h)
                    if last:
                        la,ld=last
                        points=[la,a,d,ld]
                        m.poly(points if s>0 else points[::-1],col)
                        if s>0:
                            m.quad(mesh.add(la,(0,-.038,0)),mesh.add(a,(0,-.038,0)),a,la,'97472E')
                    last=a,d
        # Segmental barge caps.
        for x in (-3.439,3.439):
            link((x,eave+.02,z0),(x,ridge+.033,z1),.067,'A55035',8)
        link((-3.48,eave-.043,z0),(3.48,eave-.043,z0),.048,'71412F',8)
    for i in range(19):
        link((-3.493+i*.364,ridge+.032,-.125),(-3.12+i*.364,ridge+.032,-.125),.09,rand.choice(terra),8)
    chimney(-2.157,-.44)
    # Front dormer and double timber fascia.
    apex=5.368
    for s in both:
        a=(0,apex,2.33); d=(1.199*s,3.914,2.33)
        m.face([a,d,(d[0],d[1],-.07),(0,apex,-.07)],(0,4.22,1),'A24C34')
        link(a,d,.069,'8E432D',8)
        link((0,apex-.096,2.356),(1.145*s,3.866,2.356),.052,putty,6)
        for i in range(5):
            p=i/5; q=(i+1)/5
            link((1.199*s*p,apex-1.454*p,2.33),(1.199*s*q,apex-1.454*q,2.33),.079,rand.choice(terra),7)
    m.tri((-1.189,3.902,2.303),(1.189,3.902,2.303),(0,apex,2.303),chalk)
    link((0,apex,-.07),(0,apex,2.37),.065,'BE5837',8)

def chimney(x,z):
    b(x,5.209,z,.586,1.259,.592,'976149')
    for j in range(7):
        y=4.829+.131*j
        for s in both:
            b(x+s*.149,y,z,.287,.122,.608,rand.choice(terra))
    b(x,5.725,z,.655,.076,.661,'883E2D')
    b(x,5.816,z,.747,.118,.745,putty,.018)
    for a in both:
        c(x+.145*a,5.979,z,.122,.219,'9F4E35',10,.109)
        c(x+.145*a,6.081,z,.132,.076,'B35F3C',10)
        c(x+.145*a,6.121,z,.096,.006,dark)

def letters():
    """Raised Roman capitals, with optical overshoot on the C."""
    # Each stroke is a convex cut from the same sheet of ivory enamel.
    def stroke(points):
        p=[(x+t*.558,3.455+u*.558,2.171) for t,u in points]
        if mesh.cross(mesh.sub(p[1],p[0]),mesh.sub(p[2],p[0]))[2]<0:
            p.reverse()
        m.poly(p,ivory)
        for a,d in zip(p,p[1:]+p[:1]):
            m.quad(mesh.add(a,(0,0,-.08)),mesh.add(d,(0,0,-.08)),d,a,gilt)
    def serif(a,d,v=.5):
        k=1 if v>0 else -1
        stroke([(a-.099,v),(d+.099,v),(d+.099,v-.038*k),(d,v-.069*k),(a,v-.069*k),(a-.099,v-.038*k)])
    x=-1.081
    def arc(j):
        t=radians(44+272*j/30)
        return (.454*cos(t),.519*sin(t)),(.01+.302*cos(t),.457*sin(t))
    for j in range(30):
        a,d=arc(j)
        e,f=arc(j+1)
        stroke([a,e,f,d])
    for s in both:
        stroke([(.178,.369*s),(.324,.452*s),(.329,.192*s),(.291,.192*s)])
    x=-.372
    stroke([(-.424,-.482),(-.346,-.482),(.029,.516),(-.018,.516)])
    stroke([(.256,-.482),(.421,-.482),(.039,.516),(-.028,.483)])
    stroke([(-.284,-.178),(.227,-.178),(.217,-.108),(-.252,-.108)])
    serif(-.414,-.351,-.5)
    serif(.265,.412,-.5)
    for i,x in enumerate((.38,1.072)):
        stroke([(-.323,-.46),(-.176,-.46),(-.176,.455),(-.323,.455)])
        stroke([(-.416,.5),(.351,.5),(.351,.426),(-.298,.426),(-.416,.466)])
        stroke([(.351,.466),(.376,.249),(.332,.249),(.244,.426),(.244,.466)])
        stroke([(-.2,.071),(.169,.071),(.169,.003),(-.2,.003)])
        stroke([(.107,.062),(.156,.196),(.198,.196),(.198,-.122),(.156,-.122),(.107,.01)])
        if i==0:
            serif(-.323,-.128,-.5)
        else:
            stroke([(-.416,-.5),(.38,-.5),(.38,-.426),(-.298,-.426),(-.416,-.466)])
            stroke([(.368,-.462),(.423,-.239),(.375,-.239),(.24,-.426),(.24,-.462)])

def shop_sign():
    b(0,3.432,2.011,6.538,.878,.181,pine,.011)
    b(0,3.424,2.101,6.221,.76,.024,'224740')
    for y in [3.064,3.786]:
        b(0,y,2.125,6.148,.016,.026,gilt)
    for y,h,z,d,col in [(2.937,.142,2.046,.279,soot),(3.003,.061,2.079,.315,sage),
                        (3.843,.058,2.126,.233,sage),(3.9,.066,2.125,.323,soot)]:
        b(0,y,z,6.644,h,d,col)
    for s in both:
        b(s*3.071,3.425,2.125,.017,.736,.026,gilt)
        for y in (3.13,3.726):
            oval(s*3.002,y,2.133,.027,.027,gold,n=8)
        # Hand-cut brass laurel leaves.
        panel(s*2.035,3.425,2.143,1.324,.017,gilt)
        for k in range(3):
            for j in both:
                oval((1.469+k*.139)*s,3.425+.066*j,2.148,.107,.025,gold,.548*j*s,10)
        for j in both:
            oval(s*2.77,3.425+j*.013,2.148,.107,.038,gold,.348*j*s,10)
    letters()
    # Terraced medallion, ivory cup with a gilt rim, and two curls of steam.
    y=4.522
    for z,r,d,col in [(2.352,.658,.137,dark),(2.434,.622,.058,gilt),
                      (2.472,.586,.035,'1F443D')]:
        disk(0,y,z,r,d,col)
    oval(0,y,2.491,.538,.538,gold,n=48)
    oval(0,y,2.494,.527,.527,pine,n=48)
    oval(.253,y-.031,2.502,.164,.133,ivory,.41)
    oval(.259,y-.031,2.505,.105,.086,pine,.41)
    oval(-.021,y-.241,2.516,.341,.047,gold)
    oval(-.021,y-.222,2.518,.301,.032,ivory)
    m.poly([(x,y+u,2.523) for x,u in [(-.319,.064),(-.286,-.056),(-.229,-.146),(-.147,-.203),
        (.088,-.203),(.18,-.145),(.231,-.048),(.259,.064)]],ivory)
    oval(-.03,y+.064,2.526,.289,.056,ivory,n=26)
    oval(-.03,y+.064,2.528,.253,.038,'8C4827',n=26)
    oval(-.027,y+.064,2.529,.122,.026,gold,n=20)
    for i in (-1,0,1):
        for j in range(10):
            def plume(t,a):
                x=-.04+i*.116-.029*sin(t*2*pi)+a*.024*sin(.01+3.12*t)
                return (x,y+.142+t*(.286-abs(i)*.074),2.513)
            t=j*.1
            m.quad(plume(t,-1),plume(t,1),plume(t+.1,1),plume(t+.1,-1),ivory)

def awning():
    # Stretched fabric, rolled scallops and a stitched cream selvedge.
    n=19
    step=6.532/n
    for i in range(n):
        col='789782' if i%2==0 else 'F7E8C5'
        x=-3.266+step*i
        path=[(2.952,2.038),(2.699,2.435),(2.545,2.751),(2.499,2.78)]
        for (y,z),(v,w) in zip(path,path[1:]):
            quad=[(x,v,w),(x+step,v,w),(x+step,y,z),(x,y,z)]
            m.poly(quad,col)
            m.poly(quad[::-1],'516A56' if i%2==0 else putty)
        for j in range(8):
            def pt(k,d):
                return (x+step*k/8,2.385-.059*sin(pi*k/8)+d,2.781)
            a,d=pt(j,0),pt(j+1,0)
            p,q=pt(j,.014),pt(j+1,.014)
            m.quad(a,d,q,p,'DDBD7B')
            for quad in ([p,q,(q[0],2.5,q[2]),(p[0],2.5,p[2])],):
                m.poly(quad,col)
                m.poly(quad[::-1],col)
    for x in (-3.194,-.736,.736,3.194):
        link((x,2.883,2.068),(x,2.477,2.726),.02,iron)
        link((x,2.369,2.035),(x,2.477,2.726),.018,iron)
    link((-3.266,2.474,2.731),(3.266,2.474,2.731),.024,dark)

def lamp(x):
    b(x,1.988,2.073,.133,.248,.079,iron,.012)
    link((x,2.064,2.091),(x,2.182,2.282),.022,iron)
    c(x,2.177,2.29,.032,.113,iron)
    c(x,2.126,2.29,.147,.119,iron,8,.044)
    c(x,2.054,2.29,.152,.025,gilt,8)
    c(x,1.927,2.29,.079,.232,glow,8,.112)
    c(x,1.784,2.29,.042,.063,iron,8,.112)
    c(x,1.737,2.29,.036,.045,gilt,8)
    for i in range(4):
        a=pi/4+i*pi*.5
        link((x+.117*cos(a),2.045,2.29+.117*sin(a)),
             (x+.085*cos(a),1.813,2.29+.085*sin(a)),.012,iron,4)

def flower_box(x):
    # Soil 1.61 x .34 at y=.615. Foliage is a separate asset.
    b(x,.504,2.235,1.643,.222,.377,'A15B3F',.017)
    b(x,.614,2.235,1.61,.01,.34,'55392C')
    for s in both:
        b(x,.611,2.235+s*.19,1.70,.063,.04,'BC7853',.006)
        b(x+.83*s,.611,2.235,.04,.063,.34,'BC7853')
        b(x+.583*s,.385,2.24,.053,.029,.409,iron)
        b(x+.583*s,.493,2.435,.053,.219,.025,iron)
        disk(x+.583*s,.534,2.45,.012,.01,gilt,6)
        link((x+.583*s,.227,1.996),(x+.583*s,.381,2.341),.022,iron,4)
    b(x,.569,2.427,1.656,.025,.02,'824734')
    b(x,.409,2.417,1.624,.032,.028,'C8865E')

def door():
    for s in both:
        b(s*.668,1.44,1.934,.097,2.54,.196,dark)
        b(s*.661,1.451,2.022,.084,2.531,.041,pine)
    b(0,1.427,1.868,1.286,2.51,.136,'71412A')
    b(0,1.617,1.948,1.013,1.267,.029,dark)
    b(0,1.614,1.965,.954,1.192,.016,'46605B')
    # Recessed walnut stiles, two fielded panels and kick plate.
    for s in both:
        x=s*.273
        b(x,.581,1.941,.469,.612,.027,dark)
        b(x,.581,1.948,.423,.557,.029,oak,.011)
        b(x,.581,1.96,.37,.499,.021,nut,.009)
        b(s*.533,1.615,1.969,.061,1.334,.044,oak)
        b(s*.179,2.112,1.984,.036,.26,.035,nut)
        link((0,1.932,2.016),(s*.151,1.725,2.024),.006,gilt,4)
    for y in (.961,2.273):
        b(0,y,1.966,1.129,.056,.054,oak)
    b(0,1.997,1.994,1.004,.046,.044,oak)
    b(0,.227,1.943,1.101,.071,.02,gilt)
    b(.554,1.166,1.991,.073,.326,.038,gilt)
    link((.554,1.051,2.057),(.554,1.288,2.057),.019,gold,8)
    for y in (1.049,1.289):
        disk(.554,y,2.041,.026,.068,gold,8)
    b(0,1.655,2.021,.477,.19,.045,gilt,.012)
    panel(0,1.655,2.045,.451,.164,pine)
    # Small hand-drawn OPEN hanging sign.
    oval(-.156,1.655,2.048,.042,.055,ivory,n=14)
    oval(-.156,1.655,2.049,.028,.04,pine,n=14)
    for x in (-.084,.019,.116,.186):
        panel(x,1.655,2.048,.013,.106,ivory)
    oval(-.06,1.676,2.047,.04,.032,ivory,n=14)
    oval(-.06,1.676,2.049,.025,.019,pine,n=14)
    for j in (-1,0,1):
        panel(.048,1.655+j*.046,2.049,.06,.013,ivory)
    m.quad((.109,1.708,2.048),(.179,1.602,2.048),(.191,1.602,2.048),(.121,1.708,2.048),ivory)

def display(x):
    # Substantial timber reveals and delicate inner putty line.
    for s in both:
        b(x+s*.936,1.591,1.911,.132,1.989,.204,pine,.008)
        b(x+s*.876,1.586,2.005,.032,1.854,.05,sage)
        b(x+s*.335,2.301,1.921,.046,.56,.095,sage)
    for y in (.648,2.568):
        b(x,y,1.943,2.03,.118,.19,pine)
    b(x,.661,2.002,2.105,.054,.214,sage,.008)
    b(x,2.061,1.936,1.775,.066,.114,pine)
    b(x,2.039,1.996,1.775,.017,.016,edge)
    b(x,.686,2.019,1.869,.019,.04,gilt)
    # Copper shades and glowing opal diffusers.
    for j in (-1,1):
        l=x+j*.506
        v=1.909+j*.065
        c(l,v+.46,1.382,.01,.855,iron,5)
        c(l,v+.183,1.382,.043,.125,gilt,8)
        c(l,v+.066,1.382,.166,.152,'B36536',12,.052)
        c(l,v-.01,1.382,.165,.025,gold,12)
        c(l,v-.035,1.382,.087,.054,glow,10,.124)
    b(x,.839,1.143,1.956,.463,1.109,nut)
    b(x,.862,1.706,1.956,.356,.024,'764028')
    for k in range(14):
        b(x+(k-6.5)*.135,.862,1.724,.113,.359,.033,rand.choice([oak,'B2774C','A76B3E']))
    b(x,1.069,1.169,1.942,.072,1.215,putty,.013)
    b(x,1.035,1.764,1.949,.016,.022,gilt)
    # Shaded shelves of coffee canisters on the far wall.
    b(x,1.692,.405,1.845,.95,.055,'633F2B')
    for j in range(2):
        y=1.363+j*.397
        b(x,y,.546,1.737,.047,.34,oak)
        b(x,y-.026,.567,1.733,.022,.237,glow)
        for k in range(7):
            p=x+(k-3)*.222
            h=rand.uniform(.17,.254)
            col=rand.choice([ivory,'A14D30','607059','D49254'])
            c(p,y+.02+h*.5,.552,.075,h,col,7)
            c(p,y+.028+h,.552,.079,.036,gilt,7)
            panel(p,y+h*.58,.633,.085,.064,chalk)
    # Tiered ceramic cake stands and assorted breakfast pastries.
    for k in range(3):
        u=x+(k-1)*.535
        h=1.193+.124*((k+(1 if x<0 else 0))%2)
        c(u,1.121,1.488,.131,.024,ivory,10)
        c(u,(1.117+h)*.5,1.488,.055,h-1.10,ivory,8,.034)
        c(u,h,1.488,.182,.043,ivory,12,.231)
        if x<0:
            for j in range(3):
                m.ball((u+(j-1)*.101,h+.072+.042*(j%2),1.482),(.069,.074,.143),
                       rand.choice(['E39542','F6AD59','C67932']),8,4,rot=(0,19,0))
        else:
            c(u,h+.083,1.488,.179,.116,['C37243',dark,'D59447'][k],12)
            c(u,h+.149,1.488,.184,.028,ivory,12)
            for j in range(5):
                t=2*pi*j/5
                c(u+.104*cos(t),h+.184,1.488+.104*sin(t),.035,.061,'AD3832',6,.015)
        b(u,1.151,1.743,.159,.081,.012,ivory,r=(-12,0,0))
        panel(u,1.164,1.755,.112,.01,nut)
        panel(u,1.139,1.761,.065,.009,nut)

def build():
    shell()
    roof()
    shop_sign()
    awning()
    door()
    for s in both:
        lamp(s*3.025)
        flower_box(s*1.86)
        display(s*1.86)
    print('shop',m.save('shop'),'triangles')

if __name__=='__main__':
    build()
