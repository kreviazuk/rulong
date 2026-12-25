"""Fresh Market cutaway. Run python3 -B art/market_hall.py from MapleBay.

Shelf centres, clearances, counters and floor perimeter match the walkable store.
The mesh contains fixtures, not stock. Goods, people and the mural are added at
runtime, so restocking a product never requires rebuilding this room.
"""
from functools import lru_cache
from math import sin, cos, tau, radians
from pathlib import Path
from random import Random

from fontTools.pens.basePen import BasePen
from fontTools.ttLib import TTFont

import mesh
from mesh import Model, transform
from groceries import shopping_cart

ROOT = Path(__file__).resolve().parents[1]
IVORY, MILK, WHITE = 'ffe1aa', 'fff0ce', 'fffbe9'
PINE, BAY, MINT, AQUA = '144641', '167869', '55baa0', 'b7e8ce'
OAK, MAPLE, HONEY, WOOD = 'ab5e31', 'e4934d', 'f8ba6b', '673b2c'
SUN, PAPRIKA, APPLE = 'ffba2f', 'f76b37', 'd73e35'
INK, STEEL, SILVER, GLASS = '243a41', '6e9294', 'bfd7d2', '9bdfeb'
LEAF = ('30824a', '68a83f', 'a5ce48', '1d6646')
GROUND = .065
rng = Random(47)
m = Model()


def box(x, y, z, w, h, d, c, edge=0, rot=(0, 0, 0)):
    m.box((x, y, z), (w, h, d), c, rot=rot, bevel=edge)


def post(x, y, z, r, h, c, n=10, top=None):
    m.cyl((x, y, z), r, h, c, n, top)


def floor(x, y, z, w, d, c):
    a, b = w*.5, d*.5
    m.quad((x-a,y,z+b), (x+a,y,z+b), (x+a,y,z-b), (x-a,y,z-b), c)


def contact(x, z, w, d):
    # Painted contact shadows also work at the mobile no-shadow quality setting.
    floor(x,.066,z,w+.23,d+.23,'d4b391')
    floor(x,.068,z,w+.088,d+.088,'b38762')


class Pen(BasePen):
    """Flatten only the small set of capitals used by the painted shop signs."""
    def __init__(self, glyphs):
        super().__init__(glyphs)
        self.outlines = []

    def _moveTo(self, pt):
        self.outlines.append([pt])

    def _lineTo(self, pt):
        self.outlines[-1].append(pt)

    def _qCurveToOne(self, ctrl, pt):
        start = self.outlines[-1][-1]
        for t in (.5, 1):
            self._lineTo(tuple(round(a*(1-t)**2+2*b*t*(1-t)+c*t*t)
                               for a,b,c in zip(start,ctrl,pt)))


font = TTFont(ROOT/'assets/maple.ttf')
glyphs = font.getGlyphSet()
cmap = font.getBestCmap()
em = font['OS/2'].sCapHeight


@lru_cache(None)
def glyph(ch):
    outline = Pen(glyphs)
    shape = glyphs[cmap[ord(ch)]]
    shape.draw(outline)
    # Scan between contour vertices. Alternating intercept pairs preserve the
    # open counters in B, P, O etc. Signs require no fonts or textures in game.
    bands, edges, ys = [], [], set()
    for path in outline.outlines:
        for (x,y),(u,v) in zip(path, path[1:]+path[:1]):
            if y == v:
                continue
            slope = (u-x)/(v-y)
            edges.append((min(y,v),max(y,v),x-slope*y,slope))
            ys.update([y,v])
    levels = sorted(ys)
    for a,b in zip(levels,levels[1:]):
        cross = sorted((k+s*a,k+s*b) for lo,hi,k,s in edges if lo<=a and hi>=b)
        for (l,u),(r,v) in zip(cross[::2],cross[1::2]):
            bands.append([(x/em,y/em-.5) for x,y in [(l,a),(r,a),(v,b),(u,b)]])
    return shape.width/em, bands


