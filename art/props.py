"""Hand props from the Maple Bay errands. Front +Z, ground Y=0."""
from math import sin, cos, tau, radians
from mesh import Model, transform
from groceries import CREAM, WHITE, SKY, BLUE, INK, TEAL, RED, GREEN, LIME, BARK, YELLOW, GOLD, PEACH, PURPLE, label, profile

SILVER='c7d9db'
IRON='658298'
ROSE='fc7996'
PINK='ffb4bd'


def roundel(m,x,y,z,r,c,thickness=.013,n=12):
    m.cyl((x,y,z),r,thickness,c,n,rot=(90,0,0))


def arc(m,center,r,thick,start,end,c,count=12,rot=0):
    t=transform(center,(0,0,rot))
    prev=None
    for i in range(count+1):
        a=radians(start+(end-start)*i/count)
        point=t((r*cos(a),r*sin(a),0))
        if prev:
            m.beam(prev,point,thick,c,5)
        prev=point


def cake(m):
    for i in range(16):
        a,b=i*tau/16,(i+1)*tau/16
        m.quad((.151*cos(a),0,-.151*sin(a)),(.151*cos(b),0,-.151*sin(b)),
               (.207*cos(b),.231,-.207*sin(b)),(.207*cos(a),.231,-.207*sin(a)),
               'ed9042' if i%2 else 'ffd175')
    m.cyl((0,.106,0),.15,.212,'bb6738',16,top=.188)
    m.cyl((0,.23,0),.213,.035,BARK,16)
    m.ball((0,.265,0),(.221,.073,.221),'c06d35',12,4)
    for i,(y,r,angle) in enumerate([(.319,.222,4),(.392,.176,-8),(.447,.119,11)]):
        m.ball((0,y,0),(r,.078,r),[ROSE,PINK,'ffd0cd'][i],12,6,(0,0,angle))
    m.ball((.032,.536,.015),.079,'d41931',10,6)
    m.ball((.006,.57,.082),(.012,.016,.009),WHITE,6,3)
    m.beam((.032,.587,.015),(.071,.675,0),.011,GREEN,6)
    m.ball((.034,.65,0),(.054,.016,.024),LIME,7,4,rot=(0,0,-14))


def slip(m):
    m.box((0,.34,0),(.392,.595,.023),WHITE,bevel=.01)
    for j in range(6):
        x=(j-2.5)*.065
        m.box((x,.051,0),(.046,.046,.018),WHITE,rot=(0,0,45))
    for s in [-1,1]:
        m.box((0,.563,s*.012),(.334,.09,.006),TEAL)
        for j in range(4):
            m.box((-.081,.461-j*.061,.012*s),(.142+.011*j,.021,.008),IRON)
            m.box((.12,.461-j*.061,.012*s),(.082,.021,.008),INK)
        m.box((0,.241,.012*s),(.329,.014,.008),RED)
        for i in range(-5,6):
            m.box((i*.027,.151,s*.012),(.011 if i%3 else .023,.081,.007),INK)
    label(m,'BAY',.562,.018,.066,WHITE)


def bag(m):
    m.box((0,.282,0),(.582,.451,.241),GOLD,bevel=.05)
    m.box((0,.287,.038),(.562,.422,.207),'ffd137',bevel=.04)
    for s in [-1,1]:
        m.cyl((s*.208,.061,0),.059,.092,INK,10,rot=(0,0,90))
        m.box((s*.163,.282,0),(.048,.464,.297),'914635',bevel=.012)
        m.box((s*.163,.31,.152),(.07,.078,.023),BARK,bevel=.011)
        m.box((s*.163,.316,.161),(.05,.043,.018),CREAM)
        m.box((s*.098,.552,0),(.042,.127,.052),INK)
    m.box((0,.606,0),(.237,.049,.061),INK,bevel=.019)
    m.beam((.1,.576,.021),(.082,.513,.159),.008,TEAL,5)
    m.beam((.082,.513,.159),(.068,.422,.157),.008,TEAL,5)
    m.box((.021,.392,.164),(.203,.111,.02),CREAM,rot=(0,0,-8),bevel=.009)
    label(m,'LILY',.393,.179,.044,BARK)
    roundel(m,-.031,.2,.144,.047,TEAL)
    roundel(m,-.031,.2,.152,.028,WHITE)


