extends RefCounted

# Private viewport for the live home. Keep picking and on-screen badges in
# the same design coordinates even if the physical viewport is scaled.
const Art=preload("res://scripts/features/lights/hearth_art.gd")
const Party=preload("res://scripts/features/lights/hearth_3d_family.gd")
const SIZE=Vector2(710,358)
const PITCH=Art.PITCH
var viewport:SubViewport
var room
var party
var sun:DirectionalLight3D
var fill:DirectionalLight3D
var env:Environment
var lamps=[]
var furniture={}
var world
var floor_index=-1
var snapshot=[]
var look={}
var hour=-1
var zoomed=false
var focus=Vector3.ZERO
var active=Vector3.ZERO
const Station=preload("res://scripts/features/lights/cooking_station.gd")
var kitchens={}
var chef=""
var cutaway=false

func start(root:Node):
 clear()
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.size=Vector2i(SIZE*2)
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 room=Art.new()
 viewport.add_child(room)
 room.prepare()
 room.camera.current=true
 room.camera.set_orthogonal(10.31,.1,65.)
 env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("419cab")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 room.camera.environment=env
 sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-55,34,0)
 sun.shadow_enabled=true
 sun.shadow_opacity=.67
 sun.shadow_bias=.041
 sun.shadow_normal_bias=1.25
 sun.shadow_blur=2.66
 sun.directional_shadow_max_distance=47.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 room.add_child(sun)
 fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-29,-146,0)
 fill.light_energy=.22
 fill.light_color=Color("f4fffb")
 room.add_child(fill)
 party=Party.new()
 _frame(0.)

func clear():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 kitchens.clear()
 chef=""
 cutaway=false
 room=null
 party=null
 sun=null
 fill=null
 env=null
 lamps.clear()
 furniture.clear()
 world=null
 floor_index=-1
 snapshot=[]
 look={}
 hour=-1
 zoomed=false
 focus=Vector3.ZERO
 active=Vector3.ZERO

func texture():
 return viewport.get_texture() if is_instance_valid(viewport) else null

func set_zoom(enabled:bool):
 zoomed=enabled
 if is_instance_valid(room):_frame(0.)

func _frame(dt):
 var goal=Vector3(0,.68,0)
 if zoomed:goal=Vector3(clampf(active.x,-4.87,4.87),.85,clampf(active.z,-4.42,4.42))
 focus=goal if dt==0. else focus.lerp(goal,1.-exp(-dt*9.))
 room.camera.near=.1
 room.camera.size=5.27 if zoomed else 10.31
 room.camera.position=focus+(Vector3(4.96,13.4,28.) if zoomed else Vector3(1.78,18.5,28.))
 room.camera.look_at(focus)

func project(i:int):
 if not is_instance_valid(room):return Vector2.INF
 return room.camera.unproject_position(place(i))*.5

func _ray(p):
 return room.camera.project_ray_origin(p*2.)

func cell_at(p:Vector2):
 if not is_instance_valid(room) or not Rect2(Vector2.ZERO,SIZE).has_point(p):return -1
 var q=Plane(Vector3.UP,0.).intersects_ray(_ray(p),room.camera.project_ray_normal(p*2.))
 if q==null:return -1
 var x=roundi(q.x/PITCH+4.)
 var y=roundi(q.z/PITCH+2.5)
 return y*9+x if x>=0 and x<9 and y>=0 and y<6 else -1

func furniture_at(p:Vector2):
 if not is_instance_valid(room) or not Rect2(Vector2.ZERO,SIZE).has_point(p):return -1
 var ray=_ray(p)
 var normal=room.camera.project_ray_normal(p*2.)
 var best=INF
 var found=-1
 for i in furniture:
  var node=furniture[i]
  var box=node.global_transform*node.get_aabb()
  var hit=box.intersects_ray(ray,normal)
  if hit==null:continue
  # A fruit tree can overhang a flowerbed. Prefer the object whose projected
  # centre was touched, using depth only to break a tie.
  var centre=room.camera.unproject_position(box.get_center())*.5
  var score=centre.distance_squared_to(p)+.0001*ray.distance_squared_to(hit)
  if score<best:
   found=i
   best=score
 return found

func actor_at(p:Vector2):
 if not is_instance_valid(room):return ""
 return party.actor_at(room.camera,p)

static func place(i:int):
 return Vector3((i%9-4)*PITCH,0,(i/9-2.5)*PITCH)

func _light(minutes):
 var next=2 if minutes>=1170 or minutes<360 else (1 if minutes>=1020 or minutes<405 else 0)
 if next==hour:return
 hour=next
 sun.light_energy=[.71,.78,.44][hour]
 sun.light_color=Color(["fff0d4","ffb465","bbceff"][hour])
 env.ambient_light_color=Color(["e9f4ff","e8dff4","a4baf5"][hour])
 env.ambient_light_energy=[.438,.41,.365][hour]
 fill.light_energy=[.133,.13,.086][hour]
 for lamp in lamps:
  lamp.visible=hour>0
  lamp.light_energy=[0.,1.31,2.53][hour]

