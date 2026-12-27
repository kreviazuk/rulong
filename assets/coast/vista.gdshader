shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform int hour;
uniform int weather;
uniform bool blackout;
uniform bool ridge = false;
uniform bool spin = false;
uniform vec3 sun_dir;
varying vec3 tint;

// Shade the baked facets once per vertex, including the waterline shadow
// and atmospheric perspective. No shadow maps, light nodes or texture reads.
void vertex(){
 if(spin){
  float angle=TIME*.71+MODEL_MATRIX[3].x*.53;
  mat2 turn=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
  VERTEX.xy=turn*VERTEX.xy;
  NORMAL.xy=turn*NORMAL.xy;
 }
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 n=MODEL_NORMAL_MATRIX*NORMAL;
 float sun=max(dot(n,sun_dir),0.);
 float overcast=weather==2?.74:(weather==1?.55:(weather==3?.42:0.));
 vec3 ambient=hour==0?vec3(.51,.62,.74):(hour==1?vec3(.36,.28,.42):vec3(.041,.064,.142));
 vec3 direct=hour==0?vec3(.76,.68,.52):(hour==1?vec3(1.12,.42,.17):vec3(.124,.143,.31));
 vec3 mist=hour==0?vec3(.70,.88,.94):(hour==1?vec3(.86,.42,.38):vec3(.085,.081,.216));
 vec3 base=COLOR.rgb;
 vec3 c=base*(ambient*(.92+.22*n.y)+direct*sun*(1.-overcast));
 c*=mix(.53,1.,smoothstep(-.8,3.,world.y));
 float depth=distance(CAMERA_POSITION_WORLD,world);
 float haze=1.-exp(-max(depth-28.,0.)*(.00165+.0026*overcast));
 if(ridge){
  float valley=1.-smoothstep(0.,53.,world.y);
  haze=mix(haze,1.,.23+.19*valley);
  if(hour==0)mist=vec3(.45,.78,1.);
  if(base.r>.45)haze*=.42; // Keep the high snow line distinct.
 }else{
  haze*=.86;
 }
 if(!blackout && hour>0 && !ridge){
  // Reserved glTF swatches for cabin windows, lamps and navigation lights.
  float glow=hour==2?1.:.49;
  if(distance(base,vec3(1.,.6105,.1714))<.014)c+=glow*vec3(1.46,.46,.105);
  if(distance(base,vec3(1.,.799,.387))<.014)c+=glow*vec3(1.68,.88,.29);
  if(distance(base,vec3(1.,.117,.0595))<.014)c+=glow*vec3(1.74,.082,.019);
 }
 tint=mix(c,mist,min(haze,.94));
 if(OUTPUT_IS_SRGB)tint=pow(tint,vec3(.45455));
}
void fragment(){
 ALBEDO=tint;
}
