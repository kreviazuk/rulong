shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec2 heat;
uniform bool steak;
uniform bool burnt;
uniform bool breakfast;
varying float contact;
varying vec3 point;
void vertex() {
 point=VERTEX;
 // At rest the lower side sits against the griddle.
 contact=smoothstep(-.02,.02,NORMAL.y);
}
void fragment() {
 vec3 raw=COLOR.rgb;
 float cooked=mix(heat.x,heat.y,contact);
 if(steak) {
  // A pink centre rim, changing cut surfaces and irregular char bands.
  float edge=smoothstep(.029,.041,abs(point.y));
  float t=smoothstep(.01,.7,cooked)*(.74+.26*edge);
  vec2 q=point.xz*mat2(vec2(.94,.34),vec2(-.34,.94));
  float grain=sin(point.x*213.+cos(point.z*61.))*sin(point.z*289.);
  float bar=smoothstep(.53,.98,cos(q.x*121.+grain*.25));
  float crossbar=smoothstep(.71,.97,cos(q.y*105.+grain*.23));
  raw=mix(raw,vec3(.68,.305,.119)*(1.03+grain*.122),t);
  raw*=1.-(.41*bar+.23*crossbar)*edge*t;
 } else {
  vec3 baked=mix(vec3(1.),vec3(.98,.68,.41),min(1.,cooked*1.32));
  if(breakfast && raw.g>.72 && raw.b>.56){
   // Albumen sets to a cooler porcelain white, not toasted orange.
   raw=mix(vec3(.81,.81,.76),vec3(.98,1.,1.),smoothstep(.0,.64,max(heat.x,heat.y)));
  } else {
   raw*=baked;
  }
 }
 if(burnt)raw=mix(raw,vec3(.106,.047,.029),.87);
 ALBEDO=OUTPUT_IS_SRGB?raw:pow(raw,vec3(2.2));
 ROUGHNESS=.49;
 SPECULAR=.32;
}
