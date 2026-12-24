"""Small repeated props for the walking district. Run at the repository root."""
from math import cos, sin, pi
from pathlib import Path
from random import Random
import sys
sys.path.insert(0, "art")
import mesh
from houses import PaintedType
mesh.out = Path("assets/coast/mesh")
rng = Random(214)
leaf = ("42694C", "5A8748", "779447", "98B358")
petal = ("FFF1CC", "FA9A74", "F88275", "FFE29B", "FBECDD")
m = mesh.Model()


def blossom(x, y, z, k, size):
    shade = petal[k % len(petal)]
    for i in range(5):
        a = i * 2*pi/5 + k
        p = (x + size*cos(a), y + .78*size*sin(a), z - .52*size*sin(a))
        m.ball(p, (size*.87, size*.77, size*.62), shade, 5, 2)
    m.ball((x, y+.009, z+.014), size*.63, 'FFBE43', 6, 3)


def pot(x, z, r):
    h = r*1.44
    m.cyl((x, .5*h, z), r*.66, h, 'AF5037', 12, r*.95)
    m.cyl((x, .89*h, z), r, h*.19, 'D67347', 12)
    m.cyl((x, h, z), r*.88, .02, '553227', 12)
    for i in range(26):
        a = i*2.399
        d = r * rng.uniform(.52, 1.39)
        px, pz = x+d*cos(a), z+d*sin(a)
        y = h+r*rng.uniform(.25, 1.33)
        m.quad((x, h, z), (px+.062*sin(a), y-.09, pz-.062*cos(a)),
               (px, y, pz), (px-.062*sin(a), y-.09, pz+.062*cos(a)), rng.choice(leaf))
        if i%4 == 0:
            blossom(px, y, pz, i, r*.17)


for side in (-1, 1):
    x = side*3.58
    pot(x, .75, .33)
    pot(x-side*.43, 1.02, .207)
    pot(x+side*.38, .97, .182)
    m.box((x, 1.68, .44), (.105, 3.36, .105), '795038', bevel=.012)
    m.box((x, 2.85, .68), (.118, .085, .63), '81553D', bevel=.014)
    m.beam((x, 2.41, .43), (x, 2.81, .78), .039, 'A5794C')
    for y, rad, top in [(2.29, .14, .212), (2.39, .14, .199), (2.655, .254, .068)]:
        m.cyl((x, y, .918), rad, .138, '25403D', 6, top)
    m.cyl((x, 2.485, .918), .148, .24, 'FFF1C1', 6, .19)
    m.cyl((x, 2.76, .918), .041, .16, '945127', 8)
    for k in range(54):
        a = k*.77
        y = .52 + .054*k
        u = x+cos(a)*.132
        z = .53+sin(a)*.096
        m.ball((u, y, z), (.134, .074, .056), rng.choice(leaf), 5, 2, rot=(0, k*21, k*37))
        if k%4 == 0:
            blossom(u, y, z+.092, k, .046)
# A brass threshold and a woven striped doormat mark doors that open.
m.box((0,.015,.65),(1.51,.03,.79),'784036',bevel=.009)
for i in range(17):
    m.box((.081*(i-8),.032,.65),(.078,.014,.67),('DAA764','E6BB79','438375')[i%3])
print(m.save("shop_garden"))
m = mesh.Model()
m.cyl((0,1.29,0),.078,2.58,'794A35',10)
m.cyl((0,.17,0),.14,.34,'245347',10,.11)
m.ball((0,2.65,0),.103,'EBAD45')
for i,(word,paint) in enumerate([('TOWN','226254'),('BAY','275574')]):
    y=2.31-i*.48
    m.box((0,y,0), (1.52,.405,.20),'905C38',bevel=.027)
    m.box((0,y,.099), (1.48,.37,.03),paint,bevel=.012)
    mesh.Model.text(PaintedType(m),word,(0,y,.118),.22,'FFF2BC',.006)
    for s in [-1,1]:
        m.cyl((s*.661,y,.116),.026,.016,'FFC661',8,rot=(90,0,0))
pot(0,.06,.22)
print(m.save("directions"))
