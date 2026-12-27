shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

// x: local clock, y: dusk, z: mist, w: stop bar
uniform vec4 conditions;
uniform float range_m;
uniform float approach;
uniform float landing;
uniform float power_grid = 1.;
varying vec3 glow;
varying float decay;

void vertex(){
 vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 to_eye=CAMERA_POSITION_WORLD-pos;
 float d=max(length(to_eye),.01);
 float t=conditions.x;
 float dusk=conditions.y;
 float mist=conditions.z;
 float stop=conditions.w;
 float kind=UV2.x;
 float size=UV2.y;
 float gain=mix(.56,1.13,dusk)+mist*.16;
 vec3 warm=vec3(1.,.72,.39);
 vec3 stop_red=vec3(1.,.048,.012);
 glow=warm;
 if(kind<5.5){
  // Port, starboard, tail, upper rotating beacon and directional landing lamp.
  if(kind<1.5){
   glow=kind<.5 ? vec3(1.,.042,.018) : vec3(.02,1.,.44);
  }else if(kind<2.5){
   glow=vec3(.78,.9,1.);
  }else if(kind<3.5){
   float pulse=smoothstep(.54,1.,cos(t*5.45));
   glow=stop_red*(.12+1.87*pulse);
   size*=.69+.54*pulse;
  }else{
   float aim=dot(to_eye/d,-MODEL_MATRIX[2].xyz);
   glow=vec3(1.,.92,.73)*landing*smoothstep(-.1,.91,aim)*1.55;
  }
  gain+=.20;
 }else{
  gain*=power_grid;
  if(kind<6.5){
   glow=mix(vec3(.15,.58,1.),stop_red,stop)*.62;
  }else if(kind<7.5){
   glow=mix(vec3(.08,1.,.58),stop_red,stop);
  }else{
   // A rolling string of white approach lamps points towards the threshold.
   float pulse=smoothstep(.36,.95,cos(t*5.5-(pos.z+4.)*(-1.38)));
   glow=mix(warm*(.22+approach*(.39+1.35*pulse)),stop_red,stop);
  }
 }
 float extra=min(d*.007,.9);
 float fade=(1.-smoothstep(.76*range_m,range_m,d))*smoothstep(.38,.95,d);
 decay=fade*gain*exp(-d*(.003+.007*mist));
 vec2 offset=(UV*2.-1.)*(size*(1.+.42*mist)+extra);
 vec4 view=MODELVIEW_MATRIX*vec4(VERTEX,1.);
 view.xy+=offset;
 POSITION=PROJECTION_MATRIX*view;
}

void fragment(){
 float r2=dot(UV*2.-1.,UV*2.-1.);
 float halo=pow(max(0.,1.-r2),4.)*.32;
 float core=1.-smoothstep(.008,.06,r2);
 ALBEDO=glow;
 ALPHA=clamp((halo+core)*decay,0.,1.);
}
