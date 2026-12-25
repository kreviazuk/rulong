extends RefCounted

# All the imported town meshes use the small linear palette from art/mesh.py.
# Keep the original vertex swatches intact for wardrobe and seasonal effects.
const FIGURE="""
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying float glint;
void vertex() {
 p=VERTEX;
 // The cheek stamps, glasses, brows and hair remain rigid. Only the eye
 // decals tagged by _smooth close, on a separate rhythm for each neighbour.
 if(UV.y>.5) {
  float phase=mod(TIME+UV.x*3.17,4.31+UV.x*.53);
  float blink=1.-smoothstep(.016,.098,abs(phase-2.83));
  VERTEX.y=mix(p.y,1.294,blink*.93);
  VERTEX.z+=.009*blink;
 }
 glint=UV.y>1.5 ? 1. : 0.;
 vec3 c=pow(max(COLOR.rgb,vec3(.0008)),vec3(.47));
 COLOR.rgb=mix(c,vec3(dot(c,vec3(.3,.57,.13))),.072);
}
void fragment() {
 float edge=1.-max(0.,dot(NORMAL,VIEW));
 float cloth=1.-smoothstep(.95,1.08,p.y);
 float thread=texture(grain,p.xy*2.6+p.z*.62).r-.5;
 ALBEDO=COLOR.rgb*(.905+cloth*thread*.093);
 EMISSION=vec3(.029,.021,.022)+vec3(.094,.071,.048)*edge*edge*edge+vec3(glint*.60);
 ROUGHNESS=.67;
 SPECULAR=.26;
}
void light() {
 float diffuse=max(.0,dot(NORMAL,LIGHT));
 float wrap=.18+.82*diffuse;
 float shade=LIGHT_IS_DIRECTIONAL ? mix(.58,1.,ATTENUATION) : ATTENUATION;
 vec3 half_dir=normalize(LIGHT+VIEW);
 float spec=pow(max(0.,dot(NORMAL,half_dir)),22.);
 DIFFUSE_LIGHT+=LIGHT_COLOR*(wrap*shade*.91/PI);
 SPECULAR_LIGHT+=LIGHT_COLOR*(.175*spec*shade/PI);
}
"""

const WOOD="""
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform bool interior=false;
uniform bool cafe=false;
uniform vec2 wall_start=vec2(4.3,3.02);
varying vec3 p;
varying float bulb;
void vertex() {
 p=VERTEX;
 vec3 c=pow(max(COLOR.rgb,vec3(.0005)),vec3(.49));
 float grey=dot(c,vec3(.30,.57,.13));
 COLOR.rgb=mix(c,vec3(grey),interior?.18:.28);
 bulb=cafe && p.y>2.45 && p.y<2.82 && p.z< -1.76 && c.r>.97 && c.g>.78 && c.b<.58 ? 1. : 0.;
}
void fragment() {
 vec3 c=COLOR.rgb;
 vec2 q=vec2(p.x+.43*p.z,p.y-.85*p.z);
 float wood=smoothstep(.055,.21,c.r-c.g);
 vec2 uv=mix(q*1.6,vec2(q.x*.47,q.y*4.6),wood);
 float age=texture(grain,uv).r-.5;
 float shade=.71+.29*smoothstep(.0,.34,p.y);
 if(interior) {
  // Tighten the contact edge along walls without darkening the whole floor.
  float walls=max(abs(p.x)-(cafe ? 7.5 : wall_start.x),-p.z-wall_start.y);
  shade=mix(.96,shade,smoothstep(.015,.15,p.y));
  shade*=1.-.18*smoothstep(0.,.83,walls)*(1.-smoothstep(.08,1.44,p.y));
 }
 if(cafe) {
  float wall=1.-smoothstep(-3.6,-3.08,p.z);
  float under=1.-smoothstep(.0,.49,abs(p.y-.92));
  float skirting=1.-smoothstep(.0,.48,abs(p.z+.63));
  float rug=1.-smoothstep(.01,.22,p.y);
  shade*=1.-.16*wall*under-.29*skirting*rug;
  float ray=length(vec2(abs(p.x)-3.10,p.z+2.25));
  float spill=1.-smoothstep(.22,2.1,ray);
  EMISSION=vec3(1.,.56,.21)*(bulb*.93 + c*spill*.15);
 }
 ALBEDO=c*shade*(1.+age*(.087+.195*wood));
 ROUGHNESS=.76;
 SPECULAR=.20;
}
"""

var grain:Texture2D
var skin:ShaderMaterial
var timber:ShaderMaterial
var room:ShaderMaterial
var cafe:ShaderMaterial
var rounded={}

