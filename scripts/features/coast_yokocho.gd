extends RefCounted

# Non-interactive shop fronts. Two batches per shop, parented to the
# corresponding house so the camera can hide the entire frontage together.
const WOOD="543134"
const INK="322434"
const BRASS="dc9149"
const CREAM="fff4cf"
const LIGHT="ffe2a0"
const TINTS=["ad3239","1b6f72","374672","bd4435","96385a","176867"]
const MENUS=["章鱼","团子","拉面","寿司","茶屋","串烧"]
var blocks=preload("res://scripts/features/coast_bridges.gd").new()
var rounds=preload("res://scripts/features/coast_bridges.gd").new()
var globe=SphereMesh.new()
var fonts={}
var glaze:ShaderMaterial

func _init():
 globe.radial_segments=12
 globe.rings=6

func _box(x,y,z,w,h,d,tint,angle=0.):
 blocks._piece(Vector3(x,y,z),Vector3(w,h,d),tint,Basis(Vector3.BACK,angle))

func _orb(x,y,z,w,h,d,tint):
 rounds._piece(Vector3(x,y,z),Vector3(w,h,d),tint)

func _lantern(x,y,tint):
 _box(x,2.57,2.79,.034,.46,.034,WOOD)
 _orb(x,y,2.79,.40,.56,.40,tint)
 for sign_ in [-1.,1.]:
  _box(x,y+.25*sign_,2.79,.22,.07,.22,INK)
  _box(x,y+.20*sign_,2.79,.26,.022,.26,BRASS)

func _dish(kind):
 # The food signs project over the canopy, above head height.
 match kind:
  0:
   _orb(0,3.92,2.81,1.39,1.35,1.04,"f55146")
   for i in 8:
    var x=(i-3.5)*.23
    _orb(x,3.32+.17*absf(x),2.96,.35,.34,.43,"e53c39")
   for side in [-1.,1.]:
    _orb(side*.28,3.99,3.27,.13,.19,.075,INK)
    _orb(side*.28-.02,4.03,3.31,.048,.048,.028,CREAM)
    _orb(side*.42,3.86,3.20,.16,.09,.06,"ffa489")
   _orb(0,3.79,3.35,.33,.32,.21,"ffb776")
   _orb(0,3.79,3.45,.155,.15,.048,INK)
   _box(0,4.36,2.85,1.16,.095,.76,CREAM,-.13)
  1,5:
   var colors=["90c854","fff1d1","ff93aa"] if kind==1 else ["cf5c20","ffc268","db682d"]
   _box(0,3.91,2.86,.091,2.51,.092,BRASS,-.94)
   for i in 3:
    _orb((i-1)*.50,4.+(i-1)*.36,2.86,.67,.67,.67,colors[i])
  2:
   _orb(0,3.68,2.79,1.79,1.06,1.09,"c82e30")
   _orb(0,3.91,2.79,2.0,.32,1.22,CREAM)
   _orb(0,4.01,2.79,1.79,.27,1.07,"fda838")
   _orb(-.44,4.09,3.02,.53,.54,.17,CREAM)
   _orb(-.44,4.09,3.12,.27,.27,.10,"ff8f21")
   for i in 4:_orb(.29+.14*i,4.13,2.94,.14,.22,.22,"84be50")
   for i in 2:_box(.49+i*.21,4.44,2.69,.065,1.28,.066,BRASS,-.38-i*.12)
   _box(0,3.25,2.79,.85,.22,.75,INK)
  3:
   _orb(0,3.62,2.78,1.98,.86,1.0,CREAM)
   _orb(0,3.99,2.83,2.26,.61,1.11,"ff7145")
   for i in range(-2,3):_box(i*.31,4.,3.33,.068,.32,.046,"ffd7a3",-.55)
  4:
   _orb(0,3.78,2.79,1.51,1.1,1.06,"82cdb3")
   _orb(.71,3.84,2.71,.58,.53,.23,"579284")
   _orb(.71,3.84,2.75,.34,.32,.24,INK)
   _orb(0,4.02,2.79,1.62,.29,1.15,CREAM)
   _orb(0,4.095,2.79,1.44,.22,1.05,"739a37")
   for i in 3:_orb(-.14+.14*i,4.38+i*.18,2.79,.13,.19,.12,CREAM)

