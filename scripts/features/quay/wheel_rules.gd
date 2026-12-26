extends RefCounted

const RADIUS=10.0
const LANDMARKS=[Vector3(-30,7,-42),Vector3(0,4,-48),Vector3(30,8,-42)]
const NAMES=["Lighthouse","Sailboat","Windmill"]
const FRAME=Rect2(412,160,176,130)
const YAW_LIMIT=deg_to_rad(52.0)
const RAMP=0.18

var found:Array[int]=[]
var score:int:
 get:return found.size()*100

# Integrate a smoothstep speed ramp at either end of each half turn.
static func orbit(progress:float)->float:
 var t:=clampf(progress,0.0,1.0)
 var end_time:=minf(t,1.0-t)
 var travel:=end_time-0.5*RAMP
 if end_time<RAMP:
  var u:=end_time/RAMP
  travel=end_time*u*u*(1.0-0.5*u)
 var angle:=PI*travel/(1.0-RAMP)
 return angle if t<=0.5 else PI-angle

# Only the pivot follows the rim. Gravity keeps the floor horizontal.
static func cabin(angle:float)->Transform3D:
 var floor_pos:=Vector3(RADIUS*sin(angle),1.0+RADIUS*(1.0-cos(angle)),0)
 return Transform3D(Basis.IDENTITY,floor_pos)

static func eye(angle:float,yaw:float)->Transform3D:
 var pos:=cabin(angle).origin+Vector3.UP*1.48
 var pitch:=atan2(6.0-pos.y,50.0)
 var pan:=Basis(Vector3.UP,-clampf(yaw,-YAW_LIMIT,YAW_LIMIT))
 return Transform3D(pan*Basis(Vector3.RIGHT,pitch),pos)

static func project(camera:Camera3D,index:int)->Vector2:
 if index<0 or index>=LANDMARKS.size() or not is_instance_valid(camera) or not camera.is_inside_tree():
  return Vector2.INF
 var point:Vector3=LANDMARKS[index]
 var depth:=-camera.global_basis.z.dot(point-camera.global_position)
 if depth<camera.near or depth>camera.far:return Vector2.INF
 var size:=camera.get_viewport().get_visible_rect().size
 return camera.unproject_position(point)*Vector2(1000,450)/size

static func target(camera:Camera3D)->int:
 var best:=-1
 var nearest:=INF
 for i in LANDMARKS.size():
  var p:=project(camera,i)
  if not FRAME.has_point(p):continue
  var distance:=p.distance_squared_to(FRAME.get_center())
  if distance<nearest:
   nearest=distance
   best=i
 return best

func snap(camera:Camera3D)->int:
 var index:=target(camera)
 if index>=0 and not found.has(index):found.append(index)
 return index

func reset():
 found.clear()
