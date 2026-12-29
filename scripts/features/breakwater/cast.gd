extends RefCounted

# Use the same face, neck pivot and portrait light as the shopkeepers and
# Dawn witnesses. One speaker, three surfaces: body, head, gesturing forearm.
const Painter=preload("res://scripts/features/decor_room.gd")
const Rig=preload("res://scripts/features/handover_staff.gd")
const NAMES=["Rook","Vera","Holt"]
const FACES=[2,1,0]
const COAT=["b63d26","105353","20243c"]
const TRIM=["702126","063337","403c56"]
const LAPEL=["e76735","278275","524d68"]
const INK="231c31"
const GOLD="ffbe46"
const LIGHT="fff3bb"
const ELBOW=Vector3(-.327,.733,.06)
static var meshes={}
var actor:MeshInstance3D
var head:Node3D
var arm:Node3D
var portrait:ShaderMaterial
var current=-1
var elapsed=0.
var close=false

func release():
 if is_instance_valid(actor):
  actor.visible=false
  actor.queue_free()
 actor=null
 head=null
 arm=null
 current=-1
 close=false

func anchor()->Vector3:
 if not is_instance_valid(actor) or not actor.visible:return Vector3.ZERO
 return actor.global_position+Vector3.UP*2.03

func sync(f,index:int,at:Vector2,dt:float,talking:bool):
 if not is_instance_valid(f.stage) or index<0 or index>=NAMES.size():
  if current!=-1:release()
  return
 if is_instance_valid(actor) and (current!=index or actor.get_parent()!=f.stage):release()
 var delta=f.point-at
 if not talking and delta.length_squared()>[18.*18.,25.*25.,32.*32.][f.stage.quality]:
  if is_instance_valid(actor):actor.visible=false
  return
 if not is_instance_valid(actor):_spawn(f.stage,index)
 var snap=not actor.visible or talking or dt<=0. or f.reduced_motion
 actor.visible=true
 actor.position=Vector3(at.x,f.stage.ground_height(at),at.y)
 if delta.length_squared()<.0001:
  var eye=f.stage.cam.position
  delta=Vector2(eye.x-at.x,eye.z-at.y)
 var facing=atan2(delta.x,delta.y)
 actor.rotation.y=facing if snap else lerp_angle(actor.rotation.y,facing,1.-exp(-7.*dt))
 if talking!=close:
  close=talking
  if not portrait:
   portrait=ShaderMaterial.new()
   portrait.shader=Shader.new()
   portrait.shader.code=Rig.PORTRAIT
  for part in [actor,head.get_child(0),arm.get_child(0)]:
   part.material_override=portrait if close else null
 if not f.reduced_motion:elapsed+=dt
 var t=elapsed
 var beat=sin(t*2.7+index)
 var glance=sin(t*1.45)*(.04 if talking else .115)
 head.rotation=Vector3(.035*beat+(.041 if index==0 else -.024),glance,[.07,-.067,0.][index])
 # The hand and its prop move as a unit. Holt keeps the other hand on his cane.
 var emphasis=pow(maxf(0.,sin(t*2.15)),4.) if talking else 0.
 arm.rotation.x=[-.07,-.035,.03][index]*beat-[.45,.29,.52][index]*emphasis
 if talking:
  portrait.set_shader_parameter("blink",1.-smoothstep(.022,.107,absf(fposmod(t+.73*index,4.3)-2.66)))

func _spawn(stage,index):
 current=index
 elapsed=0.
 close=false
 if not meshes.has(index):
  var p=Painter.new()
  p._primitives()
  Rig._roundness(p,12)
  _coat(p,index)
  var body=p._mesh()
  _hand(p,index)
  var hand=p._mesh()
  Rig._face(p,FACES[index])
  _hair(p,index)
  meshes[index]=[body,hand,p._mesh()]
  p.camera.free()
  p.free()
 var parts=meshes[index]
 actor=MeshInstance3D.new()
 actor.name=NAMES[index]
 actor.mesh=parts[0]
 actor.visible=false
 stage.add_child(actor)
 head=_hinge("Head",parts[2],Vector3.UP*Rig.NECK)
 arm=_hinge("Forearm",parts[1],ELBOW)
 if stage.quality==0:
  for part in [actor,head.get_child(0),arm.get_child(0)]:
   part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _hinge(label,mesh,pivot):
 var joint=Node3D.new()
 joint.name=label
 joint.position=pivot
 actor.add_child(joint)
 var part=MeshInstance3D.new()
 part.mesh=mesh
 part.position=-pivot
 joint.add_child(part)
 return joint

