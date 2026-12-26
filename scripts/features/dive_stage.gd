extends RefCounted

const Book=preload("res://scripts/features/dive_book.gd")
const Reef=preload("res://scripts/features/dive_decor.gd")
const Animal=preload("res://scripts/features/dive_animals.gd")
const SPOTS=[Vector2(-2.25,.8),Vector2(2.04,.04),Vector2(-1.35,-1.51)]
const RESIDENTS=[[0,1,2],[5,3,4],[7,6,8]]
const FRAME=Vector2(558,372)
const SHELF=Vector2(912,276)
var viewport:SubViewport
var reef
var actors={}
var zone=-1
var portrait=-1
var elapsed=0.
var delay=0.

func release():
 if is_instance_valid(viewport):viewport.queue_free()
 viewport=null
 reef=null
 actors.clear()
 zone=-1
 portrait=-1
 elapsed=0.
 delay=0.

func _start(g,size_px,height,transparent):
 release()
 reef=Reef.new()
 viewport=reef._viewport(g,size_px)
 viewport.transparent_bg=transparent
 viewport.add_child(reef)
 var lens=reef.camera
 reef.add_child(lens)
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 lens.size=height
 lens.near=.05
 lens.far=24.
 lens.position.z=10.
 lens.current=true
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e8faff")
 env.ambient_light_energy=.48
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 world.environment=env
 reef.add_child(world)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-34,-24,0)
 sun.light_color=Color("fff3da")
 sun.light_energy=.53
 reef.add_child(sun)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-24,138,0)
 rim.light_color=Color("98efff")
 rim.light_energy=.42
 reef.add_child(rim)

func _animal(id):
 var actor=Animal.new()
 reef.add_child(actor)
 actor.build_animal(id)
 actors[id]=actor
 return actor

# Render the whole page of thumbnails in one transparent, single-frame view.
func album(g):
 if Book.count(g.s)==0:
  release()
  return
 _start(g,Vector2i(SHELF*1.5),SHELF.y/42.,true)
 for id in Book.ROWS.size():
  if not Book.found(g.s,id):continue
  var actor=_animal(id)
  var p=album_center(id)-SHELF*.5
  actor.position=Vector3(p.x,-p.y,0)/42.
  actor.animate(0.)

static func album_center(id):
 return Vector2(52+id/3*307,44+id%3*94)

func compose(g,area,subject=-1):
 if zone!=area or not is_instance_valid(viewport):
  _start(g,Vector2i(1080,720),6.,false)
  zone=area
  reef._primitives()
  reef.mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  reef.build_zone(zone)
  if zone==2 and Book.claimed(g.s):
   reef.open_chest()
   elapsed=1.
  for id in RESIDENTS[zone]:_animal(id)
 portrait=subject
 _pose()

func tick(dt):
 if zone<0:return
 delay+=dt
 if delay<1./30.:return
 elapsed+=delay
 delay=0.
 _pose()

func _pose():
 reef.animate(elapsed)
 for slot in 3:
  var id=RESIDENTS[zone][slot]
  var actor=actors[id]
  actor.visible=portrait<0 or id==portrait
  if not actor.visible:continue
  var t=elapsed+id*2.1
  var p=SPOTS[slot]
  var size=1.
  if portrait>=0:
   size=2.36
   p=Vector2(0,.09*sin(t))
  elif id in [2,8]:
   p+=Vector2(.11*cos(t),.038*sin(t*1.2))
  else:
   p+=Vector2(.41*sin(.79*t),.13*sin(t*1.45))
  actor.position=Vector3(p.x,p.y,0.)
  actor.rotation.z=.041*sin(t*1.7)
  actor.scale=Vector3(-size if slot==1 and portrait<0 else size,size,size)
  actor.animate(elapsed)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

# The orthographic view spans 9 by 6 world units. The same transform drives
# both the visible focus marks and the touch rectangles, including headless.
func pixel(id):
 var p=reef.chest_position() if id<0 else Vector2(actors[id].position.x,actors[id].position.y)
 return FRAME*.5+Vector2(p.x,-p.y)*FRAME.y/6.
