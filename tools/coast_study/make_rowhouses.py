"""Painted homes and bunting for the pedestrian lanes. Only open venues carry signs."""
import sys
from pathlib import Path
from math import sin
sys.path.insert(0, 'art')
import mesh
from houses import House, TERRA, SLATE, SEA, COPPER, PLUM, MILK, CREAM, WOOD
mesh.out = Path('assets/coast/mesh')

palettes = [
    ('FFE3BE','356A55',TERRA,'E36357'),
    ('FECEC0','8E4141',PLUM,'F4BA57'),
    ('B7D9D0','33586C',SLATE,'EC6C55'),
    ('F9DF9C','347068',SEA,'F18A74'),
    ('EABEA0','994D3A',TERRA,'EBC24F'),
    ('FBEDD8','4A6951',COPPER,'D85254'),
]
for index,(wall,paint,roof,bloom) in enumerate(palettes):
    h = House()
    level = index % 3
    eave = (3.16,4.62,4.95)[level]
    h.shell(eave,wall,paint,MILK,windows=(1.48,) if level==0 else (1.48,3.51))
    if level == 1:
        h.gable(0,eave,2.23,-2.37,3.52,1.82,wall,roof)
        h.oval(0,eave+.61,2.24,.39,.39,MILK)
        h.oval(0,eave+.61,2.25,.31,.31,'468FA9')
        h.b(0,eave+.61,2.27,.61,.06,.04,MILK)
        h.b(0,eave+.61,2.27,.06,.61,.04,MILK)
    else:
        h.roof(eave,1.56,roof,1.12,ribs=14)
        h.chimney(2.01,eave+1.95,'CA7860')
    h.door(paint,MILK,arch=(level!=1),solid=True)
    if level==2:
        h.b(0,2.74,2.04,6.48,.13,.19,paint)
        h.bay(0,3.73,1.36,1.4,arch=.39)
    for side in (-1,1):
        x = side*2.04
        h.bay(x,1.5,1.49,1.58,arch=.25 if level==0 else 0)
        h.lantern(side*.956,2.06)
        h.planter(x,.613,1.59,bloom=bloom,material=paint)
        if level!=0:
            h.bay(x,3.57,1.47,1.41,arch=.29)
            h.planter(x,2.82,1.42,bloom=bloom)
        if index%2==0:
            h.awning(x,2.36,1.96,paint)
        else:
            for sign in (-1,1):
                u=x+sign*.953
                h.b(u,1.51,2.033,.301,1.59,.08,paint)
                for i in range(8):
                    h.b(u,.876+i*.178,2.089,.243,.053,.031,CREAM)
        if level==1:
            h.b(side*1.04,3.47,2.09,.104,2.07,.13,WOOD)
            h.b(side*3.06,3.47,2.09,.104,2.07,.13,WOOD)
    print(h.m.save('cottage'+str(index)))

# Dipped strings of linen pennants, hung high above the shopping street.
m = mesh.Model()
for side in (-1,1):
    m.cyl((side*4.78,2.4,0),.058,4.8,'355250',8)
    m.cyl((side*4.78,.26,0),.14,.52,'244140',8,.094)
    m.ball((side*4.78,4.84,0),.095,'EAB959',8,4)
for i in range(22):
    u=i/22
    p=(-4.78+9.56*u,4.74-2.88*u*(1.-u),.09*sin(i))
    if i:
        m.beam(old,p,.012,'704C3C',5)
        x,y,z=[(a+b)/2 for a,b in zip(old,p)]
        if i%3:
            m.tri((x-.15,y,z),(x+.03,y-.352,z+.09),(x+.15,y,z),('E46648','F8BD50','3A9682','FFF4CF','EF896A')[i%5])
        else:
            m.cyl((x,y-.076,z),.025,.14,'715036',6)
            m.ball((x,y-.196,z),(.073,.092,.073),'FFF1C1',8,4)
    old=p
print(m.save('bunting'))