func _init():
 # One small seamless texture reused on all paving, wood, stucco and foliage.
 var noise=FastNoiseLite.new()
 noise.frequency=.13
 noise.fractal_octaves=4
 var img=noise.get_seamless_image(128,128)
 img.generate_mipmaps()
 grain=ImageTexture.create_from_image(img)
 skin=ShaderMaterial.new()
 skin.shader=Shader.new()
 skin.shader.code=FIGURE
 skin.set_shader_parameter("grain",grain)
 timber=ShaderMaterial.new()
 timber.shader=Shader.new()
 timber.shader.code=WOOD
 timber.set_shader_parameter("grain",grain)
 room=timber.duplicate()
 room.set_shader_parameter("interior",true)
 cafe=room.duplicate()
 cafe.set_shader_parameter("cafe",true)
 footprint.size=Vector2(1.14,1.14)
 base_plane.size=Vector2(240.,240.)
 glow.size=Vector2(1.46,1.46)
 for item in [[footprint,SHADOW],[base_plane,TABLE],[glow,HALO]]:
  var mat=ShaderMaterial.new()
  mat.shader=Shader.new()
  mat.shader.code=item[1]
  item[0].material=mat

func finish(obj,material):
 for part in obj.find_children("*","MeshInstance3D",true,false):
  part.material_override=material

func dress(actor):
 for part in actor.rig.find_children("*","MeshInstance3D",true,false):
  part.material_override=skin
  if not part.mesh is ArrayMesh:continue
  var base=part.mesh
  if not rounded.has(base):rounded[base]=_smooth(base,actor.id)
  part.mesh=rounded[base]

# Average split normals on curves only. Shoes, collars and painted face
# details still have sharp edges. Cache the result for repeat encounters.
func _smooth(base:ArrayMesh,id:int):
 var result=ArrayMesh.new()
 for s in base.get_surface_count():
  var arr=base.surface_get_arrays(s)
  var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
  var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
  var groups={}
  var eyes=PackedVector2Array()
  var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
  eyes.resize(points.size())
  for i in points.size():
   var point=points[i]
   groups.get_or_add(Vector3i((point*2000.).round()),[]).append(i)
   # Only the painted eye layers from art/people.py have this position
   # and palette. The wardrobe copies the original UV channel when dyed.
   if point.z<.21 or absf(absf(point.x)-.116)>.045 or absf(point.y-1.294)>.055:continue
   var c=colors[i]
   var white=c.b>.58 and c.g>.68
   var iris=(c.r<.04 and c.g<.14 and c.b<.21) or (c.r>.26 and c.r<.3 and c.b<.064)
   if white or iris:
    eyes[i]=Vector2(fposmod(id*.618,1.),2. if white and c.r>.99 and c.g>.855 else 1.)
  arr[Mesh.ARRAY_TEX_UV]=eyes
  var smooth=normals.duplicate()
  for refs in groups.values():
   if refs.size()==1:continue
   for i in refs:
    var sum=Vector3.ZERO
    for j in refs:
     if normals[i].dot(normals[j])>.47:sum+=normals[j]
    smooth[i]=sum.normalized()
  arr[Mesh.ARRAY_NORMAL]=smooth
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  result.surface_set_material(s,base.surface_get_material(s))
 return result

const SHADOW="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
void fragment(){
 vec2 q=UV*2.-1.;
 float r=clamp(1.-dot(q,q),0.,1.);
 ALBEDO=vec3(.115,.063,.082);
 ALPHA=.40*r*r;
}
"""
const TABLE="""
shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec2 p;
void vertex(){ p=VERTEX.xz; }
void fragment(){
 float halo=1.-smoothstep(.0,16.,length(p));
 vec2 d=max(abs(p)-vec2(5.06,3.90),vec2(0.));
 float contact=1.-smoothstep(.0,1.25,length(d));
 ALBEDO=mix(vec3(.23137,.38824,.38039),vec3(.93,.845,.65),halo*.85)*(1.-contact*.41);
}
"""
const HALO="""
shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,shadows_disabled,fog_disabled;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float falloff=max(.0,1.-dot(q,q));
 ALBEDO=vec3(1.,.595,.245);
 ALPHA=.28*falloff*falloff*falloff+.25*pow(falloff,14.);
}
"""
var footprint=PlaneMesh.new()
var base_plane=PlaneMesh.new()
var glow=QuadMesh.new()

func _piece(parent,shape,where):
 var part=MeshInstance3D.new()
 part.mesh=shape
 part.position=where
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(part)

func tabletop(parent,id):
 _piece(parent,base_plane,Vector3(0,-.45,0))
 if id!=0:return
 for side in [-1.,1.]:
  _piece(parent,glow,Vector3(side*2.79,2.61,-2.39))
  _piece(parent,glow,Vector3(side*4.32,2.49,-1.72))
