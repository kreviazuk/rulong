from mesh import *
import random
random.seed(2027)
R=random.uniform
C=random.choice
def ground():
 m=Model()
 m.box((0,-.78,0),(67,1.28,53),'cf9465')
 m.box((0,-.34,0),(66.8,.56,52.9),'dcac74')
 m.box((0,-.15,0),(66.5,.30,52.7),'96cb69')
 for idx,z in enumerate((-18,-2,14)):
  # promenade, cobbles and roads
  road=z+8
  m.box((0,-.07,road),(65,.15,4.2),'73859a')
  for x in range(-30,31,3):
   if abs(x)>=28:continue
   m.box((x,.015,road),(1.55,.014,.086),'ffeaae')
  for sign in [-1,1]:
   m.box((0,.021,road+sign*2.17),(57,.067,.26),'e4d6bb')
   m.box((0,.006,road+sign*1.96),(57,.022,.06),'ffebc8')
  for i in range(-29,30):
   for j in range(3):
    m.box((i*.957,.011,z+3.25+j*.917),(.944,.046,.906),C(['e6ceb1','edd7b9','ead3b4','e6ceb1','e4cdae']))
  for x in (-28.75,-17.25,-5.75,5.75,17.25,28.75):
   m.box((x,.007,z-1.5),(2.32,.034,8.57),'e1caa7')
   for j in range(6):m.box((x,.019,road+(.5+j-3)*.626),(2,.016,.312),'fff7e3')
   for sign in [-1,1]:
    for j in range(4):m.box((x+.92*sign,.028,z-4.8+j*2.02),(.13,.015,1.5),'f6e2c2')
  for j in range(-27,28,2):
   m.box((j,.001,z+10.97),(1.98,.036,1.34),'f2debc')
  for x in (-23,-11.5,0,11.5,23):
   for sign in [-1,1]:
    # herb garden path and side grass
    m.box((x+sign*4.14,.018,z+.08),(1.19,.07,5.28),'a0d476')
    for j in range(14):
     a=x+sign*R(3.65,4.65); b=z+R(-2.3,2.6)
     m.box((a,.091,b),(.087,.11,.074),C(['498b4f','74af44','598f53']))
     if j%3==0:m.box((a,.171,b),(.11,.097,.12),C(['fff9d0','ff8678','f2c13a','fffdf4']))
   m.box((x,.043,z+2.69),(2.3,.09,.4),'ffe2b8')
 for x in (-30.75,30.75):
  m.box((x,-.066,0),(3.73,.154,48.2),'758699')
  for z in range(-23,22,3):m.box((x,.02,z),(.09,.014,1.5),'fff2bf')
 for x in range(-32,33):
  m.box((x,.015,25.1),(.987,.067,1.79),C(['e5a962','db9c60','e8af70']))
  if x%3==0:
   m.cyl((x,.08,26.25),.136,1.62,'8c6049',8)
   m.cyl((x,.9,26.25),.155,.09,'ffdeaa',8)
   if x<30:m.beam((x,.67,26.25),(x+3,.67,26.25),.057,'ad7c53')
 m.save('island')
def plants():
 for t,color in enumerate([('30865b','45ad60','82cd5e'),('ed8c34','ffb542','ffcf5a'),('267e69','319c79','5dbf80'),('e97867','fa9972','ffb687'),('267855','418f52','82be5a')]):
  m=Model()
  m.cyl((0,1.13,0),.195,2.23,'86523f',8,.122)
  for i in range(3):
   x,z=sin(i*2.1),cos(i*2.1)
   m.beam((0,1.05,0),(.68*x,2,.65*z),.082,'905a42',7)
  if t==4:
   for i in range(3):m.cyl((0,1.58+i*.78,0),1.12-i*.2,2.11,color[i],9,0)
  else:
   m.ball((0,2.36,0),(1.36,1.38,1.33),color[0],8,5)
   for i in range(5):
    x,z=sin(i*1.256),cos(i*1.256)
    m.ball((x*.64,2.42+R(-.16,.18),z*.61),(.92,.96,.91),color[1 if i%2 else 0],7,4)
   m.ball((-.2,3.12,.05),(1.08,1.02,1.04),color[1],8,5)
   m.ball((-.47,3.46,.25),(.73,.66,.73),color[2],7,4)
   for i in range(4):m.ball((R(-.67,.68),R(2,3.1),1.13),.135,color[2],5,3)
  m.save('tree%d'%t)
 m=Model()
 for i in range(4):
  x=(i-1.5)*.62
  m.ball((x,.36,0),(.62,R(.55,.77),.56),C(['43905a','5da940','389769']),8,4)
  for q in range(5):
   a=x+R(-.35,.35)
   m.ball((a,R(.55,.79),.417),.096,C(['feb85b','fe705e','fffbd9']),5,3)
 m.save('hedge')
