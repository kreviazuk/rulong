"""Discount shop fixtures. Run python3 -B art/donki_hall.py.

Metres, +Y up, +Z towards the entrance. The floor, desk and aisle placement
must match the store's navigation floor. Rebuild after changing catalogue prices.
Open interior/hall.tscn for the fixtures with their Japanese store signage.
"""
from math import cos, hypot, sin, tau
from random import Random
from pathlib import Path

import mesh
from market_hall import Print, box, floor, m, post
from donki_layout import DEPARTMENTS, RACKS, BAYS, LEVELS, SLOTS, END_LEVELS, ISLAND, PODIUM

OUTPUT = Path(__file__).resolve().parents[1]/'assets/venues/donki/interior'
BLACK, INK, SLATE, STEEL = '10131c', '1d2232', '394058', '8493a9'
SNOW, CREAM, LEMON, GOLD = 'fffffb', 'fff4ce', 'fff429', 'ffbb10'
RED, SCARLET, BLOOD, ORANGE = 'ed1329', 'ff4226', 'ac1027', 'fe7622'
PINK, BLUE, AZURE, AQUA, LIME = 'fc3383', '2153ca', '109dd7', '17dcc4', '98e841'
KRAFT, TAPE, OCHRE = 'c67b44', 'f6bc6c', '95592e'
COLORS = [RED, LEMON, AQUA, PINK, SNOW, ORANGE, LIME, AZURE]
SECTIONS = [('DELI',RED), ('SWEETS',PINK), ('DRINKS',BLUE), ('NOODLES',ORANGE),
            ('BEAUTY','b92575'), ('TECH',AZURE), ('TOYS','713bc5'), ('TRAVEL','15766e')]
rand = Random(214)
PRICES = {item['id']: item['price'] for group in DEPARTMENTS for item in group['items']}


# Handmade marker lettering on a 6 by 8 grid. Use exaggerated angled strokes
# for the promotional placards, separate from the clean shelf lettering.
STROKES = {
    'D':['00085567451100'], 'O':['102015175767605010'],
    'N':['00086068'], 'Q':['102015175767605010','3260'],
    'U':['080110506168'], 'I':['0858','3008','0050'],
    'J':['1858','4841301002'], 'T':['0858','3830'],
    'E':['58080060','0454'], 'K':['0008','0458','2350'],
    'A':['00284860','1353'], 'B':['000848564504','4452601000'],
    'L':['080060'], 'S':['5808060454525000'],
    'P':['000858565404'], 'W':['0810345068'], 'H':['0008','6068','0454'],
    'G':['581806011050535433'], 'R':['000858565404','2460'],
    'V':['08204068'], 'F':['000858','0454'], '!':['3733','3031'],
    'ド':['2820','2452','4756','6776'], 'ン':['0816','005268'],
    'キ':['0767','0353','2840'], '大':['0565','281300','3360'],
    '安':['0706176756','3808','0868','0555','271362','552100'],
}

# Closed outlines share the same pen tip as open strokes.
STROKES.update({'O':['100107185867615010'], 'Q':['100107185867615010','3260'],
                'D':['00084866625000'], 'I':['0868','3830','0060'],
                'B':['00084867554404','4463615000'],
                '安':['3837','05076765','0464','271360','542100']})


def marker(p,word,x,y,height,col,d=.01,weight=1.66):
    unit=height/9.9
    for k,ch in enumerate(word):
        ox=x+unit*(k-(len(word)-1)*.5)*8.73
        for path in STROKES[ch]:
            pts=[(ox+(int(a)-3+.164*(int(b)-4))*unit,y+(int(b)-4)*unit)
                 for a,b in zip(path[::2],path[1::2])]
            for (ax,ay),(bx,by) in zip(pts,pts[1:]):
                dx,dy=bx-ax,by-ay
                length=hypot(dx,dy)
                f=unit*weight*.5/length
                u,v=dx*f,dy*f
                p.shape([(ax-u+v,ay-v-u),(bx+u+v,by+v-u),
                         (bx+u-v,by+v+u),(ax-u-v,ay-v+u)],col,d)


