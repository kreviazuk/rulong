"""Drinks and instant meals. Coordinates are centimetres in Stock's local space."""
from market_products import (
    AMBER, BLUE, BROWN, COCOA, CORAL, CREAM, GREEN, HONEY, INK, JADE, LEAF,
    LEMON, LIME, NAVY, RED, ROSE, RUBY, SAND, SKY, TEAL, WHITE, can, package,
    pouch, sprig,
)

FOAM, SAKURA, RICE, SEAWEED = 'e1faff','ffd2d7','fff6dd','16392c'


def _bubbles(m, z, points):
    for x,y,r in points:
        m.d(x,y,z,r,WHITE)


def _pet(m, label, tea, cap, wrap, ink, radius=15):
    # Grip ridges, tamper ring and contrasting lacquered cap.
    r=radius
    m.p([(0,r-3,tea),(3,r,tea),(7,r,tea),(8,r-1,tea),(9,r,cap),
         (11,r,wrap),(38,r,cap),(39.5,r,tea),(43,r,tea),(44,r-1,tea),
         (45,r,tea),(48,r,tea),(55,7,tea),(57,7,WHITE),(58,8,cap),
         (64,8,cap),(65,7,cap)])
    m.B(label,20,r,1.77*r,ink,wrap,10)
    m.e((-7,50,r*.71),(1.2,4,.7),CREAM,-27)


def drinks(m,k):
    if k=='ramune':
        # Codd-neck bottle with a glass marble in the pinched upper chamber.
        aqua='45bfdf'
        m.p([(0,10,SKY),(3,13,aqua),(8,13,NAVY),(10,13,FOAM),
             (29,13,BLUE),(31,13,aqua),(34,12,SKY),(39,7,FOAM),
             (43,7,SKY),(48,11,aqua),(54,11,SKY),(62,7,FOAM),
             (64,7,NAVY),(65,10,BLUE),(71,10,FOAM),(72,9,FOAM)])
        m.c((0,72.5,0),5,1,BLUE)
        m.e((0,50,8),4.7,NAVY,n=10)
        m.e((-1,51,11.6),1.4,WHITE)
        m.B('RAMUNE',18,13,24,BLUE,WHITE,10)
        for x,y,r in [(-6,25,1.6),(0,27,2.4),(6,25,1)]:
            m.d(x,y,13,r,SKY)
        _bubbles(m,11,[(-6,54,1.3),(-5,57,.8)])
    elif k=='sencha':
        _pet(m,'SENCHA','bac13c',GREEN,RICE,GREEN)
        m.d(0,31,15,5.8,'e6ef9e')
        sprig(m,0,.309,.158,GREEN)
    elif k=='melon':
        can(m,'','1eba75',LIME,WHITE,.49,.17)
        m.B('MELON',17,17,28,GREEN,WHITE,10)
        m.d(0,30,17,7.6,CREAM)
        m.d(0,30,17.7,6.5,LIME)
        for sign in (-1,1):
            for x in (-3,3):
                m.b((x,30,18.3),(.7,10,.5),GREEN,a=35*sign)
        m.b((0,37,18.4),(1.5,4,.6),GREEN)
        m.b((0,39,18.4),(7,1.5,.6),GREEN,a=-12)
        _bubbles(m,15.8,[(-10,26,1),(-9,34,1.8),(10,31,1.4)])
    elif k=='yuzu':
        _pet(m,'YUZU',AMBER,'f77621',LEMON,GREEN,17)
        m.d(0,31,17,6.8,HONEY)
        m.d(0,31,17.6,5.7,CREAM)
        m.d(0,31,18.2,5.1,LEMON)
        for a in (0,60,120):
            m.b((0,31,18.7),(.75,10,.4),CREAM,a=a)
        m.e((6,36,18.5),(4,1.6,.6),LEAF,28)
    elif k=='latte':
        # Tapered iced matcha cup with a milk layer, foam lid and striped straw.
        m.p([(0,14,TEAL),(2,15,CREAM),(13,16.5,'cee49e'),(17,17,'83bf51'),
             (37,19,GREEN),(39,19,WHITE),(42,21,FOAM),(45,21,WHITE),
             (46,18,WHITE),(50,16,CREAM),(52,12,CREAM)],n=16)
        m.B('MATCHA',25,18,31,GREEN,WHITE,11)
        for i in range(5):
            m.line((4+1.2*i,50+4*i,0),(5.2+1.2*i,54+4*i,0),1.65,
                   GREEN if i%2==0 else WHITE,8)
        m.e((0,34,19),(4,1.5,.6),CREAM,26)
    elif k=='mugi':
        _pet(m,'MUGI','a44115',NAVY,'ffd87b',NAVY,16)
        for x in [-4,4]:
            m.line((x,26,16.3),(x,37,16.3),.48,BROWN,4)
            for i in range(3):
                for s in (-1,1):
                    m.e((x+1.6*s,28+i*3.3,16.8),(1,2.1,.6),BROWN,-s*35,6)
    elif k=='peach':
        can(m,'',SAKURA,ROSE,WHITE,.435,.178)
        m.B('PEACH',15,18,29,RUBY,WHITE,9)
        for s in [-1,1]:
            m.e((s*3.2,26,17),(5.5,6,1.9),ROSE if s>0 else CORAL,25*s)
        m.e((4,32,18),(5,1.9,.75),GREEN,20)
        m.e((-5,28,19),(1,2,.5),WHITE,-32)
    elif k=='soy':
        m.b((0,22,0),(35,44,27),RICE,1.4)
        for s in (-1,1):
            m.face([(-.175,.43,.135*s),(.175,.43,.135*s),(.175,.56,0),(-.175,.56,0)],
                   (0,.45,0),JADE)
            m.face([(.175*s,.43,-.135),(.175*s,.43,.135),(.175*s,.56,0)],(0,.45,0),GREEN)
        m.b((0,58,0),(35,5,2),GREEN)
        m.b((0,4,0),(35.2,5,27.2),JADE)
        m.B('SOY',32,13.5,31,GREEN,RICE,13)
        for x,y,a in [(-7,17,15),(1,14,-18),(7,19,40)]:
            m.e((x,y,14),(4.5,3,.85),SAND,a)
            m.e((x,y,14.8),(1.7,.65,.4),BROWN,a)
        for i in range(4):
            m.b((17.5,10+i*3,0),(.4,1.3,16-i*1.8),TEAL)
    else:
        raise KeyError(k)


