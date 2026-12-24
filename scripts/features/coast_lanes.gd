extends RefCounted

# Centre, clear width and number of lanterns. Clamps extend into the eaves
# on both sides, leaving the walking and cycling routes underneath clear.
const LANES=[
 [118.85,-40.,2.94,5],[122.,-27.,3.25,5],[86.,-106.,12.,13],
 [50.,-27.,3.25,5],[86.,4.,3.25,5]
]
const INK="352330"
const BRASS="d19747"
var parts=preload("res://scripts/features/coast_bridges.gd").new()
var globe=SphereMesh.new()
var quad=QuadMesh.new()
var paper=ShaderMaterial.new()

func setup(s):
 globe.radial_segments=12
 globe.rings=7
 quad.size=Vector2(2.,2.)
 # The narrow paper ribs fade with distance to avoid shimmer in motion.
 paper.shader=Shader.new()
 paper.shader.code="""
shader_type spatial;
uniform int hour;
void fragment(){
 float warmth=hour==2?1.0:(hour==1?0.44:0.0);
 float ribs=1.0-0.14*(0.5+0.5*cos(18.0*PI*UV.y))*(1.0-smoothstep(7.0,19.0,-VERTEX.z));
 vec3 dye=COLOR.rgb*ribs;
 float core=max(dot(NORMAL,VIEW),0.0);
 vec3 glow=dye*warmth*(0.44+1.55*core*core);
 ALBEDO=OUTPUT_IS_SRGB?pow(dye,vec3(0.45455)):dye;
 EMISSION=OUTPUT_IS_SRGB?pow(glow,vec3(0.48)):glow;
 ROUGHNESS=0.87;
}
"""
 s.mats["lane_paper"]=paper
 for lane in LANES:
  _span(s,lane[0],lane[1],lane[2],lane[3])

func _span(s,x,z,width,count):
 var half=width*.5+1.24
 var sag=.31+.047*width
 var centre=Vector3(x,4.42 if width>8. else 4.12,z)
 var last=centre+Vector3(-half,sag,0.)
 var lamps=[]
 var halos=[]
 for i in count+1:
  var dx=width*(float(i-(count-1)*.5)/count) if i<count else half
  var p=centre+Vector3(dx,sag*dx*dx/(half*half),0.)
  var d=p-last
  parts._piece((p+last)*.5,Vector3(d.length()+.015,.034,.034),INK,Basis(Vector3.BACK,atan2(d.y,d.x)))
  last=p
  if i==count:break
  var mid=p-Vector3.UP*.41
  lamps.append(mid)
  halos.append([Transform3D(Basis.IDENTITY,mid),Color(.94,.25,.49,1.)])
  parts._piece(p-Vector3.UP*.079,Vector3(.034,.19,.034),INK)
  for k in [-1.,1.]:
   parts._piece(mid+Vector3.UP*.26*k,Vector3(.235,.084,.235),INK)
   parts._piece(mid+Vector3.UP*.22*k,Vector3(.288,.029,.288),BRASS)
  parts._piece(mid-Vector3.UP*.33,Vector3(.047,.103,.047),BRASS)
  parts._piece(mid-Vector3.UP*.43,Vector3(.072,.134,.072),"c42c29")
 var bounds=AABB(centre-Vector3(half,.93,.28),Vector3(half*2.,sag+1.,.56))
 var row=[bounds,parts._batch(s,parts.cube,s.garden.garden,"LaneCord")]
 for i in count:
  var tint="ff4c29" if i%2 else "ec231a"
  parts._piece(lamps[i],Vector3(.45,.56,.45),tint)
 row.append(parts._batch(s,globe,paper,"LaneLanterns"))
 for i in [1,2]:
  row[i].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  row[i].visibility_range_end=[29.,47.,63.][s.quality]
 if s.quality>0:
  parts.pieces=halos
  row.append(parts._batch(s,quad,s.garden.glow,"LaneGlow",true))
 s.district.river.strings.append(row)
 s.bulb(centre-Vector3.UP*.69,"ff8639",5.8,6.1)
