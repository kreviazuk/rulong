extends RefCounted

# Use the actual venue, Alex and Ruby. The three models on the near plane are
# display copies, so handing one over can never spend a player's inventory.
const NAMES={
 "prop_flowers":["flowers","Flowers"],"prop_pencil":["pencil","Pencil"],"prop_wrench":["wrench","Wrench"],
 "prop_umbrella":["umbrella","Umbrella"],"prop_camera":["camera","Camera"],"prop_bag":["suitcase","Suitcase"],
 "prop_teddy":["teddy bear","Teddy bear"],"prop_book":["book","Book"],"prop_parcel":["parcel","Parcel"],
 "prop_cake":["cupcake","Cupcake"],"food_water":["water","Water"],"food_juice":["juice","Juice"],
 "food_bread":["bread","Bread"],"food_apple":["apple","Apple"],"food_carrot":["carrot","Carrot"]
}
var root
var ruby
var rail
var props=[]
var order=[]
var held
var home
var aim
var origin
var handoff=0.
var wrong=-1
var until=0.

func open(g,items,resume):
 home=g.hero.node.position
 aim=g.hero.aim
 if g.kid!=null:g.kid.node.visible=false
 root=Node3D.new()
 g.inside.add_child(root)
 ruby=g.person(16,root)
 g.style_ruby(ruby)
 ruby.node.scale*=.84/.79
 ruby.aim=-.78
 ruby.node.rotation.y=ruby.aim
 ruby.node.position=Vector3(.77,.07,1.69)
 g.hero.node.position=Vector3(-.79,.065,1.60)
 g.hero.aim=.84
 g.hero.node.rotation.y=g.hero.aim
 g.visit_camera=true
 g.camera_move(1.,true)
 rail=Node3D.new()
 g.cam.add_child(rail)
 order=items.duplicate()
 order.shuffle()
 wrong=-1
 until=0.
 for key in order:
  var model=g.model(key,rail)
  var mesh=model.find_children("*","MeshInstance3D",true,false)[0]
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var bounds=mesh.get_aabb()
  var scale_factor=1./maxf(bounds.size.x,maxf(bounds.size.z,bounds.size.y))
  var anchor=Node3D.new()
  rail.add_child(anchor)
  model.reparent(anchor,false)
  model.scale=Vector3.ONE*scale_factor
  model.position=-bounds.get_center()*scale_factor
  var plate=MeshInstance3D.new()
  var disk=CylinderMesh.new()
  disk.radial_segments=36
  disk.top_radius=.69
  disk.bottom_radius=.65
  disk.height=.09
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color("fff0cb")
  mat.emission_enabled=true
  mat.emission=Color("695a42")
  disk.material=mat
  plate.mesh=disk
  plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  plate.position=Vector3(0,-bounds.size.y*scale_factor*.5-.045,0)
  anchor.add_child(plate)
  props.append(anchor)
 tick(g,0.)
 if resume:take(g,order.find(items[0]),true)

func center(g,n):
 return Vector2(g.view.x*.5+(n-1)*175,g.view.y-95)
func tick(g,dt):
 if not is_instance_valid(root):return
 g.animate(ruby,Vector2.ZERO,dt)
 if is_instance_valid(held):
  handoff=minf(1.,handoff+dt*1.72)
  var u=smoothstep(0.,1.,handoff)
  var hand_height=(ruby.parts[1].position.y-.12)*ruby.node.scale.y
  held.position=origin.lerp(ruby.node.position+Vector3(-.18,hand_height,.34),u)+Vector3.UP*.42*sin(u*PI)
  held.scale=Vector3.ONE*lerpf(.36,.67,u)
  held.rotation.y=lerpf(.38,-.35,u)
  ruby.parts[1].rotation.x=-.94*u
  ruby.parts[2].rotation.x=-.94*u
  ruby.rig.position.y=.081*sin(PI*u)
  g.hero.parts[2].rotation.x=-sin(u*PI)*1.06
  return
 var distance=3.5
 var unit=2.*tan(deg_to_rad(g.cam.fov)*.5)*distance/g.view.y
 for i in props.size():
  var p=center(g,i)
  var point=Vector3((p.x-g.view.x*.5)*unit,(g.view.y*.5-p.y)*unit,-distance)
  var move=sin(g.time*2.3+2*i)
  if i==wrong and g.time<until:point.x+=unit*7*sin((until-g.time)*32.)
  props[i].position=point+Vector3.UP*unit*move*2.2
  props[i].scale=Vector3.ONE*unit*78.
  props[i].rotation=Vector3(.22,.18+move*.26,0)
func take(g,i,resume=false):
 origin=props[i].global_position
 held=props[i]
 held.get_child(1).visible=false
 held.reparent(root)
 rail.visible=false
 handoff=1. if resume else 0.
 tick(g,0.)
func dispose(g):
 if not is_instance_valid(root):return
 g.visit_camera=false
 g.hero.node.position=home
 g.hero.aim=aim
 g.hero.node.rotation.y=aim
 g.hero.parts[2].rotation.x=0.
 if g.kid!=null:g.kid.node.visible=true
 for node in [rail,root]:
  node.visible=false
  node.queue_free()
 props.clear()
 root=null
 held=null
 rail=null
 ruby=null
 g.camera_move(1.,true)
