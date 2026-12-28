extends RefCounted

const Motion = preload("res://scripts/features/coast_motion.gd")
const PEOPLE = ["mia","theo","neighbor_7","neighbor_2","neighbor_11","neighbor_12","neighbor_5","finn"]
var rig = Motion.new()
var alex
var guest
var reader := -1
var runner := 0.
var glance := 0.
var previous := Vector2.INF
var grip := Transform3D.IDENTITY
var receiving := Transform3D.IDENTITY
var leaving := -1.
var asked := false

func _spawn(root, name, variant):
 var skin = ShaderMaterial.new()
 skin.shader = preload("res://assets/coast/actors.gdshader")
 skin.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 skin.set_shader_parameter("variant",variant*.73)
 skin.set_shader_parameter("role",7)
 skin.set_shader_parameter("hour",2)
 return rig._spawn(root,load(Motion.ACTORS+"mini_"+name+".glb"),name,skin)

func setup(root):
 alex = _spawn(root,"alex",0)
 previous = Vector2.INF
 reader = -1
 rig.clock = 0.
 leaving = -1.

# Estimate the palm from the skinned forearm, not from an offset in world
# space. This keeps the book and the cashier's reaching hand in phase.
func _palm(actor, side:float, lift:float, bend:float, spread:float) -> Vector3:
 var arm = Motion.R_ARM if side>0 else Motion.L_ARM
 var skeleton = actor.rig
 var elbow = actor.bone[arm+1]
 skeleton.set_bone_pose_rotation(actor.bone[arm],
  Quaternion(Vector3.BACK,side*spread)*Quaternion(Vector3.RIGHT,lift))
 skeleton.set_bone_pose_rotation(elbow,Quaternion(Vector3.RIGHT,bend))
 var pose = skeleton.get_bone_global_pose(elbow)*skeleton.get_bone_global_rest(elbow).affine_inverse()
 return skeleton.to_global(pose*(Motion.RIGHT_PALM*Vector3(side,1,1)))

func _librarian(s,pose,dt):
 var p:Vector2 = pose.point
 var d = 0. if previous == Vector2.INF else previous.distance_to(p)
 previous = p
 alex.body.visible = pose.zoom == ""
 alex.body.position = Vector3(p.x,.014,p.y)
 alex.body.rotation.y = -pose.heading
 alex.phase = fposmod(alex.phase + d/alex.stride, 1.)
 runner = move_toward(runner,1. if pose.moving else 0.,dt*9.)
 rig._pose(alex,runner,true,true,.072*sin(rig.clock*1.53),-.03)
 if pose.pushing:
  for sign_x in [-1.,1.]:
   _palm(alex,sign_x,1.064,.607,0.)
 if s.hand != "":
  var palm = _palm(alex,1.,.61,1.75,1.03)
  var side = alex.body.basis
  grip = Transform3D((side*Basis(Vector3.BACK,-.28)).scaled(Vector3.ONE*.54),
   palm+side*Vector3(.07,.093,.066))

func _reader(root,s,dt):
 if reader >= s.requests.size(): reader = -1
 if reader != -1 and s.requests[reader].served and leaving < 0.:
  leaving = .62
 if leaving > 0.:
  leaving = maxf(0.,leaving-dt)
  if leaving == 0.:
   guest.body.visible = false
   if s.requests[s.reader].served: return
 if reader != s.reader and leaving <= 0.:
  if guest: guest.body.free()
  reader = s.reader
  guest = _spawn(root,PEOPLE[reader],reader+1)
  guest.body.position = Vector3(5.39,.02,1.962)
  guest.body.rotation.y = PI-.073
  leaving = -1.
  asked = false
  glance = 0.
 if not guest.body.visible: return
 if asked != s.requests[reader].asked:
  asked = not asked
  glance = 0.
 glance += dt
 var lift = smoothstep(.0,.233,glance)*(1.-smoothstep(.94,1.34,glance))
 var nod = .17*sin(glance*12.)*lift
 rig._pose(guest,0.,true,true,.053*sin(rig.clock*2.1),.054+nod)
 if leaving<0.:
  _palm(guest,-1.,.36+1.13*lift,1.26+.54*lift,.31+.84*lift)
 else:
  var left = _palm(guest,-1.,1.48,.79,-.3)
  var right = _palm(guest,1.,1.48,.79,-.3)
  receiving = Transform3D(Basis(Vector3.BACK,.17).scaled(Vector3.ONE*.57),
   (left+right)*.5+Vector3(0,.054,.127))

func sync(root,s,pose,dt):
 rig.clock += dt
 _librarian(s,pose,dt)
 _reader(root,s,dt)