class Print:
    """A small painted surface. Positive depth sits in front of the canvas."""
    def __init__(self,x,y,z,rot=(0,0,0)):
        self.xyz = transform((x,y,z),rot)

    def shape(self, pts, c, d=0):
        m.poly([self.xyz((x,y,d)) for x,y in pts],c)

    def rect(self,x,y,w,h,c,d=0,angle=0):
        ca,sa = cos(radians(angle)),sin(radians(angle))
        self.shape([(x+i*w*ca-j*h*sa,y+i*w*sa+j*h*ca)
                    for i,j in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]],c,d)

    def oval(self,x,y,w,h,c,d=0,angle=0,n=12):
        ca,sa = cos(radians(angle)),sin(radians(angle))
        ring = [(cos(tau*i/n)*w,sin(tau*i/n)*h) for i in range(n)]
        self.shape([(x+i*ca-j*sa,y+i*sa+j*ca) for i,j in ring], c, d)

    def title(self,text,x,y,h,c,d=0,spacing=.09):
        cells = [glyph(ch) for ch in text]
        start = x-h*(sum(w for w,_ in cells)+spacing*(len(cells)-1))*.5
        for width,quads in cells:
            for quad in quads:
                self.shape([(start+u*h,y+v*h) for u,v in quad],c,d)
            start += (width+spacing)*h

    def apple(self,x,y,s,d=.012):
        for side in (-1,1):
            self.oval(x+side*.181*s,y-.088*s,.312*s,.394*s,APPLE,d+.003*side,side*-12)
        self.rect(x,y+s*.313,s*.086,s*.303,WOOD,d+.005,-20)
        self.oval(x+s*.245,y+s*.403,s*.208,s*.112,LEAF[1],d+.008,22)
        self.oval(x-s*.239,y+s*.045,s*.058,s*.128,WHITE,d+.009,-27,8)