func dress(s,model,index):
 if not glaze:
  glaze=ShaderMaterial.new()
  glaze.shader=Shader.new()
  # Use the same hour and linear instance colours as the waterfront.
  # The paper lanterns are brighter at the centre than the glazed signs.
  glaze.shader.code="""
shader_type spatial;
uniform int hour;
void fragment(){
 vec3 c=COLOR.rgb;
 float light=hour==2?1.0:(hour==1?0.4:0.0);
 float bulb=step(0.98,c.r)*step(c.b,0.185);
 float facing=max(dot(NORMAL,VIEW),0.0);
 vec3 glow=c*light*(0.48+bulb*1.4)*(0.31+0.69*facing);
 ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(0.45455)):c;
 EMISSION=OUTPUT_IS_SRGB?pow(glow,vec3(0.48)):glow;
 ROUGHNESS=0.45;
}
"""
  s.mats["yokocho"]=glaze
 var kind=posmod(index+floori(index/6.),6)
 var tint=TINTS[kind]
 var neon=[LIGHT,"4afff2",LIGHT,"ff427d","4afff2",LIGHT][kind]
 var large=index%3!=1
 _box(0,2.77,2.47,6.3,.14,1.19,WOOD)
 _box(0,2.89,2.50,6.49,.11,1.27,tint)
 _box(0,2.78,3.07,6.26,.046,.041,neon)
 for k in [-1.,1.]:
  _box(k*3.04,1.41,2.26,.11,2.67,.14,WOOD)
  _box(k*3.04,.38,2.26,.16,.50,.19,INK)
  for i in (2 if large else 3):
   _lantern(k*(1.47+i*.59),2.35,"ff5128" if i%2==0 else "ffc671")
 for j in range(-2,3):
  _box(j*.405,2.35,2.65,.385,.74,.055,tint,j*.012)
  _box(j*.405,2.09,2.684,.365,.027,.018,CREAM)
  _orb(j*.405,2.38,2.687,.14,.14,.026,CREAM)
 if large:_dish(kind)
 # The trees alternate on the left of north-row shops and on the right
 # of the south and back rows. Keep the menu on the clear side.
 var right=(index%2==0)==(index<10)
 var at=(1. if right else -1.)*2.12 if large else 0.
 var top=3.77 if large else 3.41
 _box(at,top,2.44,1.84,.93,.57,WOOD)
 _box(at,top,2.75,1.79,.85,.13,BRASS)
 _box(at,top,2.84,1.71,.78,.09,tint)
 for side in [-1.,1.]:
  _box(at+.78*side,top,2.89,.04,.68,.04,neon)
 if not fonts.has(kind):
  var letters=TextMesh.new()
  letters.font=preload("res://assets/maple.ttf")
  letters.text=MENUS[kind]
  letters.font_size=48
  letters.pixel_size=.012
  letters.depth=.028
  fonts[kind]=letters
 var label=MeshInstance3D.new()
 label.name="Menu"
 label.mesh=fonts[kind]
 label.position=Vector3(at,top+.03,2.92)
 label.material_override=s.pigment(CREAM,1.05)
 label.visibility_range_end=[24.,38.,49.][s.quality]
 label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 model.add_child(label)
 for pair in [[blocks._mesh(blocks.cube),s.mat(2)], [rounds._mesh(globe),glaze]]:
  var node=MultiMeshInstance3D.new()
  node.multimesh=pair[0]
  node.material_override=pair[1]
  node.visibility_range_end=[34.,55.,74.][s.quality]
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  model.add_child(node)
