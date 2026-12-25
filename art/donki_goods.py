"""Toys and travel accessories in centimetres, facing the aisle (+Z)."""
from math import cos, sin, radians
from market_products import (
    WHITE, CREAM, HONEY, INK, NAVY, BLUE, SKY, TEAL, RED, RUBY, ROSE,
    CORAL, JADE, COCOA, BROWN, TOAST, AMBER, PLUM, VIOLET, LILAC, LEMON,
    flower,
)

SIDES = (-1, 1)
MINT, PINK, GOLD, SILVER = '76e6d2', 'f8518a', 'ffc230', 'c6d1dd'
BLACK, FUR, VANILLA = '291e29', 'ce854d', 'ffe0a4'


def eyes(m, x, y, z, r=2):
    for s in SIDES:
        m.e((x*s,y,z),(r,r*1.2,r*.7),BLACK,n=7)
        m.d(x*s-r*.24,y+r*.46,z+r*.61,r*.32,WHITE)


def bow(m, y, z):
    for s in SIDES:
        m.e((s*4,y,z),(5,4,2.5),RED,s*15)
    m.e((0,y,z+1.8),2.6,GOLD)


def toys(m, k):
    if k=='cat':
        m.e((0,18,0),(17,20,14),WHITE,n=12)
        m.c((0,31,0),15,4,RED)
        m.e((0,45,0),(22,17,16),WHITE,n=12)
        for s in SIDES:
            m.prism([(7*s,54),(20*s,51),(19*s,65)],-6,7,WHITE)
            m.prism([(11*s,55),(18*s,54),(17*s,62)],7,8,ROSE)
            m.e((s*10,5,9),(8,5,9),WHITE)
            for j in [-1,1]:
                m.b((s*14,43+j*1.8,11.7),(6,.8,1),BROWN,a=j*s*15)
            m.e((s*10,41,13),(3.2,1.6,1.1),ROSE)
            m.line((0,42,16),(s*3,40,15.8),.65,COCOA)
        eyes(m,7.6,47,14.8,2.35)
        m.e((0,43,16),(2,1.4,1.1),PINK)
        m.e((0,30,14),3.6,GOLD)
        m.e((6,16,14),(10,13,3),HONEY,-20)
        m.e((6,16,15.6),(8,11,2),LEMON,-20)
        for y,w in [(12,9),(16,6),(20,9)]:
            m.b((6,y,17.8),(w,1.4,1),AMBER)
        m.e((15,20,13),(6,7,5),WHITE)
        m.e((-20,25,6),(6,13,6),WHITE,18)
        m.e((-24,37,8),(6.5,7,6),WHITE)
        for x in [-27,-24,-21]:m.d(x,39,13,1.3,ROSE)
        m.d(-24,35,14,2.5,ROSE)
    elif k=='daruma':
        m.p([(0,14,RUBY),(4,21,RED),(15,27,RED),(27,26,RED),
             (44,21,RED),(50,14,RED),(52,6,RED)],depth=.83,n=16)
        m.e((0,34,16),(20,14,6),CREAM,n=12)
        for s in SIDES:
            m.e((s*8,35,21),(6,5.5,2),WHITE)
            m.e((s*9,41,21),(8,1.9,1.6),BLACK,s*21)
            m.e((s*6,28,21),(7,1.7,1.4),BLACK,-s*18)
            m.e((s*16,30,19),(3,1.5,1),CORAL)
            for j in [0,1]:
                m.e((s*(11+5*j),12,19-3*j),(1.6,6,1.5),GOLD,-s*20)
        eyes(m,8,35,23,3)
        m.e((0,31,22),(2.6,1.4,1.4),RUBY)
        flower(m,.12,.224,.079,GOLD,RED)
    elif k=='robot':
        m.b((0,41,0),(36,24,23),MINT,4)
        m.b((0,42,11),(30,16,4),NAVY,2)
        m.c((0,57,0),1,10,INK)
        m.e((0,62,0),4,CORAL)
        m.b((0,19,0),(26,21,17),TEAL,3)
        m.b((0,38,13.5),(6,1,1),WHITE)
        for s in SIDES:
            m.e((s*19,41,0),(4,6,7),HONEY)
            m.d(s*8,44,13.5,3,LEMON)
            m.b((s*7,6,1),(11,11,17),NAVY,2)
            m.c((s*18,21,0),4,13,SILVER)
            m.e((s*18,14,0),5,CORAL)
            m.e((s*18,26,0),5,BLUE)
        m.d(0,19,9,7,WHITE)
        m.d(0,19,10,5,RED)
        m.b((1,20,11),(2,6,1),WHITE,a=-33)
    elif k=='bear':
        m.e((0,20,0),(17,19,14),FUR,n=10)
        m.e((0,18,9),(11,12,6),VANILLA)
        m.e((0,44,0),(21,18,16),FUR,n=12)
        for s in SIDES:
            m.e((s*16,57,0),8,FUR)
            m.e((s*16,57,4),(5,5,3),VANILLA)
            m.e((s*17,22,2),(6,12,7),TOAST,27*s)
            m.e((s*12,9,11),(9,10,8),FUR)
            m.e((s*12,9,16),(6,6,4),VANILLA)
        eyes(m,8,47,14.5,2.4)
        m.e((0,40,14),(9,7,5),VANILLA)
        m.e((0,42,19),(4,2.6,2),COCOA)
        m.b((0,39,19),(1,4,1),COCOA)
        bow(m,30,14)
    elif k=='kendama':
        m.p([(0,10,TOAST),(4,10,VANILLA),(10,6.5,AMBER),(12,7,VANILLA),
             (28,5,TOAST),(32,6,TOAST),(36,3,VANILLA)])
        for s in SIDES:
            m.c((s*10,32,0),6,20,VANILLA,10 if s>0 else 8,a=(0,0,-90*s))
            m.line((18*s,32,0),(20*s,32,0),10 if s>0 else 8,TOAST,12)
        m.e((0,51,0),14,RED,n=14)
        m.c((0,51,0),14.2,3,CREAM,n=16)
        m.e((-5,59,10),(3,1.6,1.8),WHITE,30)
        cord=[(0,32,6),(-6,19,9),(-15,12,9),(-23,13,8),(-28,26,5),(-26,45,5),(-12,51,3)]
        for a,b in zip(cord,cord[1:]):m.line(a,b,.72,NAVY)
    elif k=='train':
        m.b((0,10,0),(65,7,25),RUBY,1)
        m.b((-17,27,0),(25,31,23),TEAL,2)
        m.b((-17,44,0),(32,5,29),NAVY,2)
        m.c((11,22,0),11,34,RED,a=(0,0,-90))
        m.c((27,22,0),11.6,4,HONEY,a=(0,0,-90))
        m.c((17,34,0),5,13,INK,7)
        m.c((17,41,0),8,4,NAVY)
        m.b((30,22,0),(3,9,10),LEMON,1)
        for s in SIDES:
            m.b((-17,32,12*s),(14,13,1),CREAM)
            m.b((-17,32,13*s),(11,10,1),SKY)
            for x,r in [(-18,10),(4,8),(22,8)]:
                m.c((x,r,s*13),r,4,NAVY,a=(90,0,0))
                m.c((x,r,s*16),r*.68,2,GOLD,a=(90,0,0))
                m.d(x,r,s*17.5,2,RED)
    elif k=='duck':
        m.e((0,15,0),(25,15,21),GOLD,n=12)
        m.e((0,36,6),(19,18,17),LEMON,n=12)
        m.e((0,12,-18),(12,11,11),GOLD)
        for s in SIDES:
            m.e((s*20,17,0),(7,8,14),LEMON,12*s)
            m.e((s*12,35,18),(3,1.8,1.5),CORAL)
        eyes(m,8,40,20,2.5)
        m.e((0,33,23),(10,3.8,8),'ff7419')
        m.e((0,31,23),(9,2.4,7),CORAL)
    elif k=='capsule':
        m.p([(0,9,VIOLET),(4,15,VIOLET),(13,22,LILAC),(22,24,PLUM),
             (24,24,CREAM),(27,24,SKY),(36,22,SKY),(44,15,MINT),(48,6,MINT)],n=16)
        m.e((-8,40,16),(5,2,1.6),WHITE,25)
        m.e((0,16,22),(10,10,2),WHITE)
        m.e((0,16,23),(8,8,2),PINK)
        m.e((0,20,25),(4,3,1),LEMON)
        m.b((0,17,26),(5,3,1),PINK)
        m.b((1,16,26),(2,4,1),LEMON,a=-25)
        m.d(0,11,26,1.3,LEMON)
    else:
        raise KeyError(k)