# Matching navy enamel pins on the lapels and the seal on Vera's envelope.
static func _pin(p,at,angles):
 var first=p.vertices.size()
 p.tube(0,0,0,.057,.018,GOLD,0,90)
 p.tube(0,0,.011,.05,.008,"1b2639",0,90)
 for x in [-.013,.013]:
  p.b(x,.002,.017,.016,.069,.006,GOLD,-31)
  p.b(x+.008,.016,.021,.016,.013,.003,LIGHT,-31)
 Rig._pose(p,first,at,angles)

static func _coat(p,id):
 var coat=COAT[id]
 var trim=TRIM[id]
 var skin=Rig.SKIN[FACES[id]]
 var trousers=["343148","352239","2b2c41"][id]
 var hem=[.535,.478,.338][id]
 p.tube(0,1.089,0,.102,.156,skin)
 p.oval(0,.529,0,.215,.109,.16,trousers)
 p.oval(0,.827,0,.252,.281,.187,coat)
 p.stamp(3,Vector3(0,(hem+.947)*.5,0),Vector3(.282,.947-hem,.208),coat,Vector3.ZERO)
 p.stamp(1,Vector3(0,hem,0),Vector3(.284,.047,.211),trim,Vector3.ZERO)
 p.oval(0,.919,.159,.107,.152,.043,[INK,"ffefcb","762b3b"][id])
 for side in [-1.,1.]:
  var x=.121*side
  p.tube(x,.338,0,.099,.451,trousers,side*4.)
  p.tube(x*1.07,.181,0,.105,.064,INK)
  p.oval(x*1.11,.049,.049,.113,.049,.181,"15172a",0,side*11)
  p.oval(x*1.11,.091,.044,.112,.073,.173,trim,0,side*11)
  for j in 2:p.oval(x*1.11,.147+.007*j,.126-.037*j,.046,.01,.01,GOLD if j==0 else INK)
  p.oval(side*.109,.955,.154,.056,.151,.039,LAPEL[id],-side*27,side*19)
  p.oval(side*.173,.987,.09,.069,.128,.076,trim,side*26,side*15)
  var shoulder=Vector3(.218*side,.962,0)
  var elbow=Vector3(-ELBOW.x*side,ELBOW.y,ELBOW.z)
  p.oval(shoulder.x,shoulder.y,0,.111,.107,.108,coat)
  Rig._join(p,shoulder,elbow,.099,coat)
  p.oval(elbow.x,elbow.y,elbow.z,.099,.096,.096,coat)
  # Brass cuff stripes catch light when viewed from the side.
  for j in 2:
   var k=.39+.124*j
   Rig._join(p,shoulder.lerp(elbow,k),shoulder.lerp(elbow,k+.057),.102,GOLD)
  if side>0:
   var hand=[Vector3(.185,.637,.229),Vector3(.281,.512,.11),Vector3(.33,.762,.319)][id]
   _sleeve(p,elbow,hand,id,side)
   if id==2:
    p.tube(hand.x,.368,hand.z,.026,.732,"392132")
    p.tube(hand.x,.065,hand.z,.03,.107,GOLD)
    p.tube(hand.x,.626,hand.z,.032,.076,GOLD)
    p.oval(hand.x,.743,hand.z,.047,.045,.154,"bf712b")
    p.oval(hand.x,.765,.428,.054,.065,.063,GOLD)
    p.oval(hand.x,.787,.478,.023,.025,.014,LIGHT)
 for j in 3:p.oval(.006,.57+j*.088,.211-.012*j,.017,.017,.012,GOLD)
 _pin(p,Vector3(.145,.901,.183),Vector3(-.048,.37,0))
 if id==0:
  # A loop of cord carries Rook's chrome whistle over his bomber jacket.
  for side in [-1.,1.]:
   Rig._join(p,Vector3(.073*side,1.045,.167),Vector3(0,.853,.224),.009,INK)
  p.b(0,.812,.221,.054,.095,.043,"bacfde")
  p.b(0,.819,.245,.031,.024,.007,INK)
  p.tube(0,.757,.232,.051,.082,"91a7bd",90)
  p.oval(0,.76,.267,.043,.025,.019,"eaffff")
 if id==2:
  for j in 3:p.oval(-.091,.514+j*.113,.212-.01*j,.018,.018,.009,GOLD)

static func _sleeve(p,elbow,palm,id,side):
 var skin=Rig.SKIN[FACES[id]]
 Rig._join(p,elbow,palm,.078,COAT[id])
 Rig._join(p,elbow.lerp(palm,.53),elbow.lerp(palm,.77),.084,TRIM[id])
 Rig._join(p,elbow.lerp(palm,.69),elbow.lerp(palm,.74),.085,GOLD)
 p.oval(palm.x,palm.y,palm.z,.081,.081,.077,skin)
 p.oval(palm.x-side*.052,palm.y+.04,palm.z+.035,.039,.043,.044,skin)

