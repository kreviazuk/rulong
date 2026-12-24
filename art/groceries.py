"""Maple Bay supermarket stock and cart. Run python3 -B art/groceries.py.

All meshes rest on the XZ plane. The front of a label and the cart's
direction of travel are +Z. The cart basket floor is at (0, .43, .09).
"""
from math import sin, cos, tau, radians
from mesh import Model, add, sub, mid, transform
from houses import PaintedType

CREAM, WHITE, SKY, BLUE, INK = 'fff2c9', 'fffcf1', '7edbed', '2777bb', '203953'
TEAL, RED, GREEN, LIME, BARK = '007d70', 'ee473c', '35864d', '95cf40', '67382b'
YELLOW, GOLD, PEACH, PURPLE = 'ffe651', 'ffb229', 'ff9851', '8052ae'


def label(m, text, y, z, size, color):
    Model.text(PaintedType(m), text, (0,y,z), size, color, depth=.002)


def profile(m, rows, sides=12, origin=(0,0,0), rot=(0,0,0), depth=1):
    """Rows give height, radius and colour up to the next row."""
    t=transform(origin,rot)
    for j,(y,r,color) in enumerate(rows):
        ring=[t((r*cos(i*tau/sides),y,-r*depth*sin(i*tau/sides))) for i in range(sides)]
        if j==0:
            m.poly(ring[::-1],color)
        else:
            for i in range(sides):
                m.quad(prev[i-1],prev[i],ring[i],ring[i-1],rows[j-1][2])
        prev=ring
    m.poly(ring,rows[-1][2])


def disk(m, x,y,z,r,c,angle=90):
    m.cyl((x,y,z),r,.006,c,12,rot=(angle,0,0))


def stalk(m, y):
    m.beam((-.008,y-.05,0),(.038,y+.071,-.015),.016,BARK,7)
    m.ball((-.057,y+.044,-.005),(.087,.027,.047),GREEN,7,4,rot=(12,0,-19))
    m.ball((-.074,y+.058,.002),(.073,.016,.041),LIME,7,4,rot=(16,0,-19))


def milk(m):
    # Gabled dairy carton with a screw top and a blue droplet medallion.
    m.box((0,.235,0),(.36,.47,.32),WHITE,bevel=.008)
    for y,h,c in [(.048,.077,BLUE),(.107,.031,SKY),(.212,.138,BLUE),(.443,.034,SKY)]:
        m.box((0,y,0),(.364,h,.324),c,bevel=.005)
    for s in [-1,1]:
        pts=[(-.18,.46,s*.16),(.18,.46,s*.16),(.18,.602,0),(-.18,.602,0)]
        m.face(pts,(0,.51,0),BLUE)
        m.face([(s*.18,.46,-.16),(s*.18,.46,.16),(s*.18,.602,0)],(0,.50,0),SKY)
    m.box((0,.626,0),(.36,.058,.022),WHITE)
    m.box((0,.647,0),(.362,.017,.024),BLUE)
    m.cyl((.079,.55,.095),.066,.038,WHITE,10,rot=(42,0,0))
    m.cyl((.079,.57,.112),.061,.032,'ff6243',10,rot=(42,0,0))
    label(m,'MILK',.21,.164,.089,WHITE)
    disk(m,0,.338,.162,.047,SKY)
    m.tri((-.043,.35,.166),(.043,.35,.166),(0,.417,.166),SKY)
    m.ball((-.022,.331,.165),(.008,.018,.006),WHITE,7,4,rot=(0,0,18))


