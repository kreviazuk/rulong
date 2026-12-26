extends RefCounted

# X/Z metres. The road and its two spurs form a loop, with one shared
# landing. Re-bake the relief with tools/coast_study/pack_highlands.gd
# after moving any centreline, contour, height or clearing.
const ORIGIN=Vector2(-200,-240)
const WIDTH=186
const ROWS=146
const LANDING=Vector2(-70,-107)
const FORK=Vector2(-70,-119)
const SUMMIT=Vector2(-135,-167)
const WEST_BEND=Vector2(-155,-134)
const PLAZA=Vector2(-56,-134)
const PYRAMID=Vector2(-56,-164)
const GOALS=[SUMMIT,PLAZA]
const TRAILS=[
 [LANDING,Vector2(-70,-111),FORK,Vector2(-65,-126),PLAZA],
 [FORK,Vector2(-82,-121),Vector2(-94,-117),Vector2(-109,-119),
  Vector2(-118,-125),Vector2(-128,-129),Vector2(-144,-127),
  WEST_BEND,Vector2(-154,-140),Vector2(-140,-145),
  Vector2(-121,-144),Vector2(-113,-150),Vector2(-115,-156),
  Vector2(-126,-160),Vector2(-140,-158),Vector2(-143,-163),SUMMIT],
 [SUMMIT,Vector2(-126,-169),Vector2(-119,-178),Vector2(-109,-181),
  Vector2(-97,-174),Vector2(-100,-163),Vector2(-94,-151),
  Vector2(-96,-141),Vector2(-87,-134),Vector2(-77,-137),PLAZA]
]
const GRADE=[
 [.15,.15,2.25,4.05,5.65],
 [2.25,4.4,6.,8.,9.9,11.6,13.9,15.8,16.9,19.2,22.1,23.65,24.9,26.65,28.6,29.7,30.15],
 [30.15,28.85,26.1,23.45,19.8,16.8,13.45,10.6,7.96,5.65,5.65]
]
const CLEARING=Rect2(-77,-185,42,54)
const RADIUS=3.25
const FILE="res://assets/coast/highlands.scn"
var shore:PackedVector2Array
var paths=[]
var heights:PackedFloat32Array
var surface:ShaderMaterial

func _init():
 shore=PackedVector2Array([
  Vector2(-19,-156),Vector2(-24,-183),Vector2(-38,-194),Vector2(-40,-214),
  Vector2(-65,-227),Vector2(-82,-224),Vector2(-109,-236),Vector2(-144,-232),
  Vector2(-155,-218),Vector2(-176,-220),Vector2(-192,-197),Vector2(-187,-178),
  Vector2(-197,-165),Vector2(-190,-140),Vector2(-172,-123),Vector2(-147,-112),
  Vector2(-132,-116),Vector2(-111,-103),Vector2(-85,-107),Vector2(-70,-99),
  Vector2(-54,-105),Vector2(-39,-118),Vector2(-26,-122)])
 for pass_id in 2:
  var smooth=PackedVector2Array()
  for i in shore.size():
   smooth.append(shore[i-1].lerp(shore[i],.2))
   smooth.append(shore[i-1].lerp(shore[i],.8))
  shore=smooth
 for trail in TRAILS:
  paths.append_array(Geometry2D.offset_polyline(PackedVector2Array(trail),RADIUS,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND))
 paths.append(PackedVector2Array([CLEARING.position,Vector2(CLEARING.end.x,CLEARING.position.y),
     CLEARING.end,Vector2(CLEARING.position.x,CLEARING.end.y)]))
 var top=PackedVector2Array()
 for k in 24:top.append(SUMMIT+Vector2.from_angle(k*TAU/24.)*7.4)
 paths.append(top)

func contains(p):
 for poly in paths:
  if Geometry2D.is_point_in_polygon(p,poly):return true
 return false

func label(p):
 if p.distance_squared_to(SUMMIT)<100.:return "Cloud Peak"
 if CLEARING.has_point(p):return "Sun Pyramid"
 return "Pine Ridge"

# The same diagonal as the indexed terrain. Interpolate within the two
# triangles instead of smoothing across a ridge or a turn in the trail.
func height(p:Vector2)->float:
 var q=p-ORIGIN
 if q.x<0. or q.y<0. or q.x>=WIDTH-1 or q.y>=ROWS-1:return .15
 var i=floori(q.x)+floori(q.y)*WIDTH
 var r=q-q.floor()
 if r.x+r.y<=1.:
  return heights[i]+(heights[i+1]-heights[i])*r.x+(heights[i+WIDTH]-heights[i])*r.y
 var j=i+WIDTH+1
 return heights[j]+(heights[j-1]-heights[j])*(1.-r.x)+(heights[j-WIDTH]-heights[j])*(1.-r.y)

func build(s):
 var hills=load(FILE).instantiate()
 s.add_child(hills)
 heights=hills.get_meta("heights")
 surface=ShaderMaterial.new()
 surface.shader=s.shader("highlands")
 surface.set_shader_parameter("grain",s.texture("grain"))
 for part in hills.get_children():
  if part is MeshInstance3D:
   part.material_override=surface
  else:
   var buffer=part.get_meta("instances")
   part.multimesh.instance_count=buffer.size()/16
   part.multimesh.buffer=buffer
   part.material_override=s.mat(2)
   if part.name.begins_with("Flowers"):
    part.visibility_range_end=[62.,75.,92.][s.quality]
    part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   elif s.quality==0:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   part.layers=4
 preload("res://scripts/features/coast_pyramid.gd").new().build(s,Vector3(PYRAMID.x,height(PYRAMID),PYRAMID.y))
 preload("res://scripts/features/coast_trail.gd").new().build(s,self)
