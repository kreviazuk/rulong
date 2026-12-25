"""Build the Fresh Market single-mesh props. Run python3 -B art/market_products.py.
All products have +Z fronts, a centred footprint and a .60 m maximum span.
The same assets feed the shelf displays and the 2D catalogue (market_icons.cpp).
"""
import json
import sys
from pathlib import Path
from math import cos, sin, tau

import mesh
from mesh import Model, mid
from houses import PaintedType
from groceries import GOODS, profile, stalk, tray, disk

BASE = Path(__file__).resolve().parents[1]
PRODUCTS = BASE / 'assets/venues/market/products'
WHITE, CREAM, SAND, HONEY = 'fffcf4','fff0c8','f1bf78','ffac26'
INK, NAVY, BLUE, SKY, TEAL = '25324a','154578','277ad0','73d4eb','008a78'
RED, RUBY, ROSE, CORAL = 'ec3527','a62237','f9899a','ff6950'
GREEN, LEAF, LIME, JADE = '23623f','54a334','a5d536','4fba89'
COCOA, BROWN, TOAST, AMBER = '5e3322','945132','c97432','ed973b'
PLUM, VIOLET, LILAC, LEMON = '5e345e','7258b0','b899e7','ffe547'
OLD = {fn.__name__:fn for fn in GOODS}


def word(m,text,y,z,width,color=WHITE,height=.08):
    size=min(height,width/(len(text)*.82))
    Model.text(PaintedType(m),text,(0,y,z),size,color,depth=.002)


def oval(m,center,size,color,angle=0):
    m.ball(center,size,color,7,4,rot=(0,0,angle))


def petals(m,center,r,color,leaf,qty=6):
    x,y,z=center
    for i in range(qty):
        a=tau*i/qty
        m.ball((x+r*.52*cos(a),y,z-r*.52*sin(a)),(r*.59,r*.13,r*.25),
               leaf if i%2 else color,6,3,rot=(0,360*i/qty,0))


def flower(m,y,z,r,petal=WHITE,heart=HONEY):
    for i in range(5):
        a=tau*i/5
        oval(m,(r*.54*cos(a),y+r*.54*sin(a),z),(r*.51,r*.3,.008),petal,i*72)
    disk(m,0,y,z+.008,r*.31,heart)


def badge(m,text,y,z,w,c,ink=WHITE,h=.108):
    m.box((0,y,z),(w,h,.022),c,bevel=.009)
    word(m,text,y,z+.013,w*.89,ink,h*.62)


def block(m,w,h,d,c,bevel=.022):
    m.box((0,h/2,0),(w,h,d),c,bevel=bevel)


def stamp(m,y,z,c,leaf=LEAF):
    disk(m,0,y,z,.071,c)
    oval(m,(.042,y+.065,z+.004),(.05,.018,.006),leaf,25)
    oval(m,(-.032,y+.027,z+.006),(.011,.021,.005),WHITE,-30)


def sprig(m,x,y,z,colour=LIME):
    m.beam((x-.05,y-.053,z),(x+.037,y+.064,z),.006,colour,5)
    for i in range(3):
        a,b=x-.028+.024*i,y-.026+.032*i
        for side in [-1,1]:
            oval(m,(a+.021*side,b+.012,z+.002),(.031,.011,.006),colour,49-36*side)


def jar(m,text,body,cap,paper,ink):
    profile(m,[(0,.14,body),(.028,.165,body),(.082,.166,paper),(.283,.166,body),
               (.345,.165,body),(.383,.136,cap),(.395,.136,cap),(.4,.162,cap),
               (.453,.162,cap),(.462,.15,cap)],14)
    m.cyl((0,.464,0),.107,.005,paper,14)
    badge(m,text,.184,.165,.272,paper,ink)
    for y in [.092,.274]:
        m.cyl((0,y,0),.168,.014,ink,14)


def pouch(m,text,base,top,band,ink):
    # Gusseted stand-up pack with sealed, serrated foil ends.
    rings=[]
    for y,w,d in [(0,.22,.018),(.044,.214,.024),(.117,.197,.109),(.44,.197,.109),
                  (.54,.221,.022),(.575,.222,.018)]:
        rings.append([(-w*.8,y,d),(w*.8,y,d),(w,y,d*.5),(w,y,-d*.5),
                      (w*.8,y,-d),(-w*.8,y,-d),(-w,y,-d*.5),(-w,y,d*.5)])
    for j,c in enumerate([top,base,base,base,top]):
        for i in range(8):
            a,b=rings[j:j+2]
            m.face([a[i-1],a[i],b[i],b[i-1]],(0,.22,0),c)
    m.poly(rings[0][::-1],top)
    m.poly(rings[-1],top)
    for y in [.011,.554]:
        for i in range(-4,5):
            m.box((i*.045,y+.005,.019),(.018,.026,.003),base)
    badge(m,text,.365,.11,.353,band,ink,.115)


def package(m,text,base,band,ink,w=.432,h=.585,d=.225):
    block(m,w,h,d,base)
    for y in [.056,.93]:
        m.box((0,y*h,0),(w+.004,.037,d+.005),band)
    badge(m,text,h*.665,d/2,w+.008,band,ink,h*.239)
    m.box((0,h*.86,d/2),(.124,.013,.004),ink)
    for i in range(4):
        m.box((w/2-.001,.13+i*.031,.0),(.005,.014,d*(.65-i*.04)),band)


def build(key,dept):
    model=Model()
    if key in OLD:
        OLD[key](model)
    else:
        DRAW[dept](model,key)
    bounds=[(min(axis),max(axis)) for axis in list(zip(*model.verts))[:3]]
    (x0,x1),(y0,y1),(z0,z1)=bounds
    origin=((x0+x1)*.5,y0,(z0+z1)*.5)
    scale=.60/max(x1-x0,y1-y0,z1-z0)
    model.verts=[tuple((v[i]-origin[i])*scale for i in range(3))+v[3:] for v in model.verts]
    return model


