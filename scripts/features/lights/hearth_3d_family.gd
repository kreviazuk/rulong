extends RefCounted

# Borrow the existing individual rigs, including ankle IK and eye materials.
# None of these bodies are lent to the promenade or returned to a save.
const Plan=preload("res://scripts/features/lights/build_plan.gd")
const Motion=preload("res://scripts/features/coast_motion.gd")
const Wardrobe=preload("res://scripts/features/wardrobe.gd")
const Body=preload("res://scripts/features/lights/vitality_body.gd")
const PITCH=2.
var actors={}
var animation=Motion.new()
var cells=[]
var level=-1
var pet
var pet_kind=0
var pet_step=0.
var pet_path=[]
var pet_cell=-1
var pet_next=0
var little
var little_look=[]
var trail=[]
var marker

func layout(_room,all_cells,floor_id):
 cells=all_cells
 level=floor_id
 pet_cell=-1
 pet_path.clear()
 trail.clear()

func actor_at(camera,p):
 var key=""
 var best=INF
 for id in actors:
  var entry=actors[id]
  var f=camera.unproject_position(entry.feet)*.5
  var h=camera.unproject_position(entry.head)*.5
  var point=Geometry2D.get_closest_point_to_segment(p,f,h)
  var radius=maxf(14.,.448*entry.height*358./camera.size)
  var score=point.distance_to(p)/radius
  if score<1. and score<best:
   best=score
   key=id
 return key

func _new_actor(room,person,style):
 var age=int(person.age)
 var id=int(person.id)
 var asset="neighbor_"+str(id)
 if id==0:asset="alex"
 elif id==1:asset="mia"
 elif id==16:asset="ruby" if age<13 else "walker_b"
 var skin=ShaderMaterial.new()
 skin.shader=preload("res://assets/coast/actors.gdshader")
 skin.set_shader_parameter("role",7)
 skin.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 var variant=posmod(hash(person.key),71)
 skin.set_shader_parameter("variant",variant*.063)
 var actor=animation._spawn(room,load(Motion.ACTORS+"mini_"+asset+".glb"),asset,skin)
 actor.phase=float(variant)/71.
 var scale_value=1.054
 if id==16:
  scale_value=lerpf(.574,1.075,age/12.) if age<13 else lerpf(.91,1.024,clampf((age-13.)/6.,0.,1.))
  var dye=["8a4b38","372642","543738"][variant%3]
  skin.set_shader_parameter("alex_locks",Color(dye).srgb_to_linear())
 if id==0:
  var hair=int(style[1])
  var dye=Color(Wardrobe.Style.HAIR[int(style[2])]).lerp(Color("d4d4da"),clampf((age-59.)/21.,0.,1.)).srgb_to_linear()
  skin.set_shader_parameter("alex_locks",Vector4(dye.r,dye.g,dye.b,1. if style[2]!=0 or age>59 else 0.))
  skin.set_shader_parameter("alex_cut",hair)
  var palette=Wardrobe.Style.PALETTES[int(style[0])]
  skin.set_shader_parameter("dress_alex",style[0]!=0)
  for i in palette.size():
   var tint=Color(palette[i]).srgb_to_linear()
   skin.set_shader_parameter(["alex_coat","alex_sleeves","alex_shorts","alex_pack","alex_shoes"][i],Vector3(tint.r,tint.g,tint.b))
  var tailor=Wardrobe.new()
  if hair in [2,3]:tailor._wear(actor,"Hair",Wardrobe.Style._locks(hair,0),skin,1)
  var extra=int(style[3])
  if extra:tailor._wear(actor,"Accessory",Wardrobe.Style._accessory(extra),skin,0 if extra==3 else 1)
 return {"actor":actor,"skin":skin,"age":age,"id":id,"height":scale_value*(.8 if asset=="ruby" else 1.),
  "scale":scale_value,"yaw":PI,"last":Vector3.INF,"feet":Vector3.ZERO,"head":Vector3.ZERO,"shade":-1}

func _point(index):
 return Vector3((index%9-4)*PITCH,0,(index/9-2.5)*PITCH)

