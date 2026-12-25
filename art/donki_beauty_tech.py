"""Donki beauty counter and electronics. Stock dimensions in centimetres, +Z front."""
from math import cos, sin, tau

from market_products import (WHITE, CREAM, SAND, HONEY, INK, NAVY, BLUE, SKY, TEAL,
                             RUBY, ROSE, CORAL, JADE, PLUM, VIOLET, LILAC, LEMON,
                             flower, word)

MINT, PINK, GOLD, MIDNIGHT = '80e4ca', 'ffb5cc', 'edb050', '1c2030'
CHROME, PEARL, GLASS = 'a9b9d0', 'fff4e7', 'b9e5f5'
BERRY, PEACH, BRASS = 'd32460', 'ffb384', 'b96634'
FRONT = (90,0,0)


def beauty(m,k):
    if k=='mask':
        # Heat-sealed foil with a die cut sheet printed on the front.
        m.b((0,28,0),(44,56,5),MINT,2)
        for y in (2,54):
            m.b((0,y,0),(45,4,5.4),TEAL)
            for x in range(-20,21,4):m.b((x,y,2.8),(1,3,.4),MINT)
        m.B('MASK',45,2.8,29,WHITE,TEAL,9)
        m.e((0,24,2.8),(14,16,1.1),PEARL,n=12)
        for s in (-1,1):
            m.e((6*s,27,4),(3.2,1.7,.5),TEAL,10*s)
            m.line((s*5,10,4),(s*4,14,4),.55,MINT)
        m.e((0,18,4),(4,1.4,.45),TEAL)
        m.line((-2,22,4),(2,22,4),.5,MINT)
        for x,y in ((-16,35),(16,12)):
            m.d(x,y,3.4,2.6,WHITE)
            m.d(x,y,3.9,1.6,SKY)
    elif k=='lip':
        m.p([(0,9,MIDNIGHT),(2,10,MIDNIGHT),(22,10,GOLD),(25,10,BRASS),
             (25,8,GOLD),(39,8,BRASS),(40,7,BERRY)],(-8,0,0))
        # Diagonal cut through the wax.
        bottom=[]; top=[]
        for i in range(12):
            x,z=6*cos(tau*i/12),6*sin(tau*i/12)
            bottom.append(((-8+x)/100,.397,z/100))
            top.append(((-8+x)/100,(53-.73*x)/100,z/100))
        for i in range(12):
            m.face([bottom[i-1],bottom[i],top[i],top[i-1]],(-.08,.45,0),BERRY)
        m.face(top,(-.08,.45,0),CORAL)
        m.line((-11,41,5.6),(-11,51,5.6),.6,ROSE)
        m.p([(0,10,GOLD),(2,10,PLUM),(31,10,MIDNIGHT),(33,8,BERRY)],(14,0,-3))
        m.b((14,17,7),(4,4,.6),GOLD,a=45)
    elif k=='compact':
        m.p([(0,21,PLUM),(3,25,GOLD),(6,25,PINK),(8,24,PEARL)],n=20)
        m.c((0,8,0),20,1.4,PEACH,n=20)
        for r,z,c in [(24,-21,PINK),(22,-18.8,GOLD),(20,-18,GLASS)]:
            m.c((0,29,z),r,4 if r==24 else 1,c,n=20,a=FRONT)
        for x,y,h in ((-6,31,25),(1,29,20)):
            m.b((x,y,-17.3),(2 if x>0 else 4,h,.4),WHITE,a=-38)
        m.b((0,7,-21),(20,6,6),GOLD,1)
        m.b((0,5,25),(8,5,2),GOLD,1)
        m.c((6,10,6),11,3,PEARL)
        m.b((6,11.8,6),(6,1,21),PINK)
    elif k=='blush':
        m.b((0,4,0),(57,8,42),BERRY,2)
        m.b((0,8,0),(55,2,40),GOLD,1)
        for i,c in enumerate([PEACH,ROSE,CORAL,PINK,BERRY,RUBY]):
            x,z=(i%3-1)*17,(i//3-.5)*17
            m.b((x,9,z),(16,2,16),PLUM,1)
            m.b((x,10,z),(14,1.8,14),c,.8)
        m.b((0,24,-20),(57,37,5),PLUM,2)
        m.b((0,25,-17),(52,30,2),PINK,1)
        m.b((0,25,-15.8),(48,26,1),PEARL)
        for x in (-14,14):
            m.b((x,25,-15),(5,5,.7),GOLD,a=45)
            m.b((x,7,-20),(13,4,6),GOLD,1)
        word(m,'GLOW',.25,-.15,.214,PLUM)
        m.b((0,5,21),(10,4,2),GOLD,1)
    elif k=='serum':
        m.p([(0,11,BRASS),(3,14,'d87620'),(31,14,HONEY),(36,8,GOLD),
             (38,8,MIDNIGHT),(39,10,GOLD),(46,10,BRASS),(47,5,INK),
             (57,5,INK),(60,3,INK)],n=12)
        m.B('C+',20,14,20,PEARL,BRASS,15)
        m.b((-10,25,10),(1,12,1),CREAM)
        m.b((0,11,14),(14,1,1),PEARL)
    elif k=='nails':
        m.b((0,14,0),(30,28,23),PINK,5)
        m.b((0,15,0),(31,22,24),BERRY,4)
        m.c((0,30,0),8,6,GOLD)
        m.c((0,45,0),9,26,PLUM,top=7)
        m.c((0,58,0),6,1,ROSE)
        m.b((-11,16,12),(1.5,13,1),ROSE)
        flower(m,.15,.126,.073,PEARL,GOLD)
    elif k=='cream':
        m.p([(0,12,VIOLET),(9,12,LILAC),(11,10,LILAC)],depth=.8)
        m.b((0,32,0),(34,44,17),LILAC,6)
        m.b((0,55,0),(36,5,8),PLUM,1)
        for x in range(-15,16,3):m.b((x,55,4),(1,4,1),LILAC)
        m.B('HAND',22,9,29,WHITE,PLUM,9)
        flower(m,.38,.093,.091,WHITE,HONEY)
    elif k=='brush':
        m.p([(0,4,PLUM),(4,5,PLUM),(28,5,GOLD),(30,6,BRASS),
             (32,6,GOLD),(40,9,BRASS),(42,9,'5c3545'),(49,14,'8a4b59'),
             (56,15,'cb7a77'),(61,12,ROSE),(64,5,PINK)],depth=.77)
        for x in range(-9,10,3):
            m.line((x*.65,44,8),(x,55,12-abs(x)*.25),.5,'ad5b67')
        m.b((0,15,5),(3,3,.5),GOLD,a=45)
    else:raise KeyError(k)


def tech(m,k):
    if k=='camera':
        m.b((0,23,0),(59,46,24),MINT,6)
        m.b((0,22,-11),(56,39,7),TEAL,3)
        m.b((-23,18,11),(12,32,11),TEAL,4)
        m.b((0,45,0),(39,4,8),INK,1)
        m.b((0,47,0),(34,1,2),MIDNIGHT)
        m.c((-24,45,2),4,4,CORAL)
        for r,z,c in [(16,12,PEARL),(14,15,INK),(11,18,CHROME),(9,20,MIDNIGHT),(6,21,NAVY)]:
            m.c((2,18,z),r,4,c,n=16,a=FRONT)
        m.d(0,21,23.2,2,GLASS)
        m.b((-15,37,12),(14,7,3),PEARL,1)
        for i in range(-2,3):m.b((-15+i*2,37,13.5),(.6,5,.6),SAND)
        m.b((18,37,12),(12,8,3),INK,1)
        m.b((18,37,14),(7,5,1),SKY)
        m.d(22,21,12.5,3.4,CORAL)
    elif k=='headphones':
        for r,c in [(27,INK),(24,SKY)]:
            points=[(r*cos(tau*i/24),23+r*sin(tau*i/24),0) for i in range(13)]
            for p,q in zip(points,points[1:]):m.line(p,q,2.8,c,8)
        for s in (-1,1):
            m.b((27*s,21,0),(5,13,9),CHROME,2)
            for x,r,w,c in [(16,12,8,INK),(23,13,8,BLUE),(28,10,4,NAVY),(31,7,4,SKY)]:
                m.c((s*x,13,0),r,w,c,a=(0,0,90))
            for i in (-1,0,1):m.b((34*s,13,i*2.6),(1,8-abs(i)*4,1.2),NAVY)
    elif k=='bank':
        m.b((0,28,0),(36,56,17),NAVY,4)
        m.b((0,28,2),(37,54,14),BLUE,4)
        m.b((0,48,9),(26,6,2),INK,1)
        for x in (-9,-3,3,9):m.d(x,48,10,1.6,MINT if x<9 else NAVY)
        for x,w in [(-8,11),(8,7)]:m.b((x,56,0),(w,1,4),MIDNIGHT)
        m.prism([(3,39),(-10,24),(0,24)],9,10,LEMON)
        m.prism([(-3,14),(10,29),(0,29)],9,10,LEMON)
        word(m,'USB',.09,.093,.20,WHITE)
    elif k=='fan':
        m.c((0,4,0),13,8,MINT,top=10)
        m.b((0,20,0),(12,31,11),PEARL,3)
        m.d(0,19,6,3.5,TEAL)
        m.d(0,12,6,1,JADE)
        m.c((0,48,-2),22,10,MINT,n=20,a=FRONT)
        m.d(0,48,3.2,20,TEAL)
        for i in range(5):
            a=tau*i/5
            m.e((11*cos(a),48+11*sin(a),4.7),(8,5,1.5),GLASS,i*72+32)
        for i in range(12):
            a=tau*i/12
            m.line((0,48,7),(21*cos(a),48+21*sin(a),4),.64,WHITE,5)
        m.c((0,48,7),5,3,MINT,a=FRONT)
    elif k=='speaker':
        m.b((0,17,0),(60,34,26),CORAL,6)
        m.b((0,17,12),(56,30,6),INK,3)
        for x in (-14,14):
            for r,z,c in [(12,15,HONEY),(10.7,16,MIDNIGHT),(8,17,'354466'),(4,18,INK)]:
                m.c((x,17,z),r,1.5,c,n=16,a=FRONT)
        for i in (-1,0,1):m.c((9*i,34,0),3,2,WHITE if i else LEMON)
        m.d(0,27,15.5,1.4,JADE)
    elif k=='clock':
        m.b((0,21,0),(63,36,19),LEMON,4)
        m.b((0,21,9),(58,31,6),MIDNIGHT,3)
        for x in (-20,20):
            m.b((x,4,0),(6,8,8),INK,1)
            m.b((x,40,0),(9,4,10),CORAL,1)
        for x,n in zip((-20,-8,8,20),('abcdef','abcdefg','abcdg','abcdef')):
            # Seven-segment display, 08:30.
            for j,(dx,dy) in enumerate(((0,9),(4.5,4.5),(4.5,-4.5),(0,-9),(-4.5,-4.5),(-4.5,4.5),(0,0))):
                if 'abcdefg'[j] in n:m.b((x+dx,21+dy,12.4),(8 if not dx else 1.5,1.5 if not dx else 8,1),MINT)
        for y in (17,25):m.d(0,y,12.6,1.3,MINT)
    elif k=='dryer':
        m.b((3,18,0),(13,37,15),PLUM,3,-12)
        m.b((-5,18,0),(4,7,7),CORAL,1,-12)
        for x,r,w,t,c in [(-22,12,14,8,PLUM),(-9,14,16,12,ROSE),(8,16,22,14,BERRY),
                          (19,15,4,16,GOLD),(23,13,5,15,PLUM)]:
            m.c((x,42,0),r,w,c,top=t,n=16,a=(0,0,90))
        for i in range(-3,4):m.b((26,42,3*i),(1,20-abs(i)*2,1.3),ROSE)
        m.line((-1,6,8),(1,13,8),1,GOLD)
    elif k=='plug':
        m.b((0,20,0),(37,40,34),WHITE,5)
        m.b((0,37,0),(36,5,33),LILAC,2)
        for x in (-8,8):m.b((x,49,0),(5,21,10),CHROME,1)
        for y,w,h in [(12,19,7),(24,13,5)]:
            m.b((0,y,17),(w+3,h+3,2),VIOLET,1)
            m.b((0,y,18),(w,h,1),MIDNIGHT)
            m.b((0,y+1,18.7),(w-4,1.5,.5),CORAL)
    else:raise KeyError(k)