def eggs(m):
    # Six separate eggs above a moulded two-row carton, with raised lid.
    m.box((0,.074,0),(.64,.134,.433),'b98850',bevel=.052)
    m.box((0,.138,0),(.664,.043,.452),'e4c899',bevel=.018)
    m.box((0,.313,-.225),(.641,.373,.059),'dfb77a',rot=(-12,0,0),bevel=.026)
    m.box((0,.31,-.2),(.587,.311,.029),CREAM,rot=(-12,0,0),bevel=.012)
    for r in range(2):
        for k in range(3):
            x,z=(k-1)*.202,(r-.5)*.204
            m.cyl((x,.073,z),.076,.146,'d8a96f',8,top=.11)
            shell=[WHITE,'ffd7a6','fff1d3'][(r+2*k)%3]
            profile(m,[(-.131,.028,shell),(-.085,.082,shell),(-.025,.094,shell),
                       (.067,.076,shell),(.11,.051,shell),(.132,.019,shell)],
                    8,(x,.216,z))
    m.box((0,.079,.217),(.343,.132,.032),TEAL,bevel=.014)
    label(m,'EGGS',.078,.235,.078,WHITE)


def bread(m):
    # Loaf cross-section. Three diagonal cuts expose the crumb between peaks.
    arc=[(.267+.152*sin(k*tau/20),.187*cos(k*tau/20)) for k in range(11)]
    outline=[(.005,.135),(.043,.176),(.19,.176)]+arc+[(.19,-.176),(.043,-.176),(.005,-.135)]
    center=(0,.19,0)
    def section(x,scale=1,shear=0,cut=0):
        return [(x+shear*z,.19+scale*(y-.19)-cut*max(0,(y-.267)/.152),
                 z*scale) for y,z in outline]
    rows=[(-.334,.93,0,0),(-.298,1,0,0)]
    for x in (-.157,0,.157):
        for offset,cut in [(-.042,0),(-.022,.014),(0,.039),(.022,.014),(.042,0)]:
            rows.append((x+offset,1,.305,cut))
    rows += [(.298,1,0,0),(.334,.93,0,0)]
    rings=[section(*row) for row in rows]
    for i,(a,b) in enumerate(zip(rings,rings[1:])):
        cut=rows[i][3]+rows[i+1][3]
        for j in range(len(a)):
            color='e78729'
            if j in [0,1,len(a)-1]:color='aa4b1c'
            elif j in [2,len(a)-2]:color='cd641e'
            elif j in [3,len(a)-3]:color='b95416'
            elif cut>.04 and 5<=j<=12:color='ffe5a4'
            elif 6<=j<=11:color='f6a23d'
            m.face([a[j-1],a[j],b[j],b[j-1]],center,color)
    for s,ring in [(-1,rings[0]),(1,rings[-1])]:
        m.face(ring,center,'c46328')
        m.face(section(s*.335,.785),center,'ffe6a7')


def cheese(m):
    # A triangular wedge, a wax rim and offset dark/light edges on the holes.
    def slice_at(y,h,c):
        low=[(-.308,y,.217),(.306,y,.217),(.306,y,-.143),(.209,y,-.204)]
        high=[add(p,(0,h,0)) for p in low]
        center=mid(low+high)
        m.face(low,center,c)
        m.face(high,center,c)
        for i in range(4):
            m.face([low[i-1],low[i],high[i],high[i-1]],center,c)
    slice_at(0,.047,'d34f2e')
    slice_at(.047,.286,'ffb826')
    slice_at(.333,.026,'ffe263')
    for x,y,r in [(-.205,.21,.05),(-.064,.124,.036),(.061,.228,.059),(.193,.145,.034)]:
        disk(m,x,y,.219,r,'db741c')
        disk(m,x,y-.006,.222,r*.81,'f58c0b')
    for x,z,r in [(-.094,.135,.036),(.123,.011,.064),(.217,.133,.041),(.22,-.122,.03)]:
        disk(m,x,.36,z,r,'e98212',0)


def butter(m):
    # Folded yellow and navy wrapping pulled back at the right end.
    m.box((0,.137,0),(.65,.274,.341),CREAM,bevel=.025)
    m.box((0,.15,0),(.66,.251,.35),YELLOW,bevel=.023)
    m.box((0,.15,0),(.661,.118,.354),'24568f')
    m.box((0,.261,0),(.647,.025,.351),WHITE)
    label(m,'BUTTER',.15,.179,.099,WHITE)
    m.box((0,.287,0),(.633,.038,.334),GOLD,bevel=.014)
    m.box((-.107,.311,0),(.374,.019,.34),YELLOW,bevel=.008)
    m.box((.188,.327,0),(.19,.066,.28),'ffef90',bevel=.014)
    m.box((.027,.356,0),(.137,.012,.335),WHITE,rot=(0,0,33))
    for x in [-.19,-.145]:
        m.box((x,.322,0),(.023,.006,.316),'2360a1')


