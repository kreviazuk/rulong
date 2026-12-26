extends "res://scripts/features/lights/live_stage.gd"

const Kit=preload("res://scripts/features/lights/models/league.gd")
const Team=preload("res://scripts/features/lights/hearth_3d_family.gd")
const FIELD=Rect2(0,0,1000,450)
const IVORY="fff4da"
const NAVY="23364f"
var team=Team.new()
var athlete
var rival

func draw(h,a,index):
 if begin(index,FIELD,["8bd9eb","45375f","ffd59f"][index-4]):
  var p=painter()
  match index:
   4:court(p,h)
   5:ring(p)
   6:pier(p,h)
  finish(p)
 team.animation.clock=h.time
 match index:
  4:rally(h,a)
  5:box(a)
  6:skate(a)
 paint(h)

func clear():
 athlete=null
 rival=null
 super.clear()

func person(h,id):
 var entry=team._new_actor(room,{"key":"sport"+str(id),"id":id,"age":27},Team.Wardrobe.read(h.s))
 return entry.actor

func court(p,h):
 # Fit the same two baselines as the original gesture plane. The depth at
 # either edge is focal length times half court width over projected width.
 var focal=490.
 var angle=atan((225.+142.6073)/focal)
 var height=(376.+142.6073)*5./413.*cos(angle)
 camera.set_perspective(rad_to_deg(2.*atan(225./focal)),.035,120.)
 camera.position=Vector3(0,height,focal*5./413./cos(angle)-height*tan(angle))
 camera.rotation.x=-angle
 var length=focal*5.*(1./194.-1./413.)/cos(angle)
 var z=-length*.5
 p.b(0,-.16,z,58.,.29,46.,"6bb590")
 p.b(0,-.048,z,10.3,.096,length+.22,"277f9a")
 for x in [-5,-4,4,5]:p.b(x,.011,z,.043,.02,length,IVORY)
 for f in [0.,.24,.76,1.]:p.b(0,.013,-length*f,10. if f==0. or f==1. else 8.,.018,.058,IVORY)
 p.b(0,.012,z,.047,.015,length*.52,IVORY)
 for x in [-5.4,5.4]:p.tube(x,.37,z,.068,.74,NAVY)
 for j in 68:p.b((j-33.5)*.16,.34,z,.016,.68,.022,NAVY)
 for j in 5:p.b(0,.09+j*.135,z,10.8,.022,.019,NAVY)
 p.b(0,.681,z,10.96,.061,.052,IVORY)
 for i in 18:
  var x=(i-8.5)*1.71
  p.tube(x,1.,-14.,.13,2.,"996348")
  p.oval(x,2.5,-14.,1.28,1.84,1.1,"448458" if i%2 else "79ac5c")
 put("court",p)
 Kit.stands(p)
 put("bleachers",p,Vector3(0,0,-11.))
 for i in [-1,1]:copy("crowd"+str(i),"bleachers",Vector3(7*i,0,-11.))
 Kit.racket(p)
 put("racket",p)
 copy("other","racket")
 p.oval(0,0,0,.148,.148,.148,"f2ff23")
 p.b(0,0,0,.285,.028,.14,IVORY)
 put("ball",p)
 p.oval(0,0,0,.19,.014,.19,"214d5a")
 put("shade",p)
 athlete=person(h,0)
 rival=person(h,3)

func racket(body,node,x,z,other,swing,time):
 var side=-1 if other else 1
 body.body.position=Vector3(x,.02,z)
 body.body.scale=Vector3.ONE*.77
 body.body.rotation.y=(PI if other else 0.)-.22*side
 team._pose(body,"idle",0.,time)
 var arm=Team.Motion.R_ARM
 body.rig.set_bone_pose_rotation(body.bone[arm],Quaternion(Vector3.BACK,.58)*Quaternion(Vector3.RIGHT,.32+swing))
 body.rig.set_bone_pose_rotation(body.bone[arm+1],Quaternion(Vector3.RIGHT,.33))
 node.position=body.body.position+Vector3(.33*side,.54+swing*.23,-.17*side)
 node.rotation=Vector3(-swing*side*.49,.32*side,side*(-.99+swing*.95))
 node.scale=Vector3.ONE*.71

