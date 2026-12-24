"""Six dishes for the family table. Each base shares the origin of meal.glb."""
from math import cos, pi, sin
from kitchen import (Kitchen, PAPER, GOLD, LIME, LEAF, CREAM, SUN, CHERRY,
                     MILK, RUBY, TEAL, GLASS, SALMON)


class Dish(Kitchen):
    def herbs(self,x,y,z):
        for a,c in ((0,LIME),(2.2,LEAF),(4.46,'61BD47')):
            self.m.ball((x+.058*cos(a),y,z+.058*sin(a)),(.088,.019,.039),c,
                        6,3,(0,-a*180/pi,0))

    def apple_bit(self,x,y,z,angle):
        self.box(x,y,z,.139,.123,.128,'FFDE93',.024,angle)
        self.box(x,y+.056,z,.135,.034,.124,CHERRY,.014,angle)

    def bowl(self,col,food):
        # Glazed foot ring, wide belly and a contrasting painted lip.
        self.post(0,.036,0,.295,.066,'235970',16)
        self.post(0,.128,0,.291,.141,col,16,.426)
        self.post(0,.285,0,.426,.176,col,16,.52)
        self.post(0,.381,0,.523,.035,CREAM,16,.536)
        self.post(0,.416,0,.536,.037,col,16,.54)
        self.post(0,.441,0,.541,.026,PAPER,16)
        self.post(0,.451,0,.483,.018,food,16)
        for i in range(12):
            a=i*pi/6
            self.m.ball((.477*cos(a),.294,.477*sin(a)),(.049,.048,.049),MILK,5,3)

    def pasta(self):
        self.plate()
        self.m.ball((0,.196,0),(.462,.112,.433),'CF5723',12,4)
        # Thin hand-wound noodles, with a warm tomato sauce in between.
        for j in range(3):
            previous=None
            for i in range(45):
                a=i*.348+j*2*pi/3
                r=.429-i*.0056+.017*sin(a*4+j)
                x,z=r*cos(a),r*sin(a)
                y=.24+.0029*i+.022*sin(3*a+j)
                ring=[]
                for k in range(5):
                    t=k*2*pi/5
                    ring.append((x+.026*cos(t)*cos(a),y+.027*sin(t),z+.026*cos(t)*sin(a)))
                c=('E99020','FFBF37','FAD256')[j]
                if previous is None:self.m.poly(ring[::-1],c)
                else:
                    for k in range(5):
                        self.m.quad(previous[k-1],previous[k],ring[k],ring[k-1],c)
                previous=ring
            self.m.poly(previous,c)
        for i in range(9):
            a=i*pi*2/9
            x=.397*cos(a)
            z=.364*sin(a)
            self.box(x,.286,z,.103,.091,.094,CHERRY,.021,i*31)
        for j in range(4):
            x=-.238+.145*j
            y=.406+.045*(1 if j in (1,2) else 0)
            z=-.055+.051*j
            self.box(x,y,z,.164,.104,.277,'BF6228',.042,-13)
            self.box(x,y+.047,z,.134,.027,.250,'F6B470',.012,-13)
            for k in (-1,1):
                self.box(x-.012*k,y+.062,z+.05*k,.122,.009,.021,'9F4D2C',.004,14)
        self.herbs(.043,.521,.053)

    def fruit_bowl(self):
        self.bowl('CE4A6A',MILK)
        self.m.ball((-.03,.442,.039),(.436,.108,.382),PAPER,12,4)
        for j,(x,z) in enumerate([(-.32,.081),(-.252,-.125),(-.203,.285),
                                  (-.132,.046),(-.039,-.264),(.174,-.28)]):
            self.apple_bit(x,.522,z,25*j)
        for j,(x,z) in enumerate([(.041,.311),(.22,.20),(.31,.036),
                                  (.175,-.086),(-.013,.093)]):
            y=.516+j*.013
            self.post(x,y,z,.117,.084,'F8CF56',9)
            self.post(x,y+.044,z,.096,.012,'FFF1AD',9)
            for k in range(3):
                a=k*2*pi/3
                self.post(x+.029*cos(a),y+.052,z+.029*sin(a),.012,.008,'C78340',5)
        self.herbs(.001,.64,-.031)

    def fish(self):
        self.plate()
        # A browned fillet on crisp potato rounds.
        for j in range(6):
            a=.112+j*.54
            x,z=.321*cos(a),.313*sin(a)+.042
            y=.198+j*.022
            self.post(x,y,z,.143,.067,'B7652D',10)
            self.post(x,y+.032,z,.135,.026,'F6A82E',10,.126)
            self.post(x,y+.045,z,.112,.014,'FFE075',10)
        self.box(-.018,.284,-.123,.774,.208,.348,'6B5644',.068,-14)
        self.box(-.018,.343,-.123,.762,.174,.351,SALMON,.075,-14)
        self.box(-.018,.422,-.123,.66,.039,.276,'DE702F',.018,-14)
        for j in range(5):
            x=-.269+j*.125
            self.box(x,.442,-.123+x*.252,.031,.009,.277,'804222',.004,9)
        self.box(-.113,.471,-.166,.17,.071,.154,SUN,.017,22)
        self.herbs(.118,.476,-.053)

    def congee(self):
        self.bowl(TEAL,'EDC481')
        self.m.ball((0,.448,0),(.465,.088,.465),'FFEABD',12,4)
        for j in range(24):
            # A sparse spiral of rice grains.
            a=j*2.4
            r=.418*((j+.5)/24)**.5
            y=.537-r*r*.26
            self.m.ball((r*cos(a),y,r*sin(a)),(.061,.021,.029),PAPER,6,3,(0,37*j,0))
        for j in range(12):
            a=j*2.4
            r=.376*((j+.4)/12)**.5
            self.box(r*cos(a),.552-r*r*.243,r*sin(a),.115,.082,.112,
                     ('F06A24','F5911C')[j%2],.018,j*27)
        self.herbs(.014,.608,-.021)

    def cheese_toast(self):
        self.plate()
        # Keep a clear line between the two halves.
        for i in (-1,1):
            x=i*.187
            self.box(x,.231,0,.315,.128,.609,'984921',.043,0)
            self.box(x,.292,0,.302,.044,.574,'E59138',.018,0)
            self.box(x,.322,0,.299,.044,.566,'FFCC37',.017,0)
            self.m.ball((x+i*.14,.299,.089),(.046,.083,.056),GOLD,7,4)
            for j in (-1,1):
                z=j*.142
                self.post(x,.361,z,.132,.054,RUBY,10)
                self.post(x,.391,z,.121,.018,'F44322',10)
                for k in range(3):
                    a=k*2*pi/3
                    self.post(x+.063*cos(a),.401,z+.063*sin(a),.026,.014,'FF9261',6)
            self.herbs(x,.418,-.001)

    def punch(self):
        # Two individual fruit punches on the same porcelain serving tray.
        self.plate()
        for s in (-1,1):
            x,z=s*.237,s*.078
            self.post(x,.196,z,.173,.063,'80C5CD',12)
            self.post(x,.23,z,.152,.025,GLASS,12)
            self.post(x,.349,z,.149,.229,'D65639',12,.176)
            self.post(x,.54,z,.176,.154,'F3862A',12,.194)
            self.post(x,.657,z,.194,.086,'FFBE2A',12,.198)
            self.post(x,.704,z,.207,.038,GLASS,12)
            self.post(x,.724,z,.171,.019,GOLD,12)
            self.apple_bit(x-.064*s,.742,z+.044,34*s)
            self.box(x+.043*s,.755,z-.049,.122,.083,.138,'FFE47F',.022,17)
            for y in (.304,.427,.555):
                self.oval(x+.069,y,z+.163,.024,.032,CREAM,6,-23)
            # Orange wheels on the rim and striped paper straws.
            u=x+s*.174
            self.dot(u,.743,z,.151,'F2781C',.061,12)
            self.dot(u,.743,z+.036,.131,CREAM,.016,12)
            self.dot(u,.743,z+.048,.115,'FFAD29',.014,12)
            for j in range(3):self.b(u,.743,z+.06,.012,.24,.007,CREAM,j*60)
            for j in range(6):
                y=.709+.059*j
                self.rod((x-.019*s*j,y,z-.108),(x-.019*s*(j+1),y+.059,z-.108),
                         .021,(PAPER,CHERRY)[j%2],6)


if __name__=='__main__':
    for i,method in enumerate(('pasta','fruit_bowl','fish','congee','cheese_toast','punch'),1):
        dish=Dish()
        getattr(dish,method)()
        print(method,dish.m.save('meal'+str(i)))