func _pose(actor,pose,moving,clock):
 var rig=actor.rig
 var wave=sin(clock*4.+actor.phase)
 rig.set_bone_pose_rotation(actor.bone[Motion.ROOT],Quaternion.IDENTITY)
 animation._pose(actor,moving,true,true,.105*sin(clock*1.47+actor.phase),.067+.048*wave)
 if pose in ["walk","idle","sleep"]:return
 var sit=pose=="sit"
 if sit:
  for leg in [Motion.L_LEG,Motion.R_LEG]:
   rig.set_bone_pose_rotation(actor.bone[leg],Quaternion(Vector3.RIGHT,1.449))
   rig.set_bone_pose_rotation(actor.bone[leg+1],Quaternion(Vector3.RIGHT,-1.407+.083*wave))
   rig.set_bone_pose_rotation(actor.bone[leg+2],Quaternion.IDENTITY)
 for arm in [Motion.L_ARM,Motion.R_ARM]:
  var side=1 if arm==Motion.L_ARM else -1
  var bend=.879
  var swing=.294
  var spread=-side*.105
  match pose:
   "listen":
    spread=-side*.19
    swing=.24
    bend=.51+.18*wave
   "talk":
    spread=-side*(.474+.471*wave)
    swing=.246
    bend=.762+.399*wave*side
   "work":
    swing=.791+.344*wave*side
    bend=.476+.411*cos(clock*4.)
   "wash","eat":
    swing=.489+.311*wave
    bend=1.14+.722*wave
   "play":
    spread=-side*(.948+.793*wave)
    swing=1.+.562*wave
    bend=.26
  rig.set_bone_pose_rotation(actor.bone[arm],Quaternion(Vector3.RIGHT,swing)*Quaternion(Vector3.BACK,spread))
  rig.set_bone_pose_rotation(actor.bone[arm+1],Quaternion(Vector3.RIGHT,bend))

func _move(entry,p,decor,hour,dt):
 var a=entry.actor
 if entry.shade!=hour:
  entry.skin.set_shader_parameter("hour",hour)
  entry.shade=hour
 var pos=Vector3((p.x-4.)*PITCH,.044,(p.y-2.5)*PITCH)
 var pace=0.
 var yaw=entry.yaw
 var target=int(p.target)
 var kind=0
 var dest=pos
 var facing=0.
 var scale_value=entry.scale
 var pitch=0.
 var pose=p.pose
 if target>=0 and target<54:
  kind=int(cells[level*54+target][1])
  dest=_point(target)
  facing=-int(decor.get("turns",{}).get(str(level*54+target),0))*PI*.5
 # Stagger the two bodies slightly when the floor grid would put
 # one head behind another. Both turn toward their actual partner.
 var offset=Vector3.ZERO
 if p.get("paired",false):
  var delta=dest-pos
  if absf(delta.z)>1.:offset.x=.55*signf(delta.z)
  else:offset.x=.2*signf(delta.x)
  if pose=="talk" and p.listener:pose="listen"
 entry.offset=entry.get("offset",Vector3.ZERO).lerp(offset,1.-exp(-dt*9.))
 pos+=entry.offset
 dest-=entry.offset
 if pose=="walk" and entry.last.is_finite():
  var diff=entry.last-pos
  if diff.length_squared()>.00001:
   yaw=atan2(diff.x,diff.z)
   a.phase=fposmod(a.phase+minf(dt*2.81,diff.length()/(a.stride*scale_value)),1.)
  pace=1.
 elif not pose in ["idle","walk"] and pos.distance_squared_to(dest)>.1:
  yaw=atan2(pos.x-dest.x,pos.z-dest.z)
 entry.last=pos
 entry.yaw=lerp_angle(entry.yaw,yaw,1.-exp(-dt*15.))
 yaw=entry.yaw
 var clock=animation.clock+(0. if p.get("paired",false) and pose=="play" else a.phase)
 if pose=="sleep" and kind in [1,21,29]:
  yaw=facing+PI
  pitch=PI*.5
  pos=dest+Vector3(0,.686+.079*entry.height,.759*entry.height).rotated(Vector3.UP,facing)
 elif pose=="sit":
  var height=.121
  if kind in [1,2,5,21,29]:
   yaw=facing+PI
   pos=dest+Vector3(0,0,.198).rotated(Vector3.UP,facing)
   height=.524 if kind==2 else (.673 if kind==5 else .453)
  elif kind in [7,12,14,28,32]:
   pos=pos.lerp(dest,.423)
  var hip=a.rig.get_bone_rest(a.bone[Motion.L_LEG]).origin.y
  pos.y=height+.08*entry.height-hip*scale_value
 elif pose=="wash" and kind==4:
  yaw=facing+PI
  pos=dest+Vector3.UP*.195
 elif pose=="play" and kind==10:
  pos=dest+Vector3.UP*.205
  yaw=facing
  a.phase=fposmod(a.phase+dt*1.91,1.)
  pace=.924
 elif pose=="play" and kind==20:
  pos=dest-Vector3.UP*.229+Vector3.UP*.07*sin(clock*3.)
 elif pose in ["work","wash","eat"]:
  pos=pos.lerp(dest,.364)
 elif pose=="play":
  pos.y+=.151*maxf(0.,sin(clock*4.))
 _pose(a,pose,pace,clock)
 var basis=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
 a.body.transform=Transform3D(basis.scaled(Vector3.ONE*scale_value),pos)
 entry.feet=pos+basis.y*entry.height*(.42 if pose=="sit" else .126)
 entry.head=pos+basis.y*entry.height*1.28