def book(m):
    m.box((0,.294,0),(.437,.562,.138),CREAM,bevel=.012)
    for s in [-1,1]:
        m.box((0,.296,s*.077),(.463,.591,.028),BLUE,bevel=.009)
        m.box((0,.296,s*.092),(.399,.52,.005),GOLD)
        m.box((0,.296,s*.096),(.369,.489,.006),'184990')
        m.box((-.18,.086 if s<0 else .497,0),(.122,.026,.194),GOLD)
    m.box((-.199,.296,0),(.078,.591,.186),'144070',bevel=.021)
    roundel(m,.016,.318,.101,.123,SKY)
    m.box((.016,.318,.11),(.32,.038,.019),YELLOW,rot=(0,0,27),bevel=.009)
    m.box((.098,.013,0),(.05,.118,.016),RED)
    for x,y in [(.124,.468),(-.108,.184),(-.082,.493),(.083,.185)]:
        m.box((x,y,.105),(.029,.029,.008),WHITE,rot=(0,0,45))


def pencil(m):
    profile(m,[(0,.064,'ed5a64'),(.082,.067,SILVER),(.126,.069,INK),(.148,.068,'16ad64'),
               (.644,.068,'fec685'),(.743,.023,INK),(.79,.004,INK)],8,rot=(0,0,33))


def wrench(m):
    t=transform((0,0,0),(0,0,-35))
    arc(m,t((0,.078,0)),.071,.036,0,360,IRON,10)
    m.box(t((0,.353,0)),(.112,.485,.069),SILVER,rot=(0,0,-35),bevel=.022)
    m.box(t((0,.338,.035)),(.061,.33,.007),IRON,rot=(0,0,-35))
    arc(m,t((0,.641,0)),.125,.049,146,394,SILVER,10,-35)
    for s in [-1,1]:
        m.box(t((s*.111,.719,0)),(.084,.129,.083),SILVER,rot=(0,0,-35),bevel=.014)
        m.box(t((s*.076,.743,0)),(.014,.074,.076),IRON,rot=(0,0,-35))


def keys(m):
    arc(m,(0,.525,0),.121,.018,0,360,SILVER,16)
    for s in [-1,1]:
        t=transform((s*.087,.357,s*.014),(0,0,23*s))
        m.box(t((0,-.218,0)),(.085,.294,.048),GOLD if s<0 else SILVER,
              rot=(0,0,23*s),bevel=.013)
        for y in [-.206,-.254,-.329]:
            m.box(t((s*.051,y,0)),(.058,.031,.04),GOLD if s<0 else SILVER,rot=(0,0,23*s))
        m.box(t((0,.012,0)),(.192,.221,.082),RED if s<0 else INK,rot=(0,0,23*s),bevel=.033)
        x,y,z=t((0,.062,.043))
        roundel(m,x,y,z,.023,SILVER)
        m.box(t((0,-.021,.046)),(.125,.042,.008),CREAM,rot=(0,0,23*s))


def flowers(m):
    m.cyl((0,.213,0),.074,.39,CREAM,10,top=.222)
    m.cyl((0,.285,0),.108,.215,'fab465',10,top=.239)
    m.cyl((0,.198,0),.159,.075,RED,10,top=.179)
    for s in [-1,1]:
        m.ball((s*.057,.207,.151),(.075,.04,.025),RED,7,4,rot=(0,0,s*22))
        m.ball((s*.181,.41,.018),(.059,.174,.043),GREEN,7,4,rot=(0,0,-s*29))
    m.ball((0,.204,.174),.035,'b12234',6,4)
    for x,y,z,c in [(-.111,.493,-.11,PURPLE),(.027,.566,-.043,ROSE),
                    (.169,.467,-.018,RED),(-.161,.429,.092,'f33342'),
                    (.059,.448,.117,'ffe040')]:
        for j in range(5):
            a=j*tau/5
            m.ball((x+.074*cos(a),y+.063*sin(a),z-.035*sin(a)),.064,c,6,4)
        m.ball((x,y+.017,z+.054),.048,'ffac18' if c!='ffe040' else BARK,7,4)


def parcel(m):
    m.box((0,.226,0),(.629,.452,.428),'c47c3f',bevel=.009)
    m.box((0,.438,0),(.638,.075,.439),'e9a75a',bevel=.011)
    for x in [-.131,.221]:
        m.box((x,.238,0),(.073,.484,.451),'f8ce88')
    m.box((0,.243,0),(.647,.486,.072),CREAM)
    m.box((.039,.238,.221),(.221,.189,.021),WHITE)
    for j in range(3):
        m.box((.011,.294-j*.04,.235),(.114+j*.011,.013,.009),IRON)
    m.box((.101,.184,.235),(.055,.047,.009),RED)


