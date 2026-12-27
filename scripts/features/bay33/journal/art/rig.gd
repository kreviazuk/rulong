extends RefCounted

# Borrow the working street camera, skinned wardrobe and portrait lens. The
# street clock is paused by the host. No second viewport or image readback.
const Motion=preload("res://scripts/features/coast_motion.gd")
const EYES=1.335
const MIN_ZOOM=.68
const MAX_ZOOM=2.75
const PAIR_REACH=3.6
var who:int=-1
var zoom:float=1.
var mode=""
var hero
var friend
var coast
var stage
var yaw=0.
var pitch=0.
var _home_yaw=0.
var _pair_yaw=0.
var _side=1.
var _elapsed=0.
var _anchor:Vector3
var _player:Transform3D
var _poses=[]
var _views=[]
var _lens={}
var _visibility={}
var _walls=[]
var _trees=[]
var _bodies=[]
var _light
var _energy=0.
var _rain:Vector3
var _size:Vector2i

func mount(_g,f):
 release()
 coast=f
 stage=f.stage
 hero=stage.family.family[0]
 _player=hero.body.transform
 _home_yaw=atan2(stage.cam.basis.z.x,stage.cam.basis.z.z)
 for cam in [stage.cam,stage.mirror]:
  if is_instance_valid(cam):_views.append([cam,cam.transform,cam.fov])
 if stage.lens_filter:
  for key in ["portrait","focus_m","bay_view"]:
   _lens[key]=stage.lens_filter.get_shader_parameter(key)
 _rain=stage.shower.position
 _light=f.town.bounce
 if is_instance_valid(_light):
  _energy=_light.light_energy
  _remember(_light)
 for actor in stage.family.family:_remember(actor.body)
 if is_instance_valid(stage.family.cycle):_remember(stage.family.cycle)
 # Street occlusion is computed for the walking camera, not this point of
 # view. Keep nearby geometry and only revisit it after a lens change.
 var origin=_player.origin+Vector3.UP*EYES
 for rows in [stage.district.buildings,stage.district.landmarks]:
  for row in rows:
   if not row[0].grow(9.).has_point(origin):continue
   _walls.append(row[0].grow(.14))
   for i in range(1,row.size()):
    _remember(row[i])
    row[i].visible=true
 for box in stage.clip_boxes:
  if box.grow(8.).has_point(f.point):
   _walls.append(AABB(Vector3(box.position.x,-1,box.position.y),Vector3(box.size.x,40,box.size.y)))
 for car in stage.traffic.cars:
  if origin.distance_squared_to(car.body.position)>100.:continue
  var half=Vector3(car.half.x+.12,1.,car.half.y+.13)
  _walls.append(AABB(car.body.position+Vector3.UP*.91-half,half*2.))
  _remember(car.body)
  car.body.visible=true
 for tree in stage.trees:
  if tree[1].distance_squared_to(f.point)<100.:
   _remember(tree[0])
   _trees.append(tree)
 for group in [stage.family.crowd,f.town.actors,f.neighbors.crowd.pool,f.neighbors.actors.values(),[stage.mia]]:
  for a in group:
   if _alive(a) and a.body.visible and origin.distance_squared_to(a.body.position)<81.:
    _bodies.append(a.body)
 choose("scene")

func _remember(node):
 if not _visibility.has(node):_visibility[node]=node.visible

func _alive(a):
 return a!=null and is_instance_valid(a.body) and not a.body.is_queued_for_deletion() and is_instance_valid(a.rig)

func _ready():
 return is_instance_valid(stage) and coast.stage==stage and is_instance_valid(stage.cam) and stage.is_inside_tree() and _alive(hero)

func _store_pose(a):
 var saved=[]
 for id in a.bone:
  saved.append([id,a.rig.get_bone_pose_position(id),a.rig.get_bone_pose_rotation(id)])
 _poses.append([a,saved])

func _restore_pose():
 if _alive(hero):hero.body.transform=_player
 for pair in _poses:
  if not _alive(pair[0]):continue
  var rig=pair[0].rig
  for saved in pair[1]:
   rig.set_bone_pose_position(saved[0],saved[1])
   rig.set_bone_pose_rotation(saved[0],saved[2])
 _poses.clear()