def generate(keys):
    original=mesh.out
    try:
        tris={}
        for aisle in json.loads((BASE/'data/market.json').read_text()):
            mesh.out=PRODUCTS/aisle['id']
            mesh.out.mkdir(parents=True,exist_ok=True)
            for item in aisle['items']:
                key=item['id']
                if keys and key not in keys:continue
                assert key not in tris,key
                tris[key]=build(key,aisle['id']).save(key)
        print('Fresh Market:',len(tris),'models,',sum(tris.values()),'triangles, max',max(tris.values()))
    finally:
        mesh.out=original


def tube(m,points,r,c,sides=7):
    for i,(x,y,z) in enumerate(points):
        x0,y0,_=points[i-1 if i else -2]
        x1,y1,_=points[i+1 if i+1<len(points) else 1]
        length=((x1-x0)**2+(y1-y0)**2)**.5
        a,b=(y1-y0)/length,(x0-x1)/length
        ring=[(x+r*a*cos(tau*j/sides),y+r*b*cos(tau*j/sides),z+r*sin(tau*j/sides)) for j in range(sides)]
        if i:
            for k in range(sides):
                m.face([ring[k-1],ring[k],last[k],last[k-1]],mid(points[i-1:i+1]),c)
        last=ring


def fruit(m,key):
    if key=='pear':
        profile(m,[(0,.105,'afab28'),(.056,.18,'c5c530'),(.16,.211,'d8db32'),
                   (.258,.188,'d9e334'),(.382,.113,'bee133'),(.475,.072,'b5d129'),(.49,.031,LEAF)])
        stalk(m,.49)
        for x,y,z in [(-.12,.263,.146),(-.16,.238,.11),(-.144,.196,.15)]:
            m.ball((x,y,z),.01,HONEY,5,3)
    elif key=='grapes':
        for row,count in enumerate([1,3,5,6]):
            for i in range(count):
                a=tau*(i+.25*row)/count
                r=count*.026 if row else 0
                m.ball((r*cos(a),.091+.111*row,r*sin(a)),.095,
                       ['7154c5','552883','8c4cb3','693590'][(i+row)%4],8,5)
        m.beam((0,.401,0),(.036,.594,.04),.022,BROWN,6)
        oval(m,(-.10,.526,0),(.161,.034,.094),GREEN,12)
        oval(m,(.12,.502,.09),(.12,.034,.076),LEAF,-27)
    elif key=='watermelon':
        # Cut wedge with concentric layers of rind, pith and seed-studded flesh.
        for r,d,c in [(.32,.168,GREEN),(.292,.175,'d9f09b'),(.27,.181,'ff4946')]:
            pts=[(r*cos(i*tau/32),.32+(.32-r)*.075-r*sin(i*tau/32)) for i in range(17)]
            for z in [-d*.5,d*.5]:
                m.face([(x,y,z) for x,y in pts],(0,.2,0),c)
            for i,(x,y) in enumerate(pts):
                a,b=pts[i-1]
                m.face([(a,b,-d*.5),(a,b,d*.5),(x,y,d*.5),(x,y,-d*.5)],(0,.2,0),c)
        for i in range(7):
            a=tau*(i+1)/16
            oval(m,(.196*cos(a),.32-.196*sin(a),.093),(.019,.012,.004),INK,-(i+1)*22.5)
    elif key=='pineapple':
        profile(m,[(0,.118,BROWN),(.048,.175,AMBER),(.202,.186,HONEY),
                   (.342,.17,AMBER),(.401,.13,HONEY),(.414,.081,LEAF)])
        for row in range(4):
            for i in range(8):
                a=tau*(i+row*.5)/8
                m.box((.17*cos(a),.082+.078*row,-.17*sin(a)),(.032,.056,.056),
                      'd67d24',rot=(45,45*(i+row*.5),0))
        for i in range(8):
            a=tau*i/8
            m.ball((.06*cos(a),.484,-.06*sin(a)),(.044,.169,.039),
                   (LEAF,GREEN)[i%2],6,4,rot=(0,i*45,-40 if i%2 else -21))
    elif key=='strawberries':
        for i,(x,y,z) in enumerate([(-.132,0,.084),(.137,.03,.04),(0,.063,-.159)]):
            profile(m,[(0,.033,RUBY),(.10,.113,RED),(.206,.142,RED),
                       (.26,.105,'f93228'),(.272,.038,LEAF)],9,(x,y,z))
            petals(m,(x,y+.269,z),.115,GREEN,LEAF)
            m.beam((x,y+.27,z),(x+.027,y+.332,z),.014,LEAF,5)
            for r in range(2):
                for j in range(3):
                    a=(j-1)*.73+r*.2
                    m.ball((x+(.106+r*.025)*sin(a),y+.111+r*.079,z+(.106+r*.025)*cos(a)),
                           (.011,.019,.012),LEMON,5,3)
    else:raise KeyError(key)


