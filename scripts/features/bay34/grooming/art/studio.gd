extends RefCounted

const Guest=preload("guest.gd")
const Spray=preload("spray.gd")
const Tools=preload("tools.gd")
const Contact=preload("contact.gd")
const Atelier=preload("atelier.gd")
const JOINT=preload("res://scripts/features/bay32/pets/art/pelt.gd")
const AREAS=["tail","back","side","paws"]
var spray:=Spray.new()
var kit:=Tools.new()
var shadow:Contact
var other_foot:=Vector3.ZERO
var vp:SubViewport
var root:Node3D
var seat:Node3D
var camera:Camera3D
var model:Guest
var image:Guest
var mirror:MeshInstance3D
var profile:Dictionary
var quality:int
var view:Vector2
var joints:Dictionary={}
var centers:Dictionary={}
var flow:Dictionary={}
var span:=0.
var facing:=0.
var review:=false

func mount(target:SubViewport,p:Dictionary,q:int):
 release()
 vp=target
 profile=p
 quality=q
 root=Node3D.new()
 root.name="GroomingSpa"
 vp.add_child(root)
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("fff0c4")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ffe7dc")
 env.ambient_light_energy=.54 if q==0 else .47
 camera=Camera3D.new()
 camera.environment=env
 root.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.near=.05
 camera.far=9.
 camera.current=true
 _sun(Vector3(-.67,.95,.63),"ffedd2",.62 if q==0 else .508,q>0)
 _sun(Vector3(.4,.46,-.8),"fff1cc",.29 if q==0 else .244,false)
 Atelier.new(q).build(root)
 seat=Node3D.new()
 root.add_child(seat)
 model=Guest.new()
 model.bring_in(seat,p,q)
 shadow=Contact.new()
 model.rig.add_child(shadow)
 spray.mount(self)
 kit.mount(self)

func _sun(position:Vector3,tint:String,power:float,shadow:bool):
 var light:=DirectionalLight3D.new()
 root.add_child(light)
 light.light_color=Color(tint)
 light.light_energy=power
 light.light_specular=.38
 light.position=position
 light.look_at(Vector3.ZERO)
 light.shadow_enabled=shadow
 light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 light.directional_shadow_max_distance=4.7
 light.shadow_bias=.04
 light.shadow_normal_bias=1.0
 light.shadow_opacity=.57

func _portrait():
 if not is_instance_valid(mirror):
  mirror=Atelier.new(quality).looking_glass(root)
  mirror.mesh.surface_get_material(0).disable_receive_shadows=true
  image=Guest.new()
  var copy:=Node3D.new()
  mirror.add_child(copy)
  copy.position=Vector3(0,-.195,.249)
  copy.scale=Vector3(-.485,.485,.485)
  image.bring_in(copy,profile,quality,true,model)
 mirror.visible=true
 mirror.rotation.x=-.28
 mirror.position=Vector3(-.451,.397,-.102)
 image.rig.rotation.y=facing-.06
 image.pose_in_mirror(model)

func pose(dt:float,s:Dictionary,logical_view:Vector2):
 if not is_instance_valid(root) or logical_view.y<=0.:return
 view=logical_view
 review=s.phase=="review"
 var care:bool=s.phase in ["wash","dry","brush","inspect"]
 facing=s.get("yaw",0.)+(1.32 if care else .85)
 seat.rotation.y=facing
 seat.position=Vector3(.307 if review else -.034*sin(facing),0,.145 if review else 0.)
 model.pamper(dt,s,facing)
 shadow.follow(model)
 if review:_portrait()
 elif is_instance_valid(mirror):mirror.visible=false
 var ratio:=view.x/view.y
 var size:=maxf(1.345 if profile.species=="cat" else 1.264,1.96/ratio)
 if review:size=maxf(size,2.21/ratio)
 camera.size=size
 var center:=Vector3(0,.334 if profile.species=="cat" else .302,0)
 var rise:=.292 if care else .236
 camera.position=center+Vector3(0,rise,1.)*3.
 camera.look_at(center)
 span=view.y/size
 _project()
 spray.pose(self,s)
 kit.pose(self,s)

func _joint(index:int)->Vector3:
 return model.rig.to_global(model.rig.get_bone_pose(index).origin)

func _screen(at:Vector3)->Vector2:
 return camera.unproject_position(at)*view/Vector2(vp.size)

func _project():
 var near:float=-1. if sin(facing)>=0. else 1.
 var body:=model.body
 var tail:=model.tail_points
 var local:=model.rig.global_transform
 var foot_index:=JOINT.LEGS+(0 if near<0 else 3)+2
 var foot:=_joint(foot_index)
 other_foot=_joint(foot_index+6)+local.basis*Vector3(.044*near,.033,.01)
 joints={
  "back":local*(body*Vector3(.034*near,.156,-.099)),
  "side":local*(body*Vector3(.171*near,.002,-.015)),
  "paws":foot+local.basis*Vector3(.044*near,.033,.01),
  "tail":local*tail[5]
 }
 var spine:=local.basis*Vector3.FORWARD
 var along:=local.basis*(tail[7]-tail[3])
 for key in AREAS:
  var p:Vector3=joints[key]
  centers[key]=_screen(p)
  var v:=spine
  if key=="paws":v=Vector3.DOWN
  if key=="tail":v=along
  flow[key]=(_screen(p+v)-centers[key]).normalized()

func point(zone:String)->Vector2:
 return centers.get(zone,Vector2.INF)

func grain(zone:String)->Vector2:
 return flow.get(zone,Vector2.ZERO)

# Both front and hind paws accept a pass. Keep the guide on the nearer
# forepaw and use the actual contacted foot for positioning the tool.
func anchor(zone:String,p:Vector2)->Vector3:
 if zone=="paws" and p.distance_squared_to(_screen(other_foot))<p.distance_squared_to(point(zone)):
  return other_foot
 return joints[zone]

func pick(p:Vector2)->String:
 if not p.is_finite() or not is_instance_valid(root) or span<=0.:return ""
 var best:=1.
 var key:=""
 for area in AREAS:
  var r:=Vector2(.196,.109)
  match area:
   "tail":r=Vector2(.111,.206)
   "back":r=Vector2(.207,.118)
   "paws":r=Vector2(.179,.125)
  var score:=((p-point(area))/(r*span)).length()
  if area=="paws":score=minf(score,((p-_screen(other_foot))/(r*span)).length())
  if score<best:
   best=score
   key=area
 return key

func release():
 spray.release()
 kit.release()
 if model:model.release()
 if image:image.release()
 if is_instance_valid(root):root.free()
 model=null
 image=null
 root=null
 vp=null
 mirror=null
 camera=null
 seat=null
 centers.clear()
 joints.clear()
 flow.clear()
