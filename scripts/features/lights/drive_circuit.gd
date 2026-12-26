extends RefCounted

# Same coordinate system as the original track, including gate rectangles
# and lap ghosts. One playfield unit is 16 cm in the miniature.
const Car=preload("res://scripts/features/coast_motor_car.gd")
const Painter=preload("res://scripts/features/decor_room.gd")
const S=.16
const CREAM="ffefd0"
const CORAL="e85349"
const NAVY="243e57"
const MINT="5cd9bd"
const GOLD="ffbf43"
var viewport
var world
var cam
var car
var pace
var signs=[]
var gate
var ship
var sun
var hotel
var last=""

func point(x,z,y=0.):
 return Vector3(x*S,y,z*S)

func start(h,g,a):
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.size=Vector2i(1400,630)
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 world=Node3D.new()
 viewport.add_child(world)
 cam=Camera3D.new()
 world.add_child(cam)
 cam.current=true
 cam.far=330.
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("98dbeb")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ffeeda")
 env.ambient_light_energy=.49
 env.fog_enabled=true
 env.fog_density=.0014
 env.fog_light_color=Color("a9dada")
 env.fog_sky_affect=0.
 cam.environment=env
 sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-51.,-37.,0.)
 sun.shadow_enabled=true
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.shadow_opacity=.56
 sun.light_energy=.88
 world.add_child(sun)
 var p=Painter.new()
 p._primitives()
 ground(p,a)
 scenery(p,a)
 add(p)
 ship=boat(p)
 gate=flag(p)
 p.camera.free()
 p.free()
 car=Car.new()
 car.build(world,h.data.paint,.88)
 pace=Car.new()
 pace.build(world,0,.88,true)
 update(h,a)

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null

func add(p):
 var piece=MeshInstance3D.new()
 piece.mesh=p._mesh()
 world.add_child(piece)
 return piece

func ground(p,a):
 p.b(66,-1.05,33,550,.1,480,"359bb1")
 for i in 82:
  var z=69.+(i%8)*2.
  var x=12.+fposmod(i*12.83,140.)
  if i%3==0:
   x=145.+fposmod(i*4.22,20.)
   z=fposmod(i*5.15,58.)
  p.b(x,-.987,z,1.+.42*(i%4),.015,.13,"84dace")
 p.b(66,-.66,31.,150.,1.11,62.,"ddb76e")
 p.b(66,-.31,31.,149.,.44,62.,"f8dda0")
 p.b(68,-.118,30.,131.,.19,56.,"7abc6b")
 # Each strip is one contiguous road. Draw markings over their joins.
 for r in a.ROADS:
  var m=r.get_center()*S
  p.b(m.x,-.05,m.y,r.size.x*S+.85,.095,r.size.y*S+.85,"e3ccaa")
 for i in a.ROADS.size():
  var r=a.ROADS[i]
  var m=r.get_center()*S
  p.b(m.x,-.036,m.y,r.size.x*S,.078+i*.002,r.size.y*S,"4b5f6e")
 for z in [85.,315.]:
  for i in 21:
   var x=111.+32.*i
   if absf(x-424.)<31.:continue
   p.b(x*S,.015,z*S,2.6,.011,.117,CREAM)
  for side in [-1,1]:
   for k in 72:
    var x=53.+10.*k
    if side*(z-200.)<0 and (x<105 or x>751 or absf(x-424.)<26.):continue
    p.b(x*S,.018,(z+side*26.)*S,1.58,.015,.298,CORAL if k%2 else CREAM)
 for x in [76.,424.,780.]:
  for k in 5:p.b(x*S,.015,(135.+k*32.)*S,.118,.012,2.7,CREAM)
 for i in 12:
  for k in 2:p.b((242.+k*4.4)*S,.032,(60.7+i*4.4)*S,.696,.019,.696,NAVY if (i+k)%2 else CREAM)
 var track=add(p)
 track.name="SeasideTrack"
 for r in a.CPS:
  var m=r.get_center()*S
  var wide=r.size.x>r.size.y
  var group=Node3D.new()
  world.add_child(group)
  group.position=Vector3(m.x,0.,m.y)
  if not wide:group.rotation.y=PI*.5
  for side in [-1,1]:
   p.tube(side*4.78,1.06,0,.11,2.12,NAVY)
   p.b(side*4.78,1.78,0,.75,.95,.13,GOLD)
   p.b(side*4.78,1.78,0,.76,.24,.14,CREAM)
   p.oval(side*4.78,2.21,0,.16,.18,.16,CORAL)
  var markers=add(p)
  markers.reparent(group,false)
  signs.append(group)

func house(p,r,tint,n):
 var m=r.get_center()*S
 var w=r.size.x*S-.58
 var d=r.size.y*S-.5
 var ht=2.5+(n%3)*.71
 p.b(m.x,.12,m.y,w+.58,.24,d+.5,CREAM)
 p.b(m.x,ht*.5,m.y,w-.34,ht,d-.24,tint)
 for side in [-1.,1.]:
  var z=m.y+side*d*.5
  for j in 5:
   var x=m.x+(j-2)*w*.17
   p.b(x,ht*.49,z,w*.122,ht*.7,.25,NAVY)
   p.b(x,ht*.55,z+side*.099,w*.103,ht*.51,.077,"82c5cc" if j%3 else "ffe5ab")
   p.b(x,ht*.53,z+side*.14,w*.102,.093,.056,CREAM)
  for k in 17:
   var c=CREAM if k%2 else CORAL
   p.b(m.x+(k-8)*w/18.,ht*.84,z+side*.21,w/18.,.15,.7,c,0,0,side*15.)
  p.b(m.x,ht+.34,m.y+side*d*.25,w+.21,.38,d*.56,"d2684d" if n%2 else "297e84",0,0,side*16.)
 p.b(m.x,ht+.85,m.y,w+.22,.26,.29,"965345" if n%2 else "234e5a")
 p.b(m.x-w*.28,ht+.65,m.y-.88,.72,1.37,.73,CREAM)
 p.b(m.x-w*.28,ht+1.39,m.y-.88,.86,.24,.88,CORAL)
 for side in [-1.,1.]:
  p.b(m.x+side*w*.488,ht*.53,m.y,.168,ht*.59,d*.65,NAVY)
  for j in 3:p.b(m.x+side*w*.49,ht*.53,m.y+(j-1)*d*.21,.18,ht*.51,d*.17,"ffdfa2")