def vegetables(m,key):
    if key=='broccoli':
        m.cyl((0,.145,0),.071,.296,'91cb42',8,top=.103)
        for i in range(6):
            a=tau*i/6
            x,z=.151*cos(a),.151*sin(a)
            m.beam((0,.151,0),(x,.315,z),.045,'90c54d',6)
            m.ball((x,.332,z),.125,(GREEN,'398640','55a234')[i%3],8,5)
        for i in range(4):
            a=tau*i/4
            m.ball((.088*cos(a),.417,.088*sin(a)),.124,('4b9c3c','378838')[i%2],8,5)
    elif key=='cucumber':
        for s in [-1,1]:
            profile(m,[(0,.038,GREEN),(.055,.089,GREEN),(.222,.093,'388842'),
                       (.48,.096,'328743'),(.572,.082,GREEN),(.62,.041,LEAF)],9,
                    (-.249,.09, s*.082),rot=(0,0,-65 if s<0 else -73))
        for i in range(6):
            m.ball((-.181+i*.08,.123+i*.024,.171),.009,LIME,5,3)
    elif key=='corn':
        profile(m,[(0,.044,LEAF),(.076,.111,HONEY),(.475,.103,HONEY),(.54,.062,LEMON),(.565,.027,LEMON)],9)
        for row in range(6):
            for i in range(8):
                a=tau*i/8
                m.box((.103*cos(a),.16+.059*row,.103*sin(a)),(.044,.052,.067),
                      LEMON if i%3 else 'ffd432',rot=(0,-i*45,0))
        for s in (-1,1):
            oval(m,(s*.118,.152,.022),(.055,.228,.112),LEAF,-s*28)
            oval(m,(s*.063,.116,.097),(.044,.175,.056),LIME,-s*38)
    elif key=='eggplant':
        profile(m,[(0,.099,PLUM),(.104,.192,'58257b'),(.225,.183,'702d96'),
                   (.379,.123,'632577'),(.494,.09,'612b7f'),(.54,.057,GREEN)],10,rot=(0,0,-24))
        petals(m,(.205,.475,0),.118,GREEN,LEAF)
        m.beam((.204,.458,0),(.29,.58,.012),.031,GREEN)
        oval(m,(-.027,.219,.139),(.02,.088,.012),LILAC,-22)
    elif key=='pepper':
        for i in range(4):
            a=tau*i/4+.56
            m.ball((.109*cos(a),.211,.109*sin(a)),(.148,.226,.145),
                   ('fe4422','f33915')[i%2],9,6)
        petals(m,(0,.416,0),.104,LEAF,GREEN)
        m.beam((0,.387,0),(.048,.536,.015),.035,GREEN)
    else:raise KeyError(key)


def bakery(m,key):
    if key=='baguette':
        profile(m,[(0,.03,BROWN),(.061,.093,TOAST),(.131,.112,AMBER),(.74,.108,AMBER),
                   (.807,.091,TOAST),(.861,.043,BROWN)],10,(-.266,.07,0),(0,0,-43))
        for i in range(4):
            oval(m,(-.149+i*.126,.197+i*.132,.103),(.09,.023,.016),CREAM,-6)
    elif key=='croissant':
        for i in range(-3,4):
            a=.39*i
            r=.122-.023*abs(i)
            oval(m,(.264*sin(a),.054+.194*cos(a),-.076*cos(a)),
                 (.103-.01*abs(i),r*1.27,r),[AMBER,'ffb743','e58926','d76511'][abs(i)],-i*19)
            if i in [-1,0,1]:
                oval(m,(.264*sin(a)-.037,.085+.194*cos(a),.025),(.018,r,.018),'ffcf73',-i*19)
    elif key in ['bagel','donut']:
        pts=[(.191*cos(tau*i/24),.251+.18*sin(tau*i/24),0) for i in range(25)]
        tube(m,pts,.096,'d7802a',10)
        if key=='donut':
            tube(m,[(x,y,z+.033) for x,y,z in pts],.093,'ef719e',10)
        for i in range(21):
            a=tau*i/21
            r=.167+.04*(i%2)
            colour=[LEMON,CREAM,TEAL,VIOLET][i%4] if key=='donut' else CREAM
            m.box((r*cos(a),.251+r*sin(a),.125 if key=='donut' else .091),
                  (.031,.012,.009),colour,rot=(0,0,i*37))
    elif key=='muffin':
        profile(m,[(0,.16,COCOA),(.035,.168,TOAST),(.226,.209,AMBER),(.246,.231,BROWN),
                   (.321,.237,TOAST),(.4,.17,'efb351'),(.442,.093,AMBER)])
        for i in range(12):
            a=tau*i/12
            m.beam((.164*cos(a),.01,.164*sin(a)),(.206*cos(a),.224,.206*sin(a)),.009,SAND,5)
        for x,y,z in [(.103,.392,.127),(-.153,.335,.15),(.03,.314,.216),(-.04,.437,.048),(.121,.412,-.073)]:
            m.ball((x,y,z),.041,PLUM,7,4)
    elif key=='pretzel':
        pts=[]
        for i in range(49):
            t=tau*i/48
            pts.append((.257*sin(2*t),.251+.16*cos(3*t)+.071*cos(2*t),.052*sin(3*t)))
        tube(m,pts,.055,TOAST)
        for i in range(0,48,3):
            x,y,z=pts[i]
            m.box((x,y,z+.052),(.02,.021,.015),CREAM,rot=(0,0,i*19))
    elif key=='cake':
        for i,c in enumerate([CREAM,'ffc56c',ROSE,CREAM,'ffc56c',WHITE]):
            base=[(-.296,.06*i,.196),(.29,.06*i,.196),(.26,.06*i,-.246)]
            lid=[(x,y+.06,z) for x,y,z in base]
            m.poly(lid,c)
            m.poly(base[::-1],c)
            for j in range(3):
                m.face([base[j-1],base[j],lid[j],lid[j-1]],(.14,.06*i+.03,.06),c)
        for x,z in [(.189,.076),(.001,.124)]:
            profile(m,[(0,.043,RED),(.064,.084,'ff3a26'),(.135,.06,RED),(.155,.02,RUBY)],8,(x,.346,z))
            petals(m,(x,.497,z),.058,GREEN,LEAF,4)
    else:raise KeyError(key)


def can(m,text,base,band,ink,h=.45,r=.17):
    silver='b9d4da'
    profile(m,[(0,r*.87,silver),(.018,r*.94,base),(.05,r,base),
               (.092,r,band),(.111,r,base),(h-.099,r,band),(h-.08,r,base),
               (h-.049,r,base),(h-.023,r*.904,silver),(h,r*.91,silver)],16)
    m.cyl((0,h+.002,0),r*.8,.006,'87abb7',16)
    m.cyl((0,h+.009,.066),r*.272,.009,INK,9)
    m.box((0,h+.015,-.01),(.062,.012,.093),WHITE,bevel=.005)
    if text:badge(m,text,h*.485,r,r*1.78,band,ink,.12)


