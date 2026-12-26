extends RefCounted

# Shared enamel badges and cabinet art, in the 1000 x 450 desk coordinates.
static func star(h,x,y,r,c):
 var verts=[]
 for i in 10:
  verts.append(Vector2(x,y)+Vector2.from_angle(i*PI/5-PI*.5)*r*(.51 if i%2 else 1.))
 h.poly(verts,c)

static func bulbs(h,x,y,n,spacing,t):
 for i in n:
  var lit=posmod(int(t*4)-i,5)<2
  h.dot(x+i*spacing,y,8 if lit else 6,"ffdc7044")
  h.dot(x+i*spacing,y,3.8,"fff8bd" if lit else "ffbc5c")

static func marble(h,x,y,r,t=0.):
 h.dot(x,y,r,"322059")
 h.dot(x-r*.06,y-r*.09,r*.90,"69349b")
 h.dot(x-r*.1,y-r*.20,r*.76,"a654bf")
 h.dot(x-r*.24,y-r*.36,r*.42,"c877da")
 h.oval(x-r*.3,y-r*.57,r*.23,r*.11,"ffe5f7")
 h.dot(x-r*.56,y-r*.33,r*.06,"fff6cf")
 for i in 3:
  var p=Vector2.from_angle(t+i*TAU/3)*r*.26
  var cx=x+p.x+r*.18
  var cy=y+p.y-r*.12
  h.dot(cx,cy+r*.045,r*.117,"e8a4ee")
  h.dot(cx,cy,r*.116,"321340")

static func pin(h,x,y,k,angle=0.):
 var up=Vector2(sin(angle),-cos(angle))*k
 var axis=Vector2(cos(angle),sin(angle))*k
 var outline=[]
 for sign_x in [-1,1]:
  var points=[Vector2(7,0),Vector2(10,7),Vector2(10,14),Vector2(5,24),Vector2(5,30),Vector2(6,34),Vector2(4,38),Vector2(0,39)]
  if sign_x==1:
   points.reverse()
   points.pop_front()
  for p in points:outline.append(Vector2(x,y)+up*p.y+axis*p.x*sign_x)
 h.poly(outline,"d8dce4")
 var base=Vector2(x,y)-axis*1.5
 var body=base+up*11.
 h.dot(body.x,body.y,8.7*k,"fff4de")
 var top=base+up*34
 h.dot(top.x,top.y,5.1*k,"fff7e7")
 var neck=base+up*22
 h.line(body.x,body.y,top.x,top.y,"fff5e1",7.2*k)
 for d in [24,29]:
  var p=Vector2(x,y)+up*d
  h.line(p.x-axis.x*5.,p.y-axis.y*5.,p.x+axis.x*5.,p.y+axis.y*5.,"e25347",3.2*k)
 h.dot(neck.x-axis.x*3,neck.y-axis.y*3,1.*k,"ffffff")

static func orange(h,x,y,r,t):
 h.dot(x,y,r,"702637")
 h.dot(x,y,r*.93,"d8542a")
 h.dot(x-r*.08,y-r*.1,r*.80,"fc8734")
 var a=Vector2.from_angle(t)*r*.95
 var b=a.orthogonal()
 for v in [a,b]:
  h.line(x-v.x,y-v.y,x+v.x,y+v.y,"713040",r*.088)
 for s in [-1.,1.]:
  var prev=a*s*.72-b*.64
  for i in range(1,9):
   var u=i/4.-1.
   var cur=a*s*(.38+u*u*.34)+b*u*.64
   h.line(x+prev.x,y+prev.y,x+cur.x,y+cur.y,"713040",r*.08)
   prev=cur
 h.oval(x-r*.35,y-r*.48,r*.22,r*.092,"ffc088")

# A diving duck wears a blue sailor hat. Golden moles have a crown and a scarf.
static func critter(h,x,y,k,type,blink=false):
 var bird=type==2
 var gold=type==1
 var fur="fff7d6" if bird else ("ffc93e" if gold else "845040")
 var shade="f4d08c" if bird else ("de7d29" if gold else "573748")
 if not bird:
  for s in [-1,1]:
   h.dot(x+s*28*k,y-19*k,k*11,shade)
   h.dot(x+s*28*k,y-19*k,k*6,"f79482")
 h.oval(x,y,40*k,33*k,shade)
 h.oval(x,y-3*k,37*k,31*k,fur)
 for s in [-1,1]:
  h.oval(x+s*23*k,y+6*k,7*k,4*k,"fb927b")
  if blink:
   h.line(x+(s*14-4)*k,y-4*k,x+(s*14+4)*k,y-4*k,"382640",3*k)
  else:
   h.oval(x+s*14*k,y-5*k,k*4.1,k*6.2,"2c2537")
   h.dot(x+(s*14-1)*k,y-7.5*k,1.7*k,"ffffff")
 if bird:
  h.oval(x,y+10*k,16*k,8*k,"ef832c")
  h.oval(x,y+7*k,17*k,6*k,"ffbc3e")
  h.oval(x,y-31*k,20*k,10*k,"26497d")
  h.oval(x,y-28*k,25*k,4*k,"4e9ae0")
  star(h,x,y-34*k,6*k,"ffdd79")
 else:
  h.oval(x,y+11*k,17*k,12*k,"ffdbad")
  h.oval(x,y+5*k,8*k,5*k,"49253c")
  h.dot(x-k*3.,y+k*4.,1.5*k,"fff5d3")
  h.line(x-3*k,y+14*k,x+3*k,y+14*k,"bb665b",2*k)
  if gold:
   var crown=[]
   for p in [Vector2(-15,-27),Vector2(-20,-44),Vector2(-8,-38),Vector2(0,-51),Vector2(8,-38),Vector2(20,-44),Vector2(15,-27)]:
    crown.append(Vector2(x,y)+p*k)
   h.poly(crown,"ffe076")
   h.dot(x,y-35*k,k*4,"e46055")
   h.oval(x,y+26*k,26*k,5*k,"e05345")
 for s in [-1,1]:h.oval(x+s*31*k,y+24*k,k*9.,k*5.,fur)