func scenery(p,a):
 for i in a.SOLIDS.size():
  var r=a.SOLIDS[i]
  if i==6:
   var m=r.get_center()*S
   for k in 3:p.tube(m.x,.19+k*.21,m.y,4.94-k*.27,.32,[CREAM,"e0af70","4ccacf"][k])
   p.tube(m.x,.96,m.y,.56,1.73,CREAM)
   p.oval(m.x,1.86,m.y,1.98,.39,1.98,CREAM)
   p.oval(m.x,2.36,m.y,.78,.84,.78,"8cdfe9")
  elif i==9:
   for j in 5:p.tube(135.,j*1.56+.8,9.,2.22-j*.171,1.56,CORAL if j%2 else CREAM)
   p.tube(135.,8.,9.,2.03,.55,NAVY)
   p.tube(135.,8.9,9.,1.21,1.25,GOLD)
   p.oval(135,9.7,9.,1.49,.64,1.49,CORAL)
  else:house(p,r,a.BCOLS[i],i)
 for i in 29:
  var x=(110.+i*23.)*S
  var ht=3.6+fposmod(i*3.74,3.1)
  p.tube(x,ht*.39,5.9,.27,ht*.78,"945034")
  p.oval(x,ht*.79,5.9,1.65,2.11,1.58,"428565")
  p.oval(x-.42,ht*.92,6.15,1.33,1.49,1.36,"7cbc5d")
 for i in 4:
  for x in [74.,119.]:
   var z=21.9+i*6.8
   p.tube(x,1.31,z,.23,2.62,"945034")
   p.oval(x,2.9,z,1.31,1.47,1.21,"437c5e")
   p.oval(x-.28,3.41,z,1.03,1.09,1.07,"79b457")
 for j in 46:
  var x=j*3.+1.
  p.b(x,.29,60.7,.21,.83,.23,NAVY)
  p.b(x,.51,60.7,3.,.12,.15,CREAM)
  if j%2:p.oval(x,.48,60.,.46,.46,.46,CORAL if j%3 else CREAM)
 for j in 13:
  p.b(138.,.35,13.+j*3.6,.14,.85,.19,NAVY)
  p.b(138.,.56,13.+j*3.6,.18,.13,3.6,CREAM)

func boat(p):
 p.oval(0,0,0,4.6,.84,1.74,CREAM)
 p.b(-.31,1,0,3.,1.35,2.18,NAVY)
 p.b(-.31,1.71,0,3.34,.19,2.26,CREAM)
 p.tube(.61,2.,0,.076,5.,NAVY)
 p.b(.16,4.24,0,1.,.53,.1,CORAL)
 return add(p)

func flag(p):
 p.b(0,0,0,2.34,2.34,.5,GOLD,45)
 p.b(0,0,.27,1.61,1.61,.12,NAVY,45)
 for side in [-1.,1.]:p.b(side*.395,0,.39,1.15,.33,.16,CREAM,side*36.)
 return add(p)

func update(h,a):
 if not viewport:return
 var garage=a.mode=="garage"
 var chase=not garage and a.chase
 if a.mode!=last or (chase!=(cam.projection==Camera3D.PROJECTION_PERSPECTIVE and not garage)):
  if garage or chase:cam.set_perspective(47. if garage else 58.,.06,295.)
  else:cam.set_orthogonal(72.,.1,300.)
  sun.directional_shadow_max_distance=35. if garage else (61. if chase else 181.)
  last=a.mode
 car.position=point(583.,85.,.031) if garage else point(a.cx,a.cy,.031)
 car.rotation.y=-PI*.5 if garage else -PI*.5-a.ang
 car.finish(int(h.data.paint))
 car.motion(a.steer*clampf(a.spd/125.,-.5,1.),a.braking,false)
 if garage:
  var at=car.position
  var arc=.76+.29*sin(h.time*.63)
  cam.position=at+Vector3(cos(arc)*6.84,2.28,sin(arc)*6.84)
  var side=Vector3(sin(arc),0,-cos(arc))
  cam.look_at(at+side*2.79+Vector3.UP*.58)
 elif chase:
  var front=Vector3(cos(a.ang),0.,sin(a.ang))
  cam.position=car.position-front*9.5+Vector3.UP*8.95
  cam.look_at(car.position+front*5.)
 else:
  cam.position=Vector3(71.,109.,105.)
  cam.look_at(Vector3(71.,0.,32.))
 ship.position=Vector3(147.+sin(h.time*.45)*3.,-.54+.13*sin(h.time*2.),37.+cos(h.time*.31)*14.)
 ship.rotation.y=-1.53
 pace.visible=not garage and a.trial and a.replay.size()<a.ghost.size()
 if pace.visible:
  var sample=a.ghost[a.replay.size()]
  pace.position=point(sample.x,sample.y,.037)
  pace.rotation.y=-PI*.5-sample.z
 gate.visible=not garage
 if gate.visible:
  gate.position=signs[a.cp].position+Vector3.UP*(3.74+.36*sin(h.time*4.))
  gate.basis=cam.basis