def bottle(m,text,body,cap,paper,ink):
    profile(m,[(0,.122,body),(.052,.161,body),(.128,.16,paper),
               (.352,.159,body),(.419,.157,body),(.486,.122,body),
               (.529,.071,body),(.606,.071,cap),(.612,.083,cap),(.68,.083,cap)],14)
    m.cyl((0,.617,0),.087,.017,ink,14)
    badge(m,text,.243,.151,.268,paper,ink,.104)
    for y in [.124,.354]:
        m.cyl((0,y,0),.161,.017,ink,14)
    oval(m,(-.085,.456,.105),(.019,.049,.009),CREAM,25)


def drinks(m,key):
    if key=='apple_juice':
        bottle(m,'APPLE','ffa922',GREEN,'f1faac',GREEN)
        stamp(m,.395,.161,RED)
    elif key=='cola':
        can(m,'COLA','c7192b',RED,WHITE,.548)
        m.box((0,.165,.162),(.239,.021,.026),WHITE,rot=(0,0,7))
        for x,y in [(-.091,.356),(-.062,.379),(.082,.361)]:
            disk(m,x,y,.165,.014,WHITE)
    elif key=='lemonade':
        bottle(m,'LEMON',LEMON,TEAL,'fdffe2',GREEN)
        for x in [-.062,.062]:
            disk(m,x,.391,.157,.057,HONEY)
            disk(m,x,.391,.161,.05,LEMON)
            for i in range(3):
                m.box((x,.391,.167),(.007,.093,.006),CREAM,rot=(0,0,i*60))
    elif key=='iced_tea':
        bottle(m,'TEA','ba5a26','de6b1d',GREEN,CREAM)
        sprig(m,0,.394,.157)
    elif key=='coffee':
        can(m,'BREW',COCOA,'153648',SAND,.423,.163)
        for x in [-.041,.041]:
            oval(m,(x,.313,.157),(.047,.026,.012),TOAST,34)
            m.box((x,.313,.167),(.071,.009,.005),CREAM,rot=(0,0,34))
    elif key=='sparkling_water':
        can(m,'FIZZ',SKY,'167ad4',WHITE,.59,.139)
        for x,y,r in [(-.031,.397,.041),(.052,.421,.024),(.027,.168,.04),(-.045,.13,.018)]:
            disk(m,x,y,.139,r,WHITE)
            disk(m,x,y,.143,r*.64,SKY)
    else:raise KeyError(key)


def dairy(m,key):
    text,base,paper,ink={
        'almond_milk':('ALMOND','f2b780',CREAM,COCOA),
        'oat_milk':('OAT','7bcfce','175375',CREAM),
        'chocolate_milk':('CHOCO',COCOA,'e29252',COCOA),
    }[key]
    block(m,.344,.507,.302,base,.013)
    m.box((0,.06,0),(.35,.073,.309),paper)
    for s in [-1,1]:
        x,z=s*.172,s*.151
        m.face([(-.172,.5,z),(.172,.5,z),(.172,.63,0),(-.172,.63,0)],(0,.5,0),paper)
        m.face([(x,.5,-.151),(x,.5,.151),(x,.63,0)],(0,.5,0),base)
    m.box((0,.649,0),(.346,.044,.023),ink)
    m.cyl((.069,.585,.085),.06,.06,RED if key!='chocolate_milk' else SKY,10,rot=(49,0,0))
    badge(m,text,.252,.151,.35,paper,ink,.137)
    word(m,'MILK',.157,.153,.195,ink,.056)
    if key=='oat_milk':sprig(m,0,.409,.158,CREAM)
    elif key=='almond_milk':
        for s in [-1,1]:
            oval(m,(s*.044,.406,.153),(.031,.071,.016),BROWN,24*s)
            oval(m,(s*.044,.406,.169),(.013,.049,.003),SAND,24*s)
    elif key=='chocolate_milk':
        for i in range(3):
            m.box(((i-1)*.086,.408,.157),(.075,.077,.027),BROWN,bevel=.012)


def meat(m,key):
    tray(m,TEAL if key in ['salmon','shrimp'] else RUBY)
    if key=='beef':
        m.box((0,.149,0),(.546,.102,.309),'c33938',bevel=.037)
        for i in range(11):
            x=(i-5)*.044
            a=(x,.19,-.132)
            for j in range(3):
                b=(x+.016*sin(i*8+j*3),.201+.008*cos(i+j),-.047+.094*j)
                m.beam(a,b,.024,[RED,'e55358','fa7263'][(i+j)%3],6)
                a=b
    elif key=='steak':
        for r,y,c in [(1,.145,'fbb9a0'),(.97,.166,'d6263d'),(.91,.18,'b71e3a')]:
            m.ball((0,y,.0),(.296*r,.062,.154*r),c,12,6,rot=(0,10,0))
        for i in range(-2,3):
            m.ball((i*.087,.234-.006*abs(i),-.02*i),(.008,.008,.077),ROSE,6,4,rot=(0,28,0))
        m.cyl((-.16,.228,.036),.047,.016,CREAM,9)
        m.cyl((-.16,.237,.036),.025,.006,BROWN,9)
    elif key=='bacon':
        for i in range(4):
            m.box((0,.134+i*.021,.117-.087*i),(.544,.038,.098),'d84e56',bevel=.013)
            for j in [-1,1]:
                m.box((0,.154+i*.021,.117-.087*i+.023*j),(.524,.006,.018),CREAM)
    elif key=='sausages':
        for i in range(3):
            z=.103*(i-1)
            m.beam((-.219,.155,z),(.219,.155,z),.055,'c23a23',10)
            for s in [-1,1]:
                m.ball((.219*s,.155,z),.055,'b83220',8,4)
                m.beam((.261*s,.155,z),(.29*s,.155,z),.018,'f8915a',6)
            m.box((0,.208,z),(.371,.009,.016),'ff8452')
    elif key=='salmon':
        m.box((0,.135,0),(.559,.067,.278),'47647a',bevel=.031)
        m.box((0,.188,0),(.565,.101,.277),'ff7b57',bevel=.037)
        for i in range(-3,4):
            for s in [-1,1]:
                m.beam((.067*i-.03,.237,.0),(.067*i+.018,.237,s*.109),.009,CREAM,5)
    elif key=='shrimp':
        for x in [-.157,.101]:
            for z in [-.082,.083]:
                for i in range(5):
                    a=i*.93
                    m.ball((x+.079*cos(a),.157,z+.053*sin(a)),.049-i*.005,
                           ['fc815a','ffb78e'][i%2],7,4)
                m.ball((x-.043,.156,z-.048),(.043,.013,.038),'e5573d',6,3)
    else:raise KeyError(key)