func _resident(id):
 var n=coast.neighbors
 if id<=0 or id==coast.stroll.who or id in coast.commons.crew:return null
 if id==n.BEN and coast.ben_stop==n.ESCORT:return null
 var actor
 var point
 if id==1 and not n.paths.has(1):
  actor=stage.mia
  point=stage.welcome.pos
 else:
  if not n.paths.has(id):return null
  var route=n.paths[id]
  if route.indoors or n.paired(id)>0:return null
  actor=n.actors.get(id)
  point=route.pos
 if not _alive(actor) or not actor.body.is_visible_in_tree():return null
 var pos=_xz(actor.body.position)
 if point.distance_squared_to(pos)>.0144 or point.distance_to(coast.point)>PAIR_REACH:return null
 if not _clear(_player.origin+Vector3.UP*EYES,actor.body.position+Vector3.UP*EYES):return null
 return actor

func _nearest():
 var id=-1
 var best=PAIR_REACH*PAIR_REACH
 for key in coast.neighbors.actors.keys()+[1]:
  var actor=_resident(key)
  if actor==null:continue
  var gap=_xz(actor.body.position).distance_squared_to(coast.point)
  if gap<best:
   best=gap
   id=key
 return id

func choose(next:String,id:int=-1)->bool:
 if not _ready() or next not in ["scene","selfie","pair"]:return false
 var target
 var director=[]
 if next=="pair":
  if id<0:id=_nearest()
  target=_resident(id)
  if target==null:return false
  director=_stand_by(target.body.position)
  if director.is_empty():return false
 _restore_pose()
 mode=next
 who=id if next=="pair" else -1
 friend=target
 zoom=1.
 _elapsed=0.
 yaw=_home_yaw
 _side=1.
 pitch=.109
 if mode=="scene":
  pitch=-.16 if coast.at_cafe() else -.035
 else:
  _store_pose(hero)
  if mode=="pair":
   _anchor=friend.body.position
   _store_pose(friend)
   _pair_yaw=director[0]
   yaw=_pair_yaw
   _side=director[1]
   hero.body.position=director[2]
 for a in stage.family.family:a.body.visible=mode!="scene" and a==hero
 if is_instance_valid(stage.family.cycle):stage.family.cycle.visible=false
 if is_instance_valid(_light):
  _light.visible=mode!="scene"
  _light.light_energy=[.84,1.36,.91][maxi(stage.hours,0)]
 _frame()
 return true

func _xz(v):return Vector2(v.x,v.z)

func _clear(a,b):
 for box in _walls:
  if box.intersects_segment(a,b)!=null:return false
 return true

# Only the player's *render transform* steps next to a willing, nearby
# resident. Neither the resident's world transform nor either route moves.
func _stand_by(partner):
 for i in 28:
  var angle=_home_yaw+(.23*ceili(i*.5))*(1 if i%2 else -1)
  var back=Vector3(sin(angle),0,cos(angle))
  var across=Vector3(back.z,0,-back.x)
  for side in [-1.,1.]:
   var spot=partner+side*across*.96+back*.21
   if stage._blocked(_xz(spot)):continue
   spot.y=stage.ground_height(_xz(spot))
   if absf(spot.y-partner.y)>.28:continue
   if not _clear(_player.origin+Vector3.UP,spot+Vector3.UP):continue
   var eye=spot.lerp(partner,.5)+Vector3.UP*1.18+back*2.9
   if not stage.district.contains(_xz(eye)):continue
   if _clear(spot+Vector3.UP*EYES,eye) and _clear(partner+Vector3.UP*EYES,eye):
    return [angle,side,spot]
 return []

func drag(delta:Vector2):
 if not _ready() or not delta.is_finite():return
 yaw+=delta.x*.005/zoom
 var vertical=delta.y*.003/zoom
 if mode=="scene":
  pitch=clampf(pitch-vertical,-1.04,.83)
 else:
  if mode=="pair":yaw=clampf(yaw,_pair_yaw-.39,_pair_yaw+.39)
  pitch=clampf(pitch-vertical,-.125,.44)
 _frame()