def _cup(m,label,body,rim,ink,broth,h,r):
    m.p([(0,.72*r,body),(2,.77*r,rim),(4,.78*r,body),(.75*h,.925*r,body),
         (h-5,r*.965,rim),(h-3,r,rim),(h,r,rim),(h,.92*r,body),
         (h-2,.91*r,broth)],n=16)
    m.B(label,.48*h,.877*r,1.5*r,rim,ink,.32*h)
    for x in (-6,0,6):
        m.b((x,.74*h,.93*r),(3,.075*h,.6),rim,a=-18)


def _broth(m,h,udon):
    # Raised strips bend over the soup. The toppings sit above the noodles.
    for j in range(-2,3):
        z=j*6
        def end(t):
            return (t*(10-abs(j)),h-1.25,z+(1 if (t+j)%2 else -1))
        for i in range(-2,2):
            m.line(end(i),end(i+1),2.25 if udon else 1.42,RICE if udon else LEMON,6)
    for i in range(5):
        m.b((-13+6*i,h+1,-9+i%3*8),(3,2,3),LEAF if i%2 else GREEN,a=(0,i*22,0))
    if udon:
        m.b((7,h+1,-6),(24,4,16),AMBER,1.8,a=(0,23,0))
        for i in range(-2,3):
            m.b((7+i*3,h+3.1,-6-i*1.2),(1,.6,11),SAND,a=(0,23,0))
        m.c((-13,h+1,7),6,2,WHITE)
        m.c((-13,h+2.2,7),3,.6,ROSE)
    else:
        m.c((-8,h+1.3,4),7,2,WHITE)
        m.c((-8,h+2.6,4),4,1,HONEY)
        for i in range(2):
            m.b((6+i*7,h+3,-11),(7,12,1),SEAWEED,a=(-15,0,-10-i*6))


