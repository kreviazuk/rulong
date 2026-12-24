from pathlib import Path
from math import sin,cos,pi
from random import Random
import sys
sys.path.insert(0,"art")
import mesh
from mesh import add,sub,mul,cross,unit
mesh.out=Path('assets/coast/mesh')
m=mesh.Model()
rng=Random(1359)
R=rng.uniform
C=rng.choice
def leaf(p,delta,n,col):
    mid=add(p,mul(delta,.44))
    wing=mul(unit(cross(n,delta)),R(.03,.047))
    tip=add(p,delta)
    m.quad(p,add(mid,wing),tip,sub(mid,wing),col)
def daisy(p,n,col,r):
    u=unit(cross(n,(0,0,1)))
    v=cross(n,u)
    def point(a,w):
        return add(add(p,mul(n,r*.3)),mul(add(mul(u,cos(a)),mul(v,sin(a))),w*r))
    phase=R(0,pi)
    for k in range(6):
        a=k*pi/3+phase
        m.poly((p,point(a-.48,.57),point(a-.21,.93),point(a+.21,.93),point(a+.48,.57)),col)
    m.poly([point(i*2*pi/6,.31) for i in range(6)],'E58525')
def sprig(p,size,col,count=8):
    green=['497446','376445','728545','6E8D43','556F34','88A54D']
    m.ball(p,(size*.8,size*.52,size*.8),'355D34',7,4)
    for k in range(24):
        a=2.399*k
        base=add(p,(cos(a)*size*.42,R(-.3,.4)*size,sin(a)*size*.42))
        delta=mul((cos(a),R(-.1,1.45),sin(a)),size*R(.44,1.))
        n=unit((cos(a)*.62,1,sin(a)*.62))
        leaf(base,delta,n,C(green))
    for k in range(count):
        a=2.4*k
        delta=mul((cos(a)*R(.2,.96),R(.65,1.44),sin(a)*R(.3,.96)),size)
        tip=add(p,delta)
        m.tri(add(p,(0,0,.009)),add(p,(0,0,-.009)),tip,'49703E')
        leaf(add(p,mul(delta,.45)),(-.078,.046,sin(a)*.087),(-1,.7,0),C(green))
        daisy(tip,unit((-.77+cos(a)*.54,.68,sin(a)*.66)),C(col),R(.055,.082))
def pot(x,z,w,h,col,paint='AE522F'):
    m.cyl((x,.15+h*.5,z),w*.63,h,paint,16,w*.95)
    m.cyl((x,.15+h*.878,z),w,h*.2,'D0764F',16)
    m.cyl((x,.15+h*.768,z),w*.944,.013,'773A2A',16)
    m.cyl((x,.15+h*.987,z),w*.87,.008,'54352D',14)
    sprig((x,.15+h+.008,z),w,col)
def lawn(s):
    # Small irregular mounds with short fine grass and spring flowers.
    for j in range(24):
        z=4.13+j*.125
        x=11.89+R(-.065,.065)
        w=R(.44,.65)
        m.ball((x,.144,z*s),(w,.116,w*.67),C(['55642F','40552D','455C30']),8,4)
        for k in range(17):
            a=k*2.4
            base=(x+cos(a)*w*R(.52,1.13),.165,s*z+sin(a)*w*.57)
            for f in (-1,1):
                q=add(base,(.017,f*.012,0))
                tip=add(q,(cos(a+f)*R(.035,.11),R(.088,.23),sin(a+f)*R(.035,.098)))
                m.tri(add(q,(0.,0.,-.018)),add(q,(0.,0.,.018)),tip,C(['556C3F','436034','6E8245','718E43','8E9E57']))
    for j in range(9):
        z=s*(4.34+j*.322)
        colour=C([ivory,rose,gold,ivory,['9782D9','B298EB','AE90E1']])
        sprig((11.72+R(-.22,.18),.29,z),R(.187,.30),colour,6)
        if j%2==0:sprig((12.19,.278,z),.229,C([ivory,gold]),5)
    for j in range(32):
        x=R(9.6,11.61)
        z=s*R(3.26,6.35)
        angle=R(0,pi*2)
        tip=R(.028,.087)
        m.quad((x,.157,z),(x+.04*cos(angle+.59),.16,z+.04*sin(angle+.59)),(x+tip*cos(angle),.154,z+tip*sin(angle)),(x+.04*cos(angle-.59),.16,z+.04*sin(angle-.59)),C(['D99F59','EEBB64','E9AC55','B8A271','BAA456']))
