extends Node3D

# Use the street coupe's original glass, trim and lighting masks. The player's
# car owns its finish so recolouring it never affects passing traffic.
const PAINTS=["e97b67","6bc9ae","f2c15a","6fa8d6"]
const BODY=preload("res://assets/coast/mesh/coupe.glb")
const GHOST=preload("res://assets/coast/mesh/far_coupe.glb")
const Traffic=preload("res://scripts/features/coast_traffic.gd")
const FINISH="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 paint : source_color;
uniform bool brake;
uniform bool lit;
varying vec3 p;
void vertex() { p=VERTEX; }
bool tint(vec3 v,vec3 sample_colour) {return distance(v,sample_colour)<8.0;}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec3 v=(pow(max(COLOR.rgb,vec3(.00005)),vec3(1./2.4))*1.055-.055)*255.;
 vec3 c=COLOR.rgb;
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
 float metal=.16;
 float rough=.49;
 vec3 glow=vec3(0.);
 if(tint(v,vec3(18,98,104))||tint(v,vec3(11,70,77))||tint(v,vec3(35,121,128))){
  float tone=clamp((v.g-70.)*.008+.72,.7,1.2);
  c=paint*tone;
  metal=.29;
  rough=.21;
  glow=.12*paint+edge*vec3(.16,.21,.27);
  CLEARCOAT=.85;
  CLEARCOAT_ROUGHNESS=.14;
 }else if(tint(v,vec3(27,48,59))||tint(v,vec3(41,68,82))){
  vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
  vec3 ray=reflect(-normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz),n);
  c*=.48;
  glow=(lit?.11:1.)*mix(vec3(.018,.028,.05),vec3(.10,.23,.32),smoothstep(.16,.74,ray.y))*(.39+edge);
  rough=.1;
  metal=.4;
 }else if(tint(v,vec3(255,52,37))||tint(v,vec3(191,27,26))){
  glow=vec3(1.,.02,.004)*(brake?2.4:(lit?.94:.09));
  rough=.17;
 }else if(tint(v,vec3(255,243,212))){
  glow=vec3(1.,.89,.61)*(lit?3.1:.23);
 }else if(c.r>.27){metal=.55;rough=.21;}
 ALBEDO=c;
 METALLIC=metal;
 ROUGHNESS=rough;
 EMISSION=glow;
}
"""
var body:MeshInstance3D
var coating:ShaderMaterial
var beam:SpotLight3D
var shade:MeshInstance3D
var paint=-1

func build(parent,colour,size,ghost=false,contact=null):
 name="LapGhost" if ghost else "CoastCoupe"
 parent.add_child(self)
 scale=Vector3.ONE*size
 var art=(GHOST if ghost else BODY).instantiate()
 body=MeshInstance3D.new()
 body.mesh=art.mesh if art is MeshInstance3D else art.find_children("*","MeshInstance3D",true,false)[0].mesh
 art.free()
 add_child(body)
 if ghost:
  var fog=StandardMaterial3D.new()
  fog.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  fog.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  fog.albedo_color=Color("72f2f865")
  body.material_override=fog
  body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  return
 coating=ShaderMaterial.new()
 coating.shader=Shader.new()
 coating.shader.code=FINISH
 body.material_override=coating
 finish(colour)
 shade=MeshInstance3D.new()
 shade.mesh=contact if contact else Traffic.new()._contact_mesh()
 shade.scale=Vector3(2.97,1.,5.56)
 shade.position.y=.023
 shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(shade)
 beam=SpotLight3D.new()
 beam.position=Vector3(0.,.73,-2.46)
 beam.rotation.x=-.115
 beam.light_color=Color("ffecc3")
 beam.light_specular=.21
 beam.light_energy=1.9
 beam.spot_angle=39.
 beam.spot_range=12.
 beam.spot_attenuation=1.3
 beam.visible=false
 add_child(beam)

func finish(colour):
 if paint==colour:return
 paint=int(colour)
 coating.set_shader_parameter("paint",Color(PAINTS[paint]))

func motion(steer,brake,lit):
 body.rotation.z=.028*steer
 body.rotation.x=.012 if brake else 0.
 coating.set_shader_parameter("brake",brake)
 coating.set_shader_parameter("lit",lit)
 beam.visible=lit
