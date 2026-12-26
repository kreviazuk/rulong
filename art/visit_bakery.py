"""Honey Bakery, viewed from the south entrance. Dimensions in metres."""
from math import cos, sin, tau
from interiors import Interior, MILK, CREAM, OAK, GOLD, SUN, RUBY

WALNUT='62372F'
CRUST='E58733'
HONEY='FFBE4F'
GINGER='BA5739'
BRICK='AF4132'
SAGE='447668'
TEAL='285957'
BERRY='D62B45'
PLUM='593044'
IRON='3E3641'
BREAD='FFE3A0'

# Each object is its own viewing destination and obstacle. The oven and the
# bread rack are reached from the front rather than via the staff corridor.
def stops():
    def item(en, zh, line, cn, box, stand):
        return dict(en=en, zh=zh, line=line, cn=cn, box=box, stand=stand)
    return [
        item("Bakery counter", "Bakery counter", "Could you slice this loaf for me?",
             "Slice · loaf", [0,-1.03,4.25,1.13,1.8], [0,.7]),
        item("Brick oven", "Brick oven", "When will the next batch be ready?",
             "Next · batch · ready", [-5.85,-1.99,4.13,3.42,3.54], [-5.85,.61]),
        item("Bread rack", "Bread rack", "Which loaves just came out of the oven?",
             "Loaves · came · oven", [5.81,-1.63,4.42,2.50,2.68], [5.81,.58]),
        item("Baking bench", "Baking bench", "How long does the dough need to rise?",
             "Long · does · rise", [-5.75,2.5,4.02,1.68,1.89], [-5.75,4.26]),
        item("Cake display", "Cake display", "Could I order a birthday cake for Saturday?",
             "Order · birthday · saturday", [5.5,2.39,4.51,1.68,1.89], [5.5,4.16]),
        item("Pastry cart", "Pastry cart", "Are these croissants made with butter?",
             "These · croissants · butter", [-4.2,5.94,3.65,1.26,1.29], [-4.2,7.23]),
        item("Honey and jam", "Honey and jam", "Which jam goes best with this bread?",
             "Jam · goes · bread", [4.42,5.95,3.47,1.33,1.66], [4.42,7.27])
    ]


