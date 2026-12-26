"""The Bloom conservatory. +Z looks out through the cutaway street entrance."""
from math import cos, sin, pi, tau
from random import Random

from interiors import Interior
from houses import tint

FIR, JADE, MINT = '175249', '338575', '9BCDB1'
WINE, ROSE, BLUSH, PALE = '8C3650', 'EC677B', 'FFABAB', 'FFDDCB'
OAK, WALNUT, CANE, PAPER, GOLD = 'AB613B', '693837', 'E4A864', 'FFF7DE', 'FFC052'
GREENS = ('34705A', '5B9E54', '90BB57', '267763', 'ABC95A')
PINK = ('D63358','F06279','FF93AA')
PEACH = ('FF9665','FF6857','FCCC89')
GARDEN = ('E7779A','D379B4','B97CD0')
SUN = ('FFC226','FFD741','FFAA1F')


def stop(en, zh, line, cn, box, stand):
    return dict(en=en, zh=zh, line=line, cn=cn, box=box, stand=stand)


class Conservatory(Interior):
    def __init__(self):
        super().__init__()
        self.rng = Random(1018)

    def plaque(self,x,label,y,z,w,h,bg,trim):
        self.b(x,y,z,w,h,.094,trim)
        self.rect(x,y,z+.055,w-.078,h-.062,bg,.037)
        self.type(label,x,y,z+.071,min(h*.6,(w-.156)/(.82*len(label))),PAPER)

    def shadow(self,x,z,w,d):
        for i,t in enumerate((1,.84)):
            self.m.poly([(x+sin(tau*j/16)*w*t,.003+i*.002,z+cos(tau*j/16)*d*t)
                         for j in range(16)],('D49A71','BB7956')[i])

    def leaf(self,x,y,z,angle,r,h,w,c):
        u,v=cos(angle),sin(angle)
        tip=(x+u*r,y+h,z+v*r)
        ridge=(x+u*r*.58,y+h*.72+w*.65,z+v*r*.58)
        for side in (-1,1):
            p=(x+u*r*.42+v*w*side,y+h*.55,z+v*r*.42-u*w*side)
            col=c if side==1 else tint(c,.84)
            for a,b in [((x,y,z),ridge),(ridge,tip)]:
                self.m.tri(a,b,p,col)
                self.m.tri(b,a,p,col)

    def bloom(self,x,y,z,r,color,kind='daisy'):
        # Tilt the corollas up toward the shop window. A separate centre sits
        # in front of a ring of folded petals, even when seen from above.
        count={'sun':11,'rose':6,'daisy':7}[kind]
        tilt=self.rng.uniform(.43,1.04)
        u,v=cos(tilt),sin(tilt)
        def point(a,length,lift=0.):
            return (x+r*length*cos(a),y+r*(length*sin(a)*u+v*lift),z+r*(-length*sin(a)*v+u*lift))
        phase=self.rng.random()*tau
        for i in range(count):
            a=phase+tau*i/count
            wide=pi/count
            col=color if i%2 else tint(color,.91)
            rim=.47 if kind=='rose' else .17
            petals=[point(a,.11),point(a-wide,.66),point(a-.57*wide,1,rim),
                    point(a+.57*wide,1,rim),point(a+wide,.66)]
            self.m.poly(petals,col)
            self.m.poly(petals[::-1],col)
        if kind=='rose':
            self.m.ball((x,y+.23*r*v,z+.23*r*u),(.54*r,.54*r,.54*r),tint(color,1.12),6,3)
            self.m.poly([point(phase+i*tau/5,.25,.80) for i in range(5)],WINE)
        else:
            self.m.poly([point(phase+i*tau/9,.42 if kind=='sun' else .31,.18)
                         for i in range(9)],WALNUT if kind=='sun' else GOLD)
            if kind=='sun':
                self.m.poly([point(phase+i*tau/7,.25,.21) for i in range(7)],'B86627')

    def vessel(self,x,y,z,r,h,color):
        self.post(x,y+h*.46,z,r*.69,h*.92,color,10,r)
        self.post(x,y+h*.929,z,r*1.05,h*.142,tint(color,.92),10)
        self.post(x,y+h+.005,z,r*.91,.014,WALNUT,10)

    def bunch(self,x,y,z,s,palette,kind='daisy',n=5):
        for i in range(8):
            self.leaf(x,y,z,tau*i/8,.37*s,(.23+.08*(i%2))*s,.094*s,GREENS[i%5])
        for j in range(n):
            a=tau*j/(n-1)
            r=0 if j==n-1 else s*self.rng.uniform(.195,.278)
            dx,dz=r*cos(a),r*sin(a)
            h=s*(.68 if j==n-1 else self.rng.uniform(.37,.51)-.29*dz/s)
            self.rod((x,y-.04,z),(x+dx,y+h,z+dz),.014*s,FIR,4)
            self.bloom(x+dx,y+h,z+dz,s*(.177 if kind=='sun' else .155),palette[j%3],kind)

    def potted(self,x,y,z,s,color):
        self.vessel(x,y,z,.22*s,.366*s,color)
        for i in range(12):
            self.leaf(x,y+.36*s,z,2.4*i,(.41-i*.018)*s,
                      (.21+.06*i+self.rng.uniform(-.1,.1))*s,.112*s,GREENS[i%5])

    def bow(self,x,y,z,r,c):
        for side in (-1,1):
            self.m.ball((x+side*.54*r,y+.12*r,z),(.58*r,.335*r,.24*r),c,6,3,rot=(0,0,side*21))
            self.b(x+.39*r*side,y-.46*r,z-.045*r,.29*r,1.13*r,.074*r,c,side*29)
        self.m.ball((x,y,z+.13*r),(.27*r,.27*r,.235*r),tint(c,.86),6,3)

    def room_shell(self):
        self.b(0,-.195,2,17.4,.35,12,OAK)
        # Staggered planks meet the tiled threshold.
        for j in range(24):
            z=-3.75+j*.5
            a=-8.7
            while a<8.69:
                b=min(a+self.rng.uniform(1.8,3.95),8.7)
                if 8.7-b<.65:b=8.7
                self.b((a+b)/2,-.022,z,b-a-.013,.044,.489,self.rng.choice(('F5C998','F5C28F','EBBA8D','F3C190')))
                a=b
        self.b(0,2.21,-3.919,17.4,4.42,.162,PALE)
        self.b(0,.52,-3.784,17.28,1.04,.12,JADE)
        self.b(0,1.022,-3.707,17.28,.108,.162,CANE)
        self.b(0,4.292,-3.777,17.372,.207,.26,FIR)
        self.b(0,4.126,-3.754,17.31,.064,.245,GOLD)
        for side in (-1,1):
            x=side*8.61
            self.b(x,2.2,-2,.18,4.4,4,JADE)
            self.pane(x-side*.112,2.38,-2,3.51,2.72,PAPER,side=1 if side<0 else 3,arch=.63,split=3)
            self.b(x,4.292,-2,.18,.207,4,FIR)
            self.b(x,.302,4,.18,.604,8,MINT)
            self.b(x,.617,4,.18,.073,8,FIR)
            for k in range(24):
                self.b(x-side*.08,.288,.15+.33*k,.045,.572,.035,JADE)
            for k in (0,1):
                self.glasshouse(side*(3.831+3.04*k))
        self.board(0,2.892,4.366,2.134,FIR,CANE,-3.606)
        self.type('BLOOM',0,2.986,-3.51,.696,PAPER)
        self.type('FLOWER SHOP',0,2.298,-3.51,.215,'FFD497')
        for i in range(-3,4):
            self.oval(i*.194,3.555,-3.51,.061 if i==0 else .03,.058 if i==0 else .03,GOLD,6)
        for side in (-1,1):
            self.bloom(side*1.721,3.43,-3.467,.296,BLUSH)
            self.bloom(side*1.849,3.14,-3.443,.153,GOLD)
            for n in range(2):
                x=side*(2.327+n*3.044)
                y=3.05-.25*n
                self.rod((x,y,-1.54),(x,4.26,-1.54),.022,WALNUT,6)
                self.post(x,y,-1.54,.127,.209,GOLD,8)
                self.post(x,y-.183,-1.54,.361,.31,JADE,10,.124)
                self.post(x,y-.339,-1.54,.368,.042,GOLD,10)
                self.m.ball((x,y-.347,-1.54),(.19,.171,.19),'FFF4A0',8,4)
        self.rug(0,2.285,3.234,4.172,'D35E69',PAPER)
        self.rug(0,6.789,3.37,1.434,JADE,PAPER)
        for i in range(8):
            self.m.poly([(sin(tau*i/8)*.405+sin(tau*j/8)*.191,.035,
                          2.285+cos(tau*i/8)*.405+cos(tau*j/8)*.191) for j in range(8)],PALE)
        self.post(0,.036,2.285,.229,.01,GOLD)

    def glasshouse(self,x):
        z=-3.69
        def arch(w,bottom,cap,r,c,depth):
            pts=[(-w,bottom),(w,bottom)]+[(w*cos(j*pi/16),cap+r*sin(j*pi/16)) for j in range(17)]
            self.face((x,0,z+depth),pts,c)
        arch(1.452,1.11,2.843,1.20,FIR,0)
        arch(1.383,1.179,2.843,1.121,PAPER,.015)
        arch(1.317,1.21,2.843,1.047,'9EE4DF',.03)
        self.rect(x,1.741,z+.039,2.628,1.057,'CBEEDB')
        self.oval(x-.584,2.845,z+.043,.29,.29,'FFF2B2',12)
        for i in range(-4,5):
            self.oval(x+i*.27,1.851,z+.05+i*.001,.224,.355+.186*sin(4*i),'8CC081',9)
        self.rect(x,1.424,z+.062,2.626,.367,JADE)
        for a in (pi*.25,pi*.5,pi*.75):
            self.rod((x,2.843,z+.076),(x+1.345*cos(a),2.843+1.068*sin(a),z+.076),.031,PAPER,5)
        for dx in (-.663,0,.663):
            self.b(x+dx,2.015,z+.078,.042,1.672,.058,PAPER)
        for y in (2.843,2.01):
            self.b(x,y,z+.078,2.738,.063,.058,PAPER)
        self.b(x,1.157,z+.078,2.952,.137,.422,CANE)
        for side in (-1,1):
            for i in range(7):
                u=x+side*(1.419-.226*sin(.75*i))
                v=4.135-i*.165
                if i:self.rod(last,(u,v,z+.15),.014,FIR,4)
                self.oval(u-.043,v,z+.168,.075,.144,GREENS[i%5],7,-35)
                self.oval(u+.055,v+.031,z+.172,.078,.152,GREENS[(i+3)%5],7,34)
                last=(u,v,z+.15)

    def desk_top(self,x,z,w,d,h):
        self.shadow(x,z,w*.612,d*.68)
        for a in (-1,1):
            for b in (-1,1):
                self.b(x+a*(w*.5-.155),h*.47,z+b*(d*.5-.136),.135,h*.94,.146,OAK)
        self.b(x,h-.174,z,w-.184,.212,d-.165,FIR)
        self.b(x,h-.068,z,w,.136,d,CANE)
        self.b(x,h-.122,z,w+.016,.032,d+.02,GOLD)
        self.b(x,.23,z,w-.187,.11,d-.161,OAK)

    def counter_area(self):
        self.counter(JADE,FIR,'FFE2AD',w=3.904,flowers=False)
        self.plaque(0,'BLOOM',.535,-.545,1.718,.52,FIR,GOLD)
        self.vessel(-1.43,1.069,-1.012,.186,.29,ROSE)
        self.bunch(-1.43,1.359,-1.012,.81,PINK,'rose')
        self.b(-.72,1.096,-1.081,.462,.063,.324,FIR)
        self.b(-.744,1.138,-1.061,.438,.021,.295,PAPER)
        for i in range(3):self.patch(-.76,1.153,-1.176+i*.083,.273,.018,ROSE)

    def cutting(self):
        x=-5.452
        for k in range(3):
            z=-2.94+k*.96
            h=1.405-k*.408
            self.b(x,h*.5,z,5.292,h,.948,OAK)
            self.b(x,h*.5,z+.47,5.096,h-.14,.026,JADE)
            self.b(x,h-.034,z,5.35,.081,.969,CANE)
            for i in range(6):
                u=x+(i-2.5)*.87
                self.vessel(u,h+.007,z,.289,.385,PAPER if i%2 else MINT)
                self.bunch(u,h+.392,z,.985,
                           ((PINK,PEACH,GARDEN),(PEACH,SUN,PINK),(GARDEN,PINK,PEACH))[k][i//2],
                           'rose' if k!=1 else 'daisy',6)
        self.plaque(x,'FRESH CUT',.299,-.513,2.202,.412,FIR,PAPER)

    def wrapping(self):
        x=5.371
        self.desk_top(x,-1.176,4.87,1.272,1.07)
        self.b(x,.792,-.608,4.302,.304,.117,JADE)
        self.plaque(x,'WRAP',.786,-.524,1.729,.389,ROSE,PAPER)
        # Ribbon spools on a brass rail, paper rolls and a cutting mat.
        for j in (-1,1):
            self.post(x+j*1.071,1.651,-1.56,.055,1.166,FIR)
        self.rod((x-1.14,2.108,-1.56),(x+1.14,2.108,-1.56),.037,GOLD)
        for i,c in enumerate((ROSE,GOLD,MINT,'ADE1FF',WINE,BLUSH,JADE)):
            u=x+(i-3)*.283
            for offset,r,w,col in [(0,.196,.193,c),(-.11,.22,.031,PAPER),(.11,.22,.031,PAPER)]:
                self.m.cyl((u+offset,2.108,-1.56),r,w,col,10,rot=(0,0,90))
            self.b(u,1.924-i*.023,-1.369,.149,.35+.046*i,.021,c)
        self.b(x,1.084,-.953,1.792,.027,.735,MINT)
        for i in range(10):self.patch(x-.80+.178*i,1.099,-.953,.012,.72,FIR)
        for i in range(4):self.patch(x,1.101,-1.237+i*.176,1.73,.013,FIR)
        self.b(x-.06,1.121,-.949,.991,.026,.497,PALE)
        self.b(x-.06,1.139,-.949,.094,.017,.497,WINE)
        self.bow(x-.06,1.194,-.867,.153,ROSE)
        for side in (-1,1):
            self.vessel(x+side*1.762,1.07,-1.207,.319,.39,FIR)
            for k,c in enumerate((ROSE,CANE,BLUSH,GOLD,PAPER)):
                u=x+side*1.762+.171*cos(k*tau/5)
                v=-1.207+.171*sin(k*tau/5)
                self.post(u,1.783,v,.082,.976+.117*(k%3),c,9)
                self.post(u,2.275+.0585*(k%3),v,.053,.012,WALNUT,9)
            self.potted(x+side*1.634,0,-3.027,1.637,ROSE)
        for k in range(6):
            self.b(x+(k-2.5)*.464,.507,-1.095,.412,.425,.574,PALE if k%2 else ROSE)
            self.b(x+(k-2.5)*.464,.679,-1.095,.438,.102,.608,PAPER)

    def cart(self,x,z):
        self.shadow(x,z,2.074,.933)
        for side in (-1,1):
            for front in (-1,1):
                u,v=x+1.16*side,z+.493*front
                self.m.cyl((u,.387,v),.378,.1,WALNUT,14,rot=(90,0,0))
                self.m.cyl((u,.387,v),.313,.12,CANE,14,rot=(90,0,0))
                for k in range(4):self.b(u,.387,v+front*.065,.048,.601,.031,PAPER,k*45)
                self.m.cyl((u,.387,v),.085,.17,ROSE,8,rot=(90,0,0))
            self.post(x+1.422*side,1.39,z-.456,.043,2.023,JADE)
        self.b(x,.659,z,3.098,.253,1.232,FIR)
        self.b(x,.793,z,3.199,.097,1.288,CANE)
        for j in range(4):
            u=x+(j-1.5)*.751
            self.vessel(u,.846,z,.264,.394,MINT if j%2 else PAPER)
            self.bunch(u,1.239,z,1.063,SUN,'sun',4)
        self.rod((x-1.422,2.27,z-.456),(x+1.422,2.27,z-.456),.026,JADE)
        for j in range(9):
            u=x+.283*(j-4)
            self.m.tri((u-.134,2.255,z-.43),(u,2.026,z-.43),(u+.134,2.255,z-.43),(ROSE,GOLD,MINT)[j%3])
        self.plaque(x,'SUNFLOWERS',.617,z+.65,1.736,.361,ROSE,PAPER)

    def greenery(self,x,z):
        for i in range(3):
            u=x+(i-1)*1.218
            h=(.339,.726,.524)[i]
            self.shadow(u,z,.778,.711)
            self.post(u,h*.46,z,.552,h*.91,JADE,14)
            self.post(u,h*.963,z,.596,.089,CANE,14)
            self.potted(u,h*.963+.046,z,(1.284,1.559,1.072)[i],(ROSE,PAPER,GOLD)[i])
        self.plaque(x,'GROW',.352,z+.556,.865,.328,FIR,GOLD)

    def gifts(self,x,z):
        self.desk_top(x,z,3.754,1.262,.672)
        for i in range(4):
            u=x+(i-1.5)*.853
            c=(JADE,ROSE,GOLD,WINE)[i]
            h=(.358,.468,.318,.412)[i]
            self.b(u,.672+h*.5,z,.696,h,.634,c)
            self.b(u,.742,z,.716,.139,.664,tint(c,.864))
            self.vessel(u,.643+h,z,.253,.091,c)
            self.bunch(u,.734+h,z,.854,(GARDEN,PEACH,PINK,GARDEN)[i],'rose',7)
            self.b(u,.665+h*.5,z+.337,.089,h,.017,PAPER)
            self.bow(u,.732+h*.54,z+.365,.165,PAPER)
        self.plaque(x,'GIFTS',.493,z+.591,1.178,.34,JADE,GOLD)

    def bouquets(self,x,z):
        self.desk_top(x,z,3.756,1.31,.644)
        for j,palette in enumerate((PINK,PEACH,GARDEN,SUN)):
            u=x+(j-1.5)*.86
            self.post(u,.763,z,.244,.237,JADE,9,.201)
            self.post(u,1.063,z,.119,.565,PALE if j%2 else PAPER,7,.392)
            for k in (-1,1):
                self.b(u+k*.168,1.18,z+.185,.309,.295,.034,PALE if j%2 else PAPER,k*25)
            self.bunch(u,1.253,z,.973,palette,'rose' if j<3 else 'sun',6)
            self.bow(u,.979,z+.24,.195,ROSE if j%2==0 else JADE)
        self.plaque(x,'BOUQUETS',.491,z+.642,1.684,.352,WINE,GOLD)


def build():
    shop=Conservatory()
    shop.room_shell()
    shop.counter_area()
    shop.cutting()
    shop.wrapping()
    shop.cart(-5.49,2.304)
    shop.greenery(5.49,2.24)
    shop.gifts(-5.36,5.67)
    shop.bouquets(5.36,5.67)
    return shop.m, [
        stop('Flower counter','Flower counter','Could I order a bouquet for tomorrow?','Order · bouquet · tomorrow',
             [0,-1.04,4.12,1.22,2.13],[0,.73]),
        stop('Fresh-cut flowers','Fresh-cut flowers','Which flowers came in this morning?','Flowers · came · morning',
             [-5.452,-1.974,5.48,3.2,2.79],[-5.45,.61]),
        stop('Wrapping station','Wrapping station','Could you wrap these in pink paper?','Wrap · these · paper',
             [5.371,-2.08,4.97,3.36,2.42],[5.37,.61]),
        stop('Sunflower cart','Sunflower cart','Do you sell sunflowers by the stem?','Sell · sunflowers · stem',
             [-5.49,2.304,3.35,1.58,2.43],[-5.49,3.81]),
        stop('Houseplants','Houseplants','How often should I water this plant?','Often · water · plant',
             [5.49,2.24,3.77,1.63,2.86],[5.49,3.81]),
        stop('Flower boxes','Flower boxes','Can I add a handwritten card?','Add · handwritten · card',
             [-5.36,5.67,3.87,1.50,2.04],[-5.36,7.1]),
        stop('Hand-tied bouquets','Hand-tied bouquets','Could you tie it with a green ribbon?','Tie · green · ribbon',
             [5.36,5.67,3.87,1.52,2.24],[5.36,7.1]),
    ]