def noodles(m,k):
    if k=='ramen':
        _cup(m,'RAMEN',RICE,RED,WHITE,AMBER,47,26)
        _broth(m,47,False)
    elif k=='udon':
        _cup(m,'UDON',RUBY,RICE,RUBY,BROWN,27,32)
        _broth(m,27,True)
    elif k=='miso':
        _cup(m,'MISO',INK,RED,WHITE,'bd6b34',35,25)
        for x,z,a in [(-9,-7,28),(8,-2,-10),(-6,10,-36)]:
            m.b((x,34,z),(9,5,8),RICE,1,a=(0,a,0))
        for x,z,a in [(-14,2,18),(3,-13,40),(9,10,23),(1,2,-20)]:
            m.b((x,33.5,z),(7,2,5),SEAWEED,a=(0,a,0))
            m.c((x+3,35,z-1),1.8,1,JADE,n=6)
    elif k=='soba':
        # A flat paper sleeve with the cut ends of the buckwheat bundle visible.
        for i in range(-4,5):
            m.b((i*3.5,32,0),(3.3,62+(i%3)*.7,13),SAND if i%2 else 'b08466')
        for y in [9,55]:
            m.b((0,y,0),(32,4,14),RUBY)
        m.b((0,32,0),(34,36,15),NAVY,1)
        m.B('SOBA',32,7.6,31,RICE,NAVY,12)
        for i in [-1,0,1]:
            m.b((i*7,43,7.6),(4,4,.7),HONEY,a=45)
            m.b((i*7,21,7.6),(4,4,.7),HONEY,a=45)
    elif k=='yakisoba':
        m.b((0,8,0),(61,16,48),INK,3)
        m.b((0,15,0),(64,5,51),RED,2)
        m.b((0,18,0),(58,2,45),COCOA)
        m.B('YAKISOBA',8,24,50,LEMON,INK,10)
        for i in range(-3,4):
            z=i*5.5
            for j in range(-2,2):
                y=19.3+(i+j)%2
                m.line((j*13,y,z-1),((j+1)*13,39.6-y,z+1),2.2,AMBER if i%2 else SAND,6)
        for i in range(-3,4):
            m.b((i*7,22,(i%3-1)*10),(6,2,4),GREEN if i%2 else LIME,a=(0,i*17,0))
        for i in range(3):
            m.b((14+i*3,23,-7),(2,2,12),RED,a=(0,i*19,0))
    elif k=='curry':
        package(m,'CURRY',HONEY,RUBY,RICE,w=.54,h=.5,d=.17)
        m.e((0,14,9),(20,8,1.3),WHITE,n=12)
        m.e((5,14,10),(13,6,1),BROWN,n=10)
        for x,y,c in [(0,15,SAND),(6,12,CORAL),(12,16,LEAF)]:
            m.b((x,y,11),(4,3,1),c,a=x*4)
    elif k in ('risotto','tantan'):
        hot=k=='tantan'
        pouch(m,'TANTAN' if hot else 'RICE',RED if hot else RICE,INK if hot else TEAL,
              INK if hot else GREEN,LEMON if hot else WHITE)
        m.prism([(-13,21),(13,21),(7,12),(-7,12)],11,12,INK if hot else RUBY)
        m.e((0,21,12),(13,3.6,1),HONEY if hot else WHITE,n=10)
        if hot:
            for x in (-6,-2,2,6):
                m.b((x,24,13),(1.9,8,1),LEMON,a=9)
            for i in range(2):
                m.b((6,27+i*2,14),(20,1,1),SAND,a=11+i*4)
        else:
            m.d(0,23,13,3,RED)
            sprig(m,-.075,.237,.135,LEAF)
    else:
        raise KeyError(k)