def frozen(m,key):
    if key=='pizza':
        m.box((0,.083,0),(.626,.166,.626),RED,bevel=.019)
        badge(m,'PIZZA',.089,.312,.41,GREEN,CREAM,.095)
        m.box((0,.168,0),(.575,.01,.575),CREAM)
        m.cyl((0,.177,0),.247,.019,AMBER,16)
        m.cyl((0,.189,0),.223,.009,LEMON,16)
        for i in range(7):
            a=tau*i/7
            m.cyl((.161*cos(a),.194,.161*sin(a)),.046,.007,RED,9)
            m.cyl((.097*cos(a+.15),.195,.097*sin(a+.15)),.019,.008,GREEN,6)
        m.cyl((0,.194,0),.046,.007,RED,9)
    elif key=='dumplings':
        pouch(m,'DUMPLINGS',SKY,BLUE,NAVY,WHITE)
        for x in [-.076,.077]:
            oval(m,(x,.184,.118),(.077,.031,.016),TEAL)
            oval(m,(x,.206,.137),(.069,.043,.022),WHITE)
            for i in [-1,0,1]:
                oval(m,(x+i*.029,.236,.14),(.014,.027,.012),CREAM,-i*23)
    elif key=='fries':
        pouch(m,'FRIES','d62632',HONEY,CREAM,RED)
        for i in range(7):
            m.box(((i-3)*.029,.221+.024*cos(i),.117),(.026,.126,.027),
                  [LEMON,HONEY][i%2],rot=(0,0,(3-i)*6))
        m.box((0,.164,.138),(.203,.072,.018),NAVY)
    elif key=='peas':
        pouch(m,'PEAS','3d9e47',LIME,GREEN,WHITE)
        oval(m,(0,.209,.112),(.139,.057,.011),GREEN,12)
        for i in [-1,0,1]:
            m.ball((i*.072,.209+i*.017,.124),.035,LIME,7,4)
    elif key=='waffles':
        package(m,'WAFFLES','f7bf42',RUBY,CREAM)
        for i in range(-2,3):
            m.box((0,.181+.044*i,.123),(.192,.014,.012),BROWN)
            m.box((i*.044,.181,.124),(.014,.192,.013),BROWN)
        m.box((.017,.186,.133),(.073,.057,.011),CREAM,rot=(0,0,19))
    elif key=='ice_cream':
        profile(m,[(0,.19,NAVY),(.028,.201,SKY),(.279,.227,WHITE),
                   (.311,.231,ROSE),(.32,.251,RUBY),(.361,.251,ROSE),(.371,.218,ROSE)])
        badge(m,'ICE CREAM',.157,.215,.38,NAVY,CREAM)
        for x,z,c in [(-.076,-.021,CREAM),(.084,-.033,COCOA),(0,.082,WHITE)]:
            m.ball((x,.374,z),(.089,.023,.089),c,9,4)
        m.ball((.041,.403,.042),.04,RED,7,4)
    elif key=='popsicle':
        m.box((0,.152,0),(.078,.304,.041),SAND,bevel=.019)
        for i,c in enumerate(['ff6a58','ffa12c','ffe763']):
            m.box((0,.288+.139*i,0),(.287,.154,.129),c,bevel=.027)
        for x in [-.052,.052]:
            m.box((x,.43,.061),(.046,.36,.028),CREAM,bevel=.012)
    elif key=='nuggets':
        pouch(m,'NUGGETS','f9a531',RUBY,RED,WHITE)
        for i in range(3):
            oval(m,((i-1)*.078,.178+.043*(i%2),.126),(.066,.041,.022),TOAST,i*38)
    else:raise KeyError(key)