func rally(h,a):
 racket(athlete,nodes.racket,a.player*5.,0.,false,a.reply/.24,h.time)
 racket(rival,nodes.other,a.cpu*5.,-8.371,true,maxf(0.,1.-a.travel*6.) if a.receive else 0.,h.time)
 var z=clampf(a.travel if a.receive else 1.-a.travel,0.,1.)
 var pixel=a.project(a.across(),z)
 var floor_point=Plane(Vector3.UP,0.).intersects_ray(camera.position,camera.project_ray_normal(pixel*Vector2(view.size)/FIELD.size))
 nodes.shade.position=floor_point+Vector3.UP*.03
 nodes.ball.position=floor_point+Vector3.UP*(.15+maxf(0.,a.height())*.016)
 nodes.ball.rotation.z=h.time*7.
 nodes.ball.visible=a.wait<=0.
 nodes.shade.visible=nodes.ball.visible

func ring(p):
 ortho(4.5,Vector3(0,2.78,10.),Vector3(0,1.38,0.))
 p.b(0,-.16,0,15.,.3,11.,"497596")
 for x in [-4.7,4.7]:
  p.tube(x,1.15,-2.68,.16,2.3,NAVY)
  p.oval(x,2.31,-2.68,.22,.14,.22,"ffbe6b")
 for i in 3:p.tube(0,.36+i*.54,-2.68,.049,9.4,["ee6c75",IVORY,"3f6782"][i],90)
 for side in [-1.,1.]:
  p.tube(side*2.42,.72,0,.113,1.44,NAVY)
  p.tube(side*2.42,.08,0,.56,.16,NAVY)
 put("ring",p)
 Kit.stands(p)
 put("crowd",p,Vector3(0,.39,-4.1))
 for i in [-1,1]:copy("crowd"+str(i),"crowd",Vector3(i*7.,.39,-4.1))
 for col in ["94679e","ffc057","57e4b9"]:
  p.tube(0,0,0,.858,.34,NAVY,0.,90.)
  for j in 4:p.tube(0,0,.167+j*.029,.799-.083*j,.044,col if not j%2 else "393054",0.,90.)
  put(col,p)
  copy(col+"1",col)
 for i in 2:
  Kit.glove(p,"e3434c" if i==0 else "3377c9")
  put("fist"+str(i),p)

func box(a):
 for i in 2:
  var active=i==a.side and a.phase in ["guard","counter"]
  var k=1.-clampf(a.beat/a.length,0.,1.) if active and a.phase=="guard" else 0.
  var hue=("ffc057" if a.phase=="guard" else "57e4b9") if active else "94679e"
  var side=i*2-1
  for col in ["94679e","ffc057","57e4b9"]:
   var pad=nodes[col+("1" if i else "")]
   pad.visible=col==hue
   pad.position=Vector3(side*2.42,1.72,k*.52)
   pad.scale=Vector3.ONE*(1.+k*.16)
  var glove=nodes["fist"+str(i)]
  var block=a.hand==i
  glove.position=Vector3(side*(2.28 if block else 1.69),1.29 if block else .87,.96 if block else 1.67)
  glove.rotation=Vector3(-.31 if block else .05,-side*.39,-side*(.23 if block else .44))
  glove.scale=Vector3(.98 if not i else -.98,.98,.98)

