extends "res://scripts/features/lights/live_stage.gd"
const Art=preload("res://scripts/features/lights/models/arcade.gd")
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
var team
var players=[]
var previous=0.

func build_lane(h,g):
 var p=painter()
 camera.fov=30.
 camera.position=Vector3(0,3.7,6.6)
 camera.rotation.x=-.31
 p.b(0,-.39,-9.,40,.34,34,"282142")
 p.b(0,3,-22,42,9,.4,"392753")
 for i in 63:
  p.b((i-31)*.55,3,-21.72,.34,7,.21,"533558" if i%2 else "573b67")
 for y in [1.8,4.4]:
  p.b(0,y,-21.45,39,.095,.11,"fe935c")
 for l in [-1,0,1]:
  var off=7.6*l
  p.b(off,1.06,-21.36,6.7,2.3,.22,"1f1d37")
  for j in 15:
   var x=off+(j-7)*.414
   p.b(x,-.11,-9,.412,.22,24,["eab16c","f9c17c","edb66c","ffd085"][j%4])
   p.oval(x,2.47,-21.25,.106,.106,.1,"ffcd60" if j%2 else "ffe7d0")
  for side in [-1,1]:
   p.b(off+side*3.45,-.16,-9,.68,.065,24,"49355e")
   p.b(off+side*3.77,.027,-9,.07,.14,24,"ed6377")
   for j in 3:
    var x=off+side*(1.75+j*.51)
    for k in [-1,1]:p.b(x,3.37+k*.22,-21,.145,.63,.075,"ffe3ac",k*side*42)
  p.b(off,.01,-.13,6.2,.02,.055,"904f46")
  for j in range(-4,5):
   p.b(off+j*.5,.013,-6.+abs(j)*.28,.14,.016,.14,"9a5754",0,45)
 put("hall",p)
 Art.pin(p)
 p.oval(0,.012,0,.28,.014,.26,"b5744b")
 put("pin0",p)
 for i in range(1,10):copy("pin"+str(i),"pin0")
 for side in [-1,1]:
  for i in 10:
   copy(str(side)+"extra"+str(i),"pin0",spot(g.pins[i].home)+Vector3.RIGHT*side*7.6)
 Art.ball(p,"753a98")
 put("mine",p)
 Art.ball(p,"278c92")
 put("guest",p)
 p.oval(0,0,0,.48,.01,.31,"bd7b53")
 put("shade",p)
 p.tube(0,0,0,.061,.012,"7f3772")
 put("dot0",p)
 for i in range(1,15):copy("dot"+str(i),"dot0")
 finish(p)
 team=Family.new()
 players=[]
 previous=h.time
 for i in (2 if g.opponent else 1):
  var person=team._new_actor(room,{"key":"bowl"+str(i),"id":g.opponent if i else 0,"age":28 if i else h.sim.Daily.age(h.s)},Family.Wardrobe.read(h.s))
  players.append(person)

func spot(pos):
 return Vector3(pos.x*.02,0,-pos.y*.02)

func bowl(h,g):
 if begin("lane"+str(g.opponent),Rect2(0,0,739,450),"392550"):build_lane(h,g)
 for i in 10:
  var pin=nodes["pin"+str(i)]
  pin.visible=i<g.pins.size()
  if not pin.visible:continue
  var info=g.pins[i]
  pin.visible=not info.down or (g.phase in ["flight","settle"] and info.pos.y<=1070 and absf(info.pos.x)<180)
  pin.position=spot(info.pos)+Vector3.UP*absf(info.angle)*.13
  pin.rotation.z=-info.angle
 for i in 15:
  var dot=nodes["dot"+str(i)]
  var z=i*48.+41.
  var x=g.curve(z)
  dot.visible=g.phase=="aim" and absf(x)<=g.RAIL
  dot.position=spot(Vector2(x,z))+Vector3.UP*.036
 var wind=clampf(g.wait/.62,0,1) if g.phase=="watch" else 0.
 var dt=clampf(h.time-previous,0.,.08)
 previous=h.time
 team.animation.clock=h.time
 var pos=spot(g.ball)+Vector3.UP*(.38 if not g.gutter else .26)
 var visible=g.ball.y<1060 and g.phase not in ["score","settle"]
 for i in players.size():
  var member=players[i]
  var rolling=i==g.turn
  var back=wind if rolling else 0.
  var step=sin(back*PI)
  var move=clampf(g.elapsed*3.8,0.,1.)
  var x=-.62 if rolling else 2.37
  var z=.12+back*.78 if rolling else -.51
  member.yaw=0. if rolling else 1.54
  team._move(member,{"x":4.+x*.5,"y":2.5+z*.5,"pose":"walk" if back else ("idle" if rolling else "listen"),"target":-1},{},12,dt)
  var a=member.actor
  if rolling:
   var arm=Family.Motion.R_ARM
   a.rig.set_bone_pose_rotation(a.bone[arm],Quaternion(Vector3.RIGHT,move*1.59-step*1.17)*Quaternion(Vector3.BACK,.42))
   a.rig.set_bone_pose_rotation(a.bone[arm+1],Quaternion(Vector3.RIGHT,.23))
   a.rig.set_bone_pose_rotation(a.bone[Family.Motion.L_ARM],Quaternion(Vector3.BACK,-.52-step*.57))
   a.body.rotation.x=-.24-.21*step+.21*move
   if back:pos=Vector3(.012,.38+.42*step,z+.44*step)
 nodes.mine.visible=visible and g.turn==0
 nodes.guest.visible=visible and g.turn==1
 var ball=nodes.mine if g.turn==0 else nodes.guest
 ball.position=pos
 ball.rotation=Vector3(-g.ball.y*.048,.015*g.ball.x,.2)
 nodes.shade.visible=visible and not g.gutter
 nodes.shade.position=Vector3(pos.x,.026,pos.z)
 paint(h)
 h.box(251,3,237,31,"281c3d",10)
 h.text("P I N    B R E A K",369,18,19,"ffec95")

