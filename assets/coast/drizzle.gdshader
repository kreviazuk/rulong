shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Share the seeded rain field with snow and the occasional windblown petal.
uniform int effect = 0;
uniform vec3 tint : source_color = vec3(1.);
varying float opacity;
void vertex(){
 float phase=dot(MODEL_MATRIX[3].xyz,vec3(.83,1.43,1.17));
 if (effect==0) {
  VERTEX.y-=mod(TIME*8.+phase,16.)-8.;
  opacity=.23;
 } else {
  float flutter=TIME*1.45+phase;
  float gust=effect==2 ? 1. : 0.;
  VERTEX*=mix(vec3(13.,.205,12.),vec3(29.,.23,8.),gust);
  VERTEX.x+=sin(flutter)*.49+gust*(mod(TIME*2.3+phase,8.)-4.);
  VERTEX.z+=cos(flutter*.8)*.42;
  VERTEX.y+=8.-mod(TIME*(1.+.31*sin(phase))+phase,16.);
  opacity=(.68+.23*sin(flutter))*smoothstep(1.15,2.7,distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz));
 }
}
void fragment(){
 ALBEDO=effect==0 ? vec3(.65,.78,.94) : tint;
 ALPHA=opacity;
}