def yogurt(m):
    profile(m,[(0,.164,'ded3e2'),(.023,.176,WHITE),(.079,.18,'c58bda'),(.104,.184,PURPLE),
               (.338,.215,'e988af'),(.359,.218,WHITE),(.424,.226,WHITE)])
    m.cyl((0,.433,0),.25,.039,'bd3a74',14)
    m.cyl((0,.451,0),.235,.012,'fd8caa',14)
    m.box((.203,.442,.123),(.117,.019,.072),'fd8caa',rot=(0,-31,0),bevel=.006)
    m.box((0,.22,.191),(.325,.117,.03),PURPLE,bevel=.012)
    label(m,'YOGURT',.22,.208,.061,WHITE)
    for x,z,c in [(-.065,0,'834a9c'),(.067,.034,'ee3766'),(.022,-.076,'a93c81')]:
        m.ball((x,.464,z),(.064,.026,.062),c,8,4)
    m.ball((.107,.473,-.079),(.082,.016,.036),GREEN,8,4,rot=(0,31,0))


def apple(m):
    profile(m,[(0,.109,'c52625'),(.055,.181,'e73724'),(.205,.242,'e32621'),
               (.344,.239,'ed3229'),(.419,.204,'fc4a2e'),(.461,.115,'c12725'),
               (.421,.034,'9e2621')])
    stalk(m,.451)
    m.ball((-.125,.337,.205),(.027,.047,.012),'ff9f77',8,4,rot=(-5,-28,-18))


def orange(m):
    profile(m,[(0,.084,'db620e'),(.048,.171,'ec7812'),(.147,.239,'ff8e0b'),
               (.244,.252,'ff960d'),(.344,.229,'ff9c0a'),(.43,.172,'ffad17'),
               (.473,.062,'eb7b0a')])
    stalk(m,.477)
    for x,y,z in [(-.084,.348,.212),(-.123,.314,.2),(-.054,.302,.231),(.13,.36,.176)]:
        m.ball((x,y,z),.01,'ffcf46',5,3)


def banana(m):
    # Three curved fruits share the thick stalk at the top left.
    for j in range(3):
        path=[(-.255,.426,-.02),(-.207,.224,j*.05-.092),(-.097,.11,j*.114-.114),
              (.079,.096,j*.126-.126),(.225,.163,j*.116-.116),(.304,.269,j*.096-.096)]
        radii=[.022,.056,.075,.068,.043,.015]
        for i,((x,y,z),r) in enumerate(zip(path,radii)):
            a,b=path[max(0,i-1)],path[min(i+1,len(path)-1)]
            dx,dy,_=sub(b,a)
            l=(dx*dx+dy*dy)**.5
            ring=[(x+dy*r*cos(k*tau/7)/l,y-dx*r*cos(k*tau/7)/l,z-r*.86*sin(k*tau/7)) for k in range(7)]
            if i:
                center=mid([path[i-1],path[i]])
                for n in range(7):
                    c=['ffd224','ffea40','ffc915'][j] if n!=5 else 'e89d2b'
                    m.face([prev[n-1],prev[n],ring[n],ring[n-1]],center,c)
            prev=ring
        m.ball(path[-1],.021,BARK,6,3)
    m.beam((-.245,.363,-.02),(-.28,.488,-.02),.043,'7c9842',7)
    m.beam((-.278,.478,-.02),(-.29,.51,-.02),.043,BARK,7)