def plant(x,y,z,s,c=OAK):
    post(x,y+.21*s,z,.216*s,.42*s,c,9,.298*s)
    post(x,y+.37*s,z,.319*s,.11*s,HONEY,9)
    post(x,y+.416*s,z,.276*s,.034*s,WOOD,9)
    for j in range(10):
        u,v = sin(j*tau/10),cos(j*tau/10)
        r = (.43 if j%2 else .23)*s
        h = (.68 if j%2 else 1.06)*s*rng.uniform(.72,1.06)
        root = (x,y+.40*s,z)
        ridge = (x+.37*u*r,y+.40*s+h*.72,z+.37*v*r)
        tip = (x+u*r,y+.40*s+h,z+v*r)
        for i in (1,-1):
            edge = (x+.52*u*r+i*.119*s*v,y+.40*s+h*.594,z+.52*v*r-i*.119*s*u)
            color = LEAF[(j+(i+1)//2)%4]
            for a,b in [(root,ridge),(ridge,tip)]:
                m.tri(a,b,edge,color)
                m.tri(a,edge,b,color)


def floorplan():
    box(0,-.118,0,36,.35,28,OAK,.05)
    box(0,.052,0,35.99,.014,27.99,'bca88b')
    for row in range(28):
        for col in range(36):
            tile = rng.choice(('f6dfb9','f8e4c3','f9e6c8','f8e4c3'))
            if col in (0,35) or row in (0,27):
                tile='caa476'
            floor(col-17.5,.061,row-13.5,.983,.983,tile)
    # Inlaid central promenade leads from the threshold towards the mural.
    for i in range(28):
        for side in (-1,1):
            floor(side*.497,.063,i-13.5,.981,.983,'c5e1c0' if i%2 else 'd1e8cb')
    for side in (-1,1):
        for x,w,c in [(1.024,.092,BAY),(1.108,.037,MAPLE)]:
            floor(x*side,.064,0,w,28,c)
        for z in (-11,-5,1,7):
            for j in range(4):
                a=side*(1.51+.25*j)
                floor(a,.064,z,.136,.077,MINT)
            for j in (-1,1):
                floor(side*9.12,.064,z+j*.21,12.74,.023,'e7c397')
    deck=Print(0,.067,11.85,(-90,0,0))
    for i,(w,h,c) in enumerate([(6.65,2.61,WOOD),(6.54,2.5,HONEY),(6.39,2.35,PINE),
                                (6.14,2.12,MINT),(6.08,2.06,BAY)]):
        deck.rect(0,0,w,h,c,i*.003)
    deck.title('FRESH MARKET',0,.18,.414,WHITE,.017)
    deck.title('MAPLE BAY',0,-.476,.183,IVORY,.017,.21)
    for side in (-1,1):
        deck.rect(side*1.71,-.474,1.16,.029,HONEY,.018)
        deck.oval(side*2.52,.174,.397,.397,IVORY,.018)
        deck.apple(side*2.52,.174,.59,.024)
        for j in range(3):
            x=side*(1.69+.24*j)
            floor(x,.068,13.52,.117,.38,IVORY)


def window(x):
    z=-13.826
    box(x,3.265,z,4.62,3.69,.175,OAK,.035)
    v=Print(x,3.259,z+.096)
    v.rect(0,0,4.39,3.48,'79cbea')
    v.rect(0,-.368,4.39,2.08,'a9e5ef',.003)
    for k in (-1,1):
        v.oval(1.16*k,1.02+.164*k,.532,.126,WHITE,.008)
        v.oval(1.22*k,1.13+.164*k,.224,.181,WHITE,.009)
    # Green hills and whitecaps in the bay, seen through the glazing.
    for k in range(-2,3):
        v.oval(k*.808,-.597,.565,.75+.41*sin(k*42+x),'83b376' if k%2 else '91c781',
               .013+.003*k,n=9)
    v.rect(0,-1.028,4.38,1.403,'3aaea9',.023)
    for j in range(12):
        v.rect(rng.uniform(-1.91,1.91),rng.uniform(-1.546,-.492),
               rng.uniform(.142,.45),.034,'a2e1c8',.026)
    mast=.83 if x>0 else -.83
    v.rect(mast,-.101,.032,1.36,WOOD,.027)
    v.shape([(mast+.047,-.532),(mast+.68,-.532),(mast+.047,.499)],WHITE,.031)
    v.shape([(mast-.43,-.532),(mast-.044,-.532),(mast-.044,.244)],SUN,.031)
    v.shape([(mast-.39,-.811),(mast+.561,-.811),(mast+.813,-.614),(mast-.587,-.614)],APPLE,.031)
    for i in (-1,1):
        for k in (0,1):
            v.rect(1.53*i+.214*k,-.12,.113 if not k else .042,2.48,'d6f2ee',.034,-23)
    for i in range(-2,3):
        box(x+1.101*i,3.267,z+.171,.084,3.55,.112,IVORY)
    for y in (1.56,3.78,4.97):
        box(x,y,z+.177,4.50,.097,.13,IVORY)
    box(x,1.434,z+.18,4.828,.191,.495,MAPLE,.044)
    for side in (-1,1):
        plant(x+1.863*side,1.534,z+.26,.59,BAY if side<0 else APPLE)
    # Striped shop awning, repeating the exterior market stalls.
    for j in range(-5,6):
        c=MINT if j%2 else MILK
        px=x+.433*j
        box(px,5.021,z+.43,.433,.104,.91,c,rot=(18,0,0))
        box(px,4.835,z+.844,.433,.171,.076,c)
        Print(px,4.782,z+.89).oval(0,0,.216,.166,c,n=10)
    box(x,5.228,z+.113,4.92,.163,.214,WOOD,.026)


def walls():
    box(0,3,-14.096,36,6,.20,IVORY)
    box(0,5.88,-13.943,36,.311,.27,WOOD)
    box(0,5.694,-13.868,36,.119,.202,HONEY)
    box(0,.695,-13.899,35.99,1.41,.175,BAY)
    box(0,.19,-13.785,35.99,.31,.227,PINE)
    for n in range(100):
        box((n-49.5)*.358,.782,-13.792,.048,1.118,.058,MINT)
    box(0,1.37,-13.833,36,.136,.241,OAK)
    # The 10 x 3.2 m illustration is mounted at z = -13.90 by the game.
    box(0,3.80,-13.974,10.15,3.34,.068,PINE)
    for side in (-1,1):
        box(side*5.141,3.80,-13.834,.212,3.649,.301,OAK,.028)
        box(side*5.068,3.80,-13.684,.053,3.35,.053,HONEY)
        box(0,3.80+side*1.744,-13.833,10.319,.205,.263,OAK,.028)
        box(0,3.80+side*1.676,-13.682,10.147,.061,.057,HONEY)
        for x in (8.582,14.669):
            window(x*side)
        for x in (5.70,11.64,17.728):
            px=x*side
            box(px,2.98,-13.804,.312,5.835,.452,OAK,.042)
            box(px,.60,-13.756,.508,1.10,.599,PINE,.039)
            box(px,1.113,-13.719,.584,.197,.668,HONEY,.032)
            box(px,5.506,-13.772,.575,.259,.568,MAPLE,.031)
            # Short brass brackets and warm pendant lights only over the wall.
            m.beam((px,4.85,-13.678),(px,4.85,-12.874),.049,INK,7)
            m.beam((px,4.579,-13.544),(px,4.85,-13.117),.034,INK,6)
            post(px,4.42,-12.876,.027,.881,INK,7)
            post(px,4.033,-12.876,.112,.211,SUN,9)
            post(px,3.894,-12.876,.42,.2,PINE,12,.11)
            post(px,3.786,-12.876,.418,.063,SUN,12)
            m.ball((px,3.749,-12.876),(.224,.17,.224),'ffed9b',8,4)
        # Long sides are cut away at waist height for the follow camera.
        box(side*17.933,.48,.023,.174,.851,27.95,BAY)
        box(side*17.899,.954,.023,.267,.146,27.982,MAPLE,.034)
        box(side*17.828,.224,.023,.218,.209,27.925,PINE)
        for i in range(58):
            box(side*17.825,.558,(i-28.5)*.477,.061,.601,.059,MINT)
        for z in [-12.91,-5.12,1.03,7.00,13.406]:
            box(side*17.787,.57,z,.407,1.017,.427,OAK,.035)
            box(side*17.787,1.062,z,.488,.125,.492,HONEY,.033)
            plant(side*17.76,1.126,z,.621,PINE)
        box(side*10.46,.246,13.875,15.09,.389,.204,BAY)
        box(side*10.46,.453,13.875,15.09,.103,.232,HONEY,.026)
        box(side*2.92,.415,13.87,.27,.718,.237,PINE,.023)
        box(side*2.92,.768,13.87,.308,.097,.272,HONEY,.023)
    # Low nameplate leaves the whole painting visible.
    box(0,1.716,-13.764,8.86,.672,.323,PINE,.088)
    panel=Print(0,1.716,-13.588)
    panel.title('MAPLE BAY   FRESH MARKET',0,0,.321,MILK,.008,.13)
    for side in (-1,1):
        panel.rect(side*3.637,.01,.77,.032,SUN,.008)
        panel.oval(side*4.131,0,.241,.241,MILK,.009)
        panel.apple(side*4.131,0,.38,.016)


SECTIONS = [
    ('FRUIT','bd3d32'), ('VEGETABLES','38733c'), ('BAKERY','a75024'), ('DRINKS','126a87'),
    ('DAIRY & EGGS','32639d'), ('MEAT & FISH','a33449'), ('FROZEN','097d88'), ('SNACKS','9f482a'),
    ('PANTRY','706035'), ('SAUCES','b34328'), ('HOME','147164'), ('CARE','86507a')
]


def emblem(p,i):
    """Small, different end-cap enamel signs identify departments from the side."""
    p.oval(0,0,.492,.492,MILK,.008,n=16)
    if i==0:
        p.apple(0,0,.691,.018)
    elif i==1:
        p.shape([(-.26,-.307),(.277,.108),(-.016,.265)],PAPRIKA,.016)
        p.oval(.21,.228,.156,.079,LEAF[0],.018,24)
        p.oval(.11,.284,.116,.066,LEAF[1],.019,72)
    elif i==2:
        p.oval(0,0,.392,.183,OAK,.015,38)
        p.oval(.013,.039,.371,.153,HONEY,.017,38)
        for k in range(-1,2):
            p.oval(.13*k-.049,.095*k+.08,.079,.018,IVORY,.020,-28,7)
    elif i in [3,9]:
        c = APPLE if i==9 else 'ff952c'
        p.rect(0,.211,.143,.193,c,.013)
        p.rect(0,.315,.158,.066,BAY,.016)
        p.oval(0,.076,.168,.098,c,.014)
        p.rect(0,-.101,.337,.359,c,.016)
        p.rect(0,-.088,.337,.177,WHITE,.018)
        p.oval(0,-.088,.067,.067,c,.021)
    elif i==4:
        p.rect(0,-.056,.364,.437,GLASS,.013)
        p.shape([(-.182,.163),(.182,.163),(.082,.297),(-.082,.297)],'3984ad',.014)
        p.oval(0,-.056,.09,.10,WHITE,.017)
        p.shape([(-.081,-.018),(.081,-.018),(0,.104)],WHITE,.018)
    elif i==5:
        p.oval(-.038,0,.264,.178,BAY,.015)
        p.shape([(.114,0),(.312,-.144),(.312,.144)],MINT,.019)
        p.oval(-.172,.037,.04,.04,WHITE,.023)
    elif i==6:
        for a in [0,60,120]:
            p.rect(0,0,.713,.057,'418ab4',.016+a*.00003,a)
        p.oval(0,0,.144,.144,GLASS,.023)
    elif i==7:
        p.oval(0,0,.342,.342,'e5a153',.015)
        for a,b in [(-.20,0),(.07,-.184),(.187,.018),(.011,.172),(-.047,-.036)]:
            p.oval(a,b,.05,.055,WOOD,.019,n=7)
    elif i==8:
        p.rect(0,-.03,.026,.592,OAK,.016)
        for side in [-1,1]:
            for k in range(3):
                p.oval(side*.101,k*.129-.139,.117,.052,'df9331',.018,side*34,8)
        p.oval(0,.26,.062,.105,SUN,.019,n=8)
    elif i==10:
        p.rect(0,-.117,.384,.271,BAY,.017)
        p.shape([(-.32,-.034),(.32,-.034),(0,.307)],APPLE,.019)
        p.rect(0,-.153,.128,.192,WHITE,.020)
    else:
        for k in range(6):
            a=k*tau/6
            p.oval(.21*cos(a),.21*sin(a),.164,.104,'cc6a88',.015+k*.001,k*60)
        p.oval(0,0,.112,.112,SUN,.024)


def gondola(i,x,z):
    title,accent = SECTIONS[i]
    timber = i<3
    chilled = i in (3,4,5,6)
    body = OAK if timber else STEEL if chilled else BAY
    fascia = MAPLE if timber else SILVER if chilled else IVORY
    top = HONEY if timber else 'daefe2' if chilled else MILK
    contact(x,z,6.137,1.608)
    box(x,.17,z,5.964,.20,1.501,WOOD if timber else INK)
    box(x,.271,z,6.101,.134,1.648,body)
    box(x,.972,z,6.06,1.312,.122,body)
    # First and second surfaces at .36 and 1.02. Fit two stock columns per bay.
    for y in (.36,1.02,1.65):
        box(x,y-.033,z,6.19,.066,1.69,top,.021)
    for col in (-1,0,1):
        box(x+col*3.042,.984,z,.091,1.274,1.618,fascia)
    for side in (-1,1):
        xp = x+side*3.043
        box(xp,.978,z,.111,1.331,1.592,body,.023)
        box(xp+.041*side,.95,z,.057,1.17,1.391,accent)
        p=Print(x+3.117*side,.942,z,(0,90*side,0))
        emblem(p,i)
        # Wood slats, freezer air vents, or a matched colour kick strip.
        trim = Print(x,.256,z+side*.831,(0,0 if side>0 else 180,0))
        if chilled:
            for bay in [-2.25,-.75,.75,2.25]:
                for layer in (-1,1):
                    trim.rect(bay,layer*.023,1.318,.018,INK)
        else:
            trim.rect(0,0,6.06,.065,MAPLE if timber else accent)
        for level in (.36,1.02):
            rim=Print(x,level-.041,z+side*.851,(0,0 if side>0 else 180,0))
            rim.rect(0,0,6.145,.075,body)
            for j in range(4):
                center = 1.5*(j-1.5)
                rim.rect(center,0,.393,.092,MILK,.006)
                rim.rect(center-.136,0,.094,.064,SUN,.009)
                rim.rect(center+.051,.008,.117,.022,INK,.009)
        # Tilt names toward each aisle. The ridge stays below the customer's
        # head sightline from the pulled-back, top-down shopping camera.
        angle = (-50,0 if side>0 else 180,0)
        box(x,1.841,z+side*.224,4.673,.584,.047,accent,.018,angle)
        panel=Print(x,1.841,z+side*.224,angle)
        panel.rect(-1.836,0,.736,.446,IVORY,.028)
        panel.title('%02d'%(i+1),-1.836,.014,.31,PINE,.034,.048)
        panel.title(title,.401,.013,.292,WHITE,.034,.078)
        for j in (-1,1):
            panel.rect(0,.259*j,4.525,.019,HONEY,.032)
        # Close the roof ends with painted triangular caps, leaving a small accent
        # stripe on either end of the top shelf, visible in portrait screenshots.
        edge = Print(x+2.331*side,1.65,z,(0,90*side,0))
        edge.shape([(-.44,0),(.44,0),(0,.38)],body)
        box(x+2.68*side,1.664,z,.562,.031,1.499,fascia,.014)
        for k in range(-2,3):
            floor(x+side*2.683,1.684,z+k*.28,.427,.086,body if chilled else top)


def register(x,z,side):
    # Customer display and a small tilted keypad, facing the two sides of the desk.
    box(x,1.039,z,.57,.116,.448,INK,.031)
    box(x,1.226,z,.109,.372,.107,STEEL,.025)
    box(x,1.456,z,.728,.494,.123,INK,.039)
    for direction in (-1,1):
        p=Print(x,1.461,z+.065*direction,(0,0 if direction>0 else 180,0))
        p.rect(0,0,.651,.405,PINE)
        if direction==side:
            for j in range(3):
                p.rect(-.083,.121-.078*j,.338-.072*j,.04,MINT)
                p.rect(.20,.121-.078*j,.106,.032,WHITE)
            p.rect(0,-.119,.554,.051,SUN)
        else:
            p.oval(-.152,.02,.147,.147,MILK,.005)
            p.apple(-.152,.02,.217,.013)
            p.rect(.139,.062,.192,.042,WHITE,.008)
            p.rect(.103,-.021,.132,.031,MINT,.008)
    tilt=(-21,0 if side>0 else 180,0)
    px=x+.606
    box(px,1.089,z+side*.332,.312,.405,.11,INK,.026,tilt)
    p=Print(px,1.089,z+side*.332,tilt)
    p.rect(0,.082,.231,.131,GLASS,.061)
    for row in range(3):
        for col in range(3):
            color = MINT if row==2 and col==2 else SILVER
            p.rect(.071*(col-1),-.037-.05*row,.044,.029,color,.063)


def counter(x,z,checkout):
    title='CHECKOUT' if checkout else 'SERVICE'
    contact(x,z,5.549,1.463)
    box(x,.21,z,5.307,.277,1.312,INK,.043)
    box(x,.531,z,5.436,.711,1.393,BAY,.065)
    box(x,.894,z,5.581,.142,1.494,MAPLE,.036)
    box(x,.96,z,5.569,.06,1.487,IVORY,.021)
    for side in (-1,1):
        p=Print(x,.521,z+.702*side,(0,0 if side>0 else 180,0))
        for k in range(-10,11):
            p.rect(k*.238,0,.055,.579,MINT)
        p.rect(0,0,3.701,.576,PINE,.009)
        p.title(title,0,.016,.303,WHITE,.017,.14)
    stamp=Print(x,.069,z-1.524,(-90,0,0))
    stamp.rect(0,0,3.654,.649,PINE)
    stamp.title(title,0,0,.35,MILK,.004,.13)
    if checkout:
        box(x-.896,1.012,z,3.411,.078,1.061,STEEL,.025)
        box(x-1.171,1.056,z,2.631,.028,.961,INK)
        box(x+.453,1.061,z,.442,.032,.766,'21464b')
        box(x+.453,1.077,z,.026,.014,.533,APPLE)
        for j in range(-5,6):
            floor(x-1.171+.231*j,1.073,z,.019,.862,'425454')
        for side in (-1,1):
            box(x-.89,1.068,z+side*.515,3.441,.079,.071,SILVER,.023)
        register(x+1.147,z-.026,-1)
        # Self-service terminal and carrier bags.
        for j in range(2):
            px=x+2.286+.079*j
            pz=z+.529*(j-.5)
            box(px,1.146,pz,.369,.322,.208,HONEY,.015)
            box(px,1.306,pz,.317,.022,.181,WOOD)
            for u in [-1,1]:
                post(px+u*.109,1.387,pz,.017,.172,OAK,6)
            box(px,1.474,pz,.25,.034,.036,OAK)
    else:
        register(x-1.642,z-.14,-1)
        plant(x+2.194,.994,z,.79,APPLE)
        # Mounted information disk and folded neighbourhood guides.
        post(x-2.36,1.357,z,.044,.741,SUN,8)
        m.cyl((x-2.36,1.699,z),.306,.084,PINE,18,rot=(90,0,0))
        for side in (-1,1):
            p=Print(x-2.36,1.699,z+.047*side,(0,0 if side>0 else 180,0))
            p.oval(0,.123,.051,.051,WHITE)
            p.rect(0,-.068,.079,.196,WHITE)
        for j,c in enumerate([PAPRIKA,BAY,MINT]):
            px=x+.341+.454*j
            box(px,1.052,z,.409,.126,.619,c,.022)
            floor(px,1.121,z,.337,.521,MILK)
            floor(px,1.124,z-.083,.269,.246,c)
            floor(px,1.124,z+.141,.172,.047,OAK)


def resting_area(x,z):
    rug=Print(x,.068,z,(-90,0,0))
    for j,(w,d,c) in enumerate([(3.89,2.89,OAK),(3.822,2.826,HONEY),
                                (3.594,2.619,IVORY),(3.431,2.452,'f6a451')]):
        rug.rect(0,0,w,d,c,.004*j)
    # Slatted bench with soft back cushions and two tiny tables.
    for a in [-.97,.97]:
        for b in (-.938,-.353):
            post(x+a,.301,z+b,.077,.431,WOOD,7)
        box(x+a,.843,z-1.073,.139,.912,.107,OAK)
    for j in range(5):
        box(x,.543,z-.94+.161*j,2.413,.094,.15,MAPLE,.014)
    box(x,.997,z-1.065,2.457,.588,.121,BAY,.048)
    for j in (-1,1):
        box(x+j*.578,.963,z-.942,1.11,.481,.227,MINT,.077)
        box(x+j*.576,.659,z-.618,1.107,.174,.747,AQUA,.071)
        plant(x+j*1.516,.09,z-.642,.954,PINE)
        px=x+.823*j
        post(px,.133,z+.73,.282,.083,WOOD,11)
        post(px,.414,z+.73,.068,.569,PINE,7)
        post(px,.694,z+.73,.473,.113,OAK,13)
        post(px,.751,z+.73,.468,.033,HONEY,13)
        if j==1:
            plant(px,.769,z+.73,.44,MILK)
        else:
            box(px,.791,z+.73,.49,.04,.296,IVORY,rot=(0,-12,0))
            box(px,.824,z+.73,.501,.026,.294,BAY,rot=(0,-12,0))


def trolley_zone(x,z):
    for j,(w,d,c) in enumerate([(3.85,2.831,STEEL),(3.674,2.671,SILVER),(3.473,2.483,'84afa5')]):
        floor(x,.068+j*.003,z,w,d,c)
    # Exactly the same trolley geometry as the player's cart.
    cart=Model()
    shopping_cart(cart)
    for lane in (-1,0,1):
        px=x+lane*1.092
        base=len(m.verts)
        m.verts.extend((px+a,.078+b,z+.084+c,nx,ny,nz,r,g,bv)
                       for a,b,c,nx,ny,nz,r,g,bv in cart.verts)
        m.indices.extend(base+i for i in cart.indices)
    for j in range(4):
        px=x+1.092*(j-1.5)
        for k in (-1,1):
            post(px,.147,z+1.121*k,.104,.143,PINE,8)
            post(px,.494,z+1.121*k,.046,.796,SILVER,8)
        m.beam((px,.868,z-1.163),(px,.868,z+1.163),.053,SILVER,8)
    box(x,.746,z-1.116,3.263,.373,.14,PINE,.035)
    p=Print(x,.747,z-1.041)
    p.title('CARTS',0,0,.244,IVORY,.01,.16)
    p=Print(x,.08,z+.924,(-90,0,0))
    p.title('CARTS',0,0,.29,PINE,.004,.18)


def build():
    floorplan()
    walls()
    for idx in range(len(SECTIONS)):
        gondola(idx,8.8*(idx%4-1.5),4-6*(idx//4))
    counter(-7.8,9.9,False)
    counter(7.8,9.9,True)
    resting_area(-14.6,10.9)
    trolley_zone(14.6,10.9)
    mesh.out=ROOT/'assets/venues/market/interior'
    mesh.out.mkdir(exist_ok=True,parents=True)
    print('Fresh Market hall:',m.save('hall'),'triangles')


if __name__=='__main__':
    build()
