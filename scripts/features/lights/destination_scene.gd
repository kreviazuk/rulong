extends "res://scripts/features/lights/destination_art.gd"
const Party=preload("res://scripts/features/lights/hearth_3d_family.gd")
const PX=1.4
var viewport
var scene
var cam
var rig=Party.new()
var hero
var guests=[]
var escort=-1
var history=[]
var scenery=[]
var plan=[]
var guide
var footgear
var flash=[]
var weather=[]
var details=[]
var wide=false
var doing=""
var timer=0.
var follow=Vector2.ZERO
var focus=-1
var docking=[]
var light

func height(p):return -p.y*.146 if area==2 else 0.
func place(p):return Vector3(p.x,height(p),p.y)
func pixel(p,y=.0):return cam.unproject_position(place(p)+Vector3.UP*y)/PX
func snap(p):return Vector2(p.x,p.z)
func start(h,g,kind):
 layout(kind,h.data.lots if kind==ISLAND else [])
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.size=Vector2i(1400,630)
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 scene=Node3D.new()
 viewport.add_child(scene)
 cam=Camera3D.new()
 cam.set_orthogonal(7.74,.05,67.)
 scene.add_child(cam)
 cam.current=true
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("9dcfda")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_energy=.51
 env.ambient_light_color=Color("ffefda")
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 cam.environment=env
 light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-52,31,0)
 light.light_color=Color("fff0d6")
 light.light_energy=.59
 light.shadow_enabled=true
 light.shadow_opacity=.48
 light.shadow_normal_bias=1.17
 light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 light.directional_shadow_max_distance=48.
 scene.add_child(light)
 var p=painter()
 landscape(p)
 var land=make(p)
 if area==2:land.rotation.x=atan(.146)
 for i in marks.size():
  match area:
   0:hot_springs(p,i)
   1:farm(p,i)
   2:skiing(p,i)
   ISLAND:resort(p,h.data.lots[i])
  var node=make(p,marks[i])
  if area==2 and i>=3:
   node.position.y-=.051
   node.rotation.x=atan(.146)
  scenery.append(node)
  if area==0 and i<3:
   for j in 7:
    p.oval(0,0,0,.121,.108,.129,"f2fff4")
    var steam=make(p,marks[i])
    weather.append([steam,marks[i]+Vector2(cos(j*1.46),sin(j*2.11)*.67),j*.362])
 if kind==2:
  for i in 42:
   p.oval(0,0,0,.037,.042,.037,WHITE)
   var flake=make(p)
   weather.append([flake,Vector2(sin(i*2.392)*9.6,cos(i*6.9)*6.4),i*.487])
  for side in [-1,1]:
   p.b(.144*side,.064,0,.157,.059,1.265,ROSE)
   p.b(.144*side,.126,-.669,.156,.071,.3,ROSE,0,0,25)
  footgear=make(p)
 if kind==ISLAND:
  plan=h.data.lots.duplicate()
  for i in 3:
   guests.append(rig._new_actor(scene,{"key":"guest"+str(i),"id":[6,11,14][i],"age":26},[]))
   docking.append(guest_at(h,i))
 else:
  for i in 3:
   p.tube(0,.045,0,.29,.056,"c78428")
   p.tube(0,.079,0,.236,.032,SUN)
   p.tube(0,.106,0,.164,.039,WHITE)
   flash.append(make(p))
 for i in 9:
  p.oval(0,0,0,.079,.063,.083,SUN if i%2 else CREAM)
  details.append(make(p))
 p.tube(0,.052,0,.51,.064,TEAL)
 p.tube(0,.088,0,.422,.031,SUN)
 p.tube(0,.121,0,.254,.045,TEAL)
 guide=make(p)
 p.camera.free()
 p.free()
 hero=rig._new_actor(scene,{"key":"me","id":0,"age":h.sim.Daily.age(h.s)},Party.Wardrobe.read(h.s))
 if kind!=ISLAND and h.data.p==4:point=approach(h.data.c1)
 follow=point
 frame(h,0.)

func make(p,at=Vector2.ZERO):
 var obj=MeshInstance3D.new()
 obj.mesh=p._mesh()
 scene.add_child(obj)
 obj.position=place(at)
 return obj

func refresh(h):
 if area!=ISLAND or plan==h.data.lots:return
 var old=point
 layout(area,h.data.lots)
 if free_point(old):point=old
 var p=painter()
 for i in 12:
  if plan[i]==h.data.lots[i]:continue
  resort(p,h.data.lots[i])
  scenery[i].mesh=p._mesh()
 p.camera.free()
 p.free()
 plan=h.data.lots.duplicate()