def tomato(m):
    profile(m,[(0,.103,'c12821'),(.049,.204,'e7261b'),(.142,.258,'ee3120'),
               (.243,.262,'ee3621'),(.324,.214,'f54024'),(.357,.121,'db2416'),(.341,.052,RED)])
    m.beam((0,.332,0),(.021,.453,.012),.023,GREEN,6)
    for i in range(6):
        a=tau*i/6
        m.ball((.097*cos(a),.366,-.097*sin(a)),(.109,.019,.042),
               GREEN if i%2 else '68af30',6,4,rot=(0,60*i,0))


def potato(m):
    m.ball((0,.179,0),(.301,.186,.202),'cc8846',11,6,rot=(0,-9,4))
    m.ball((-.057,.227,-.018),(.239,.148,.173),'d4944c',10,5,rot=(0,-9,0))
    for x,y,z,r in [(-.18,.194,.142,.015),(.089,.125,.19,.016),(-.05,.316,.116,.018),
                    (.129,.338,.027,.012),(-.214,.273,.051,.021),(.205,.224,.146,.012)]:
        m.ball((x,y,z),(r,.88*r,r),'966035',6,4)


def carrot(m):
    t=transform((0,0,0),(0,0,-41))
    profile(m,[(0,.015,'ec5b0a'),(.19,.064,'ff7011'),(.43,.112,'f96b09'),
               (.547,.109,'ff8b21'),(.597,.081,'df590a')],9,rot=(0,0,-41))
    for j in range(5):
        m.beam(t((0,.566,0)),t(((j-2)*.057,.748-abs(j-2)*.038,(j%2)*.079)),.022,'4a9733',5)
        m.ball(t(((j-2)*.073,.777-abs(j-2)*.039,(j%2)*.094)),(.045,.112,.033),
               [GREEN,LIME,'61b934'][j%3],6,4,rot=(0,0,-41-(j-2)*19))
    for y,w,z in [(.203,.05,.067),(.341,.087,.089),(.444,.06,.107),(.513,.084,.105)]:
        m.box(t((-.016,y,z)),(w,.014,.012),'e75b09',rot=(0,0,-42))


def tray(m, color):
    m.box((0,.045,0),(.639,.09,.414),color,bevel=.04)
    m.box((0,.076,0),(.676,.047,.45),WHITE,bevel=.022)
    m.box((0,.101,0),(.603,.007,.375),'ece3d6')
    m.box((-.21,.068,.223),(.163,.065,.018),color)
    for i in range(3):
        m.box((-.257+i*.043,.067,.234),(.013,.039,.004),WHITE)


def chicken(m):
    tray(m,'cd4340')
    for j,s in enumerate([-1,1]):
        z=s*.094
        profile(m,[(0,.042,'dc7060'),(.069,.116,'f58871'),(.145,.136,'ff9c88'),
                   (.226,.116,'e88469'),(.34,.066,'ef9a84'),(.374,.053,'ee7d66')],
                9,(-.27*s,.194,z),rot=(0,0,-90*s),depth=.74)
        m.ball((s*-.132,.283,z),(.108,.051,.074),'ffc3a2',8,4)
        m.beam((.078*s,.197,z),(.245*s,.197,z),.036,CREAM,7)
        for k in (-1,1):
            m.ball((.242*s,.197,z+.029*k),(.045,.051,.041),WHITE,7,4)


def fish(m):
    tray(m,BLUE)
    # Tail, belly, dorsal fin and cheeks of a fresh blue bream.
    for y in [.13,.306]:
        m.ball((.228,y,.012),(.109,.046,.038),'4588a2',7,4,rot=(0,0,34 if y>.2 else -34))
    m.ball((-.037,.213,0),(.25,.124,.124),'67bcce',12,6)
    m.ball((-.046,.254,0),(.224,.095,.11),'386e9e',10,6)
    m.ball((-.061,.168,.019),(.209,.078,.119),'ffe7af',10,6)
    m.ball((.008,.347,0),(.105,.043,.021),'4385a1',7,4,rot=(0,0,11))
    for s in (-1,1):
        m.ball((-.189,.239,s*.074),(.054,.053,.033),WHITE,8,4)
        m.ball((-.195,.241,s*.103),.027,INK,8,4)
        m.ball((.001,.21,s*.126),(.064,.036,.019),BLUE,8,4,rot=(0,0,-13))
        for i in range(3):
            m.ball((-.07+i*.074,.266,s*.098),(.013,.029,.012),'abefed',5,4,rot=(0,0,14))


