extends RefCounted
const Catalog=preload("res://scripts/features/market_catalog.gd")
const ROOT="res://assets/venues/market/"
var root
var trolley
var cargo
var shelves=[]
var displays={}
var meshes={}
var people=[]
var pose=[]
var preview
var turntable
var swivel=0.

func _mesh(id):
 if not meshes.has(id):
  var asset=load(Catalog.path(id)+".glb").instantiate()
  var part=asset if asset is MeshInstance3D else asset.find_children("*","MeshInstance3D",true,false)[0]
  meshes[id]=part.mesh
  asset.free()
 return meshes[id]

func _mural(parent):
 var sign=MeshInstance3D.new()
 var face=QuadMesh.new()
 face.size=Vector2(10.,3.2)
 var paint=StandardMaterial3D.new()
 paint.albedo_texture=load(ROOT+"posters/harbor.png")
 paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 face.material=paint
 sign.mesh=face
 sign.position=Vector3(0,3.8,-13.90)
 sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(sign)

func build(g,f):
 root=load(ROOT+"interior/hall.glb").instantiate()
 g.inside.add_child(root)
 var hall=g.town_art.room.duplicate()
 hall.set_shader_parameter("wall_start",Vector2(16.8,12.8))
 g.town_art.finish(root,hall)
 _mural(root)
 # One batch per SKU, independent of how many identical packages are visible.
 for i in Catalog.departments().size():
  var anchor=f.floor.anchors[i]
  var rack=Node3D.new()
  root.add_child(rack)
  rack.position=g.at(anchor,0.)
  shelves.append(rack)
  for row in Catalog.departments()[i].items:
   var node=MultiMeshInstance3D.new()
   var batch=MultiMesh.new()
   batch.transform_format=MultiMesh.TRANSFORM_3D
   batch.mesh=_mesh(row.id)
   batch.instance_count=4
   var x=(row.slot%4-1.5)*1.5
   var height=.36+.66*(row.slot/4)
   for j in 4:
    var side=1. if j%2==0 else -1.
    var spin=0. if side>0 else PI
    var basis=Basis(Vector3.UP,spin+(.05 if j<2 else -.05)).scaled(Vector3.ONE*.87)
    batch.set_instance_transform(j,Transform3D(basis,Vector3(x+(-.306 if j<2 else .306),height,side*.46)))
   node.multimesh=batch
   node.material_override=g.town_art.room
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   displays[row.id]=node
   rack.add_child(node)
 trolley=g.model("shopping_cart",root,Vector3.ZERO,.92)
 g.town_art.finish(trolley,g.town_art.room)
 cargo=Node3D.new()
 trolley.add_child(cargo)
 # The service desk and the checkout have separate attendants.
 for i in [20,18,17,19]:
  var actor=g.person(i,root)
  g.town_art.dress(actor)
  var p=[Vector2(7.8,11.18),Vector2(12.9,-.16),Vector2(-4.3,-6.13),Vector2(-12.7,5.95)][people.size()]
  actor.node.position=g.at(p)
  actor.aim=PI
  actor.node.rotation.y=PI
  people.append(actor)
  pose.append(p)
 refresh(g,f)

func refresh(g,f):
 if not is_instance_valid(root):return
 for id in displays:
  var remaining=Catalog.available(g.s,id)-int(f.cart.get(id,0))
  displays[id].multimesh.visible_instance_count=0 if remaining<=0 else (2 if remaining<=4 else 4)
 for child in cargo.get_children():
  cargo.remove_child(child)
  child.queue_free()
 var n=0
 for id in f.cart:
  for j in mini(f.cart[id],2):
   if n>=8:return
   var part=MeshInstance3D.new()
   part.mesh=_mesh(id)
   part.material_override=g.town_art.room
   part.position=Vector3(.133 if n%2 else -.133,.43+.20*(n/6),.34-.245*((n%6)/2))
   part.scale=Vector3.ONE*.39
   part.rotation.y=.15*(n%3-1)
   cargo.add_child(part)
   n+=1

func move(g,f,dt):
 if not is_instance_valid(root) or not root.visible:return
 var limit=pow(f.zoom*1.17+6.,2.)
 for i in shelves.size():
  shelves[i].visible=g.pos.distance_squared_to(f.floor.anchors[i])<limit
 for i in people.size():
  var a=people[i]
  var p=pose[i]
  if i>0:p.x+=sin(g.time*.47+i*2.2)*1.25
  var current=g.two(a.node.position)
  var diff=g.pos-current
  p=current.move_toward(p,.82*dt)
  var motion=p-current
  if i==0 or motion.length_squared()<.000001 or diff.length_squared()<4.:
   a.aim=atan2(diff.x,diff.y) if diff.length_squared()<6. else PI
   motion=Vector2.ZERO
  else:a.node.position=g.at(p)
  g.animate(a,motion/maxf(.0001,dt),dt)
 var look=g.pos-g.two(g.clerk.node.position)
 g.clerk.aim=atan2(look.x,look.y) if look.length()<3. else PI
 trolley.visible=f.pushing
 if not f.pushing:return
 var heading=g.hero.node.rotation.y
 var nose=g.pos+Vector2(sin(heading),cos(heading))*.88
 # Pivot the trolley alongside the player near shelving.
 for offset in [0.,.72,-.72,1.4,-1.4,PI]:
  var candidate=g.pos+Vector2(sin(heading+offset),cos(heading+offset))*.88
  if not f.floor.blocked(candidate):
   nose=candidate
   heading+=offset
   break
 trolley.position=g.at(nose,.066)
 trolley.rotation.y=heading
 for i in [1,2]:g.hero.parts[i].rotation.x=-1.12

func release():
 hide_product()
 root=null
 trolley=null
 cargo=null
 displays.clear()
 shelves.clear()
 people.clear()
 pose.clear()
 meshes.clear()

# An isolated studio viewport renders only on opening a product or turning it.
func show_product(g,id):
 hide_product()
 preview=SubViewport.new()
 preview.size=Vector2i(360,360)
 preview.own_world_3d=true
 preview.transparent_bg=true
 preview.render_target_update_mode=SubViewport.UPDATE_ONCE
 preview.msaa_3d=Viewport.MSAA_2X
 g.add_child(preview)
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=.94
 camera.position=Vector3(0,.82,2.25)
 preview.add_child(camera)
 camera.look_at(Vector3.ZERO)
 camera.current=true
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_energy=.87
 env.ambient_light_color=Color.WHITE
 camera.environment=env
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-48,-31,0)
 light.light_energy=.74
 preview.add_child(light)
 turntable=Node3D.new()
 preview.add_child(turntable)
 var piece=MeshInstance3D.new()
 piece.mesh=_mesh(id)
 piece.material_override=g.town_art.room
 piece.position=-piece.mesh.get_aabb().get_center()
 turntable.add_child(piece)
 swivel=-.42
 turn(0.)

func turn(amount):
 if not is_instance_valid(turntable):return
 swivel+=amount
 turntable.rotation.y=swivel
 preview.render_target_update_mode=SubViewport.UPDATE_ONCE

func hide_product():
 if is_instance_valid(preview):preview.queue_free()
 preview=null
 turntable=null