func magnify(factor:float):
 if not _ready() or not is_finite(factor) or factor<=0.:return
 zoom=clampf(zoom*factor,MIN_ZOOM,MAX_ZOOM if mode=="scene" else (1.46 if mode=="pair" else 1.62))
 _frame()

func _frame():
 var cam=stage.cam
 _size=stage.viewport.size
 var back=Vector3(sin(yaw),0,cos(yaw))
 var eye=_player.origin+Vector3.UP*1.64
 var sharp=8.
 if mode=="scene":
  # Step back only on the playable surface. Panning at a boundary keeps
  # the horizon fixed, even when the camera must sit on the walking point.
  cam.position=eye
  for i in range(1,13):
   var p=eye+back*(i*.16)
   if not stage.district.contains(_xz(p)) or not _clear(eye,p):break
   if p.y<stage.ground_height(_xz(p))+.59:break
   cam.position=p
  cam.look_at(cam.position-back*cos(pitch)-Vector3.UP*sin(pitch))
  cam.fov=rad_to_deg(2.*atan(.501/zoom))
 else:
  sharp=_portrait(cam)
 if stage.lens_filter:
  stage.lens_filter.set_shader_parameter("focus_m",sharp)
  stage.lens_filter.set_shader_parameter("portrait",0. if mode=="scene" else 1.)
  stage.lens_filter.set_shader_parameter("bay_view",1. if mode=="scene" else 0.)
 if is_instance_valid(stage.mirror):
  stage.mirror.position=cam.position*Vector3(1,-1,1)
  if coast.point.x< -6.5 and sin(yaw)>.3:stage.mirror.position.y-=1.68
  stage.mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
  stage.mirror.fov=cam.fov
 if stage.shower.visible:stage.shower.position=cam.position-cam.basis.z*10.
 _sight(cam.position,eye)
 if mode!="scene":_gesture(-1.)

func _portrait(cam):
 var paired=mode=="pair"
 var center=hero.body.position.lerp(_anchor,.5) if paired else hero.body.position
 var lift=clampf((zoom-1.)*1.75,0.,1.)
 var target=center+Vector3.UP*lerpf(1.103,1.316,lift)
 var distance=2.92 if paired else 2.37
 var half=(.998 if paired else .854)/zoom
 if paired:half=maxf(half,1.34*_size.y/_size.x)
 # Re-route the lens along a safe arc rather than clipping through walls,
 # railings, parked cars, or the bank uphill of a portrait.
 for i in range(30 if not paired else 6):
  var bearing=yaw+(.22*ceili(i*.5))*(1 if i%2 else -1)
  if paired:bearing=clampf(bearing,_pair_yaw-.39,_pair_yaw+.39)
  var ray=Vector3(sin(bearing)*cos(pitch),sin(pitch),cos(bearing)*cos(pitch))
  var eye=target+ray*distance
  if not stage.district.contains(_xz(eye)):continue
  if eye.y<stage.ground_height(_xz(eye))+.65:continue
  if not _clear(eye,hero.body.position+Vector3.UP*EYES):continue
  if paired and not _clear(eye,_anchor+Vector3.UP*EYES):continue
  cam.position=eye
  cam.look_at(target)
  cam.fov=rad_to_deg(2.*atan(half/distance))
  return distance-.28
 # A tight corner between walls can have less than one arm's clearance.
 # Shoot from above the subject, still inside the playable footprint.
 cam.position=hero.body.position+Vector3.UP*3.98+Vector3(sin(yaw),0,cos(yaw))*.02
 cam.look_at(target)
 cam.fov=rad_to_deg(2.*atan(half/distance))
 return cam.position.distance_to(target)-.25

func _sight(eye,center):
 var aims=[center]
 if mode!="scene":aims=[hero.body.position+Vector3.UP*EYES]
 if mode=="pair":aims.append(_anchor+Vector3.UP*EYES)
 for tree in _trees:
  var clear=true
  for aim in aims:
   var hit=Geometry2D.get_closest_point_to_segment(tree[1],_xz(aim),_xz(eye))
   if hit.distance_squared_to(tree[1])<.44:clear=false
   if tree.size()==4:
    var space=stage.CANOPY_SPACE
    var crown=Geometry3D.get_closest_point_to_segment(tree[2],aim*space,eye*space)
    if crown.distance_squared_to(tree[2])<tree[3]:clear=false
  tree[0].visible=clear
 for body in _bodies:
  if not is_instance_valid(body) or (friend and body==friend.body):continue
  var clear=true
  for aim in aims:
   var delta=Geometry2D.get_closest_point_to_segment(_xz(body.position),_xz(aim),_xz(eye))-_xz(body.position)
   if delta.length_squared()<.42:clear=false
  if not clear:_remember(body)
  if _visibility.has(body):body.visible=clear and _visibility[body]