def teddy(m):
    fur,soft='bd6a35','eb9852'
    m.ball((0,.235,0),(.17,.189,.134),fur,10,6)
    m.ball((0,.221,.074),(.115,.141,.069),CREAM,8,5)
    for s in [-1,1]:
        m.ball((s*.133,.09,.095),(.094,.101,.119),soft,8,5)
        m.ball((s*.132,.087,.178),(.062,.065,.043),BARK,8,4)
        m.ball((s*.186,.26,.039),(.069,.137,.076),soft,8,5,rot=(0,0,34*s))
        m.ball((s*.152,.565,0),(.09,.087,.066),fur,8,5)
        m.ball((s*.162,.576,.039),(.053,.05,.038),PINK,8,4)
    m.ball((0,.466,0),(.208,.169,.161),soft,12,7)
    m.ball((0,.418,.133),(.105,.071,.064),CREAM,9,5)
    m.ball((0,.446,.191),(.039,.027,.021),BARK,7,4)
    for s in [-1,1]:
        m.ball((s*.081,.486,.15),.026,'39212c',8,4)
        m.ball((s*.081-.007,.495,.169),.009,WHITE,6,3)
        m.ball((s*.051,.324,.129),(.059,.033,.029),RED,7,4,rot=(0,0,s*24))
    m.ball((0,.328,.154),.029,'a31b34',8,4)


def camera(m):
    m.box((0,.206,0),(.591,.379,.218),INK,bevel=.028)
    m.box((0,.365,0),(.595,.081,.221),SILVER,bevel=.017)
    m.box((0,.057,0),(.587,.067,.22),SILVER,bevel=.016)
    m.box((-.237,.198,.083),(.124,.229,.101),BARK,bevel=.024)
    m.box((.035,.423,0),(.241,.118,.162),INK,bevel=.031)
    m.box((.035,.435,.076),(.121,.051,.023),SKY)
    m.cyl((-.185,.419,0),.054,.041,RED,8)
    m.box((.224,.362,.117),(.067,.036,.016),GOLD)
    for z,r,c in [(.145,.172,IRON),(.182,.151,INK),(.231,.145,SILVER),(.252,.124,INK),
                  (.264,.096,'194483'),(.273,.068,'155271')]:
        roundel(m,.039,.208,z,r,c,.072 if z<=.231 else .021,14)
    roundel(m,.004,.246,.29,.032,SKY)
    roundel(m,.076,.178,.29,.013,WHITE)


def umbrella(m):
    t=transform((0,0,0),(0,0,-23))
    arc(m,t((-.068,.067,0)),.068,.027,170,360,BARK,10,-23)
    m.beam(t((0,.065,0)),t((0,.269,0)),.024,BARK,7)
    m.beam(t((0,.501,0)),t((0,.727,0)),.016,INK,6)
    for i in range(10):
        a,b,d=tau*i/10,tau*(i+.5)/10,tau*(i+1)/10
        p=t((.115*cos(a),.215,.115*sin(a)))
        q=t((.152*cos(b),.172,.152*sin(b)))
        r=t((.115*cos(d),.215,.115*sin(d)))
        c=t((0,.689,0))
        mid=t((0,.334,0))
        m.face([p,q,c],mid,RED)
        m.face([q,r,c],mid,'ff856a')
        m.face([p,q,r],mid,'ab2a47')
        m.face([p,t((0,.215,0)),r],mid,'ab2a47')
    m.cyl(t((0,.363,0)),.12,.056,'812944',10,top=.103,rot=(0,0,-23))
    m.ball(t((0,.36,.113)),.019,GOLD,6,3)


PROPS=(cake,slip,bag,book,pencil,wrench,keys,flowers,parcel,teddy,camera,umbrella)


def build(draw):
    m=Model()
    draw(m)
    (a,b),(c,d),(e,f)=[(min(v),max(v)) for v in list(zip(*m.verts))[:3]]
    offset=((a+b)/2,c,(e+f)/2)
    factor=.65/max(b-a,d-c,f-e)
    m.verts=[tuple((v[i]-offset[i])*factor for i in range(3))+v[3:] for v in m.verts]
    return m


if __name__=='__main__':
    for draw in PROPS:
        name='prop_'+draw.__name__
        print(name,build(draw).save(name))
