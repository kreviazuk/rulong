"""Open-front interiors. The clear strip in front of the counters is for walking."""
from math import cos, sin, pi
from houses import (House, PaintedType, NAMES, tint, MILK, CREAM, WOOD, OAK, GOLD,
                    SUN, RED, ROSE, NAVY, INK, BLUE, SKY, PINE, TEAL, MINT, LEAF, LIME)
from mesh import Model

PAPER='FFFFEF'
HONEY='DC9250'
PEACH='FFBB8A'
RUBY='A63640'
CORAL='EE644E'
LAGOON='4FAEA8'
VIOLET='80568C'
IRON='6B8797'
COCOA='855048'
SAND='F5D28D'
GOODS=(CORAL,GOLD,MINT,BLUE,RUBY,LIME,HONEY,VIOLET,'FA8683')


class Interior(House):
    def __init__(self):
        super().__init__()
        self.front=-3.856

    def type(self,text,x,y,z,height,color):
        Model.text(PaintedType(self.m),text,(x,y,z),height,color,depth=.018)

    def patch(self,x,y,z,w,d,c):
        self.m.quad((x-w/2,y,z+d/2),(x+w/2,y,z+d/2),
                    (x+w/2,y,z-d/2),(x-w/2,y,z-d/2),c)

    def room(self,wall,wood,accent,floor,tile=None,cap=CREAM):
        self.b(0,-.179,0,11,.348,8,tint(wood,.78))
        self.b(0,-.06,0,11,.113,8,tint(floor,.773))
        # Tile grout and staggered plank joins are painted over a solid slab.
        if tile:
            for i in range(12):
                for j in range(9):
                    self.patch((i-5.5)*.915,.0,(j-4)*.888,.907,.879,(tile,floor)[(i+j)%2])
        else:
            for j in range(16):
                z=-3.75+.5*j
                for i in range(-2,4):
                    x=i*2.7-.371*((3*j)%5)
                    x0,x1=max(-5.498,x-1.351),min(5.498,x+1.337)
                    if x0<x1:
                        self.patch((x0+x1)/2,.0,z,x1-x0,.493,tint(floor,(.97,1,.925,.943)[(i+j*3)%4]))
        self.b(0,1.886,-3.925,11,3.772,.15,wall)
        self.b(0,.548,-3.829,10.913,1.093,.109,wood)
        self.b(0,1.128,-3.803,10.919,.115,.167,accent)
        self.b(0,.105,-3.713,10.914,.21,.133,tint(wood,.723))
        self.b(0,3.534,-3.818,10.973,.133,.119,cap)
        self.b(0,3.719,-3.878,11,.162,.244,wood)
        for i in range(17):
            self.b((i-8)*.634,.605,-3.764,.065,.933,.062,tint(wood,1.091))
        for s in (-1,1):
            self.b(s*5.415,1.889,-2.056,.168,3.778,3.827,wall)
            self.b(s*5.332,.539,-2.037,.075,1.066,3.802,wood)
            self.b(s*5.323,1.113,-2.037,.133,.126,3.813,accent)
            self.b(s*5.366,3.715,-2.023,.248,.171,3.84,wood)
            self.b(s*5.362,1.874,-.14,.239,3.747,.163,wood)
            self.b(s*5.393,.257,1.903,.213,.514,4.166,wall)
            self.b(s*5.373,.546,1.934,.253,.113,4.111,wood)
            self.b(s*5.357,.29,3.867,.274,.59,.261,accent)
            self.pane(s*5.312,2.296,-1.906,2.279,1.816,cap,side=1 if s<0 else 3,split=2)
            self.b(s*5.251,1.377,-1.906,.224,.103,2.399,wood)

    def rug(self,x,z,w,d,c,edge=CREAM,stripe=True):
        self.patch(x,.014,z,w,d,tint(c,.78))
        self.patch(x,.019,z,w-.112,d-.107,edge)
        self.patch(x,.026,z,w-.212,d-.237,c)
        for s in (-1,1):
            if stripe:
                for t in (-1,1):
                    self.patch(x+s*(w*.5-.322),.029,z+t*(d*.5-.319),.178,.175,edge)
                self.patch(x,.029,z+s*(d*.5-.295),w-.997,.048,edge)

    def window(self,x,w=2.65,shade=None):
        self.pane(x,2.211,-3.815,w,1.927,MILK,split=2,arch=.268)
        if shade:
            self.b(x,3.238,-3.594,w+.42,.091,.14,WOOD)
            for s in (-1,1):
                u=x+s*w*.46
                self.b(u,2.257,-3.611,.401,1.918,.174,shade)
                self.b(u+s*.12,2.257,-3.531,.144,1.912,.117,tint(shade,.82))
                self.b(u,2.112,-3.485,.418,.152,.078,GOLD)

    def board(self,x,y,w,h,background,trim=WOOD,z=-3.699):
        self.b(x,y,z-.05,w,h,.113,trim)
        self.rect(x,y,z+.029,w-.131,h-.137,background,.045)
        for a in (-1,1):
            for b in (-1,1):
                self.oval(x+a*(w*.5-.098),y+b*(h*.5-.098),z+.04,.023,.023,GOLD,5)

    def painting(self,x,y,w,h,t=0,z=-3.711):
        c=(('7CD2E3','3787B3',PINE),('FF9B69','A4475F','644761'),
           ('FFDA83','59A673','24675E'),('7B85CC','7450A1','223F63'))[t%4]
        self.board(x,y,w,h,MILK,WOOD,z)
        self.rect(x,y,z+.048,w-.276,h-.29,c[0])
        self.oval(x+w*.134,y+h*.153,z+.057,h*.145,h*.145,SUN,14)
        self.rect(x,y-h*.133,z+.068,w-.281,h*.265,c[1])
        self.face((x,y,z+.079),[(-w*.5+.14,-h*.5+.148),(w*.5-.14,-h*.5+.148),
            (-w*.202,h*.193),(-w*.5+.14,-.094*h)],c[2])
        self.face((x,y,z+.084),[(-w*.289,-h*.5+.148),(w*.5-.14,-h*.5+.148),
            (w*.5-.14,-h*.062),(w*.302,h*.051)],c[1])
        for i in range(3):
            self.rect(x+.227*w-i*.083,y-.071-h*(.049+i*.067),z+.094,.247-i*.042,.024,CREAM)

    def plant(self,x,z,h=1.57,y=0,c=CORAL,blooms=None):
        self.post(x,y+.166*h,z,.132*h,.331*h,c,8,.186*h)
        self.post(x,y+.299*h,z,.204*h,.077*h,tint(c,1.18),8)
        self.post(x,y+.337*h,z,.161*h,.013*h,WOOD,8)
        for j in range(6):
            a=j*pi/3
            dx,dz=.206*h*cos(a),.206*h*sin(a)
            ht=(.595+.104*(j%3))*h
            self.m.ball((x+dx*.672,y+ht,z+dz*.672),(.075*h,(ht-.307*h)*.862,.094*h),
                        (LEAF,LIME,LAGOON,'71BA44',LEAF,'86CA69')[j],sides=5,rings=3,
                        rot=(41-10*(j%3),90-j*60,0))
            if blooms and j in (0,1,2):
                self.flower(x+dx,y+ht+.133*h,z+dz+.058*h,.126*h,blooms[j])

    def bouquet(self,x,y,z,h,pot,blooms):
        self.post(x,y+h*.193,z,h*.124,h*.386,pot,7,h*.197)
        self.post(x,y+h*.36,z,h*.211,h*.071,tint(pot,1.13),7)
        for j in range(5):
            a=pi*2*j/5
            dx,dz=.284*h*cos(a),.284*h*sin(a)
            tip=(x+dx,y+h*(.756+.129*(j%2)),z+dz)
            base=(x,y+h*.339,z)
            for s in (-1,1):
                mid=(x+dx*.53+s*dz*.337,y+.646*h,z+dz*.53-s*dx*.337)
                col=(LEAF,LIME,MINT,LEAF,'61B248')[j]
                self.m.tri(base,mid,tip,col)
                self.m.tri(tip,mid,base,col)
        for k in (-1,0,1):
            u=x+h*.173*k
            v=y+h*(.964-.234*abs(k))
            f=z+.177*h
            c=blooms[k+1]
            self.oval(u,v,f,.124*h,.114*h,c,8)
            self.oval(u,v,f+.011,.061*h,.061*h,SUN if c!=SUN else GOLD,6)

    def lamp(self,x,z,h,y=0,c=GOLD):
        self.post(x,y+.061,z,.246,.11,WOOD,10)
        self.post(x,y+h*.47,z,.045,h*.87,OAK,7)
        self.post(x,y+h-.247,z,.381,.432,c,9,.244)
        self.post(x,y+h-.441,z,.398,.074,MILK,9,.378)
        self.post(x,y+h-.046,z,.252,.077,MILK,9,.235)

    def desk(self,x,z,w,d,ht=.802,c=OAK,top=HONEY):
        self.b(x,ht-.069,z,w,.138,d,top)
        self.b(x,ht-.152,z,w-.081,.094,d-.125,c)
        for i in (-1,1):
            for j in (-1,1):
                self.b(x+i*(w*.5-.153),ht*.479,z+j*(d*.5-.127),.127,.943*ht,.132,c)

    def book(self,x,y,z,c=RUBY,open_book=False):
        for s in (-1,1) if open_book else (0,):
            self.b(x+.169*s,y+.028,z,.347,.055,.462,c)
            self.b(x+.168*s,y+.066,z,.322,.06,.424,PAPER)
            if open_book:
                for i in range(4):
                    self.patch(x+.163*s,y+.102,z-.133+.075*i,.214,.018,IRON)
            else:
                self.b(x,y+.117,z,.345,.059,.462,c)
                self.patch(x,y+.151,z-.076,.224,.103,CREAM)

    def counter(self,body,trim,top,w=3.457,terminal=True,flowers=True,h=1.063):
        z=-1.034
        self.b(0,h*.44,z,w-.14,h*.88,.806,body)
        self.b(0,.101,z,w-.044,.198,.861,tint(trim,.81))
        self.b(0,h-.137,z,w+.102,.123,.903,trim)
        self.b(0,h-.053,z,w+.151,.113,.941,top)
        for x in (-.308*w,0,.308*w):
            self.rect(x,h*.481,-.621,.286*w,h*.512,trim,.061)
            self.rect(x,h*.481,-.606,.286*w-.125,h*.512-.118,body,.043)
            self.oval(x,h*.483,-.591,.089,.089,trim,4)
        if terminal:
            x=w*.293
            self.b(x,h+.067,z,.643,.127,.454,INK)
            self.b(x,h+.261,z,.113,.354,.104,IRON)
            self.b(x,h+.453,z,.766,.47,.098,NAVY)
            self.rect(x,h+.453,z+.059,.656,.361,'77D7CD')
            self.rect(x-.073,h+.519,z+.069,.379,.05,MILK)
            self.rect(x-.144,h+.421,z+.069,.239,.036,MILK)
            self.rect(x+.196,h+.392,z+.069,.166,.137,PINE)
        if flowers:
            self.plant(-w*.345,z,.649,h+.003,ROSE,(GOLD,MILK,RED))

    def shelf(self,x,y,z,w,levels,kind,c=OAK,step=.587,depth=.732):
        ht=levels*step+.17
        f=z+depth*.5
        self.b(x,y+ht*.5,z-depth*.46,w,ht,.1,tint(c,.631))
        for s in (-1,1):
            self.b(x+s*(w*.5-.059),y+ht*.5,z,.118,ht,depth,c)
        for j in range(levels+1):
            self.b(x,y+.071+j*step,z,w+.056,.124,depth+.057,c)
            if j==levels:break
            base=y+.138+j*step
            if kind=='books':
                n=int((w-.258)/.199)
                d=(w-.298)/n
                for i in range(n):
                    u=x+d*(i-(n-1)*.5)
                    h=step*(.528+((i+4*j)*3%7)*.043)
                    ink=GOODS[(i+j*3+int(3*x))%len(GOODS)]
                    self.b(u,base+h*.5,f-.231,d*.928,h,.373,ink)
                    self.rect(u,base+.118,f-.036,d*.834,.035,CREAM)
            elif kind in ('food','medicine'):
                for i in range(6):
                    u=x+(i-2.5)*(w-.254)/6
                    col=GOODS[(i//2+3*j)%9]
                    h=.295+.037*((i//2+j)%3)
                    self.b(u,base+h*.5,f-.254,(w-.466)/6,h,.374, MILK if kind=='medicine' else col)
                    self.rect(u,base+h*.541,f-.057,(w-.433)/6-.058,.128,col if kind=='medicine' else MILK)
                    self.rect(u,base+h*.538,f-.046,.131,.037,MILK if kind=='medicine' else col)
            elif kind=='mail':
                pos=x-w*.5+.141
                for i in range(3):
                    width=(w-.439)/3
                    h=.271+.072*((j+i+1)%3)
                    self.package(pos+.5*width,base,f-.281,width,h,.463)
                    pos+=width+.057
            elif kind=='bread':
                for i in range(4):
                    u=x+(i-1.5)*(w-.246)/4
                    self.loaf(u,base+.169,f-.293,.78)

    def loaf(self,x,y,z,s=1):
        self.m.ball((x,y,z),(.35*s,.189*s,.285*s),HONEY,sides=9,rings=4)
        for i in (-1,0,1):
            self.oval(x+.139*s*i,y+.031*s,z+(.261-.028*abs(i))*s,.031*s,.084*s,CREAM,6,-21)

    def package(self,x,y,z,w=.72,h=.448,d=.539):
        self.b(x,y+h*.5,z,w,h,d,'D89555')
        self.b(x,y+h*.5,z,.144,h+.018,d+.021,'FFCA75')
        self.rect(x+w*.229,y+h*.664,z+d*.5+.019,.251*w,h*.355,MILK)

    def bench(self,x,z,w,c,base=WOOD):
        for s in (-1,1):
            self.b(x+s*(w*.5-.195),.256,z,.149,.507,.628,base)
        self.b(x,.428,z,w,.159,.705,base)
        self.b(x,.573,z,w-.076,.186,.714,c)
        self.b(x,.861,z-.319,w-.038,.722,.179,base)
        self.b(x,.925,z-.234,w-.131,.563,.15,c)
        for u in (-.25,.25):
            self.oval(x+w*u,.937,z-.149,.043,.043,tint(c,.841),6)

    def home(self):
        self.room('FFD5AD',OAK,SAND,'E4AF6F')
        self.window(-3.733,2.467,TEAL)
        self.painting(-.104,2.397,3.114,1.821)
        self.rug(0,1.428,4.843,3.087,TEAL)
        self.desk(0,-1.023,2.762,.915)
        self.book(-.586,.808,-1.013,open_book=True)
        self.plant(.848,-1.031,.783,.815,MILK)
        # Duvet with turned-down cuff and a woven blanket.
        self.rug(-3.989,.571,2.47,3.756,'B56157',CREAM,False)
        x=-4.045
        self.b(x,.321,.57,2.043,.412,3.065,WOOD)
        self.b(x,.799,-.93,2.164,1.485,.138,OAK)
        self.b(x,.622,.573,1.963,.314,2.944,MILK)
        self.b(x,.738,1.014,2.019,.299,2.135,'3D9EAB')
        self.b(x,.859,.033,2.037,.14,.315,MILK)
        self.b(x,.895,1.681,2.039,.066,.526,'E89C5A')
        for s in (-1,1):
            self.m.box((x+s*.458,.878,-.486),(.846,.285,.576),PAPER,bevel=.089)
            self.b(x,.943,1.681+s*.135,2.011,.016,.069,CREAM)
            self.b(x+s*.959,.291,1.975,.125,.584,.117,HONEY)
        self.shelf(3.707,0,-3.26,2.672,5,'books')
        self.lamp(-4.631,-2.807,2.275)
        self.plant(-2.304,-2.636,1.447,c=RED)
        self.bench(4.017,-.102,2.068,'E37454')
        self.desk(4.079,1.524,1.823,.971,.65)
        self.book(4.424,.659,1.464,TEAL)
        self.plant(3.497,1.532,.636,.66,MILK)
        self.plant(4.584,2.976,1.565,c=GOLD)

    def market(self):
        self.room('FAE5A8',TEAL,'7BA83B','F3E4BF','D6DFB1',MILK)
        self.shelf(-3.663,0,-3.271,2.94,5,'food',LEAF)
        self.shelf(3.663,0,-3.271,2.94,5,'food',LEAF)
        self.board(0,2.551,3.537,1.256,'337342',MILK)
        self.type('FRESH',0,2.548,-3.619,.628,MILK)
        self.counter('4DA14F',PINE,SAND,4.106)
        for s in (-1,1):
            x=4.046*s
            self.shelf(x,0,1.879,2.184,2,'food',OAK,.649,.877)
            self.b(x,.411,-.742,2.159,.812,1.915,OAK)
            self.b(x,.798,-.742,2.24,.154,1.977,HONEY)
            for j in (-1,0,1):
                c=(GOLD,RED,LIME,LEAF,CORAL,'D693BB')[(j+1)+3*(s==1)]
                z=-.733+j*.579
                self.b(x,.953,z,2.041,.213,.511,WOOD)
                self.b(x,1.016,z+.233,2.046,.15,.073,'DFAC69')
                for i in range(6):
                    u=x+(i-2.5)*.319
                    self.m.ball((u,1.091,z),(.173,.177,.184),c,sides=6,rings=3)
                    self.oval(u+.047,1.237,z+.063,.052,.106,LEAF,6,-52)
            self.b(x,1.321,-1.594,.064,.957,.068,WOOD)
            self.b(x,1.695,-1.594,.871,.457,.105,'FFE770')
            self.type('3' if s==-1 else '5',x,1.702,-1.519,.324,RUBY)

    def inn(self):
        self.room('FFE0A2',COCOA,GOLD,'D89963')
        self.window(-3.737,2.362,'9C354D')
        self.window(3.737,2.362,'9C354D')
        self.rug(0,1.431,2.671,4.582,'AB3049',GOLD)
        self.counter('803C33',GOLD,HONEY,4.487,False)
        # Brass bell and pigeonholes with room keys.
        self.post(1.421,1.131,-1.077,.234,.103,WOOD)
        self.m.ball((1.421,1.193,-1.077),(.19,.161,.19),GOLD,sides=10,rings=4)
        self.post(1.421,1.353,-1.077,.053,.106,GOLD,7)
        self.book(-.643,1.07,-1.049,RUBY,True)
        self.board(0,2.087,3.998,1.936,WOOD,OAK)
        for j in range(3):
            for i in range(6):
                x=(i-2.5)*.616
                y=1.513+j*.576
                self.rect(x,y,-3.641,.544,.51,'B36945')
                self.oval(x,y+.132,-3.611,.069,.069,GOLD,6)
                self.rect(x,y-.059,-3.604,.085,.31,CREAM)
                self.rect(x,y-.109,-3.594,.234,.148,RUBY)
        self.type('WELCOME',0,3.259,-3.679,.343,'8D4335')
        for s in (-1,1):
            self.lamp(s*4.739,-1.969,2.333)
            self.bench(3.941*s,.615,2.156,RUBY)
            self.plant(s*3.513,2.678,1.629,c=PINE)
            self.package(3.778*s,0,-1.827)
            self.b(3.816*s,.534,-1.927,.924,1.051,.435,'974A43')
            self.b(3.816*s,1.151,-1.927,.353,.169,.127,WOOD)
            for u in (-.28,.28):
                self.b(3.816*s+u,.537,-1.921,.063,1.073,.476,HONEY)

    def bakery(self):
        self.room('FFCB96','9D5341',SAND,'F1D392','E3B46F')
        self.window(-3.56,2.777,RUBY)
        self.window(3.56,2.777,RUBY)
        self.counter('B04449',CREAM,OAK,3.854)
        self.board(0,2.429,3.599,1.627,'713B37',CREAM)
        self.type('BREAD',0,2.714,-3.611,.504,CREAM)
        for i in (-1,0,1):
            self.oval(.691*i,2.069,-3.599,.285,.173,GOLD,10,18)
            for u in (-1,0,1):
                self.oval(.691*i+.1*u,2.072+.019*u,-3.58,.029,.103,MILK,6,34)
        self.rug(0,.255,3.241,1.052,'BC5843',CREAM,False)
        self.shelf(-3.653,0,-1.625,2.91,3,'bread',OAK,.532,.941)
        self.shelf(3.653,0,-1.628,2.91,3,'bread',OAK,.532,.941)
        for s in (-1,1):
            x=s*4.038
            self.desk(x,1.729,2.079,1.518,.886)
            self.b(x,.961,1.729,2.093,.153,1.524,CREAM)
            for j in (-1,1):
                for i in (-1,0,1):
                    u=x+i*.573
                    z=1.742+.34*j
                    self.post(u,1.074,z,.247,.074,MILK,10)
                    if s<0:
                        self.post(u,1.203,z,.184,.233,HONEY,8,.217)
                        self.m.ball((u,1.327,z),(.227,.174,.227),ROSE if i==0 else MILK,sides=7,rings=3)
                        self.m.ball((u,1.487,z),.067,RED,sides=6,rings=3)
                    else:
                        self.loaf(u,1.233,z,.84)
            self.plant(s*4.772,-2.897,1.517)

    def clinic(self):
        self.room('CBEFDF',LAGOON,MILK,'FFFAE1','CCE6DD',PAPER)
        self.shelf(-3.778,0,-3.301,2.595,4,'medicine','F0EBD1',.674)
        self.window(3.755,2.228,TEAL)
        self.counter(MILK,TEAL,MINT,4.028)
        self.board(0,2.451,3.761,1.594,MILK,TEAL)
        self.rect(-1.19,2.456,-3.621,.934,.317,TEAL)
        self.rect(-1.19,2.456,-3.609,.312,.941,TEAL)
        self.type('CARE',.512,2.441,-3.622,.527,PINE)
        self.bench(4.026,-.16,2.226,MINT,IRON)
        self.bench(4.026,1.839,2.226,MINT,IRON)
        self.plant(4.406,-2.826,1.708,c=MILK)
        # Padded examination bed, cabinet and monitor.
        self.desk(-3.964,.908,1.816,3.087,.722,IRON,IRON)
        self.m.box((-3.964,.793,.908),(1.792,.28,3.081),MILK,bevel=.061)
        self.m.box((-3.964,.964,1.238),(1.821,.182,2.393),MINT,bevel=.059)
        self.m.box((-3.964,1.011,-.319),(1.262,.22,.481),PAPER,bevel=.061)
        self.b(-3.964,.995,2.144,1.85,.149,.217,TEAL)
        self.b(-3.744,.583,-1.517,1.544,1.167,.796,LAGOON)
        self.b(-3.744,1.184,-1.517,1.615,.141,.864,MILK)
        self.b(-3.744,1.757,-1.517,.119,1.021,.112,IRON)
        self.b(-3.744,2.071,-1.517,1.304,.796,.174,NAVY)
        self.rect(-3.744,2.071,-1.412,1.186,.674,INK)
        p=[(-.551,0),(-.238,0),(-.176,.139),(-.066,-.174),(.036,.285),(.153,0),(.536,0)]
        for (u,v),(a,b) in zip(p,p[1:]):
            self.rod((-3.744+u,2.071+v,-1.38),(-3.744+a,2.071+b,-1.38),.017,MINT,4)

    def school(self):
        self.room('FFE8A0','A66A43',CREAM,'EAB779')
        self.board(0,2.211,5.478,2.137,'265746',OAK)
        self.type('A B C',-.709,2.536,-3.597,.554,MILK)
        self.type('1 + 2',-.709,1.738,-3.597,.439,SUN)
        self.b(0,1.199,-3.518,5.527,.113,.446,OAK)
        self.b(.967,1.295,-3.467,.353,.099,.137,MILK)
        for i in (-1,1):
            self.oval(1.547+i*.164,2.159,-3.62,.303,.39,RED,12,-i*14)
        self.oval(1.674,2.602,-3.589,.11,.216,LIME,6,-46)
        self.desk(0,-1.061,3.099,.942,.923,WOOD,HONEY)
        self.book(-.276,.934,-1.04,open_book=True)
        self.post(1.064,1.091,-1.163,.13,.332,RED,8)
        for k in (-1,0,1):
            self.b(1.064+.081*k,1.267,-1.139,.056,.378,.061,(BLUE,LIME,SUN)[k],-k*13)
        self.clock(3.968,2.592,-3.623,.647,RED)
        self.window(-4.021,1.996,TEAL)
        self.shelf(3.944,0,-3.212,2.202,3,'books')
        self.plant(-4.382,-2.761,1.885,c=TEAL)
        for s in (-1,1):
            for j in range(2):
                x=s*3.972
                z=-.817+2.235*j
                self.desk(x,z,1.685,.892,.779,NAVY,HONEY)
                self.desk(x,z+.825,.801,.651,.438,NAVY,LAGOON)
                self.b(x,.812,z+1.102,.727,.829,.084,TEAL)
                self.book(x,.793,z,BLUE if j==0 else RED,open_book=(s<0))
        self.rug(0,1.373,4.277,2.943,TEAL,CREAM)

    def garage(self):
        self.room('B2CBD7',NAVY,GOLD,'8598A5','90A4AE')
        self.counter(RED,NAVY,'A7BAC5',3.439,flowers=False)
        self.board(-.241,2.387,4.478,1.912,'526F87',INK)
        for j in range(5):
            for k in range(13):
                self.oval(-2.059+k*.303,1.724+.327*j,-3.618,.027,.027,INK,5)
        for k in range(7):
            x=-1.817+k*.535
            c=(RED,HONEY,MINT,GOLD)[k%4]
            self.b(x,2.416,-3.506,.096,.934,.083,'B7D1D0')
            self.b(x,2.086,-3.504,.14,.53,.136,c)
            if k<3:
                self.dot(x,2.914,-3.515,.164,'AAC6C8',.162,8)
                self.oval(x,2.914,-3.417,.094,.094,INK,8)
            else:
                self.b(x,2.859,-3.504,.334,.151,.151,IRON)
        self.b(-3.674,.775,-3.134,2.694,1.55,.974,RED)
        for i in range(4):
            self.b(-3.674,.237+i*.362,-2.602,2.521,.296,.125,'AF3334')
            self.b(-3.674,.299+i*.362,-2.518,1.844,.043,.044,CREAM)
        self.b(-3.674,1.599,-3.134,2.794,.135,1.048,IRON)
        for x in (-4.443,-3.209):
            y=2.244
            self.dot(x,y,-3.179,.56,INK,.383,14)
            self.oval(x,y,-2.968,.352,.352,IRON,12)
            self.oval(x,y,-2.95,.181,.181,NAVY,8)
        for x in (3.285,4.533):
            for i in range(4):
                self.post(x,.195+i*.383,-2.596,.549,.362,INK,12)
                self.post(x,.196+i*.383,-2.596,.554,.061,NAVY,12)
            self.post(x,1.54,-2.596,.367,.046,IRON,12)
            self.post(x,1.571,-2.596,.204,.043,NAVY,12)
        self.type('AUTO',3.578,2.631,-3.802,.753,NAVY)
        # A little city car on its yellow bay markings.
        x=-4.013
        for s in (-1,1):
            self.patch(x+s, .012,.799,.093,4.226,GOLD)
        self.m.box((x,.635,.696),(1.682,.713,3.442),CORAL,bevel=.146)
        self.m.box((x,1.168,.462),(1.493,.861,2.003),RED,bevel=.214)
        self.b(x,1.185,1.413,1.274,.444,.158,INK)
        self.rect(x,1.203,1.504,1.186,.342,'5B9AB1')
        for s in (-1,1):
            for z in (-.264,1.714):
                self.m.cyl((x+s*.751,.443,z),.423,.292,INK,12,rot=(0,0,90))
                self.m.cyl((x+s*.91,.443,z),.228,.03,CREAM,10,rot=(0,0,90))
            for z in (.085,.848):
                self.b(x+s*.731,1.211,z,.065,.405,.694,INK)
                self.b(x+s*.752,1.211,z,.061,.334,.634,'75B3BE')
            self.b(x+s*.821,1.118,1.167,.255,.145,.21,CORAL)
            self.dot(x+s*.531,.737,2.404,.176,SUN,.105,10)
        self.b(x,.449,2.417,1.649,.131,.122,CREAM)
        self.rect(x,.699,2.439,.583,.177,INK,.048)
        self.desk(4.073,1.497,2.105,1.525,.836,INK,IRON)
        self.b(4.053,1.134,1.492,1.258,.594,.778,RED)
        self.b(4.053,1.31,1.492,1.263,.07,.789,GOLD)
        self.b(4.053,1.514,1.492,.537,.169,.149,INK)
        self.b(4.053,1.246,1.892,.163,.214,.122,NAVY)

    def bank(self):
        self.room('FAE9BC',NAVY,GOLD,'F0D5A7','EAD5B5')
        self.counter(NAVY,GOLD,'F1DB8F',4.929)
        self.type('BANK',0,2.66,-3.769,.774,NAVY)
        for y in (2.078,3.216):
            self.rect(0,y,-3.778,3.624,.074,GOLD)
        self.rug(0,1.589,2.807,4.033,'416987',GOLD)
        self.b(-3.638,1.511,-3.129,2.763,3.022,1.292,'465676')
        self.b(-3.638,1.522,-2.456,2.531,2.746,.147,IRON)
        self.dot(-3.638,1.522,-2.31,1.097,NAVY,.219,18)
        self.dot(-3.638,1.522,-2.17,.934,'ABC7CB',.174,16)
        for i in range(8):
            a=pi*i/4
            x=-3.638+.736*cos(a)
            y=1.522+.736*sin(a)
            self.oval(x,y,-2.059,.075,.075,INK,6)
            if i%2==0:
                self.rod((-3.638,1.522,-1.957),(x,y,-1.957),.053,GOLD)
        self.dot(-3.638,1.522,-2.034,.297,COCOA,.31,10)
        self.dot(-3.638,1.522,-1.862,.251,GOLD,.093,10)
        self.board(3.625,2.378,2.618,1.794,'315877',MILK)
        for i in range(6):
            h=(.309,.763,.553,.891,.801,1.237)[i]
            self.rect(2.737+i*.346,1.726+h*.5,-3.61,.222,h,GOLD if i%2 else MINT)
        self.bench(3.986,-.71,2.197,BLUE,NAVY)
        for s in (-1,1):
            self.plant(s*4.238,1.82,1.854,c=CREAM)
            x=s*3.041
            for z in (.105,1.452,2.792):
                self.post(x,.516,z,.041,1.015,GOLD,6)
                self.post(x,.074,z,.201,.134,WOOD,8,.144)
                self.m.ball((x,1.062,z),.109,GOLD,sides=7,rings=3)
                if z<2:
                    self.rod((x,.959,z),(x,.694,z+.669),.044,RUBY)
                    self.rod((x,.694,z+.669),(x,.959,z+1.342),.044,RUBY)

    def library(self):
        self.room('FFD693',WOOD,HONEY,'CC8A5D')
        for s in (-1,1):
            self.shelf(s*3.744,0,-3.337,2.987,5,'books',OAK,.632)
            x=4.017*s
            self.desk(x,.68,1.975,2.161,.807)
            self.book(x,.821,.853,BLUE,True)
            self.book(x-.52,.821,.093,RED)
            self.book(x-.482,.977,.105,TEAL)
            self.post(x+.374,.863,.015,.202,.074,GOLD,8)
            self.post(x+.374,1.122,.015,.048,.451,GOLD,6)
            self.m.ball((x+.374,1.397,.015),(.383,.206,.269),TEAL,sides=8,rings=4)
            self.desk(x,2.26,.849,.746,.465,WOOD,OAK)
            self.b(x,.896,2.581,.808,.837,.128,COCOA)
        self.counter(COCOA,'D6954A',HONEY,3.855)
        self.book(-.343,1.08,-1.008,NAVY,True)
        self.clock(0,2.585,-3.532,.695,WOOD)
        self.rug(0,1.707,4.319,3.29,PINE,SAND)
        for s in (-1,1):
            self.plant(s*1.409,-3.088,1.847,c='B85139')

    def florist(self):
        self.room('FADED0','358975','BFE298','F0BD8E')
        self.window(-3.666,2.697,ROSE)
        self.window(3.666,2.697,ROSE)
        self.counter('F59091','AB4161',CREAM,w=3.712)
        self.board(0,2.42,3.651,1.699,PINE,MILK)
        self.type('BLOOM',0,2.422,-3.594,.535,MILK)
        self.rug(0,1.772,3.363,2.445,'EE8F8B',CREAM)
        for s in (-1,1):
            for j in range(3):
                h=1.163-.33*j
                z=-2.751+.752*j
                x=s*3.721
                self.b(x,h*.5,z,2.719,h,.815,OAK)
                self.b(x,h,z,2.761,.093,.85,HONEY)
                for k in (-1,0,1):
                    flowers=([ROSE,RED,ROSE],[SUN,GOLD,MILK],['C57ADF',MILK,'FF7EAC'])[(j+k)%3]
                    self.bouquet(x+.843*k,h+.059,z,1.29-.183*j,CREAM if k else RUBY,flowers)
            self.desk(s*4.053,1.107,2.084,1.244,.697)
            for i in (-1,1):
                self.plant(s*4.053+i*.466,1.091,1.385,.704,TEAL if i<0 else CORAL,
                           [GOLD,ROSE,SUN] if i<0 else [RED,MILK,RED])
            self.plant(s*4.641,2.946,1.962,c=HONEY)
            self.flower(s*1.009,1.023,-3.688,.558,ROSE)

    def diner(self):
        self.room('FBD288',RUBY,MILK,'FFF4D4','647684',MILK)
        self.counter('BF373B',MILK,TEAL,w=4.644,flowers=False)
        self.board(0,2.468,4.573,1.749,'285952',MILK)
        self.type('MENU',0,2.917,-3.587,.43,SUN)
        for i in (-1,1):
            self.window(i*3.826,2.456,TEAL)
            self.type('PIE' if i<0 else 'TEA',i*.925,2.204,-3.593,.368,MILK)
            self.rect(i*.93,1.919,-3.594,1.166,.046,RED)
        for s in (-1,1):
            x=s*4.049
            self.bench(x,-1.308,2.301,CORAL,RUBY)
            self.bench(x,1.492,2.301,CORAL,RUBY)
            for z in (-.237,2.559):
                self.post(x,.433,z,.126,.855,IRON,8)
                self.post(x,.074,z,.357,.146,INK,8,.228)
                self.b(x,.859,z,1.946,.162,1.151,TEAL)
                self.b(x,.927,z,1.958,.056,1.165,'FFE5A8')
                for t in (-1,1):
                    u=x+t*.443
                    self.post(u,.979,z,.305,.049,MILK,10)
                    self.post(u,1.012,z,.237,.052,'C58643',9)
                    self.post(u,1.063,z,.202,.057,'F7B449',9)
                    self.post(u,1.123,z,.214,.074,'E88E3E',9)
                    self.b(u,1.17,z,.164,.023,.148,SUN)
                self.post(x,1.137,z-.258,.083,.346,RED,8)
                self.post(x,1.362,z-.258,.047,.119,MILK,7)
        for x in (-1.14,-.291):
            self.post(x,1.236,-1.031,.139,.328,RED if x<-.7 else GOLD,8)
            self.post(x,1.428,-1.031,.129,.074,MILK,8)

    def postoffice(self):
        self.room('FFDF96','BB453A',CREAM,'E6B473')
        self.shelf(-3.72,0,-3.315,2.836,5,'mail',OAK)
        self.shelf(3.72,0,-3.315,2.836,5,'mail',OAK)
        self.counter('D34738',CREAM,NAVY,w=3.854,flowers=False)
        self.package(-1.268,1.073,-1.076,.687,.491,.554)
        self.package(-.623,1.073,-1.033,.547,.366,.511)
        self.board(0,2.45,3.676,1.611,NAVY,MILK)
        self.type('MAIL',0,2.464,-3.586,.709,CREAM)
        self.rug(0,1.26,2.836,2.642,'336F89')
        # Two rows of PO boxes.
        self.b(-4.053,1.213,-.649,2.183,2.425,.939,RUBY)
        self.b(-4.053,2.424,-.649,2.257,.129,1.021,NAVY)
        for j in range(4):
            for i in range(3):
                x=-4.712+i*.659
                y=.392+j*.541
                self.b(x,y,-.136,.602,.49,.086,CORAL)
                self.rect(x,y+.106,-.081,.357,.057,INK)
                self.rect(x-.062,y-.046,-.079,.231,.123,MILK)
                self.oval(x+.147,y-.083,-.073,.042,.042,SUN,6)
        for k in range(2):
            for i in range(3-k):
                self.package(-4.757+i*.718+.328*k,.641*k,1.394,.674,.64,.906)
        self.desk(4.016,.292,2.134,1.374,.826)
        self.package(4.149,.833,.195,1.039,.771,.889)
        self.b(3.427,.898,.572,.445,.134,.277,CREAM)
        self.b(3.427,1.055,.572,.087,.225,.083,NAVY)
        self.b(3.427,1.219,.572,.291,.177,.158,RED)
        self.plant(4.213,2.512,1.774,c=BLUE)

    def museum(self):
        self.room('F1E3C0','B36840',GOLD,'E8D2A1','F0DCAC')
        for j in (-1,0,1):
            self.painting(j*3.374,2.186,2.864 if j else 3.27,2.187,j+1)
            self.b(j*3.374,3.383,-3.323,1.434,.143,.29,WOOD)
            self.b(j*3.374,3.353,-3.538,.129,.093,.576,WOOD)
            self.b(j*3.374,3.304,-3.313,1.248,.069,.242,SUN)
        self.counter('87533B',GOLD,SAND,w=2.901,terminal=False,flowers=False)
        self.book(-.567,1.08,-1.052,NAVY,True)
        self.plant(.926,-1.037,.689,1.063,TEAL)
        self.rug(0,1.41,2.911,4.423,'97404B',GOLD)
        for s in (-1,1):
            x=s*3.976
            z=.153
            self.b(x,.107,z,2.139,.214,2.137,WOOD)
            self.b(x,.608,z,1.571,.961,1.584,CREAM)
            self.b(x,1.126,z,1.823,.128,1.796,MILK)
            self.rect(x,.796,.969,.843,.241,GOLD)
            self.rect(x,.796,.983,.54,.039,WOOD)
            for u in (-.93,.93):
                self.post(x+u,.491,z+1.584,.04,.981,GOLD,6)
                self.post(x+u,.064,z+1.584,.149,.127,WOOD,8)
                self.m.ball((x+u,1.025,z+1.584),.085,GOLD,sides=6,rings=3)
                self.rod((x+u,.964,z+1.584),(x,.696,z+1.584),.051,RUBY)
        # Bronze cat and a faceted spiral vase.
        self.m.ball((-3.989,1.732,.047),(.579,.666,.528),HONEY,sides=10,rings=6)
        self.m.ball((-3.989,2.412,.267),(.694,.584,.598),GOLD,sides=10,rings=6)
        for i in (-1,1):
            self.post(-3.989+i*.419,2.884,.235,.247,.594,GOLD,5,0)
            self.oval(-3.989+i*.233,2.475,.82,.052,.099,WOOD,8)
            self.m.ball((-3.989+i*.232,1.324,.397),(.207,.141,.237),GOLD,sides=7,rings=4)
        self.oval(-3.989,2.318,.861,.07,.055,RUBY,6)
        self.rod((-4.271,1.49,-.105),(-4.749,1.711,-.188),.089,HONEY)
        self.rod((-4.749,1.711,-.188),(-4.822,2.117,-.289),.089,HONEY)
        y=1.191
        r=.412
        for ht,rad,col in ((.216,.381,PINE),(.629,.668,TEAL),(.179,.677,GOLD),
                           (.29,.523,MINT),(.279,.322,TEAL),(.195,.338,PINE),(.133,.463,GOLD)):
            self.post(3.976,y+ht*.5,.159,r,ht,col,10,rad)
            y+=ht
            r=rad
        self.post(3.976,y+.008,.159,.393,.014,PINE,10)

    def station(self):
        self.room('F8DB9E','2F6777','77B6AA','E2DEBA','BDD7CD')
        self.counter('307287',GOLD,MILK,w=3.637)
        self.board(0,2.372,3.805,1.963,NAVY,CREAM)
        self.type('TICKETS',0,2.877,-3.61,.45,SUN)
        for i,t in enumerate(('08 30','10 15','12 45')):
            y=2.322-i*.297
            self.rect(-1.425,y,-3.627,.284,.143,(RED,MINT,SUN)[i])
            self.type(t,-.371,y,-3.603,.206,MILK)
            self.rect(.984,y,-3.61,1.051,.062,CREAM)
        self.clock(3.824,2.453,-3.584,.806,NAVY)
        self.board(-3.63,2.169,2.959,2.343,MILK,BLUE)
        for i,col in enumerate((RED,TEAL,GOLD)):
            x=-4.613+.23*i
            y=2.896-i*.545
            self.rod((x,y,-3.568),(x+.73,y,-3.568),.037,col,6)
            self.rod((x+.73,y,-3.568),(x+1.183,y-.388,-3.568),.037,col,6)
            self.rod((x+1.183,y-.388,-3.568),(x+1.762,y-.388,-3.568),.037,col,6)
            for u,v in ((0,0),(.73,0),(1.183,-.388),(1.762,-.388)):
                self.dot(x+u,y+v,-3.509,.093,NAVY,.044,8)
                self.oval(x+u,y+v,-3.468,.059,.059,MILK,7)
        for s in (-1,1):
            x=s*4.042
            self.bench(x,-.927,2.276,TEAL,NAVY)
            self.bench(x,1.549,2.276,TEAL,NAVY)
            self.b(x-.373,.982,1.625,.872,.668,.418,CORAL if s<0 else GOLD)
            for u in (-.23,.23):
                self.b(x-.373+u,.982,1.625,.084,.69,.439,OAK)
            self.b(x-.373,1.378,1.625,.276,.167,.127,WOOD)
        for j in range(7):
            self.patch(0,.012,3.254-.467*j,.314,.251,'FFBD38')
            self.patch(0,.019,3.254-.467*j,.223,.056,MILK)
        self.plant(4.581,-2.648,1.755,c='B34545')


def build(number):
    if number not in range(1,15):
        raise ValueError(number)
    r=Interior()
    key=NAMES[number]
    getattr(r,'postoffice' if key=='post' else key)()
    return r.m


if __name__=='__main__':
    for i in range(1,15):
        model=build(i)
        print(NAMES[i],model.save('room'+str(i)))