# Trail the adult along its actual path. Rebuild on floor or appearance
# changes instead of cutting through furniture to catch up.
func _little(room,info,dt):
 var look=[] if info.get("kind")!=pet_kind or not pet else [pet_kind,info.coat]
 if little_look!=look:
  if little:little.free()
  little=null
  trail.clear()
  little_look=look
  if not look.is_empty():
   little=MeshInstance3D.new()
   little.mesh=room.pet(pet_kind,info.coat)
   room.add_child(little)
 if not little:return
 little.scale=Vector3.ONE*(.56+info.stage*.10)
 var spot=Vector3(pet.position.x,0.,pet.position.z)
 if trail.is_empty():
  little.position=spot+Vector3(.59,0.,.42)
  trail.append(spot)
 if trail.back().distance_to(spot)>.19:trail.append(spot)
 var foot=Vector3(little.position.x,0.,little.position.z)
 if foot.distance_to(spot)<.91 and trail.size()<8:
  little.position.y=.015*absf(sin(animation.clock*3.))
  little.rotation.y=lerp_angle(little.rotation.y,sin(animation.clock*1.67)*.34,minf(1.,dt*3.))
  return
 var goal=trail[0]
 var delta=goal-foot
 little.rotation.y=lerp_angle(little.rotation.y,atan2(delta.x,delta.z),minf(1.,dt*12.))
 little.position=foot.move_toward(goal,dt*(1.91+info.trait*.15))
 if little.position.is_equal_approx(goal) and trail.size()>1:trail.pop_front()
 little.position.y=absf(sin(animation.clock*13.))*.065

func _pet(room,kind,dt):
 if pet_kind!=kind:
  if pet:pet.free()
  pet=null
  pet_kind=kind
  pet_cell=-1
  if kind:
   pet=MeshInstance3D.new()
   pet.mesh=room.pet(kind)
   room.add_child(pet)
 if not pet:return
 if pet_cell<0:
  pet_path.clear()
  pet_cell=Plan.ENTRY
  pet.position=_point(pet_cell)
  pet_step=1.
 pet_step-=dt
 if pet_path.is_empty() and pet_step<0.:
  for j in 54:
   pet_next=(pet_next+13)%54
   if cells[54*level+pet_next][1]!=0 or pet_next==pet_cell:continue
   pet_path=Plan.route(cells,level,pet_cell,pet_next)
   if pet_path.size()>1:
    pet_path.pop_front()
    break
  pet_step=1.77
 if pet_path.is_empty():
  pet.rotation.y=lerp_angle(pet.rotation.y,sin(animation.clock*1.085)*.25,dt*3.)
  return
 var q=_point(pet_path[0])
 var spot=Vector3(pet.position.x,0,pet.position.z)
 var distance=q-spot
 pet.rotation.y=lerp_angle(pet.rotation.y,atan2(distance.x,distance.z),minf(1.,dt*12.))
 pet.position=spot.move_toward(q,dt*1.5)
 if q.is_equal_approx(pet.position):
  pet_cell=pet_path.pop_front()
  pet_step=2.46
 else:pet.position.y=absf(sin(animation.clock*9.))*.063

func _mark(room,pos):
 if marker==null:
  marker=MeshInstance3D.new()
  var halo=TorusMesh.new()
  halo.inner_radius=.475
  halo.outer_radius=.584
  halo.rings=32
  halo.ring_segments=8
  var paint=StandardMaterial3D.new()
  paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  paint.albedo_color=Color("ffdf73")
  halo.material=paint
  marker.mesh=halo
  marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  room.add_child(marker)
 marker.visible=pos.is_finite()
 if marker.visible:
  marker.position=Vector3(pos.x,maxf(pos.y,.085),pos.z)
  marker.scale=Vector3.ONE*(1.+.056*sin(animation.clock*4.))

func update(room,people,decor,hour,dt):
 animation.clock+=dt
 var active=Vector3.INF
 var pair_center=Vector3.ZERO
 var pair_count=0
 var in_pair=false
 var keep=[]
 for p in people:
  keep.append(p.key)
  var entry=actors.get(p.key)
  if entry and (entry.id!=p.id or entry.age!=p.age):
   entry.actor.body.free()
   entry=null
  if not entry:
   entry=_new_actor(room,p,decor.get("style",Wardrobe.DEFAULT))
   actors[p.key]=entry
  if p.id==0:Body.fit(entry.actor,decor.get("body",{}))
  _move(entry,p,decor,hour,dt)
  if p.active:active=(entry.head+entry.feet)*.5
  if p.get("paired",false):
   pair_count+=1
   pair_center+=(entry.head+entry.feet)*.5
   if p.active:in_pair=true
 for key in actors.keys():
  if key not in keep:
   actors[key].actor.body.free()
   actors.erase(key)
 _mark(room,Vector3(active.x,.085,active.z))
 _pet(room,int(decor.get("pet",0)),dt)
 _little(room,decor.get("young",{}),dt)
 if in_pair and pair_count==2:return pair_center*.5
 return active if active.is_finite() else Vector3.ZERO