func pier(p,h):
 ortho(6.75,Vector3(0,4.24,19.),Vector3(0,1.53,0.))
 p.b(0,-.95,-11.,50.,.2,29.,"4799a5")
 p.oval(3.8,2.1,-15.,1.26,1.26,.33,"fff2ac")
 put("sea",p)
 for i in 22:
  var x=(i-10.5)*1.09
  var ht=1.36+sin(i*2.4)*.64
  p.b(x,ht*.5-.21,-9,1.04,ht,1.12,"aa7181" if i%2 else "db9578")
  for j in 3:
   for k in 3:p.b(x+(k-1)*.28,ht-.53-.32*j,-8.39,.139,.15,.12,"ffdd94" if k==j else "67456a")
 put("town",p)
 for i in 45:
  var x=(i-22)*.63
  p.b(x,-.16,0,.607,.32,2.36,"df9269" if i%2 else "eda75f")
  if not i%3:p.tube(x,.38,-1.06,.084,.76,"924e52")
 p.b(0,.78,-1.11,30.,.117,.12,"925154")
 put("deck",p)
 Kit.board(p)
 put("board",p)
 p.oval(0,0,0,.82,.013,.41,"7c484c")
 put("shadow",p)
 Kit.cone(p)
 put("cone",p)
 for side in [-1,1]:p.tube(side*.62,2.59,0,.053,2.19,NAVY)
 p.b(0,1.53,0,1.55,1.,.16,NAVY)
 p.b(0,1.53,.08,1.43,.87,.15,"ffca65")
 for side in [-1,1]:p.b(side*.16,1.35,.167,.45,.12,.1,NAVY,side*37.)
 put("low",p)
 p.oval(0,.035,0,1.04,.045,.76,"21698d")
 p.oval(0,.064,0,.89,.032,.58,"69d9d6")
 p.oval(-.26,.096,0,.34,.01,.08,IVORY)
 put("water",p)
 for key in ["cone","low","water"]:
  for j in [1,2]:copy(key+str(j),key)
 athlete=person(h,0)

func skate(a):
 nodes.deck.position.x=-fposmod(a.distance*.015,1.89)
 nodes.town.position.x=-fposmod(a.distance*.002,2.18)
 var x=(a.DECK.x-500.)*.015
 var pos=Vector3(x,a.height*.015,0.)
 var flip=a.flip*TAU/.36
 var tilt=clampf(a.lift*.00028,-.16,.16)
 nodes.board.rotation=Vector3(flip,0.,tilt)
 var pivot=Vector3.UP*.18
 nodes.board.position=pos+pivot-nodes.board.basis*pivot
 nodes.shadow.position=Vector3(x,.022,0)
 athlete.body.position=pos+Vector3.UP*.211
 athlete.body.rotation.y=-1.21
 athlete.body.rotation.z=-.19 if a.lock>0 else 0.
 athlete.body.scale=Vector3.ONE*.88
 team._pose(athlete,"idle",0.,a.clock)
 # Pitch around the hips. Solve the two legs back to the griptape, then
 # briefly pull the shoes clear of the rotating deck during a kickflip.
 var lean=-1.06 if a.crouch else -.19
 athlete.bob=-.283 if a.crouch else -.049
 team.animation._torso(athlete,lean)
 var lift=.145*sin(flip*.5)
 for leg in [Team.Motion.L_LEG,Team.Motion.R_LEG]:
  var offset=.142 if leg==Team.Motion.L_LEG else -.142
  team.animation._solve_leg(athlete,leg,Vector3(offset,lift+offset*tilt,0),lean)
 athlete.rig.set_bone_pose_rotation(athlete.bone[Team.Motion.HEAD],Quaternion(Vector3.RIGHT,-lean*.43))
 for j in [0,1]:
  var idx=Team.Motion.L_ARM if j==0 else Team.Motion.R_ARM
  athlete.rig.set_bone_pose_rotation(athlete.bone[idx],Quaternion(Vector3.BACK,(j*2-1)*(.85+minf(.46,a.height*.005))))
 for j in 3:
  var idx=a.step+j
  for kind in 3:
   var obj=nodes[["cone","low","water"][kind]+(str(j) if j else "")]
   obj.visible=idx<a.order.size() and a.order[idx]==kind
   obj.position.x=(730.+idx*425.-a.distance-500.)*.015