def snacks(m,key):
    if key=='chips':
        pouch(m,'CHIPS','ffd632',RED,RUBY,WHITE)
        for i in range(3):
            oval(m,((i-1)*.063,.184+.031*(i%2),.127+i*.011),(.074,.044,.017),
                 [TOAST,'ffa423',CREAM][i],-20+i*36)
    elif key=='cookies':
        package(m,'COOKIES',SKY,COCOA,CREAM,w=.471,h=.476)
        for x in [-.086,.082]:
            disk(m,x,.152,.118,.093,AMBER)
            for i in range(6):
                a=tau*i/6
                disk(m,x+.058*sin(a),.152+.058*cos(a),.122,.012,COCOA)
    elif key=='chocolate':
        block(m,.345,.601,.066,COCOA,.012)
        for x in [-.109,0,.109]:
            for y in [.443,.544]:
                m.box((x,y,.035),(.098,.089,.05),'86412b',bevel=.016)
        m.box((0,.21,0),(.358,.392,.088),SAND)
        m.box((0,.181,0),(.365,.362,.103),PLUM,bevel=.012)
        badge(m,'COCOA',.212,.056,.335,PLUM,CREAM,.114)
        word(m,'DARK',.101,.054,.192,SAND,.049)
    elif key=='popcorn':
        for i in range(14):
            a,b=tau*i/14,tau*(i+1)/14
            m.quad((.158*cos(a),0,-.158*sin(a)),(.158*cos(b),0,-.158*sin(b)),
                   (.229*cos(b),.368,-.229*sin(b)),(.229*cos(a),.368,-.229*sin(a)),[RED,WHITE][i%2])
        m.cyl((0,.367,0),.231,.027,CREAM,14)
        for i in range(15):
            a=tau*i/15*5.65
            r=.047*i**.5
            m.ball((r*cos(a),.444-.005*i,r*sin(a)),.073,[CREAM,'ffdf8a',WHITE][i%3],7,4)
        badge(m,'POP',.199,.202,.252,RED,WHITE)
    elif key=='nuts':
        jar(m,'NUTS','c57733',RUBY,CREAM,BROWN)
        for i in range(6):
            a=tau*i/6
            m.ball((.063*cos(a),.473,.063*sin(a)),(.036,.011,.018),
                   BROWN if i%2 else AMBER,7,4,rot=(0,-i*60,0))
    elif key=='candy':
        pouch(m,'CANDY',ROSE,'e53b88',VIOLET,WHITE)
        for i in range(3):
            x,y=.092*(i-1),.186+.054*(i%2)
            for s in [-1,1]:
                m.face([(x,y,.122),(x+s*.058,y+.033,.122),(x+s*.058,y-.033,.122)],
                       (x,y,.10),CREAM)
            m.ball((x,y,.126),.034,[LEMON,SKY,RED][i],7,4)
    elif key=='crackers':
        package(m,'CRACKERS','174e89',CREAM,RED,w=.428,h=.479)
        for j in range(2):
            x=.12*(j-.5)
            m.box((x,.144,.12+j*.013),(.144,.134,.015),SAND,bevel=.006)
            for dx in [-.036,.036]:
                for dy in [-.031,.03]:
                    disk(m,x+dx,.144+dy,.13+j*.014,.009,TOAST)
    elif key=='granola_bar':
        block(m,.617,.212,.105,TEAL)
        for x in [-.313,.313]:
            m.box((x,.103,0),(.065,.221,.03),LEMON,bevel=.012)
        badge(m,'GRANOLA',.107,.058,.382,CREAM,GREEN)
        for x in [-.242,.242]:
            sprig(m,x,.107,.058,SAND)
    else:raise KeyError(key)


def pantry(m,key):
    if key=='flour':
        pouch(m,'FLOUR',CREAM,'ca3d2b',RED,WHITE)
        for x in [-.03,.03]:sprig(m,x,.201,.119,TOAST)
    elif key=='cereal':
        package(m,'CEREAL',LEMON,RED,WHITE)
        oval(m,(0,.166,.132),(.137,.051,.018),BLUE)
        for i in range(6):
            x=(i-2.5)*.041
            y=.217+.021*(i%2)
            disk(m,x,y,.141,.026,[TOAST,RED,LEAF][i%3])
            disk(m,x,y,.146,.012,CREAM)
    elif key=='oats':
        can(m,'OATS',CREAM,NAVY,WHITE,.47,.184)
        m.cyl((0,.476,0),.191,.048,RUBY,14)
        sprig(m,0,.356,.185,TOAST)
    elif key=='noodles':
        profile(m,[(0,.153,RUBY),(.052,.164,RED),(.095,.177,CREAM),
                   (.273,.212,RED),(.324,.224,RUBY),(.336,.239,RUBY),(.351,.236,RED)])
        badge(m,'NOODLES',.18,.197,.348,RUBY,WHITE)
        m.cyl((0,.355,0),.198,.009,HONEY,14)
        for i in range(4):
            m.box((.047*(i-1.5),.361,0),(.028,.005,.212),CREAM,rot=(0,12,0))
        m.box((.206,.346,.102),(.131,.015,.067),RED,rot=(0,-29,0))
    elif key=='tuna':
        can(m,'TUNA',TEAL,NAVY,CREAM,.222,.227)
    elif key=='beans':
        can(m,'BEANS','f87a28','ad2c25',CREAM,.378,.189)
        for x in [-.061,0,.061]:
            oval(m,(x,.274,.19-2*x*x),(.029,.018,.007),SAND,35)
    else:raise KeyError(key)


