"""Standalone discount-store stock. Run python3 -B art/donki_products.py.
Render the resulting assets/venues/donki/products/*/*.glb with market_icons.cpp.
"""
import json
from math import sin, cos, tau
import mesh
from mesh import Model, mul, mid
from market_products import (
    BASE, WHITE, CREAM, SAND, HONEY, INK, NAVY, BLUE, SKY, TEAL, RED, RUBY,
    ROSE, CORAL, GREEN, LEAF, LIME, JADE, COCOA, BROWN, TOAST, AMBER, PLUM,
    VIOLET, LILAC, LEMON, word, badge, stamp, sprig, flower, pouch, package,
    can, bottle, profile, tube, disk, petals,
)
SEA, NIGHT, GOLD, MINT, SAKURA = '173338','1d2138','f9b230','7ce5c7','ffc6d7'
SILVER, PINK, IVORY, OCHRE, PERSIMMON = 'becdd7','ed4685','fff4df','d28a37','ff5525'
SIDES=(-1,1)


def cm(p):
    return mul(p,.01)


class Stock(Model):
    """Small modelling primitives in centimetres and shared labels in metres."""
    def b(self,p,size,color,r=0,a=0):
        self.box(cm(p),cm(size),color,(0,0,a) if isinstance(a,(int,float)) else a,r*.01)

    def e(self,p,size,color,a=0,n=8):
        if isinstance(size,(int,float)):size=(size,)*3
        self.ball(cm(p),cm(size),color,n,5 if n>8 else 4,(0,0,a) if isinstance(a,(int,float)) else a)

    def c(self,p,r,h,color,top=None,n=12,a=(0,0,0)):
        self.cyl(cm(p),r*.01,h*.01,color,n,None if top is None else top*.01,a)

    def d(self,x,y,z,r,color):
        disk(self,x*.01,y*.01,z*.01,r*.01,color)

    def line(self,p,q,r,c,sides=7):
        self.beam(cm(p),cm(q),r*.01,c,sides)

    def B(self,name,y,z,w,c,ink=WHITE,h=11):
        badge(self,name,y*.01,z*.01,w*.01,c,ink,h*.01)

    def p(self,rows,origin=(0,0,0),depth=1,n=12):
        profile(self,[(y*.01,r*.01,c) for y,r,c in rows],n,cm(origin),depth=depth)

    def prism(self,poly,z0,z1,color):
        back=[cm((x,y,z0)) for x,y in poly]
        front=[cm((x,y,z1)) for x,y in poly]
        center=mid(front+back)
        for loop in (back,front):self.face(loop,center,color)
        for i in range(len(poly)):
            self.face([front[i-1],front[i],back[i],back[i-1]],center,color)

    def finish(self,key):
        bounds=[(min(a),max(a)) for a in list(zip(*self.verts))[:3]]
        origin=[(a+b)/2 for a,b in bounds]
        origin[1]=bounds[1][0]
        scale=.60/max(b-a for a,b in bounds)
        self.verts=[tuple((v[i]-origin[i])*scale for i in range(3))+v[3:] for v in self.verts]
        return self.save(key)


def lacquer(m,c=RUBY):
    m.b((0,4,0),(66,8,43),NIGHT,3)
    m.b((0,8,0),(69,4,46),c,1.7)
    m.b((0,10,0),(64,1,41),INK)
    for x in [-28,28]:m.b((x,4.5,21.3),(3,5,1),GOLD)