static func _hand(p,id):
 var palm=[Vector3(-.272,.843,.307),Vector3(-.231,.691,.33),Vector3(-.305,.623,.302)][id]
 _sleeve(p,ELBOW,palm,id,-1.)
 if id==0:
  # Raised palm, with a ring and a leather watch.
  for j in 3:p.oval(-.313+j*.04,.899+.015*(j%2),.314,.027,.071,.043,Rig.SKIN[2])
  p.tube(-.313,.906,.314,.041,.027,GOLD)
  p.oval(-.374,.793,.207,.032,.055,.052,INK)
  p.oval(-.391,.795,.21,.021,.044,.041,"c6e7ee")
 if id==1:
  var start=p.vertices.size()
  p.b(0,0,0,.398,.229,.022,"c4925d")
  p.b(0,.004,.009,.39,.22,.012,"fff0ca")
  Rig._panel(p,Vector3(-.196,.115,.017),Vector3(.196,.115,.017),Vector3(0,-.024,.018),"e4bf80")
  _pin(p,Vector3(0,-.013,.026),Vector3.ZERO)
  p.oval(-.145,-.054,.024,.039,.054,.029,Rig.SKIN[1],-17)
  Rig._pose(p,start,Vector3(-.084,.745,.387),Vector3(-.21,.09,.096))

static func _hair(p,id):
 Rig._roundness(p,16)
 var locks=[["281f34","413047","65404a"],["231c32","3a2948","563855"],["3d3c54","777384","b7b3bd"]][id]
 p.oval(0,1.478,-.09,.369,.352,.322,locks[0])
 for side in [-1.,1.]:
  # Angled brows and a narrow asymmetry in the part.
  p.oval(.135*side,1.508,.294,.077,.021,.019,locks[0],side*16,side*21)
  for j in 3:
   p.oval(.325*side,1.522-.039*j,.084-.081*j,.066,.132,.114,locks[(j+id)%3],-side*18,side*12)
 for j in 6:
  var x=(j-2.5)*.088
  p.oval(x,1.732-.96*x*x,.093,.124,.113,.206,locks[j%3],x*72-18,x*80,-17)
 match id:
  0:
   for j in 4:
    p.oval(-.07+.04*j,1.76+.014*j,.197-.06*j,.108,.154,.11,locks[j%3],-31,9,28)
   p.oval(-.354,1.293,.07,.025,.043,.019,GOLD)
   p.oval(-.389,1.324,.057,.018,.027,.018,GOLD)
  1:
   p.oval(0,1.286,-.183,.375,.276,.206,locks[0])
   var rims=TorusMesh.new()
   rims.inner_radius=.092
   rims.outer_radius=.105
   rims.rings=24
   rims.ring_segments=6
   p.shapes.append(rims.surface_get_arrays(0))
   for side in [-1.,1.]:
    p.oval(.327*side,1.345,-.076,.105,.267,.178,locks[1],side*5)
    p.oval(.311*side,1.425,.106,.067,.198,.097,locks[2],side*13,side*21)
    p.oval(side*.356,1.264,.095,.024,.052,.024,GOLD)
    p.stamp(p.shapes.size()-1,Vector3(.135*side,1.398,.348),Vector3(1.,1.,.86),GOLD,Vector3(90,side*16,0))
    Rig._join(p,Vector3(.234*side,1.418,.317),Vector3(.352*side,1.419,.06),.01,GOLD)
   Rig._join(p,Vector3(-.04,1.416,.374),Vector3(.04,1.416,.374),.009,GOLD)
   p.oval(-.111,1.683,.219,.209,.086,.104,locks[1],26,-16)
   p.oval(-.182,1.626,.219,.148,.045,.074,locks[2],38,-19)
   for j in 2:p.oval(.26+j*.034,1.593,.218-j*.012,.012,.067,.015,GOLD,29,23)
  2:
   for side in [-1.,1.]:
    p.oval(.321*side,1.493,.089,.052,.124,.083,locks[2],-side*11)
    p.oval(.058*side,1.28,.294,.071,.025,.027,locks[0],-side*14,side*11)
    p.oval(.081*side,1.267,.289,.051,.013,.012,locks[1],-side*19,side*11)
   for j in 3:
    p.oval(-.037+.048*j,1.744+.039*j,.187-.078*j,.233,.085,.122,locks[2-j],16,-13,7)