def sauces(m,key):
    if key in ['olive_oil','soy_sauce']:
        oil=key=='olive_oil'
        body,paper,ink,cap=('526413',CREAM,GREEN,HONEY) if oil else ('462626',RED,CREAM,RED)
        profile(m,[(0,.108,body),(.039,.128,body),(.133,.127,paper),
                   (.347,.127,body),(.432,.125,body),(.493,.061,body),
                   (.64,.061,cap),(.651,.072,cap),(.713,.072,cap)])
        badge(m,'OLIVE' if oil else 'SOY',.238,.125,.235,paper,ink)
        if oil:
            oval(m,(.011,.195,.133),(.019,.015,.004),GREEN)
            sprig(m,0,.411,.126,LIME)
        else:m.cyl((0,.674,0),.092,.049,RED,12,top=.064)
    elif key in ['ketchup','mustard']:
        body,accent=(RED,GREEN) if key=='ketchup' else ('ffb815',RUBY)
        profile(m,[(0,.138,body),(.047,.171,body),(.202,.171,body),
                   (.343,.13,body),(.405,.132,body),(.452,.089,accent),
                   (.469,.107,accent),(.523,.107,accent),(.548,.042,CREAM),(.632,.018,CREAM)])
        badge(m,key.upper(),.196,.17,.318,CREAM,accent,.13)
        if key=='ketchup':stamp(m,.309,.157,RED)
        else:flower(m,.314,.157,.061,CREAM,accent)
    elif key=='honey':
        jar(m,'HONEY','e98816',HONEY,LEMON,COCOA)
        oval(m,(0,.319,.168),(.043,.025,.013),LEMON)
        for x in [-.018,.018]:
            m.box((x,.319,.18),(.009,.041,.003),COCOA)
            oval(m,(x,.347,.173),(.024,.013,.008),WHITE,x*1000)
    elif key=='jam':
        jar(m,'JAM','b9273d',RUBY,CREAM,RED)
        for x in [-.06,0,.06]:
            m.box((x,.464,0),(.018,.006,.169),RED)
            m.box((0,.465,x),(.169,.007,.018),RED)
    elif key=='salt':
        profile(m,[(0,.132,BLUE),(.039,.137,WHITE),(.28,.137,SKY),
                   (.354,.114,BLUE),(.396,.114,NAVY),(.421,.087,NAVY)])
        badge(m,'SALT',.18,.133,.261,BLUE,WHITE)
        for i in range(5):
            disk(m,.052*cos(tau*i/5),.423,.052*sin(tau*i/5),.009,WHITE,0)
    elif key=='sugar':
        package(m,'SUGAR',WHITE,'f68190',RUBY,w=.402,h=.531,d=.264)
        for x,y in [(-.058,.12),(.048,.12),(.0,.21)]:
            m.box((x,y,.144),(.082,.082,.038),ROSE,rot=(0,0,8),bevel=.009)
    else:raise KeyError(key)


def home(m,key):
    if key=='tissues':
        block(m,.628,.261,.354,SKY)
        m.box((0,.053,0),(.632,.054,.358),TEAL)
        m.box((0,.262,0),(.395,.009,.092),NAVY,bevel=.004)
        for i in [-1,0,1]:
            m.box((.103*i,.34,.0),(.15,.19+.033*i,.033),WHITE,
                  rot=(7,17*i,-17*i),bevel=.012)
        badge(m,'SOFT',.159,.177,.32,WHITE,TEAL)
        for x in [-.221,.221]:
            disk(m,x,.172,.178,.035,WHITE)
            disk(m,x+.036,.131,.178,.013,WHITE)
    elif key=='paper_towels':
        for s in [-1,1]:
            x=s*.154
            m.cyl((x,.27,0),.153,.54,WHITE,14)
            for r,c,y in [(.076,SAND,.54),(.062,COCOA,.544)]:
                disk(m,x,y,0,r,c,0)
            for y in [.085,.383]:
                m.cyl((x,y,0),.156,.014,SKY,14)
        m.box((0,.234,0),(.617,.202,.312),TEAL,bevel=.084)
        badge(m,'PAPER',.235,.157,.423,SKY,NAVY,.143)
    elif key=='detergent':
        block(m,.437,.421,.248,'315bc5',.065)
        m.box((-.093,.454,0),(.232,.226,.208),BLUE,bevel=.052)
        m.cyl((-.099,.597,0),.106,.121,CORAL,12,top=.093)
        m.cyl((-.099,.552,0),.107,.026,RED,12)
        for p,q in [((.174,.351,0),(.18,.537,0)),((.18,.537,0),(-.081,.526,0))]:
            m.beam(p,q,.041,BLUE,8)
        disk(m,0,.216,.125,.151,SKY)
        badge(m,'WASH',.218,.132,.36,WHITE,BLUE,.117)
        flower(m,.343,.127,.051,WHITE)
    elif key=='dish_soap':
        profile(m,[(0,.148,TEAL),(.053,.17,JADE),(.229,.167,JADE),
                   (.337,.124,JADE),(.406,.135,JADE),(.537,.062,LEMON),
                   (.557,.073,LEMON),(.61,.073,TEAL),(.63,.046,TEAL),(.663,.046,TEAL)])
        badge(m,'DISH',.213,.166,.276,LEMON,GREEN)
        oval(m,(0,.327,.133),(.073,.038,.014),LEMON,12)
        oval(m,(.042,.369,.137),(.029,.013,.012),GREEN,41)
        for y in [.37,.398,.426]:
            m.cyl((0,y,0),.138,.013,TEAL,12)
    elif key=='sponge':
        block(m,.586,.157,.365,LEMON,.045)
        m.box((0,.165,0),(.588,.058,.367),TEAL,bevel=.023)
        for i in range(10):
            disk(m,(i-4.5)*.051,.083+.023*cos(i*2),.183,.01+.007*(i%3),HONEY)
        for i in range(6):
            m.box((.084*(i-2.5),.194,0),(.008,.002,.318),JADE,rot=(0,12,0))
    elif key=='trash_bags':
        m.cyl((0,.154,0),.154,.605,INK,14,rot=(0,0,-90))
        m.cyl((0,.154,0),.158,.344,LIME,14,rot=(0,0,-90))
        for s in [-1,1]:
            m.cyl((s*.145,.154,0),.159,.024,TEAL,14,rot=(0,0,-90))
            for i,(r,c) in enumerate([(.12,NAVY),(.106,INK),(.073,NAVY),(.049,'121a32')]):
                m.cyl((s*(.303+.004*i),.154,0),r,.005,c,14,rot=(0,0,-90))
        badge(m,'BAGS',.168,.154,.297,TEAL,WHITE)
    elif key=='cleaner':
        profile(m,[(0,.154,BLUE),(.051,.176,SKY),(.257,.159,SKY),
                   (.364,.096,SKY),(.468,.07,BLUE),(.513,.083,BLUE),(.565,.083,BLUE)],depth=.72)
        m.box((-.051,.609,0),(.329,.12,.128),WHITE,bevel=.034)
        m.box((-.221,.619,0),(.071,.074,.098),CORAL,bevel=.011)
        m.box((-.125,.512,0),(.043,.162,.044),RED,rot=(0,0,-18),bevel=.017)
        badge(m,'GLASS',.18,.123,.284,BLUE,WHITE)
        for x,y,r in [(-.083,.304,.017),(-.022,.335,.029),(.059,.294,.022)]:
            disk(m,x,y,.095,r,WHITE)
    elif key=='gloves':
        for s in [-1,1]:
            x=.147*s
            m.box((x,.112,0),(.212,.224,.076),HONEY,bevel=.03)
            m.box((x,.036,0),(.24,.064,.091),CORAL,bevel=.023)
            m.box((x,.298,0),(.236,.225,.095),LEMON,bevel=.044)
            for i,h in enumerate([.182,.222,.204,.147]):
                m.box((x+s*(i-1.5)*.058,.381+h*.5,0),(.055,h,.07),LEMON,
                      rot=(0,0,s*(1.5-i)*3),bevel=.024)
            m.box((x-.091*s,.331,.068),(.075,.196,.07),LEMON,rot=(0,0,23*s),bevel=.032)
    else:raise KeyError(key)


