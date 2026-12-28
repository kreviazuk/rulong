extends RefCounted

# Keep the identity, seat and destination of each rider throughout the
# journey. Animation is sampled from the actual service clock, so pausing,
# rerouting or processing several steps in one frame cannot duplicate a rider.
const Motion = preload("res://scripts/features/coast_motion.gd")
const MODELS = ["mia","neighbor_7","neighbor_11","neighbor_4"]
const ORIGINS = [0,0,2,3]
var motion = Motion.new()
var people = []
var driver
var transit
var platforms
var destination = [2,3,4,5]
var shadows = []
var departed = [0.,0.,0.,0.]

func _actor(street,source,n):
 var cloth = street.mat(7,.62+n*.47)
 cloth.set_shader_parameter("hour",street.hours)
 var figure = motion._spawn(street,load(Motion.ACTORS+"mini_"+source+".glb"),source,cloth)
 figure.body.scale = Vector3.ONE*.864
 return figure

func populate(street,coach,stops):
 transit = coach
 platforms = stops.kiosks
 if street.late:destination = [3,2,4,5]
 driver = _actor(street,"alex",5)
 var shade := GradientTexture2D.new()
 shade.gradient = Gradient.new()
 shade.gradient.offsets = PackedFloat32Array([.0,.43,1.])
 shade.gradient.colors = PackedColorArray([Color(0,0,0,.52),Color(0,0,0,.27),Color(0,0,0,0)])
 shade.fill = GradientTexture2D.FILL_RADIAL
 shade.fill_from = Vector2(.5,.5)
 shade.fill_to = Vector2(.5,1)
 var contact := StandardMaterial3D.new()
 contact.albedo_texture = shade
 contact.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 contact.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 var disk := PlaneMesh.new()
 disk.size = Vector2(.72,.57)
 disk.material = contact
 for i in MODELS.size():
  var person = _actor(street,MODELS[i],i)
  person.body.visible = false
  people.append(person)
  var shadow := MeshInstance3D.new()
  shadow.mesh = disk
  shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  street.add_child(shadow)
  shadows.append(shadow)

func _sit(actor,fraction,driving=false):
 var rig = actor.rig
 for side in [-1.,1.]:
  var leg = Motion.L_LEG if side<0 else Motion.R_LEG
  rig.set_bone_pose_rotation(actor.bone[leg],Quaternion(Vector3.RIGHT,1.465*fraction))
  rig.set_bone_pose_rotation(actor.bone[leg+1],Quaternion(Vector3.RIGHT,-1.32*fraction))
  var arm = Motion.L_ARM if side<0 else Motion.R_ARM
  var reach = 1.009 if driving else .28
  var elbow = .61 if driving else .95
  var roll = -side*.235 if driving else -side*.091
  if driving:
   reach += transit.steering*side*.39
   elbow -= transit.steering*side*.284
  rig.set_bone_pose_rotation(actor.bone[arm],Quaternion(Vector3.RIGHT,reach*fraction)*Quaternion(Vector3.BACK,roll*fraction))
  rig.set_bone_pose_rotation(actor.bone[arm+1],Quaternion(Vector3.RIGHT,elbow*fraction))

func _seated(at):
 return transit.shell_body.to_global(at+Vector3(0,-.019,-.051))

func _pilot(shift,hidden):
 driver.body.visible = not hidden
 if hidden:return
 driver.body.position = _seated(transit.DRIVING)
 driver.body.rotation.y = shift.yaw
 motion._pose(driver,0.,true,true,-shift.door*.886-shift.wheel*.24)
 _sit(driver,1.,true)