def deli(m,k):
    if k=='onigiri':
        outline=[(-27,0),(-32,5),(-32,11),(-7,52),(0,55),(7,52),(32,11),(32,5),(27,0)]
        m.prism(outline,-12,12,WHITE)
        m.b((0,15,0),(24,32,26),SEA,1)
        m.b((0,23,13),(16,11,1),CREAM,.4)
        m.d(0,23,14,4,RED)
        for x,y in [(-9,39),(2,46),(11,35),(19,23),(-18,26),(23,13),(-22,10)]:
            m.e((x,y,12),(1,2,.6),SAND,x*8)
        return
    if k=='sando':
        for z in [-11,11]:
            for j,c in enumerate([WHITE,LEMON,HONEY,WHITE]):
                m.prism([(-24,0),(24,0),(-24,43)],z-10+j*5,z-5+j*5,c)
            m.b((-24,21,z),(2,43,20),SAND,1)
            m.b((0,0,z),(49,2,20),SAND)
            for i in range(3):m.e((-16+i*13,37-i*11.5,z-1),(3,3,3),CREAM)
        return
    lacquer(m,RED if k in ['bento','sushi','katsu'] else OCHRE)
    if k=='bento':
        m.b((-14,15,0),(33,11,39),WHITE,4)
        m.e((-14,21,0),(5,3,5),RED)
        for x,z in [(-22,10),(-13,-10),(-8,12),(-23,0),(-17,-13)]:
            m.b((x,20.6,z),(1,1,2),SEA,a=x*5)
        m.b((4,14,0),(2,9,42),RUBY)
        for i in range(3):
            m.b((9+i*7,16,-9),(6.6,12,17),[CORAL,'ff896b'][i%2],2)
            m.b((8+i*7,22,-9),(1,1,13),CREAM,a=(0,12,0))
        for x,z,c in [(11,8,LIME),(20,11,LEAF),(25,5,LEMON),(26,15,HONEY),(11,15,RED)]:
            m.e((x,15,z),5.5,c)
    elif k=='sushi':
        for i in range(6):
            x,z=(i%3-1)*20,(i//3-.5)*19
            m.c((x,17,z),9,14,SEA)
            m.c((x,24,z),7.7,1,WHITE)
            for a,c in enumerate([CORAL,LIME,HONEY]):
                m.b((x+2.5*cos(a*tau/3),25,z+2.5*sin(a*tau/3)),(3.8,1.5,3.8),c)
    elif k=='tamago':
        for i in range(4):
            x=(i-1.5)*14
            m.b((x,20,0),(13,20,34),HONEY,3)
            m.b((x,20,3),(12,18,30),LEMON,3)
            m.b((x,20,18),(7,10,1),AMBER)
            m.b((x,20,19),(4,6,1),CREAM)
    elif k=='takoyaki':
        for i in range(6):
            x,z=(i%3-1)*20,(i//3-.5)*19
            m.e((x,17,z),9.6,TOAST)
            m.e((x,24,z),(8.4,4,8.4),COCOA)
            for j in [-1,1]:
                m.line((x-6,27,z+j*3-2),(x+6,27,z+j*3+2),1,CREAM,5)
                m.b((x+3*j,28,z-1),(2,1,2),LEAF,a=j*23)
    elif k=='katsu':
        for i in range(8):
            m.e(((i-3.5)*7,13,-10),(6,4,9),LIME if i%2 else LEAF)
        for i in range(5):
            x=(i-2)*10
            m.b((x,16,3),(9.7,14,31-abs(i-2)*4),[TOAST,OCHRE][i%2],3)
            m.b((x,16,18-abs(i-2)*2),(6,7,2),'ffd5b9',.8)
            m.b((x,23,4),(9,1.3,7),COCOA,a=(0,i*7-15,0))
    elif k=='yakitori':
        for j in [-1,0,1]:
            m.line((-32,16,j*13),(33,16,j*13),.9,SAND)
            for i in range(5):
                m.b((-21+i*10,16,j*13),(9.7,12,11),LEAF if i%2 else TOAST,2,a=j*11)
                if not i%2:m.b((-21+i*10,22,j*13),(3,1,7),COCOA)
    else:raise KeyError(k)


def sweets(m,k):
    if k=='mochi':
        for x,c in [(-15,SAKURA),(15,WHITE)]:
            m.c((x,4,0),13,8,ROSE if x<0 else MINT,16)
            m.e((x,12,0),(15,14,15),c,n=12)
            m.p([(0,4,RED),(7,6,RED),(12,4,CORAL),(14,1,RED)],(x,21,0),n=8)
            petals(m,(x*.01,.255,0),.085,LEAF,GREEN,5)
            for j in [-1,0,1]:m.e((x+j*2.6,29+j,5),(.5,1,.5),LEMON)
    elif k=='dango':
        m.line((0,0,0),(0,63,0),1.5,SAND)
        for y,c in [(20,'99c658'),(38,WHITE),(56,'ff97ae')]:
            m.e((0,y,0),(12,10,12),c,n=12)
            m.e((-4,y+4,9),(1.5,2,.6),WHITE,-25)
    elif k=='dorayaki':
        m.p([(0,17,BROWN),(3,25,TOAST),(8,28,SAND),(11,26,COCOA),
             (13,28,COCOA),(17,27,SAND),(19,29,TOAST),(24,26,BROWN),(28,18,BROWN)],n=16)
        petals(m,(0,.28,0),.147,'6d3321',COCOA,5)
        m.c((0,29,0),3,1,HONEY)
    elif k=='taiyaki':
        m.e((4,17,0),(27,17,8),OCHRE,n=12)
        m.prism([(-35,2),(-13,17),(-35,33),(-31,17)],-4,4,TOAST)
        m.prism([(-11,30),(3,37),(13,30)],-2,2,TOAST)
        for s in SIDES:
            m.d(18,21,s*6,3,COCOA)
            for i in range(3):
                for j in [-1,1]:m.b((-11+i*8,17,s*7.5),(1.5,19,1.8),SAND,a=j*36)
            m.b((16,12,s*6),(3,13,2),TOAST,a=-30)
    elif k=='matcha':
        package(m,'MATCHA','8bc230',GREEN,CREAM)
        for i in [-1,0,1]:
            m.b((i*6,18,12),(5,20,2),CREAM,a=-19)
            m.b((i*6+1,21,13),(5,14,2),GREEN,a=-19)
    elif k=='senbei':
        pouch(m,'SENBEI',RUBY,HONEY,CREAM,COCOA)
        for i in [-1,0,1]:
            m.d(i*9,20+3*(i%2),12+i,7,OCHRE)
            m.b((i*9,17+3*(i%2),13+i),(6,7,1),SEA)
    elif k=='pudding':
        m.p([(0,23,WHITE),(4,24,WHITE),(5,27,SAKURA),(7,27,CREAM),(8,22,'ffd469'),
             (28,17,BROWN),(32,17,'914027'),(34,15,COCOA)],n=16)
        for x in [-9,5]:m.e((x,28,15-x*x*.021),(2.7,5,2.5),BROWN)
        m.e((1,35,0),(9,4,9),WHITE)
        m.e((2,41,0),5,RED)
        m.line((2,44,0),(6,51,0),.6,GREEN)
    elif k=='castella':
        for i in [-1,0,1]:
            x=i*20
            for y,h,c in [(2,4,BROWN),(16,25,'ffcf5e'),(30,4,'9e4719')]:
                m.b((x,y,0),(19,h,36),c,1)
            for j in [-1,0,1]:m.d(x+4*j,16+4*cos(i*6+j*9),18.1,.9,AMBER)
    else:raise KeyError(k)


def build():
    from donki_food import drinks, noodles
    from donki_beauty_tech import beauty, tech
    from donki_goods import toys, travel
    from donki_layout import DEPARTMENTS, place_stock
    builders = {f.__name__: f for f in (deli, sweets, drinks, noodles, beauty, tech, toys, travel)}
    bounds = {}
    for group in DEPARTMENTS:
        dept = group['id']
        mesh.out = BASE / 'assets/venues/donki/products' / dept
        mesh.out.mkdir(exist_ok=True, parents=True)
        for item in group['items']:
            key = item['id']
            model = Stock()
            builders[dept](model, key[3:])
            triangles = model.finish(key)
            bounds[key] = [max(a)-min(a) for a in list(zip(*model.verts))[:3]]
            print(key, triangles)
    layout = place_stock(bounds)
    lines = [json.dumps(k)+':'+json.dumps(v, separators=(',',':')) for k,v in layout.items()]
    (BASE/'data/donki_display.json').write_text('{\n'+',\n'.join(lines)+'\n}\n')
    print(len(layout), 'products,', sum(map(len,layout.values())), 'instances')


if __name__ == '__main__':
    build()