func _lamp(pos):
 if lamps.size()>=5:return
 var lamp=OmniLight3D.new()
 lamp.omni_range=4.3
 lamp.omni_attenuation=1.61
 lamp.light_color=Color("ffb353")
 lamp.position=pos
 lamp.light_specular=.16
 room.add_child(lamp)
 lamps.append(lamp)

func _layout(cells,level,decor):
 var options=[decor.get("theme",0),decor.get("turns",{}),decor.get("locks",{}),decor.get("plants",0)]
 var rows=cells.slice(level*54,level*54+54)
 if floor_index==level and snapshot==rows and look.values()==options:return
 floor_index=level
 snapshot=rows.duplicate(true)
 look={"theme":int(options[0]),"turns":options[1].duplicate(),"locks":options[2].duplicate(),"plants":int(options[3])}
 hour=-1
 room.swatch(look.theme)
 if not world:
  world=MeshInstance3D.new()
  room.add_child(world)
  var tray=MeshInstance3D.new()
  tray.mesh=room.foundation()
  room.add_child(tray)
 world.mesh=room.shell_for(cells,level,look.locks)
 world.visible=true
 for station in kitchens.values():station.node.free()
 kitchens.clear()
 for f in furniture.values():f.free()
 furniture.clear()
 for lamp in lamps:lamp.free()
 lamps.clear()
 for i in 54:
  var row=rows[i]
  if row[2]==6:_lamp(place(i)+Vector3(0,1.74 if i<9 else .82,-.502))
  if row[3]==6:_lamp(place(i)+Vector3(-.502,.82,0))
  if row.size()==6:
   if row[4]==6:_lamp(place(i)+Vector3(.502,.82,0))
   if row[5]==6:_lamp(place(i)+Vector3(0,.82,.502))
  var kind=int(row[1])
  if kind==0:continue
  var f=room.fixture(kind,look.plants)
  f.position=place(i)+Vector3.UP*.02
  f.rotation.y=-int(look.turns.get(str(level*54+i),0))*PI*.5
  furniture[i]=f
  room.add_child(f)
  if kind==8:_lamp(place(i)+Vector3(0,1.49,.262))
 if lamps.size()<3:_lamp(Vector3(3.,2.24,1.5))
 if lamps.size()<3:_lamp(Vector3(-4.,2.24,1.8))
 party.layout(room,cells,level)

func sync(cells,level,people,decor,minutes,dt):
 if not is_instance_valid(viewport):return
 _layout(cells,int(level),decor)
 _light(minutes)
 active=party.update(room,people,decor,hour,dt)
 _frame(dt)
 kitchen(people)

func kitchen(people):
 var now={}
 if not cutaway and kitchens.is_empty() and not people.any(func(p):return p.has("dish")):return
 cutaway=false
 world.visible=true
 for id in furniture:furniture[id].visible=not kitchens.has(id)
 for item in party.actors.values():item.actor.body.visible=true
 for pet in [party.pet,party.little]:
  if is_instance_valid(pet):pet.visible=true
 for p in people:
  if not p.has("dish") or not furniture.has(int(p.target)):continue
  var id=int(p.target)
  if not now.has(id) or p.fraction<1.:now[id]=p
 for id in kitchens.keys():
  if not now.has(id) or now[id].dish!=kitchens[id].item:
   kitchens[id].node.free()
   kitchens.erase(id)
   furniture[id].visible=true
 for id in now:
  var p=now[id]
  var station=kitchens.get(id)
  if not station:
   station=Station.new()
   kitchens[id]=station
   station.make(room,p)
   station.node.position=place(id)
   furniture[id].visible=false
  station.node.visible=true
  var delta=Vector2(p.x-id%9,p.y-id/9)
  station.node.rotation.y=atan2(delta.x,delta.y)
  station.animate(party.actors[p.key],p,party.animation.clock)
  station.tools.backdrop.visible=chef==p.key
  if chef!=p.key:continue
  cutaway=true
  world.visible=false
  for obj in furniture.values():obj.visible=false
  party.marker.visible=false
  for body in party.actors:
   party.actors[body].actor.body.visible=body==chef
  for pet in [party.pet,party.little]:
   if is_instance_valid(pet):pet.visible=false
  var center=station.node.position+Vector3(0.,1.024,.28).rotated(Vector3.UP,station.node.rotation.y)
  var offset=Vector3(-1.62,1.87,-4.3).rotated(Vector3.UP,station.node.rotation.y)
  room.camera.size=1.88
  room.camera.position=center+offset
  room.camera.near=.1
  room.camera.look_at(center)
 if cutaway:
  for station in kitchens.values():station.node.visible=station.tools.backdrop.visible