func tick(dt:float,countdown:float)->bool:
 if not _ready():return false
 if mode=="pair" and (_resident(who)!=friend or not _alive(friend) or not friend.body.position.is_equal_approx(_anchor)):return false
 if stage.viewport.size!=_size:_frame()
 _elapsed+=maxf(dt,0.)
 if mode!="scene":_gesture(countdown)
 return true

func _gesture(countdown):
 var t=0. if coast.reduced_motion else _elapsed
 var lift=1.-smoothstep(.08,1.4,countdown) if countdown>=0. else 0.
 var wave=.78+.14*sin(t*2.1)
 for a in ([hero,friend] if mode=="pair" else [hero]):
  var side=_side if a==hero else -_side
  var phase=t*1.87+side*1.24
  var rig=a.rig
  var gap=stage.cam.position-a.body.position-Vector3.UP*EYES
  var bearing=atan2(-gap.x,-gap.z)
  var tilt=atan2(gap.y,_xz(gap).length())
  var twist=side*(.13+.019*sin(phase))
  # Neutralize the previous walking stride on the bones only. Keep all
  # original proportions, clothing and the walking animation's own phase.
  rig.set_bone_pose_position(a.bone[Motion.ROOT],Vector3.ZERO)
  rig.set_bone_pose_rotation(a.bone[Motion.ROOT],Quaternion(Vector3.UP,bearing-twist-a.body.rotation.y))
  for joint in range(Motion.L_LEG,Motion.R_LEG+3):
   rig.set_bone_pose_rotation(a.bone[joint],Quaternion.IDENTITY)
  var nod=.024*cos(phase)-.046*lift
  var head=Quaternion(Vector3.UP,twist)*Quaternion(Vector3.RIGHT,tilt+nod)*Quaternion(Vector3.BACK,side*(.055+.042*lift))
  rig.set_bone_pose_rotation(a.bone[Motion.HEAD],head)
  var outer=Motion.L_ARM if side>0. else Motion.R_ARM
  var inner=Motion.R_ARM if side>0. else Motion.L_ARM
  var rise=lerpf(wave,1.,lift)
  var arc=sin(phase*4.6+side)*(.27+.14*lift)
  rig.set_bone_pose_rotation(a.bone[outer],Quaternion(Vector3.FORWARD,side*(.16+rise*1.35))*Quaternion(Vector3.RIGHT,.49))
  rig.set_bone_pose_rotation(a.bone[outer+1],Quaternion(Vector3.FORWARD,side*(1.12+arc)))
  var reach=1.19 if mode=="selfie" else .15+.04*sin(phase)
  rig.set_bone_pose_rotation(a.bone[inner],Quaternion(Vector3.RIGHT,reach)*Quaternion(Vector3.BACK,side*.13))
  rig.set_bone_pose_rotation(a.bone[inner+1],Quaternion(Vector3.RIGHT,.25))

func release():
 _restore_pose()
 for row in _views:
  if is_instance_valid(row[0]):
   row[0].transform=row[1]
   row[0].fov=row[2]
 for node in _visibility:
  if is_instance_valid(node):node.visible=_visibility[node]
 if is_instance_valid(_light):_light.light_energy=_energy
 if is_instance_valid(stage):
  if is_instance_valid(stage.shower):stage.shower.position=_rain
  for key in _lens:stage.lens_filter.set_shader_parameter(key,_lens[key])
 _walls.clear()
 _views.clear()
 _lens.clear()
 _trees.clear()
 _bodies.clear()
 _visibility.clear()
 _light=null
 coast=null
 stage=null
 hero=null
 friend=null
 who=-1
 mode=""
 zoom=1.
