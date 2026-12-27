extends RefCounted

# One opaque, shared bead mesh: no sorting collisions against the glossy
# coat. Anchors are in the moving bone frames, never in screen space.
const Pelt=preload("res://scripts/features/bay32/pets/art/pelt.gd")
const MUD=[Color("995339"),Color("bc7544"),Color("82432c")]
const LATHER=[Color("e4faff"),Color("f8ffff"),Color("b9eafb")]
const AQUA=Color("4cbde9")
const PEARL=Color("ffffff")

var beads:MultiMesh
var count:=0
var lite:=false
var clock:=0.
var burst:=Vector3.ZERO

func mount(studio):
 lite=studio.quality==0
 var sphere:=SphereMesh.new()
 sphere.radius=1.
 sphere.height=2.
 sphere.radial_segments=8 if lite else 12
 sphere.rings=4 if lite else 6
 var finish:=StandardMaterial3D.new()
 finish.vertex_color_use_as_albedo=true
 finish.vertex_color_is_srgb=true
 finish.roughness=.29
 finish.metallic_specular=.38
 sphere.material=finish
 beads=MultiMesh.new()
 beads.transform_format=MultiMesh.TRANSFORM_3D
 beads.use_colors=true
 beads.mesh=sphere
 beads.instance_count=192 if lite else 320
 beads.visible_instance_count=0
 var batch:=MultiMeshInstance3D.new()
 batch.name="LatherAndSpray"
 batch.multimesh=beads
 batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 studio.root.add_child(batch)

func _bead(at:Vector3,r:Vector3,color:Color,orientation:=Basis.IDENTITY):
 if count>=beads.instance_count:return
 beads.set_instance_transform(count,Transform3D(orientation*Basis.from_scale(r),at))
 beads.set_instance_color(count,color)
 count+=1

func _drop(at:Vector3,r:float,axis:Vector3):
 _bead(at,Vector3(r,r*1.47,r),AQUA,Basis(Quaternion(Vector3.UP,axis)))
 _bead(at+Vector3(-.36,.44,.78)*r,Vector3.ONE*r*.29,PEARL)

func _patch(zone:Dictionary,at:Vector3,normal:Vector3,r:float,i:int):
 var n:=normal.normalized()
 var size:float=r*(1.+.21*sin(i*24.31))
 if zone.dirt>0.:
  var radius:float=size*.91*sqrt(zone.dirt)
  var tilt:=Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,2.37*i)
  _bead(at,Vector3(radius*1.36,radius*.31,radius*.77),MUD[i%3],tilt)
  var fleck:=at+tilt*Vector3(.76,.04,.61)*radius
  _bead(fleck,Vector3(.55,.23,.46)*radius,MUD[i%3],tilt)
 if zone.foam>0.:
  var swell:float=1.+.068*sin(clock*5.+i*3.7)
  var radius:float=size*1.62*sqrt(zone.foam)*swell
  var center:=at+n*(radius*.34)
  _bead(center,Vector3.ONE*radius,LATHER[i%3])
  if not lite or i%2==0:
   var drift:=Vector3(cos(i*4.1),.84,sin(i*4.1))*radius
   _bead(center+drift,Vector3.ONE*radius*.53,LATHER[(i+1)%3])
  if i%3==0:
   _bead(center+Vector3(-.46,.66,.54)*radius,Vector3.ONE*radius*.22,PEARL)
 elif zone.wet>0. and i%2==0:
  _drop(at+n*.004,size*.39*sqrt(zone.wet),Vector3.UP)

func _body(model,areas:Dictionary):
 var frame:Transform3D=model.rig.global_transform*model.body
 # The spine strip and both flanks have separate coverage even when the pet
 # turns away. Follow the loft at the shoulders and over the rounded rump.
 for side in [-1.,1.]:
  for i in (5 if lite else 8):
   var z:float=-.19+i*(.062 if lite else .041)
   var angle:float=side*(.24+.21*sin(2.8*i))
   var dir:=Vector3(sin(angle),cos(angle),0)
   var offset:=Vector3(0,.006,z)
   _patch(areas.back,frame*(offset+dir*.163),frame.basis*dir,.027,i)
   angle=side*(1.48+.31*sin(4.1*i+side))
   dir=Vector3(sin(angle),cos(angle),0)
   _patch(areas.side,frame*(offset+dir*.162),frame.basis*dir,.026,i+1)

func _limbs(model,areas:Dictionary):
 var rig:Skeleton3D=model.rig
 var frame:=rig.global_transform
 for i in 4:
  var foot:=frame*rig.get_bone_pose(Pelt.LEGS+i*3+2)
  var side:float=1. if i%2 else -1.
  for k in (3 if lite else 5):
   var a:=.37+k*.62
   var d:=Vector3(side*sin(a),.37,cos(a))
   var spot:=Vector3(0,.018+k*.006,.011)+d*.051
   _patch(areas.paws,foot*spot,foot.basis*d,.022,k+i)
 for j in range(2,8):
  var tip:=frame*rig.get_bone_pose(Pelt.TAIL+j)
  var w:float=.042 if model.cat else [.076,.075,.064,.053,.045,.035][j-2]
  for side in [-1.,1.]:
   var n:=Vector3(side,0,.45*sin(j*2.)).normalized()
   _patch(areas.tail,tip*(n*(w-.004)),tip.basis*n,.021,j)

func _shake(left:float):
 # Offset takeoff times so there are still falling drops on the last
 # ear flick. A single ballistic arc per drop, no node or timer per splash.
 for i in (28 if lite else 52):
  var dt:=.85-left-fmod(i*.183,.39)
  if dt<=0.:continue
  var a:=i*2.39996
  var radial:=Vector3(cos(a),0,sin(a))
  var v:=radial*(.7+absf(sin(i*6.1))*.96)+Vector3.UP*(.42+1.62*absf(cos(i*4.7)))
  var p:=burst+radial*.145+v*dt+Vector3.DOWN*(4.9*dt*dt)
  if p.y<.021:continue
  var r:=.012*(.9+.33*cos(i*3.74))*smoothstep(0.,.09,left)
  _drop(p,r,(v+Vector3.DOWN*9.8*dt).normalized())

func pose(studio,state:Dictionary):
 count=0
 clock=studio.model.t
 if state.phase in ["welcome","inspect","wash","dry"]:
  _body(studio.model,state.zones)
  _limbs(studio.model,state.zones)
 if state.shake>0.:
  if burst==Vector3.ZERO:burst=studio.joints.back
  _shake(state.shake)
 else:burst=Vector3.ZERO
 beads.visible_instance_count=count

func release():
 beads=null
 burst=Vector3.ZERO