def burst(p,x,y,w,h,word,d=.012,tone=LEMON):
    points=[]
    for j in range(24):
        a=tau*j/24
        r=rand.uniform(.88,1.05) if j%2==0 else rand.uniform(.65,.735)
        points.append((.5*w*r*cos(a),.5*h*r*sin(a)))
    for i,(s,c) in enumerate([(1,BLACK),(.946,RED),(.828,tone)]):
        for j,pt in enumerate(points):
            p.shape([(x,y),(x+s*points[j-1][0],y+s*points[j-1][1]),
                     (x+s*pt[0],y+s*pt[1])],c,d+i*.003)
    if word in ('激安','安','目玉'):
        size=min(w*.46/len(word),h*.302)
        p.title(word,x+.026,y-.023,size,RED,d+.012,.015)
        p.title(word,x,y,size,BLACK,d+.016,.015)
    else:
        size=min(w*.62/len(word),h*.406)
        marker(p,word,x,y,size,BLACK,d+.013,1.95)


def bolt(p,x,y,w,h,c,d=.006):
    p.shape([(x-.37*w,y-.015*h),(x+.128*w,y-.015*h),
             (x+.49*w,y+.5*h),(x+.04*w,y+.5*h)],c,d)
    p.shape([(x-.145*w,y+.075*h),(x-.442*w,y-.5*h),
             (x+.363*w,y+.075*h)],c,d)


def deck():
    box(0,-.114,0,24,.343,20,INK,.061)
    floor(0,.058,0,23.99,19.99,'696372')
    for j in range(25):
        for i in range(30):
            c=('d3d0cc','d7d6d4','dfdcdc','dad7d5')[(i+j*2)%4]
            if i in (0,1,28,29):c='bac2ce' if (i+j)%2 else '9eabbc'
            if i in (13,14,15,16):c='ffb923' if j%2 else 'ffca26'
            floor((i-14.5)*.8,.061,(j-12)*.8,.789,.789,c)
    for side in (-1,1):
        floor(1.204*side,.063,0,.104,20,BLACK)
        floor(1.102*side,.063,0,.044,20,RED)
        for z in (5.94,2.1,-1.7,-5.5):
            for k in range(16):
                floor(side*(1.68+k*.474),.064,z,.288,.05,'796678')
            for j in range(2):
                p=Print(.186*side,.065,z-.289+j*.405,(-90,0,0))
                p.rect(0,0,.516,.149,BLACK,.001,-34*side)
        # Front lip of the cutaway wall.
        box(6.8*side,.19,9.927,10.37,.251,.143,BLACK)
        box(6.8*side,.317,9.921,10.37,.055,.149,RED)
        box(1.62*side,.316,9.859,.18,.481,.266,LEMON,.02)
    for z in [-7.4,-3.6,.2,4.0]:
        p=Print(0,.071,z,(-90,0,0))
        p.oval(0,0,.584,.584,RED,.001,n=16)
        p.oval(0,0,.489,.489,BLACK,.004,n=16)
        bolt(p,0,0,.688,.826,LEMON,.008)
    mat=Print(0,.069,8.72,(-90,0,0))
    for i,(w,h,c) in enumerate([(3.54,2.264,BLACK),(3.443,2.178,LEMON),
                                (3.335,2.063,RED),(3.172,1.918,BLACK)]):
        mat.rect(0,0,w,h,c,.003*i)
    # The Japanese wordmark above WELCOME shares the wall sign's texture.
    mat.title('WELCOME',0,-.478,.283,SNOW,.017,.237)


def cartons(x,y,z,w,h,d,angle=0):
    box(x,y+h*.5,z,w,h,d,KRAFT,rot=(0,angle,0))
    p=Print(x,y+h,z,(-90,angle,0))
    p.rect(0,0,w*.227,d*.997,TAPE,.004)
    p.rect(0,0,w*.017,d*.988,OCHRE,.006)
    p=Print(x,y+h*.5,z,(0,angle,0))
    p.rect(0,h*.366,w*.22,h*.26,TAPE,d*.5+.004)
    p.rect(w*.172,-h*.161,w*.376,h*.31,CREAM,d*.5+.004)
    p.rect(w*.151,-h*.13,w*.231,h*.074,BLACK,d*.5+.007)
    p.rect(w*.092,-h*.234,w*.137,h*.031,BLACK,d*.5+.007)
    for sx in (-.334,-.217):
        p.rect(w*sx,0,w*.035,h*.347,OCHRE,d*.5+.004)
        p.shape([(w*(sx-.059),.117*h),(w*(sx+.059),.117*h),
                 (sx*w,.286*h)],OCHRE,d*.5+.005)