def care(m,key):
    if key in ['shampoo','conditioner','lotion']:
        body,accent,paper,text={
            'shampoo':(TEAL,'025160',LIME,'WASH'),
            'conditioner':(LILAC,PLUM,WHITE,'SILK'),
            'lotion':('fdbfbb',RUBY,WHITE,'BODY')
        }[key]
        profile(m,[(0,.116,body),(.044,.158,body),(.37,.153,body),
                   (.463,.148,body),(.536,.092,accent),(.581,.092,accent)],depth=.73)
        badge(m,text,.222,.114,.267,paper,accent,.13)
        if key=='shampoo':sprig(m,0,.362,.114,LIME)
        else:flower(m,.361,.114,.063,paper,CORAL)
        if key=='conditioner':
            m.cyl((0,.592,0),.092,.072,accent,12)
            oval(m,(0,.596,.09),(.034,.018,.006),paper)
        else:
            m.cyl((0,.615,0),.036,.089,paper,10)
            m.box((-.054,.667,0),(.231,.051,.078),accent,rot=(0,0,6),bevel=.019)
    elif key in ['toothpaste','sunscreen']:
        sun=key=='sunscreen'
        c,ink,cap=(HONEY,RED,LEMON) if sun else (WHITE,NAVY,TEAL)
        width=.172 if sun else .121
        height=.54 if sun else .666
        m.cyl((0,.05,0),width*.59,.1,cap,12)
        # Tube widens and flattens towards its sealed end.
        rings=[]
        for y,w,d in [(.091,.52,.51),(.13,.81,.63),(.28,.86,.61),
                      (height,.99,.096),(height+.043,1,.096)]:
            rings.append([(width*w*cos(i*tau/12),y,-width*d*sin(i*tau/12)) for i in range(12)])
        for j,(a,b) in enumerate(zip(rings,rings[1:])):
            for i in range(12):
                m.quad(a[i-1],a[i],b[i],b[i-1],cap if j==3 else c)
        m.poly(rings[0][::-1],c)
        m.poly(rings[-1],cap)
        badge(m,'SUN' if sun else 'MINT',.263,width*.604,width*1.62,ink,WHITE,.107)
        if sun:
            disk(m,0,.405,.069,.046,LEMON)
            for i in range(8):
                a=i*tau/8
                m.box((.069*cos(a),.405+.069*sin(a),.067),(.029,.009,.006),LEMON,rot=(0,0,i*45))
        else:
            sprig(m,0,.455,.052,TEAL)
            for y in [.145,.176]:
                m.cyl((0,y,0),.092,.019,SKY,12)
    elif key=='toothbrush':
        block(m,.084,.42,.077,TEAL,.036)
        m.box((0,.228,.032),(.068,.234,.024),SKY,bevel=.01)
        for y in [.153,.197,.241,.285]:
            m.box((0,y,.044),(.054,.017,.008),TEAL,bevel=.003)
        m.box((0,.467,0),(.048,.179,.045),WHITE,bevel=.021)
        m.box((0,.611,0),(.078,.175,.058),TEAL,bevel=.025)
        for i in range(6):
            for x in [-.021,0,.021]:
                m.box((x,.554+i*.023,.068),(.019,.019,.09+.012*(i%2)),
                      SKY if x==0 else WHITE,bevel=.006)
    elif key=='soap':
        block(m,.53,.169,.361,'f79ea0',.08)
        m.box((0,.146,0),(.446,.065,.273),'ffc7b6',bevel=.032)
        m.box((0,.086,0),(.187,.194,.366),CREAM,bevel=.022)
        petals(m,(0,.186,0),.088,ROSE,ROSE)
        disk(m,0,.201,0,.032,HONEY,0)
        word(m,'SOAP',.086,.185,.162,RUBY)
    elif key=='towel':
        for j,c in enumerate([TEAL,SKY,'a5f2f0']):
            y=.064+.118*j
            m.box((0,y,0),(.607,.128,.384),c,bevel=.056)
            for x in [-.212,.212]:
                for dx in [-.022,.022]:
                    # Follow the chamfered fold with a flat pair of woven stripes.
                    edge=[(.065,-.136),(.065,.136),(.008,.193),(-.008,.193),
                          (-.065,.136),(-.065,-.136),(-.008,-.193),(.008,-.193)]
                    for i in range(8):
                        strip=[(x+dx+u,y+v,w) for u,j in
                               [(-.011,i-1),(-.011,i),(.011,i),(.011,i-1)]
                               for v,w in [edge[j]]]
                        m.face(strip,(0,y,0),WHITE)
    else:raise KeyError(key)


DRAW={fn.__name__:fn for fn in (fruit,vegetables,bakery,drinks,dairy,meat,frozen,
                                snacks,pantry,sauces,home,care)}

if __name__=='__main__':
    generate(set(sys.argv[1:]))