def street():
 m=Model()
 for y,r,h in [(.18,.165,.36),(1.52,.064,2.55),(2.79,.16,.1),(3.42,.32,.065)]:
  m.cyl((0,y,0),r,h,'274859',8)
 m.cyl((0,3.13,0),.19,.54,'fff8ba',6,.255)
 for i in range(4):m.beam((.175*sin(i*1.57),2.83,.175*cos(i*1.57)),(.25*sin(i*1.57),3.42,.25*cos(i*1.57)),.025,'244654',5)
 m.cyl((0,3.55,0),.35,.28,'326269',8,.02)
 m.ball((0,3.73,0),.076,'e4a648',6,4)
 m.save('lamp')
 m=Model()
 for x in [-.86,.86]:
  for z in [-.23,.23]:m.box((x,.23,z),(.095,.48,.091),'285063')
  m.box((x,.78,-.26),(.08,.78,.08),'285063')
 for j in (-1,0,1):m.box((0,.52,j*.218),(2.2,.09,.195),'e59452',bevel=.02)
 for y in [.8,1.04]:m.box((0,y,-.194),(2.2,.204,.071),'df8946',bevel=.016)
 m.save('bench')
 m=Model()
 m.cyl((0,.132,0),1.92,.28,'d4bda8',16,1.97)
 m.cyl((0,.34,0),1.74,.4,'ffe8c8',16,1.79)
 m.cyl((0,.56,0),1.84,.136,'fff3e2',16)
 m.cyl((0,.641,0),1.67,.036,'5fdfeb',16)
 m.cyl((0,1,0),.47,.72,'d7b097',10,.21)
 m.cyl((0,1.49,0),.29,.26,'ffe9c9',12,.87)
 m.cyl((0,1.65,0),.86,.1,'fff8e3',12)
 m.cyl((0,1.71,0),.798,.05,'74e4ef',12)
 m.cyl((0,1.94,0),.24,.49,'d2a992',9,.18)
 m.ball((0,2.21,0),.29,'ffbd4a',8,5)
 for i in range(7):
  s=sin(i*.9);c=cos(i*.9)
  for j in range(5):
   a,b=.74+j*.095,.74+(j+1)*.095
   m.beam((a*s,1.71-(j/5)**2,a*c),(b*s,1.71-((j+1)/5)**2,b*c),.041,'b9f8fa',5)
 m.save('fountain')
 for idx,col in enumerate(['f5ad32','4cbba6','e85a46','6ba3e0']):
  m=Model()
  m.box((0,.37,0),(3.06,.32,1.35),'374758',bevel=.12)
  m.box((0,.69,0),(3.33,.72,1.49),col,bevel=.21)
  m.box((-.16,1.19,0),(2.14,.73,1.34),'315673',bevel=.19)
  m.box((-.17,1.52,0),(1.88,.15,1.29),'fff1ca',bevel=.065)
  for x in [-1.05,.99]:
   for s in [-1,1]:
    m.cyl((x,.37,s*.71),.346,.223,'263749',12,rot=(90,0,0))
    m.cyl((x,.37,s*.838),.19,.03,'fff1c9',8,rot=(90,0,0))
    m.cyl((x,.37,s*.856),.094,.035,'758d97',8,rot=(90,0,0))
  for s in [-1,1]:
   m.box((-.15,1.28,s*.674),(.09,.44,.05),col)
   m.box((1.638,.77,s*.46),(.085,.187,.3),'fffac8',bevel=.03)
   m.box((-1.635,.77,s*.46),(.075,.174,.268),'fe3823')
   m.box((s*1.632,.52,0),(.112,.118,1.24),'fff1d8',bevel=.035)
   for x in [-.62,.27]:
    m.box((x,.873,s*.739),(.21,.056,.035),'faf7dc')
  if idx==0:
   m.box((-.17,1.683,0),(.52,.22,.59),'fff7d1',bevel=.04)
   for i in range(-1,2):m.box((i*.124-.17,1.683,.3),(.078,.09,.021),'374758')
  m.save('auto'+str(idx))
def sea():
 m=Model()
 m.box((0,-1.68,0),(390,.4,390),'53c6cc')
 for k in range(950):
  x=R(-54,54);z=R(-47,47)
  if abs(x)<33 and abs(z)<26:continue
  m.box((x,-1.46,z),(R(.31,1.83),.024,R(.055,.21)),C(['70dadb','90e4e3','37b8cc','d5fbf4']))
 m.save('lagoon')
 m=Model()
 m.box((0,-.45,0),(3.55,.9,1.51),'a44537',bevel=.31)
 m.box((0,.094,0),(3.75,.46,1.63),'fff3da',bevel=.171)
 m.box((0,.328,0),(3.35,.044,1.19),'d9a05d')
 m.cyl((0,1.86,0),.047,3.4,'70402a',6)
 for j,x in enumerate((1.38,-1.3)):
  a=(.06 if not j else -.06,.64,0);b=(x,.64,0);c=(a[0],3.37-j*.52,0)
  m.tri(a,b,c,'fff7d8');m.tri(c,b,a,'fff7d8')
  m.beam(b,c,.039,'ec6253')
 m.box((.26,3.49,0),(.51,.24,.066),'ed5440')
 m.save('sailboat')
 from horizon import build_islands, build_clouds
 build_islands()
 build_clouds()
if __name__=='__main__':ground();plants();street();sea()