def packets(x,y,z,n,step,depth,high,rot=0):
    # Sealed boxes, cans and bottles fill only the perimeter storage.
    p=Print(x,y,z,(0,rot,0))
    for k in range(n):
        u=(k-(n-1)*.5)*step
        h=high*rand.uniform(.765,1.014)
        c=COLORS[(k//2+int(x*8)+int(z*7)+int(y*5))%len(COLORS)]
        w=step*.897
        bottle=(k//3+int(x*7)+int(y*5))%3==1
        px,py,pz=p.xyz((u,h*.5,0))
        box(px,py,pz,w,h,depth,c,rot=(0,rot,0))
        if bottle:
            box(px,y+h+.031,pz,w*.6,.062,depth*.586,INK,rot=(0,rot,0))
        p.rect(u,h*.459,w*.957,h*.391,CREAM if c not in [SNOW,LEMON] else RED,depth*.5+.004)
        p.rect(u,h*.456,w*.558,h*.107,INK,depth*.5+.008)
        p.rect(u,h*.85,w*.966,h*.083,BLACK,depth*.5+.005)


def string_lights(x1,x2,y,z,n,flags=True):
    def point(i):
        return (x1+(x2-x1)*i/n, y-.415*sin(tau*.5*i/n), z)
    for i in range(n):
        a,b=point(i),point(i+1)
        m.beam(a,b,.021,INK,5)
        x,v,_=a
        if flags:
            col=(RED,LEMON,AZURE,PINK)[i%4]
            m.tri((a[0],a[1],z+.021),(.5*(a[0]+b[0]),v-.461,z+.021),(b[0],b[1],z+.021),col)
        post(x,v-.056,z+.049,.055,.123,BLACK,6)
        m.ball((x,v-.168,z+.056),.097,(SNOW,LEMON,AQUA,PINK)[i%4],6,4)


def walls():
    box(0,3.019,-10.067,24,6.028,.157,INK)
    box(0,5.953,-9.953,24,.152,.166,RED)
    box(0,5.799,-9.937,24,.093,.162,LEMON)
    # Keep 9.6 x 3.2 m free at (0,3.63,-9.85) for the removable game mural.
    box(0,3.63,-9.95,9.716,3.295,.081,BLACK)
    for side in (-1,1):
        box(4.922*side,3.63,-9.835,.167,3.574,.232,RED)
        box(4.838*side,3.63,-9.739,.046,3.371,.077,LEMON)
        box(0,3.63+side*1.704,-9.83,9.775,.134,.245,RED)
        box(0,3.63+side*1.632,-9.708,9.664,.034,.057,LEMON)
        # Dark low walls and open cutaways along the long edges.
        box(side*11.925,.67,0,.128,1.214,19.83,INK)
        box(side*11.858,1.264,0,.227,.066,19.855,LEMON)
        box(side*11.813,.133,0,.282,.126,19.83,RED)
        for j in range(12):
            z=(j-5.5)*1.605
            if j%3==1:
                for row in range(3):
                    for k in (-1,1):
                        cartons(side*11.756,.204+row*.373,z+.375*k,.709,.364,.218,-90*side)
            else:
                for row in range(2):
                    y=.203+.513*row
                    packets(side*11.759,y,z,6,.249,.201,.392,-90*side)
                    box(side*11.782,y-.03,z,.302,.061,1.598,LEMON if row else RED)
        # Floor-to-ceiling stock, advertised by hand-lettered clearance boards.
        x=side*8.487
        box(x,2.039,-9.933,6.78,3.969,.091,BLACK)
        for level in range(7):
            y=.201+level*.515
            if level in (0,4):
                for j in range(10):
                    cartons(x+(j-4.5)*.653,y,-9.758,.634,.449,.224)
            else:packets(x,y,-9.753,22,.297,.204,.411)
            box(x,y-.049,-9.763,6.726,.092,.276,SLATE)
            box(x,y-.019,-9.632,6.729,.049,.029,LEMON if level%2 else RED)
        for xx in [5.15,8.49,11.82]:
            box(side*xx,2.923,-9.786,.095,5.703,.263,BLACK)
        for j in range(2):
            px=side*(6.819+j*3.32)
            board=Print(px,4.576,-9.783)
            board.rect(0,0,3.25,1.791,LEMON if not j else AZURE)
            for k in range(9):
                board.rect(-1.36+k*.34,0,.108,1.801,ORANGE if not j else BLUE,.005,-9)
            pop=Print(px,4.578,-9.766,(0,0,(1-2*j)*side*6))
            burst(pop,0,0,3.348,1.943,('SALE','激安')[(j+(side>0))%2],.009,
                  SNOW if not j else LEMON)
        string_lights(5.015*side,11.805*side,5.958,-9.721,14)
    for level in range(3):
        y=.209+level*.528
        for k in (-1,0,1):
            if (level+k)%2:
                packets(3.19*k,y,-9.753,10,.304,.209,.418)
            else:
                for j in range(5):cartons(3.19*k+(j-2)*.622,y,-9.766,.598,.442,.217)
        box(0,y-.05,-9.748,9.654,.086,.283,RED if level%2 else LEMON)
    box(0,1.803,-9.764,9.816,.288,.281,BLACK)
    Print(0,1.799,-9.613).title('DISCOUNT STORE    DON QUIJOTE',0,0,.191,LEMON,.004,.19)
    box(0,5.606,-9.794,9.876,.418,.218,BLACK)
    p=Print(0,5.611,-9.678)
    for side in (-1,1):
        for j in range(9):
            p.oval(side*(2.262+j*.299),0,.063,.063,(LEMON,SNOW)[j%2],.017,n=7)


def ticket(p,price,large=False):
    # A small pixel alphabet keeps the three-dimensional price strips inexpensive.
    unit = .024 if large else .015
    digits = '$'+str(price)
    w = unit*(6*len(digits)+5)
    p.rect(0,0,w+.027,unit*11+.027,BLACK,.001)
    p.rect(0,0,w,unit*11,LEMON if large else SNOW,.004)
    p.rect(-w*.5+unit,0,unit*2,unit*11,RED,.007)
    for i,ch in enumerate(digits):
        rows = bytes.fromhex('040f141e051e04' if ch=='$' else mesh.letters[ch])
        for j,bits in enumerate(rows):
            start = None
            for k in range(6):
                if k<5 and bits & (16>>k):
                    if start is None:
                        start=k
                elif start is not None:
                    mid = -w*.5+(4+6*i+(start+k)*.5)*unit
                    p.rect(mid,(3-j)*unit,(k-start)*unit,unit*1.025,BLOOD if large else BLACK,.009)
                    start=None


def lantern(x,y,z,color):
    post(x,y,z,.063,.86,BLACK)
    m.ball((x,y,z),(.263,.342,.263),color,12,8)
    for side in (-1,1):
        post(x,y+.34*side,z,.149,.082,BLACK,12)
        post(x,y+.244*side,z,.184,.029,GOLD,12)
    p=Print(x,y,z+.267)
    bolt(p,0,0,.276,.382,LEMON if color==RED else RED)


def end_display(n,x,z,side):
    # Three stepped shelves face the main aisle. Preserve a 3 m clear path.
    for level,y in enumerate(END_LEVELS):
        box(1.735*side,y-.034,z,.415,.064,1.283,BLACK)
        box(1.529*side,y-.033,z,.03,.069,1.286,LEMON if level!=1 else RED)
        p=Print(1.511*side,y-.051,z,(0,-90*side,0))
        ticket(p,DEPARTMENTS[n]['items'][(n+level*3)%8]['price'])
    for k in (-1,1):
        box(1.6*side,1.212,z+.637*k,.09,2.012,.044,RED)
    post(x-side*3.361,2.727,z,.035,1.09,BLACK)
    m.beam((x-side*3.361,3.237,z),(side*1.867,3.237,z),.033,GOLD)
    lantern(side*1.932,2.842,z, RED if n%4 in (0,3) else CREAM)


def shelf(n,x,z):
    title,c=SECTIONS[n]
    floor(x,.069,z,7.553,1.605,'8e858a')
    floor(x,.071,z,7.419,1.49,'645768')
    box(x,.169,z,7.182,.198,1.329,BLACK)
    box(x,1.218,z,7.138,1.977,.094,SLATE)
    for p in [-3.438,-1.758,0,1.758,3.438]:
        box(x+p,1.189,z,.064,2.034,1.277,INK)
    for row,y in enumerate((*LEVELS,2.192)):
        box(x,y-.031,z,7.276,.062,1.417,INK)
        floor(x,y+.0009,z,7.196,1.331,'68687a')
        for side in (-1,1):
            angle=0 if side>0 else 180
            face=Print(x,y-.045,z+side*.711,(0,angle,0))
            face.rect(0,0,7.15,.076,c)
            if y>2:
                face.rect(0,-.013,7.10,.044,LEMON,.003)
                continue
            for bay,u in enumerate(BAYS):
                item = DEPARTMENTS[n]['items'][SLOTS[row][bay]]
                special = (bay+row+n)%4==0
                card = Print(x+u,y-.052,z+side*.731,(0,angle,(-5 if n%2 else 5) if special else 0))
                ticket(card,item['price'],special)
                face.rect(u*side-.51,0,.42,.026,CREAM,.005)
                face.rect(u*side+.51,0,.42,.026,CREAM,.005)
    for side in [-1,1]:
        xp=x+side*3.565
        box(xp,1.209,z,.126,1.982,1.388,c)
        yaw=90*side
        end=Print(x+side*3.647,1.207,z,(0,yaw,0))
        end.rect(0,0,1.326,1.886,BLACK)
        end.rect(0,.818,1.32,.261,LEMON,.004)
        end.title('%02d'%(n+1),0,.817,.197,BLACK,.008)
        if side*x>0:
            burst(end,0,-.078,1.345,1.096,'安' if (n+side)%2 else 'GO',.025)
        else:
            end_display(n,x,z,-side)
        box(xp,1.203,z+side*.668,.198,2.028,.085,RED)
        box(xp,1.203,z-side*.668,.198,2.028,.085,LEMON)
        # Shallow promotional cards clip to the perimeter, not the stock bays.
        if side*x>0:
            card=Print(x+side*3.446,1.09,z+.74,(0,0,side*7))
            burst(card,0,0,.677,.639,'!',.009)
    # Low, broad roof sign. Shelf contents and people on the far side stay visible.
    box(x,2.212,z,7.369,.048,1.421,BLACK,.017)
    # Pitch the category boards towards approaching shoppers.
    pitch = -72
    box(x,2.477,z,7.375,1.385,.05,BLACK,rot=(pitch,0,0))
    p=Print(x,2.506,z+.010,(pitch,0,0))
    p.rect(0,0,7.301,1.32,c,.002)
    for j in range(23):
        p.rect((j-11)*.297,0,.154,1.133,BLACK,.005,-11)
    p.rect(0,0,4.744,1.247,LEMON,.009,-2)
    p.rect(0,0,4.588,1.112,BLACK,.013,-2)
    p.rect(-1.653,0,1.013,.888,c,.018)
    p.title('%02d'%(n+1),-1.654,0,.513,SNOW,.022)
    p.title(title,.607,0,.455,LEMON,.024,.058)
    p.rect(.609,-.373,2.766,.056,c,.026)
    for side in (-1,1):
        pop=Print(x+side*2.898,2.542,z+.022,(pitch,0,side*2))
        word=('HOT','WOW','NEW','SALE','BIG','GET','安','ドンキ')[(n+(4 if side<0 else 0))%8]
        burst(pop,0,0,1.664,1.369,word,.012,SNOW if side<0 else LEMON)



def pennant(x,z,col,word):
    """Double-sided Japanese shop banner, mounted at the outer edge of a rack."""
    post(x,.159,z,.237,.176,INK,10)
    post(x,1.874,z,.029,3.53,STEEL)
    arm=-.824 if x<0 else .824
    m.beam((x,3.569,z),(x+arm,3.569,z),.029,SNOW)
    box(x+arm*.52,2.526,z,.712,1.94,.025,col)
    for yaw in (0,180):
        board=Print(x+arm*.52,2.526,z,(0,yaw,0))
        for i in (-1,1):
            board.rect(0,.884*i,.626,.063,LEMON,.018)
        for i,ch in enumerate(word):
            board.title(ch,0,.33-i*.693,.395,SNOW,.022)

def promo_island():
    # Stock positions in donki_layout.py rest on these three stepped plinths.
    floor(6.2,.068,7.74,5.398,2.102,'897676')
    for keys,(z,y) in zip(ISLAND,PODIUM):
        box(6.2,(y+.064)/2,z,5.168,y-.064,.6,INK,.021)
        box(6.2,y-.065,z+.303,5.161,.123,.046,RED)
        box(6.2,y-.011,z+.318,5.179,.031,.039,LEMON)
        for j,key in enumerate(keys):
            x=6.2+1.67*(j-1)
            ticket(Print(x,y-.076,z+.344),PRICES[key],True)
    for side in (-1,1):
        x=6.2+side*2.59
        for i,(z,y) in enumerate(PODIUM):
            box(x,y/2+.061,z,.114,y,.593,RED)
            box(x,y+.068,z,.142,.054,.612,GOLD)
        post(x,1.27,6.925,.029,2.317,INK)
        p=Print(x,1.993,6.932,(-13,0,side*7))
        burst(p,0,0,1.761,1.23,'HOT' if side<0 else 'NEW',.028)
    # A shallow pitched sign on the rear edge keeps the sweets visible behind it.
    box(6.2,1.828,6.863,3.718,.512,.055,BLACK,rot=(-22,0,0))
    p=Print(6.2,1.828,6.863,(-22,0,0))
    p.rect(0,0,3.62,.432,LEMON,.034)
    p.title('PICK  &  MIX',0,0,.308,BLACK,.039)
    for i in (-1,1):
        bolt(p,1.54*i,0,.339,.362,RED,.043)
    for j in range(3):
        for k in range(3-j):
            cartons(9.735+(k-1+j*.5)*.62,.068+j*.421,7.776,.595,.408,.708,-7+3*j)

def register():
    floor(-6.221,.068,7.801,5.197,1.736,'816d71')
    box(-6.221,.563,7.801,4.89,.979,1.413,RED,.075)
    box(-6.221,.972,7.801,4.943,.158,1.524,GOLD,.026)
    box(-6.221,1.064,7.801,5.03,.112,1.568,INK,.036)
    box(-7.255,1.128,7.81,2.493,.015,1.218,STEEL)
    for i in range(13):
        box(-8.387+i*.188,1.139,7.81,.165,.016,1.104,SLATE)
    front=Print(-6.221,.552,8.52)
    front.rect(0,0,4.665,.656,BLACK,.011)
    front.title('CHECKOUT',0,0,.379,LEMON,.015,.116)
    for side in (-1,1):
        bolt(front,1.924*side,0,.419,.497,SNOW,.026)
    # Customer-facing till, payment pad and receipt.
    box(-5.27,1.225,7.672,1.018,.187,.733,STEEL,.032)
    post(-5.27,1.502,7.612,.089,.552,BLACK)
    box(-5.27,1.81,7.668,1.187,.725,.134,BLACK,.044,(-13,0,0))
    screen=Print(-5.27,1.81,7.668,(-13,0,0))
    screen.rect(0,0,1.069,.602,'194056',.069)
    screen.title('OPEN',0,.071,.227,AQUA,.078)
    screen.rect(0,-.159,.853,.036,SNOW,.075)
    box(-4.41,1.21,8.093,.412,.14,.509,SLATE,.02)
    floor(-4.41,1.281,7.972,.318,.158,AQUA)
    for k in range(3):
        for j in (-1,0,1):
            box(-4.41+.098*j,1.289,8.107+.076*k,.076,.013,.055,LIME if k==2 and j==1 else SNOW)
    box(-5.996,1.253,8.035,.358,.268,.43,CREAM,.024)
    floor(-5.996,1.388,8.07,.313,.063,BLACK)
    box(-5.996,1.494,8.06,.247,.22,.016,SNOW,rot=(-12,0,0))
    # Lane number and nested baskets.
    post(-8.35,1.947,7.345,.047,1.751,INK)
    box(-8.35,2.659,7.345,1.17,.88,.092,RED,.033)
    badge=Print(-8.35,2.659,7.405)
    badge.title('01',0,0,.531,SNOW,.013)
    for stack in (-1,1):
        x=-9.865
        z=7.865+stack*.519
        box(x,.157,z,1.224,.179,.997,INK,.031)
        for j in range(6):
            y=.328+.129*j
            box(x,y,z,1.064,.171,.797,RED)
            box(x,y+.066,z,1.132,.061,.869,BLOOD)
            floor(x,y+.099,z,.983,.729,'792226')
        for i in range(7):
            box(x+(i-3)*.124,1.042,z,.053,.055,.813,BLACK)
        for side in (-1,1):
            box(x,1.104,z+.32*side,1.014,.049,.06,LEMON)


if __name__ == '__main__':
    deck()
    walls()
    for n,(x,z) in enumerate(RACKS):
        shelf(n,x,z)
        if n in (0,1,4,5):
            pennant(-9.67 if x<0 else 9.67,z+.543,RED if n in (0,5) else BLUE,
                    {0:'目玉',1:'限定',4:'新作',5:'特典'}[n])
    promo_island()
    register()
    mesh.out=OUTPUT
    OUTPUT.mkdir(parents=True,exist_ok=True)
    print('Don Quijote fixtures:',m.save('hall'),'triangles')
