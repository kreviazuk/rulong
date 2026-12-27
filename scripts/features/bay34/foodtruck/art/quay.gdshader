shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
varying vec2 point;
uniform float clock;
uniform bool drizzle;

float hash(vec2 p) {
 vec3 q = fract(vec3(p.xyx)*.1031);
 q += dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
void vertex(){
 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
 vec2 grid=point*vec2(1.22,2.6);
 grid.x+=.5*mod(floor(grid.y),2.);
 vec2 edge=abs(fract(grid)-.5);
 float cracks=smoothstep(.474,.493,max(edge.x,edge.y));
 float grit=hash(floor(grid));
 vec2 p=point;
 float flicker=.0;
 if(drizzle){
  vec2 tile=floor(point*1.8);
  float f=fract(hash(tile)+clock*1.18);
  float r=length(fract(point*1.8)-.5);
  flicker=(1.-f)*(1.-smoothstep(.006,.035,abs(r-f*.46)));
 }
 float fuzz=sin(p.y*65.+sin(p.x*10.1+clock)*2.)*.54+sin(p.y*126.+sin(p.x*31.))*.37;
 p.x+=fuzz*.064+flicker*.13;
 float pole=abs(fract((p.x+.32)*.39)-.5);
 float street=1.-smoothstep(.035,.38,pole);
 float swath=exp(-abs(p.x)*.69);
 float pool=smoothstep(-.1,.5,sin(point.x*2.+point.y*.71)*sin(point.y*2.1)+.32+fuzz*.28);
 float inlay=(.7+.3*fuzz)*(.24+.76*pool)*(1.-cracks*.65);
 vec3 amber=vec3(.57,.238,.055);
 vec3 glint=mix(vec3(.056,.115,.29),amber,swath);
 glint+=street*street*mix(amber,vec3(.046,.33,.52),step(2.,abs(p.x)));
 ALBEDO=vec3(.092,.104,.158)*(.66+grit*.56)*(1.-cracks*.65);
 ROUGHNESS=.41-.19*pool;
 SPECULAR=.34;
 EMISSION=glint*inlay*.71+vec3(.19,.27,.4)*flicker*.46;
}