def rice(m):
    # Gusseted, pinched paper bag with folded top seam and rice-bowl crest.
    rings=[]
    for y,w,d in [(0,.19,.105),(.084,.252,.144),(.416,.239,.139),(.574,.215,.038),(.608,.214,.018)]:
        ring=[(-w+.048,y,d),(w-.048,y,d),(w,y,d*.48),(w,y,-d*.48),(w-.048,y,-d),
              (-w+.048,y,-d),(-w,y,-d*.48),(-w,y,d*.48)]
        rings.append(ring)
    for i,c in enumerate([TEAL,CREAM,WHITE,TEAL]):
        for j in range(8):
            a,b=rings[i:i+2]
            m.face([a[j-1],a[j],b[j],b[j-1]],(0,.23,0),c)
    m.face(rings[0],(0,.23,0),TEAL)
    m.face(rings[-1],(0,.23,0),TEAL)
    m.box((0,.6,0),(.445,.042,.043),TEAL,bevel=.009)
    m.box((0,.173,.144),(.374,.143,.023),TEAL,bevel=.009)
    label(m,'RICE',.171,.158,.091,WHITE)
    m.ball((0,.381,.135),(.132,.077,.024),'d78e3e',10,5)
    for x in [-.062,0,.062]:
        m.ball((x,.384,.151),(.061,.062,.022),WHITE,9,4)
    m.cyl((0,.326,.133),.068,.09,RED,10,top=.139)
    m.box((0,.366,.252),(.172,.017,.035),GOLD)


def pasta(m):
    m.box((0,.341,0),(.398,.682,.235),'124079',bevel=.014)
    m.box((0,.437,.117),(.314,.304,.011),'62371e')
    for i in range(12):
        h=.245+.025*((i*19)%7)/6
        m.cyl((-.137+i*.025,.307+h*.5,.123),.012,h,GOLD if i%2 else YELLOW,6)
    m.box((0,.188,.118),(.408,.145,.031),'d1392f',bevel=.014)
    label(m,'PASTA',.187,.135,.081,WHITE)
    for y in [.058,.634]:
        m.box((0,y,0),(.403,.031,.24),GOLD,bevel=.005)


def juice(m):
    profile(m,[(0,.146,'e16b16'),(.036,.177,'ff931a'),(.137,.175,'419852'),
               (.163,.178,CREAM),(.41,.178,'419852'),(.435,.176,'ffa621'),
               (.492,.165,'ffbc3f'),(.564,.094,'ffa31c'),(.597,.095,'e57b10')])
    m.cyl((0,.621,0),.112,.073,TEAL,12)
    m.cyl((0,.647,0),.115,.023,LIME,12)
    m.box((0,.338,.163),(.288,.093,.04),GREEN,bevel=.012)
    label(m,'JUICE',.338,.185,.063,WHITE)
    disk(m,0,.234,.179,.053,'fe9010')
    m.ball((.052,.268,.179),(.045,.015,.009),LIME,7,4,rot=(0,0,27))


def water(m):
    profile(m,[(0,.128,BLUE),(.028,.155,'57bddf'),(.067,.154,'a0f5ff'),(.084,.137,'65c4eb'),
               (.122,.152,SKY),(.16,.152,'65c4eb'),(.183,.133,SKY),(.213,.149,BLUE),
               (.343,.15,'408dd6'),(.382,.152,SKY),(.405,.136,'6ccedd'),(.444,.149,'8be6fa'),
               (.478,.15,'63c9ec'),(.525,.133,'9feaff'),(.57,.081,SKY),(.613,.078,SKY)])
    m.cyl((0,.629,0),.097,.083,'18529b',12)
    m.cyl((0,.6,0),.102,.017,WHITE,12)
    m.box((0,.277,.146),(.241,.096,.023),BLUE,bevel=.01)
    label(m,'WATER',.278,.16,.055,WHITE)
    m.ball((-.092,.463,.116),(.012,.046,.009),'edffff',6,4,rot=(0,-29,0))