func _walking(actor,point,yaw,dt,t,seat):
 var stride = 0.0
 var look = .253*sin(motion.clock*1.63)
 if actor.body.visible:
  var move = point-actor.body.position
  if dt>.0001 and move.length()<1.31:
   stride = clampf(move.length()/dt,0.,1.)
   actor.phase = fposmod(actor.phase+move.length()/actor.stride,1.)
  if stride>.015 and seat<.1:yaw=atan2(-move.x,-move.z)
  actor.body.rotation.y = lerp_angle(actor.body.rotation.y,yaw,1.-exp(-dt*15.))
 else:actor.body.rotation.y = yaw
 actor.body.visible = true
 actor.body.position = point
 var duck = -.21*smoothstep(.16,.32,t)*(1.-smoothstep(.53,.72,t))
 motion._pose(actor,stride*(1.-seat),true,true,look,duck)
 if seat>0.:
  _sit(actor,seat)
 elif t==0.:
  var wave = maxf(0.,sin(motion.clock*2.3+actor.phase))
  actor.rig.set_bone_pose_rotation(actor.bone[Motion.R_ARM],Quaternion(Vector3.RIGHT,1.984*wave)*Quaternion(Vector3.BACK,.43*wave))

func _walk_path(u,waiting,exit_platform,seat,reverse):
 # World-space queue and exits, local threshold, tread, aisle and seat.
 # Connecting the frames every tick also covers imperfect docking angles.
 var outside = exit_platform if reverse else waiting
 var threshold = transit.shell_body.to_global(Vector3(1.075,.342,transit.ENTRANCE))
 var board = transit.shell_body.to_global(Vector3(.664,.521,transit.ENTRANCE))
 var aisle = transit.shell_body.to_global(Vector3(.016,.521,transit.ENTRANCE))
 var beside = transit.shell_body.to_global(Vector3(.016,.521,-.625))
 var p: Vector3
 if u<.26:p=outside.lerp(threshold,u/.26)
 elif u<.395:p=threshold.lerp(board,(u-.26)/.135)
 elif u<.574:p=board.lerp(aisle,(u-.395)/.179)
 elif u<.802:p=aisle.lerp(beside,(u-.574)/.228)
 else:p=beside.lerp(seat,smoothstep(.802,1.,u))
 p.y+=.051*absf(sin(u*6.*PI))*(1.-smoothstep(.76,.96,u))
 return p

func update(shift,dt,cockpit):
 motion.clock += dt
 _pilot(shift,cockpit)
 var count = shift.service*(shift.alighting+shift.boarding)
 for i in people.size():
  var actor = people[i]
  var origin = ORIGINS[i]
  var target = destination[i]
  var platform = platforms[origin]
  var waiting = platform.to_global(Vector3(.619,.139,.188 if i!=1 else .858))
  var away = platforms[target].to_global(Vector3(1.529,.139,-.704))
  var seat_id = target%2
  var seat = _seated(transit.SEATS[seat_id])
  var exit = shift.index==target
  var u := 0.
  if exit:u=1.-clampf(count,0.,1.)
  elif shift.index==origin:u=clampf(count-shift.alighting-int(i==1),0.,1.)
  elif shift.index>origin:u=1.
  if shift.index<target:departed[i]=0.
  if shift.index>target or (exit and u==0.):departed[i]+=dt
  if departed[i]>2.2 or (shift.index<origin and waiting.distance_squared_to(transit.position)>625.):
   actor.body.visible = false
   shadows[i].visible = false
   continue
  if departed[i]>0.:
   var t = smoothstep(0.,2.25,departed[i])
   var doorstep = platforms[target].to_global(Vector3(2.73,.032,-.079))
   _walking(actor,away.lerp(doorstep,t),platforms[target].rotation.y-1.57,dt,1.,0.)
   shadows[i].visible = false
   continue
  var p = _walk_path(u,waiting,away,seat,exit)
  var yaw = shift.yaw
  if u==0.:
   yaw = platform.rotation.y+PI*.5
   if exit:yaw=shift.yaw-1.13
  elif u<.52:yaw=shift.yaw+(1.57 if not exit else -1.57)
  elif u<.801:yaw=shift.yaw+(PI if not exit else 0.)
  _walking(actor,p,yaw,dt,u,smoothstep(.78,.996,u))
  shadows[i].visible = u<.225
  if shadows[i].visible:shadows[i].position = Vector3(p.x,.141,p.z)