def chain(a,b,count,sag):
    prev=a
    for i in range(1,count+1):
        t=i/count
        p=add(add(mul(a,1-t),mul(b,t)),(0,-4*t*(1-t)*sag,0))
        m.beam(prev,p,.011,'4C3D30',5)
        prev=p
        if i<count:
            m.cyl(add(p,(0,-.036,0)),.023,.081,'67543D',6,.014)
            m.ball(add(p,(0,-.117,0)),(.052,.061,.052),'FF00FF',8,5)
ivory=['FFF8D3','FFE6C3','FFFAED']
rose=['ED7060','FF9484','FFC3A3']
gold=['FFC641','F48434','FFAE43']
for s in [-1,1]:
    a=(12.58,4.51,s*3.65)
    b=(7.06,3.184,s*5.2)
    chain(a,b,11,.51)
    chain(b,(7.06,3.184,s*12.5),14,.62)
    m.beam((12.95,4.51,s*3.65),a,.029,'846342',6)
    m.ball(a,.049,'CFA563',6,4)
    for z in (3.57,4.13):
        m.box((12.73,2.29,s*z),(.076,4.28,.079),'9C6746')
    for i in range(10):
        y=.315+i*.41
        for d in (-1,1):
            m.beam((12.7-d*.013,y,s*(3.85+d*.28)),(12.7-d*.013,y+.41,s*(3.85-d*.28)),.019,'BF8B60',4)
    for d in (-1,1):
        prev=None
        for k in range(29):
            y=.257+k*.147
            z=3.85+d*.21+.135*sin(y*3+d)
            if y>3.68:z-=.62*(y-3.68)**2
            p=(12.58+cos(y*6+d)*.045,y,s*z)
            if prev:m.beam(prev,p,.023,'596539',4)
            prev=p
            for j in range(6):
                delta=(-R(.02,.12),R(-.14,.18),R(-.26,.26))
                leaf(add(p,(R(-.045,.035),R(-.057,.067),R(-.072,.072))),delta,(-1,.32,0),C(['467447','5D8441','38704B','81A044','90AE52','426D3B']))
            if rng.random()<.35:
                for j in range(3):
                    daisy(add(p,(-.16,R(-.064,.064),R(-.116,.116))),(-1,0,0),C(rose+ivory if d>0 else ivory),R(.043,.067))
    pot(11.83,s*3.67,.242,.419,ivory+gold)
    pot(11.435,s*3.995,.172,.295,gold+ivory)
    pot(12.24,s*4.05,.208,.377,gold)
    lawn(s)
    for z in (5.2,12.5):
        pot(7.095,s*(z+.391),.173,.285,ivory+gold)
        pot(7.21,s*(z+.675),.136,.211,gold)
pot(12.107,1.118,.18,.319,ivory+gold)
for i,v in enumerate(m.verts):
    x,y,z=v[:3]
    rgb=v[6:9]
    if rgb[1]>rgb[0] and rgb[1]>rgb[2]:
        normal=unit(add(mul(v[3:6],.75),(-.33,.47,0.)))
        rgb=mul(rgb,.41+.59*max(0,min((y-.14)/.45,1)))
        m.verts[i]=tuple(v[:3])+normal+tuple(rgb)
print(m.save("garden"))