func guest_at(h,id):
 var n=h.game.booked(h.data,h.s.day,id)
 if n>=0:return approach(n)+Vector2(.74,-.27)
 return DOCK+Vector2((id-1)*1.202,-.85)

func set_escort(index):
 escort=index
 history.clear()

func perform(pose):
 stop()
 doing=pose
 timer=1.31

func entry(a,pos,pose,dt):
 rig._move(a,{"x":pos.x*.5+4.,"y":pos.y*.5+2.5,"target":-1,"pose":pose},{},0,dt)
 a.actor.body.position.y+=height(pos)

func frame(h,dt):
 var t=h.time
 timer=maxf(timer-dt,0.)
 var old=point
 var moving=walk(dt)
 var skiing_now=area==2 and h.data.p==4 and h.data.step<3 and h.data.c1!=2
 if not moving:
  if timer>0:hero.yaw=lerp_angle(hero.yaw,.42,1.-exp(-12.*dt))
  else:hero.yaw=lerp_angle(hero.yaw,PI-.13,1.-exp(-dt*4.))
 rig.animation.clock=t
 entry(hero,point,("idle" if skiing_now else "walk") if moving else (doing if timer>0 else "idle"),dt)
 if skiing_now:
  footgear.position=place(point)
  footgear.rotation=Vector3(atan(.146),hero.yaw,0)
  hero.actor.body.position.y+=.072
 if footgear:footgear.visible=skiing_now
 if escort>=0 and moving:history.append(old)
 for i in guests.size():
  var dest=guest_at(h,i)
  if i==escort:
   if history.is_empty():dest=docking[i]
   else:
    dest=history[0]
    if docking[i].distance_to(dest)<.17 and history.size()>4:history.pop_front()
  var pos=docking[i].move_toward(dest,dt*5.75)
  var walking=docking[i]!=pos
  docking[i]=pos
  if not walking:guests[i].yaw=lerp_angle(guests[i].yaw,PI+.27,1.-exp(-dt*6.))
  entry(guests[i],pos,"walk" if walking else "talk",dt)
 guide.visible=not trail.is_empty()
 if guide.visible:guide.position=place(trail[-1])+Vector3.UP*(.03+.03*sin(6.*t))
 for i in flash.size():
  flash[i].visible=i<h.data.step and h.data.p==4
  if flash[i].visible:
   flash[i].position=place(marks[h.data.c1]+Vector2((i-1)*.641,1.426))+Vector3.UP*(.512+.082*sin(t*4.+i))
 for i in details.size():
  details[i].visible=timer>0
  if timer>0:
   var a=TAU*i/details.size()+t*1.72
   details[i].position=place(point)+Vector3(.65*cos(a),.38+1.34*(1.-timer/1.31)+.214*sin(i*1.72),.65*sin(a))
 for m in weather:
  var q=fposmod(t*.53+m[2],1.)
  m[0].position=place(m[1])+Vector3(.148*sin(t+q*3.),(3.5*(1.-q)) if area==2 else (.52+q*1.376),.018)
  m[0].scale=Vector3.ONE*(1. if area==2 else .031+sin(q*PI)*.85)
 follow=follow.lerp(point,1.-exp(-dt*8.))
 var center=follow.lerp(Vector2.ZERO,.55 if wide else .086)
 var target=place(center)+Vector3.UP*.76
 cam.size=lerpf(cam.size,14.5 if wide else 7.74,1.-exp(-dt*6.))
 cam.position=target+Vector3(1.78,16.8 if wide else 12.,14.)
 cam.look_at(target)
 for i in scenery.size():
  var diff=marks[i]-point
  var hides=diff.y>1.15 and diff.y<3.5 and absf(diff.x-.13*diff.y)<1.9
  scenery[i].scale.y=lerpf(scenery[i].scale.y,.275 if hides else 1.,1.-exp(-dt*16.))

func ground(p):
 var origin=cam.project_ray_origin(p*PX)
 var ray=cam.project_ray_normal(p*PX)
 var n=Vector3(0,1,.146 if area==2 else 0)
 return snap(origin-ray*origin.dot(n)/ray.dot(n))

func pick(p):
 var closest=-1
 var distance=1.65
 var hit=ground(p)
 for i in marks.size():
  var d=marks[i].distance_to(hit)
  if d<distance:
   closest=i
   distance=d
 if closest>=0:return aim(approach(closest),closest)
 return aim(hit)

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