def shopping_cart(m):
    # Four swivel casters, a lower luggage rack and leaning handle bars.
    steel,gray,ruby,verm='c2d9d8','6f8992','b82332','fe4531'
    for s in [-1,1]:
        for z in [-.318,.386]:
            x=.228*s
            m.cyl((x,.084,z),.084,.064,INK,12,rot=(0,0,90))
            m.cyl((x,.084,z),.047,.068,steel,10,rot=(0,0,90))
            m.cyl((x,.084,z),.024,.083,RED,8,rot=(0,0,90))
            m.cyl((x,.182,z+.026),.039,.077,gray,8)
            m.box((x,.193,z+.018),(.104,.035,.148),steel,bevel=.009)
        m.beam((s*.228,.206,-.368),(s*.228,.206,.438),.025,gray,7)
        m.beam((s*.228,.208,-.307),(s*.279,.889,-.489),.021,steel,7)
        m.beam((s*.228,.208,-.218),(s*.231,.423,.382),.021,steel,7)
        m.beam((s*.269,.748,-.452),(s*.266,.748,-.333),.024,ruby,6)
        m.cyl((s*.283,.889,-.495),.042,.068,ruby,8,rot=(0,0,90))
    for i in range(7):
        z=-.342+i*.125
        m.beam((-.228,.208,z),(.228,.208,z),.011,steel,5)
    m.beam((-.303,.889,-.495),(.303,.889,-.495),.034,verm,10)
    # Slightly tapered wire basket, visible through all four sides.
    m.box((0,.416,.09),(.572,.028,.801),ruby,bevel=.012)
    for i in range(10):
        x=(i-4.5)*.058
        m.box((x,.431,.09),(.019,.003,.766),'e2332d')
    for h,r,c in [(.423,.016,ruby),(.588,.012,RED),(.773,.013,ruby),(.799,.021,verm)]:
        f=(h-.423)/.376
        x,z=.276+.027*f,.391+.028*f
        for s in [-1,1]:
            m.beam((-x,h,.09+s*z),(x,h,.09+s*z),r,c,6)
            m.beam((s*x,h,.09-z),(s*x,h,.09+z),r,c,6)
    for s in [-1,1]:
        for j in range(-4,5):
            m.beam((.069*j,.419,.09+s*.391),(.076*j,.8,.09+s*.419),
                   .013 if abs(j)==4 else .008,RED,5)
        for j in range(-5,6):
            m.beam((s*.276,.419,.09+.065*j),(s*.303,.8,.09+.07*j),.008,RED,5)
    m.box((0,.646,.507),(.339,.169,.03),TEAL,bevel=.013)
    label(m,'FRESH',.648,.524,.067,WHITE)


GOODS=(milk, eggs, bread, cheese, butter, yogurt, apple, banana, orange, tomato,
       potato, carrot, chicken, fish, rice, pasta, juice, water)


def build(draw):
    m=Model()
    draw(m)
    # Clamp minor decorative overhangs, preserving the artist's proportions.
    bounds=[(min(row),max(row)) for row in zip(*m.verts)][:3]
    x,y,z=bounds
    offset=((x[0]+x[1])*.5,y[0],(z[0]+z[1])*.5)
    scale=min(1,.68/max(b-a for a,b in bounds))
    if draw is shopping_cart:
        offset=(0,0,0)
        scale=1
    m.verts=[tuple((v[i]-offset[i])*scale for i in range(3))+v[3:] for v in m.verts]
    return m


if __name__=='__main__':
    for part in (*GOODS,shopping_cart):
        name=('food_' if part in GOODS else '')+part.__name__
        print(name,build(part).save(name))