def mountain(m, x, y, z, w):
    """Two-tone snow cap over a rising sun, for flat front panels."""
    m.d(x+w*.23,y+w*.32,z,w*.19,CORAL)
    m.prism([(x-w*.5,y),(x+w*.5,y),(x,y+w*.5)],z+.35,z+.95,BLUE)
    m.prism([(x-w*.2,y+w*.3),(x+w*.2,y+w*.3),(x,y+w*.5)],z+.97,z+1.3,WHITE)


def travel(m, k):
    if k=='case':
        m.b((0,26,0),(38,46,23),TEAL,4)
        m.b((0,26,0),(39,47,2.5),NAVY,1)
        m.b((0,26,6),(38,46,13),JADE,4)
        for i in range(-2,3):
            m.b((6*i,26,12.4),(2,35,2),MINT,.9)
        for s in SIDES:
            m.c((s*8,56,-6),1.5,18,SILVER)
            for t in SIDES:
                m.c((s*14,3,7*t),3.2,4,INK,a=(90,0,0))
            for y in (8,44):m.b((s*15,y,10),(7,7,7),NAVY,1.5)
        m.b((0,65,-6),(21,5,5),NAVY,1.5)
        m.b((5,31,14),(18,14,1),CREAM,a=-12)
        mountain(m,5,28,15,13)
        m.b((-8,18,14),(13,6,1),GOLD,a=23)
        m.b((-8,18,15),(9,2,1),RUBY,a=23)
    elif k=='pillow':
        # Padded U with a snap at each free end.
        for s in SIDES:
            m.e((s*17,14,0),(13,13,22),LILAC,n=12)
            m.e((s*17,13,17),(13,12,12),VIOLET,n=10)
            m.e((s*13,18,-15),(15,12,15),LILAC)
            m.b((s*9,14,27),(15,5,2),PLUM,1)
            m.e((s*7,28,-13),(5,7,5),LILAC,-25*s)
            m.e((s*7,29,-10),(3,4,2),ROSE,-25*s)
        m.e((0,19,-17),(17,13,12),LILAC,n=12)
        eyes(m,5,23,-6,1.5)
        m.e((0,21,-5),(4,3,2),WHITE)
        m.e((0,22,-3),(1.6,1,.8),PLUM)
        m.d(2,14,29,1.9,GOLD)
    elif k=='umbrella':
        # Folded, alternating cloth panels and a hooked bamboo grip.
        m.c((0,7,0),1.6,14,NAVY)
        m.c((0,31,0),6,43,RUBY,7)
        for i in range(10):
            a=i*36
            m.c((6*sin(radians(a)),31,6*cos(radians(a))),4.4,41,
                RED if i%2 else CORAL,2.7,n=6)
        m.c((0,27,0),10.7,7,NAVY)
        m.d(0,27,11,2,GOLD)
        m.c((0,52,0),9,4,GOLD,6)
        m.c((0,60,0),2.6,14,BROWN)
        path=[(7+7*cos(radians(a)),67+7*sin(radians(a)),0) for a in range(180,-31,-30)]
        for a,b in zip(path,path[1:]):m.line(a,b,2.6,TOAST)
        m.e(path[-1],2.65,BROWN)
        flower(m,.4,.098,.053,WHITE,GOLD)
    elif k=='flask':
        m.p([(0,12,PLUM),(3,14,ROSE),(44,14,ROSE),(47,12,SILVER),
             (51,12,RUBY),(52,14,PINK),(63,14,PINK),(65,12,ROSE)],n=16)
        m.c((0,57,0),14.2,3,CREAM,n=16)
        m.b((0,58,14),(7,9,3),RUBY,1)
        m.d(0,59,16,2,GOLD)
        m.e((0,26,12),(10,11,2),CREAM,n=12)
        flower(m,.26,.145,.082,PINK,GOLD)
        for s in SIDES:
            m.e((s*6,11,12.4),(1.5,2.5,.5),WHITE,40*s)
    elif k=='backpack':
        for s in SIDES:
            m.e((s*12,28,-12),(5,22,6),NAVY)
            m.line((s*6,55,0),(s*6,65,0),2,AMBER)
        m.line((-6,65,0),(6,65,0),2,AMBER)
        m.b((0,29,0),(42,55,26),NAVY,8)
        m.b((0,29,4),(40,53,21),BLUE,7)
        m.b((0,17,14),(34,24,13),TEAL,4)
        m.b((0,24,20),(27,2,2),NAVY)
        m.b((8,22,21),(3,6,2),GOLD)
        m.b((0,43,15),(14,14,2),AMBER,1,45)
        for s in SIDES:
            m.b((2.4*s,43,16.3),(1.6,7,1),COCOA)
            m.b((s*21,16,0),(8,21,16),TEAL,2)
            m.b((s*21,25,0),(8.5,3,17),MINT,.8)
        m.b((0,9,20.5),(14,3,1),CREAM)
    elif k=='sleep':
        m.b((0,17,-10),(56,8,4),PLUM,2)
        m.b((0,20,0),(19,17,10),NAVY,4)
        for s in SIDES:
            m.b((s*28,17,-5),(6,8,14),PLUM,2)
            m.e((15*s,17,0),(18,16,7),NAVY,n=12)
            m.e((15*s,17,2),(16,14,6),VIOLET,n=12)
            m.prism([(10*s,27),(27*s,23),(24*s,38)],-2,3,NAVY)
            m.prism([(15*s,28),(24*s,26),(23*s,34)],3,4,ROSE)
            for t in SIDES:
                m.line((s*14,16,8),(s*14+t*6,19,7.5),1.1,WHITE)
                m.line((s*14+t*4,18,8),(s*14+t*6,15,8),.8,WHITE)
            m.e((s*19,11,7),(4,1.6,1),ROSE)
        m.e((0,16,6),(2.5,1.7,1),PINK)
    elif k=='folding_fan':
        # Pleats are real facets. The outer bamboo ribs stand proud of the paper.
        def point(i,r):
            a=radians(-68+i*8.5)
            return (r*sin(a),r*cos(a),1.25*(i%2))
        for i in range(17):
            m.line((0,0,0),point(i,55 if i in [0,16] else 24),.9,BROWN,5)
            if not i:continue
            for r,t,color in [(19,23,GOLD),(23,46,RED if i%2 else CORAL),
                              (46,50,CREAM),(50,54,RUBY)]:
                m.quad(*[tuple(c*.01 for c in point(j,v))
                         for j,v in [(i-1,r),(i,r),(i,t),(i-1,t)]],color)
        for i in [3,7,13]:
            x,y,_=point(i,34 if i!=7 else 38)
            for a in range(0,360,72):
                m.d(x+4*cos(radians(a)),y+4*sin(radians(a)),2,2.7,CREAM)
            m.d(x,y,2.7,1.8,GOLD)
        m.d(0,0,2,3,HONEY)
        m.line((0,0,0),(-4,-8,0),.8,RUBY)
        m.c((-4,-13,0),3,10,RED,1.2)
    elif k=='tag':
        m.b((0,23,0),(34,46,5),AMBER,2)
        m.b((0,20,2.5),(30,35,2),CREAM,.9)
        m.d(0,41,3,4,GOLD)
        m.d(0,41,4,2.5,COCOA)
        mountain(m,0,19,4,25)
        for i,w in enumerate((21,17,12)):
            m.b((w*.5-10.5,14-i*3.5,4),(w,1.4,.8),NAVY)
        path=[(0,41,4),(0,58,5),(0,66,2),(0,66,-5),(0,59,-7),(0,40,-4)]
        for a,b in zip(path,path[1:]):m.line(a,b,2.7,BROWN)
        m.b((0,54,5),(8,5,5),GOLD,1)
    else:
        raise KeyError(k)