func court():
 var p=painter()
 ortho(9.,Vector3(0,3.5,24))
 p.b(0,-4.29,0,26,2.12,9,"df8b55")
 for i in 21:p.b(i-10,-3.217,0,.026,.015,8.8,"ffbd73")
 for z in [-2.,1.4]:p.b(0,-3.207,z,24,.02,.058,"fff4ca")
 p.oval(-2,.06,-10,2.,2.,.28,"ffbb6b")
 for i in 27:
  var x=i*.89-11.5
  var top=-1.+sin(i*1.3)+cos(i*.45)
  p.b(x,top-2.3,-7,.91,4.6,1.26,"493769" if i%2 else "3c365b")
  for j in 8:
   if (i+j)%4:p.b(x+.22*(-1 if j%2 else 1),top-.32-.58*(j/2),-6.33,.18,.23,.09,"ffc57a")
 for side in [-1,1]:
  p.tube(side*9.,-.56,-3,.1,5.68,"453054")
  for i in 6:
   var x=side*9.+.46*(i%3-1)
   p.b(x,2.38+.46*(i/3),-3,.452,.45,.37,"ff9273")
   p.oval(x,2.38+.46*(i/3),-2.8,.171,.176,.08,"fffcd2")
 put("court",p)
 p.b(1.67,-1.,0,.26,5.8,.26,"392757")
 p.b(1.25,0,0,.4,.083,.13,"ef745a")
 p.b(1.43,.93,0,.18,2.6,3.3,"ffe4b6")
 p.b(1.33,.69,0,.08,1.4,2.3,"f39062")
 for i in 20:
  var a=TAU*i/20.
  p.b(sin(a)*1.08,0,cos(a)*1.08,.365,.091,.095,"ed4631",0,a*180/PI)
  p.b(sin(a)*.85,-.48,cos(a)*.85,.028,1.06,.028,"fff1d8",0,a*180/PI,22)
 put("hoop",p)
 Art.basket(p)
 put("orange",p)
 p.oval(0,0,0,.51,.019,.32,"a05748")
 put("shadow",p)
 finish(p)

func flat_pt(v):
 return Vector3((v.x-500.)/50.,(225.-v.y)/49.48,0)

func hoops(h,g):
 if begin("hoops",Rect2(0,0,1000,450),"ce7187"):court()
 nodes.hoop.position=flat_pt(g.ring(g.clock))
 nodes.hoop.rotation.z=.13*g.bounce*sin(20*g.bounce)
 nodes.orange.position=flat_pt(g.ball)
 nodes.orange.rotation.z=-g.ball.x*.025
 nodes.orange.visible=g.phase!="result"
 nodes.shadow.visible=nodes.orange.visible
 nodes.shadow.position=Vector3(nodes.orange.position.x,-3.19,0.)
 paint(h)

func lawn(g):
 var p=painter()
 ortho(5.625,Vector3(0,12,16))
 p.b(0,-.18,0,11,.36,11,"86be6a")
 for i in 12:
  var pt=soil(g.center(i))
  p.oval(pt.x,.01,pt.z,.91,.113,.61,"f2b568")
  p.oval(pt.x,.076,pt.z,.79,.066,.51,"643743")
 for i in 21:
  p.b(.49*i-4.9,.33,-3.09,.41,.67,.18,"ffdea5")
  p.oval(.49*i-4.9,.68,-3.09,.205,.14,.09,"ffdea5")
  p.oval(.51*i-5.,.21,-3.76,.55,.91+.17*sin(i),.51,"4a9b6e")
 for j in 56:
  var x=-4.83+fposmod(2.37*j,9.66)
  var z=-2.76+fposmod(3.14*j,7.4)
  p.oval(x,.008,z,.083,.015,.046,"bfd66b")
 for i in 9:
  var x=(i%3)*2.21-2.18
  var z=(i/3)*2.58-1.88
  for j in 5:p.oval(x+.1*cos(j*TAU/5),.08,z+.1*sin(j*TAU/5),.072,.05,.085,"fffce6")
  p.oval(x,.13,z,.086,.064,.086,"f9a63d")
 put("garden",p)
 for k in 3:
  Art.critter(p,k)
  var key="toy"+str(k)
  put(key,p).visible=false
  for i in 12:copy(key+"_"+str(i),key).visible=false
 finish(p)

func soil(v):
 return Vector3((v.x-381)/80.,.083,(v.y+31-225)/48.)

func meadow(h,g):
 if begin("meadow",Rect2(0,0,762,450)):lawn(g)
 for i in 12:
  var hole=g.holes.get(i,{})
  for k in 3:
   var toy=nodes["toy"+str(k)+"_"+str(i)]
   toy.visible=hole.get("kind",-1)==k
   if not toy.visible:continue
   var rise=clampf(minf(hole.age,hole.stay-hole.age)*8.,0.,1.)
   toy.position=soil(g.center(i))+Vector3.UP*(rise-1.)*.9
   toy.rotation.y=sin(hole.age*6.)*.24
   toy.scale=Vector3.ONE*1.18
 paint(h)