class Bakery(Interior):
    def block(self,x,y,z,w,h,d,c,bevel=.024,rot=(0,0,0)):
        self.m.box((x,y,z),(w,h,d),c,bevel=bevel,rot=rot)

    def bun(self,x,y,z,w,h,d,c,rot=(0,0,0),n=8):
        self.m.ball((x,y,z),(w,h,d),c,sides=n,rings=4,rot=rot)

    def disc(self,x,y,z,w,d,c,n=12):
        self.m.poly([(x+w*sin(i*tau/n),y,z+d*cos(i*tau/n)) for i in range(n)],c)

    def bee(self,x,y,z,k):
        for s in (-1,1):
            self.oval(x+.122*s*k,y+.121*k,z,.101*k,.154*k,MILK,10,-44*s)
        self.oval(x,y,z+.004,.272*k,.158*k,WALNUT,12)
        self.oval(x,y,z+.008,.24*k,.14*k,HONEY,12)
        for j in (-1,0):
            self.rect(x+(j*.133+.019)*k,y,z+.012,.065*k,.261*k,WALNUT)
        self.oval(x+.151*k,y+.025*k,z+.016,.029*k,.029*k,WALNUT,8)

    def shell_room(self):
        self.b(0,-.18,2,17.4,.34,12,WALNUT)
        # Quarter-offset planks, warm ceramic skirting and broad brass borders.
        for j in range(24):
            for i in range(-4,4):
                x=2.73*i+.67*(j%4)
                a,b=max(-8.7,x),min(8.7,x+2.715)
                if b>a:
                    self.patch((a+b)/2,0,-3.75+.5*j,b-a,.488,
                               ('DF9C61','E7A76C','F1B679','E9A56B','F5C087')[(2*i+3*j)%5])
        for t in (-1,1):
            self.patch(t*8.38,.003,2,.44,12,GINGER)
            self.patch(t*8.15,.004,2,.05,12,BREAD)
        self.b(0,1.94,-3.94,17.4,3.88,.12,'FFE4AD')
        for i in range(52):
            self.b((i-25.5)*.33,.56,-3.823,.318,1.12,.112,SAGE)
        for y,col in ((.08,TEAL),(1.11,WALNUT),(3.66,WALNUT),(3.79,CRUST)):
            self.b(0,y,-3.809,17.4,.121,.19,col)
        for s in (-1,1):
            self.b(8.61*s,1.86,-2.05,.18,3.72,3.89,'FFE6B4')
            self.b(8.61*s,.25,3.95,.17,.5,8.09,SAGE)
            self.b(8.61*s,.52,3.95,.18,.09,8.09,WALNUT)
            for j in range(20):
                self.b(s*8.5,.27,.15+.4*j,.044,.39,.048,TEAL)
            self.pane(s*8.499,2.06,-2.,2.98,2.13,TEAL,side=1 if s==-1 else 3,split=2)
            for j in (3.06,8.44):
                self.b(s*j,1.85,-3.75,.177,3.68,.208,OAK)
            self.window(5.78*s,4.77)
            self.awning(5.78*s,3.31,4.90,BRICK,13,z=-3.61,d=.53,rise=.302,alt=MILK)
            self.plant(3.06*s,-2.82,1.61,0,SAGE,(SUN,MILK,BERRY))
        self.board(0,2.69,5.63,1.6,TEAL,WALNUT,-3.72)
        self.rect(0,2.69,-3.658,5.38,1.362,HONEY,.11)
        self.rect(0,2.69,-3.643,5.338,1.313,TEAL,.11)
        self.type("HONEY BAKERY",0,2.859,-3.622,.369,CREAM)
        self.type("BAKED DAILY",0,2.367,-3.622,.19,SUN)
        for s in (-1,1):
            self.bee(2.184*s,2.66,-3.61,1.23)
            self.rect(s*1.25,2.368,-3.619,.565,.025,GOLD)
        for x,z in ((-3.02,-1.03),(3.02,-1.03),(-7.91,-1.85),(7.91,-1.85)):
            self.rod((x,3.77,-3.87),(x,3.77,z),.029,WALNUT,6)
            self.post(x,3.41,z,.023,.759,IRON,6)
            self.post(x,3.155,z,.093,.186,GOLD)
            self.post(x,2.994,z,.341,.271,BRICK,12,.124)
            self.post(x,2.852,z,.355,.059,GOLD,12)
            self.bun(x,2.815,z,.215,.158,.215,'FFE66C')
        # Woven runner in the centre aisle with a honeycomb motif.
        self.rug(0,2.35,3.93,4.16,SAGE,MILK,False)
        for i in range(-1,2):
            for j in range(-1,2):
                x,z=.835*i,2.15+.836*j+.416*abs(i)
                self.disc(x,.028,z,.455,.46,'A0C29A',6)
                self.disc(x,.030,z,.413,.423,TEAL if i==j==0 else SAGE,6)
                if i==j==0:self.disc(x,.032,z,.256,.256,HONEY,6)
        self.rug(0,6.89,2.67,1.49,BRICK,BREAD)
        for i in range(-2,3):self.disc(.355*i,.032,6.89,.141 if not i else .085,.126,HONEY,6)

    def country(self,x,y,z,scale=1):
        self.bun(x,y+.149*scale,z,.343*scale,.182*scale,.25*scale,'DD772C',n=10)
        for i in range(-1,2):
            self.bun(x+i*.137*scale,y+(.301-abs(i)*.026)*scale,z+.023*scale,.033*scale,
                     .032*scale,.118*scale,BREAD,(10,19,0),6)

    def front_counter(self):
        self.counter(BRICK,HONEY,'FFCF89',4.0,flowers=False)
        self.board(0,.54,1.14,.681,SAGE,GOLD,-.556)
        self.bee(0,.488,-.492,1.19)
        for i in range(4):
            x=-1.644+.286*i
            self.block(x,1.324,-1.064,.247,.514,.277,'D69D5B',.02)
            self.b(x,1.601,-1.064,.251,.054,.275,BREAD)
            self.oval(x,1.34,-.92,.081,.087,BRICK,8)
        self.post(-.24,1.094,-.925,.339,.049,MILK,14)
        self.country(-.24,1.116,-.925,.84)
        self.b(0,.464,-3.35,4.85,.90,.79,SAGE)
        self.block(0,.946,-3.35,5.03,.119,.893,OAK)
        for i in range(-2,3):
            self.b(i*.916,.486,-2.924,.831,.681,.072,TEAL)
            self.b(i*.916,.711,-2.868,.21,.045,.055,HONEY)
            self.post(i*.901,1.265,-3.36,.266,.51,BREAD,10,.245)
            self.post(i*.901,1.559,-3.36,.286,.09,WALNUT)
            self.oval(i*.901,1.264,-3.091,.135,.115,BRICK,8)

    def furnace(self,x,z):
        f=z+1.10
        self.block(x,1.12,z,3.55,2.24,2.15,BRICK,.12)
        self.bun(x,2.10,z,1.76,1.143,1.042,GINGER,n=16)
        self.block(x,3.028,z-.17,.92,.78,.84,BRICK)
        self.b(x,3.408,z-.17,1.112,.128,.987,WALNUT)
        for j in range(6):
            for i in range(5):
                u=x+(i-2)*.688
                self.rect(u,.253+j*.323,f,.656,.285,(GINGER,'CC6340','95412D')[(i+j*2)%3],.017)
        self.rect(x,1.627,f+.007,2.44,1.089,WALNUT)
        self.oval(x,2.128,f+.012,1.22,.906,WALNUT,20)
        self.oval(x,2.128,f+.019,1.081,.756,'411F23',20)
        self.rect(x,1.633,f+.022,2.15,1.038,'411F23')
        for j in range(11):
            a=tau*(j+.5)/22
            self.b(x+1.241*cos(a),2.125+.922*sin(a),f+.04,.324,.376,.17,
                   ('F6BD7B','E6944A','F5AA63')[j%3],90+j*180/11+8.18)
        for s in (-1,1):
            for j in range(3):self.b(x+s*1.24,1.304+j*.365,f+.04,.313,.339,.17,HONEY)
        for i in range(-5,6):
            h=.47+.241*(1+sin(i*4))
            u=x+i*.178
            for j,c in enumerate(('FF3C1A','FF891B','FFE779')):
                self.oval(u,1.364+.22*h,f+.068+.006*j+.001*i,.133-.026*j,h*(.66-.143*j),c,8,i*4)
        self.block(x,1.098,f+.056,3.747,.185,.878,WALNUT,.04)
        self.block(x,1.204,f+.164,2.578,.06,.629,IRON)
        for i in (-1,0,1):self.country(x+.755*i,1.24,f+.271)
        self.rect(x,.556,f+.14,2.525,.655,IRON,.074)
        for j in range(2):
            for i in range(8-j):
                u=x+(i-3.5+.5*j)*.305
                self.dot(u,.425+.26*j,f+.193,.148,OAK,.136,8)
                self.oval(u,.425+.26*j,f+.263,.084,.081,HONEY,8)

    def island(self,x,z,w,d,h,color,label):
        self.b(x,h*.5,z,w-.19,h-.06,d-.18,color)
        self.block(x,.135,z,w-.11,.151,d-.113,WALNUT)
        for side in (-1,1):
            a=x+side*(w/2-.16)
            self.b(a,h/2,z,.118,h-.105,d-.10,OAK)
            self.b(a,h/2,z,.128,.133,d-.064,GOLD)
        self.block(x,h-.13,z,w-.085,.081,d-.072,GOLD)
        self.block(x,h-.032,z,w,.1,d,BREAD)
        self.board(x,h*.52,min(2.42,w-.72),.473,TEAL,HONEY,z+d/2-.009)
        self.type(label,x,h*.52,z+d/2+.043,.191,MILK)

    def rack(self,x,z):
        self.b(x,1.19,z-.51,4.,2.37,.145,WALNUT)
        for side in (-1,1):
            self.b(x+side*1.941,1.196,z,.146,2.39,1.195,OAK)
            self.rect(x+side*1.941,1.193,z+.612,.061,2.305,HONEY)
        for j in range(3):
            y=.331+j*.661
            self.block(x,y,z,4.115,.114,1.144,OAK)
            self.b(x,y+.084,z+.544,4.112,.097,.076,GOLD)
            for i in range(-2,3):
                self.country(x+i*.737,y+.078,z+.174,.95)
                self.rect(x+i*.737,y-.023,z+.596,.266,.122,MILK)
                self.rect(x+i*.737,y-.011,z+.603,.184,.026,WALNUT)
        self.board(x,2.343,4.105,.52,BRICK,WALNUT,z+.594)
        self.type('FRESH LOAVES',x,2.341,z+.635,.282,BREAD)
        # Tall woven bins with angled, diagonally scored baguettes.
        for u in (x-1.358,x+1.358):
            for i in (-1,0,1):
                top=1.195+.135*cos(i*3.9)
                self.bun(u+.234*i,top,z+.771,.126,.698,.111,'E89436',(7,0,-13*i))
                for j in range(4):
                    self.oval(u+(.231+j*.031)*i,top+.042+j*.123,z+.891+.005*j,.068,.025,BREAD,7,19)
            self.post(u,.467,z+.754,.398,.873,OAK,10,.484)
            for j in range(6):self.post(u,.177+.136*j,z+.754,.418+.014*j,.061,HONEY,10)

    def bench(self,x,z):
        self.island(x,z,3.92,1.54,.902,SAGE,'BAKING BENCH')
        # Heavy enamel stand mixer with open bowl and a wire whisk.
        u=x-1.314
        self.block(u,.971,z,.766,.088,.891,RUBY,.038)
        self.block(u,1.324,z-.308,.45,.744,.325,BRICK,.066)
        self.block(u,1.68,z,.687,.314,1.02,BERRY,.113)
        self.b(u,1.675,z+.505,.452,.076,.028,MILK)
        self.post(u,1.434,z+.197,.061,.245,IRON)
        self.post(u,1.165,z+.197,.237,.312,'91ADB1',12,.368)
        self.post(u,1.331,z+.197,.381,.06,'C7DDE0',12)
        self.disc(u,1.367,z+.197,.33,.33,BREAD)
        self.block(x+.197,.963,z,1.611,.061,1.103,OAK)
        self.bun(x+.247,1.01,z+.092,.488,.083,.346,BREAD)
        self.m.cyl((x+.198,1.128,z+.159),.084,.883,HONEY,10,rot=(0,0,90))
        self.rod((x-.482,1.128,z+.159),(x+.882,1.128,z+.159),.052,WALNUT)
        for j in range(3):
            self.bun(x-.198+.317*j,1.117,z-.322,.136,.119,.146,CREAM)
        for j in range(2):
            u=x+1.414
            self.block(u,1.212,z-.25+.557*j,.524,.572,.491,MILK,.057)
            self.block(u,1.55,z-.25+.557*j,.566,.125,.223,CREAM)
            self.rect(u,1.246,z+.561*j,.417,.214,GINGER)
            self.type('FLOUR',u,1.247,z+.011+.561*j,.093,MILK)

    def cakes(self,x,z):
        self.island(x,z,4.442,1.539,.752,'D56F62','LAYER CAKES')
        self.block(x,1.027,z-.389,4.281,.525,.633,PLUM)
        self.b(x,1.327,z-.389,4.308,.077,.697,CREAM)
        for i in range(-2,3):
            u=x+i*.819
            c=(PLUM,HONEY,'D97283',WALNUT,SAGE)[i+2]
            self.post(u,.808,z+.329,.364,.052,MILK,14)
            for j in range(2):
                self.post(u,.899+j*.142,z+.329,.311,.114,c,14)
                self.post(u,.968+j*.142,z+.329,.315,.041,MILK,14)
            for j in range(7):
                a=j*tau/7
                self.bun(u+.206*cos(a),1.184,z+.329+.206*sin(a),.075,.085,.075,
                         BERRY if j%2==0 else MILK,n=6)
            self.post(u,1.395,z-.38,.248,.055,MILK)
            self.post(u,1.528,z-.38,.228,.226,c,12,.246)
            self.post(u,1.673,z-.38,.255,.085,MILK,12,.22)
            self.bun(u,1.779,z-.38,.089,.102,.087,BERRY)
            self.rect(u,1.027,z-.049,.362,.186,CREAM)
            self.rect(u,1.046,z-.043,.245,.047,PLUM)
            self.rect(u,.987,z-.043,.153,.029,GINGER)

    def cart(self,x,z):
        for side in (-1,1):
            u=x+side*1.165
            self.b(u,.548,z,.11,.523,1.006,OAK)
            for axis in (-1,1):
                self.dot(u,.33,z+.502*axis,.325,IRON,.14,12)
                self.dot(u,.33,z+.502*axis,.249,HONEY,.156,12)
                self.dot(u,.33,z+.502*axis,.075,WALNUT,.177,8)
        self.block(x,.786,z,3.313,.172,1.146,WALNUT)
        self.b(x,.896,z,3.277,.055,1.126,BREAD)
        self.board(x,.516,1.682,.41,BRICK,HONEY,z+.54)
        self.type('CROISSANTS',x,.516,z+.592,.178,MILK)
        self.rod((x-1.76,1.15,z-.476),(x-1.76,1.15,z+.476),.065,TEAL)
        for side in (-1,1):
            self.rod((x-1.76,1.15,z+side*.43),(x-1.56,.761,z+side*.43),.035,GOLD)
        for lane in (-1,1):
            v=z+lane*.261
            self.block(x,.957,v,3.168,.041,.48,OAK)
            for i in range(-2,3):
                u=x+i*.611
                for k in range(-3,4):
                    r=.182-.041*abs(k)
                    self.bun(u+k*.075,1.08-.012*abs(k),v-.042+.016*k*k,
                             .077 if abs(k)<3 else .049,r*.81,r,(CRUST,HONEY)[k%2],
                             (0,-k*14,0),n=7)

    def preserves(self,x,z):
        self.island(x,z,3.321,1.21,.827,BRICK,'HONEY + JAM')
        self.b(x,.985,z-.296,3.186,.277,.532,OAK)
        for j in range(2):
            v=z+.267-.577*j
            y=.852+j*.274
            for i in range(-3,4):
                u=x+i*.447
                col=HONEY if j else [BERRY,PLUM,GINGER][(i+3)//3]
                self.post(u,y+.165,v,.174,.326,col,10)
                self.post(u,y+.338,v,.185,.057,MILK if j else BRICK,10)
                self.post(u,y+.389,v,.156,.046,TEAL,10)
                self.oval(u,y+.178,v+.178,.119,.086,MILK,8)
                self.oval(u,y+.178,v+.183,.056,.053,CRUST if j else BERRY,6)


def build():
    bakery = Bakery()
    bakery.shell_room()
    places = stops()
    for row in places:
        x,z,w,d,_=row['box']
        bakery.disc(x,.005,z,w*.546,d*.585,'B57646',16)
        bakery.disc(x,.007,z,w*.482,d*.561,'975731',16)
    bakery.front_counter()
    for row, decorate in zip(places[1:], (bakery.furnace,bakery.rack,bakery.bench,
                                         bakery.cakes,bakery.cart,bakery.preserves)):
        decorate(*row['box'][:2])
    return bakery.m, places
