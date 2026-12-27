shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec3 tint;
varying flat int contact;

void vertex(){
 tint=COLOR.rgb;
 contact=int(COLOR.a>.5);
}

void fragment(){
 if(contact==1){
  vec2 offset=(UV-.5)*2.;
  float radius=dot(offset,offset);
  ALBEDO=tint;
  ALPHA=.52*(1.-smoothstep(0.,1.,radius));
 }else{
  float rim=1.-abs(dot(NORMAL,VIEW));
  float border=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
  float sheen=abs(UV.x-.26+UV.y*.64);
  float glint=1.-smoothstep(.09,.13,sheen);
  ALBEDO=mix(tint,vec3(1.),glint*.72);
  ALPHA=.115+.24*rim*rim+.1*glint+.22*(1.-smoothstep(.0,.04,border));
 }
}
