shader_type spatial;
render_mode unshaded;

uniform bool pool;
uniform float clock;
uniform float dusk;
uniform float night;
varying vec2 point;

void vertex(){
 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
 vec2 p=point;
 float bend=sin(p.x*1.3+p.y*1.617+clock*1.46);
 float chop=sin(p.x*.81-p.y*2.78-clock*1.69);
 float waves=sin(p.y*6.92+chop+2.37*bend+clock*1.8);
 float shine=smoothstep(.76,.99,waves)*smoothstep(-.37,.91,chop+.66*bend);
 vec3 light=mix(vec3(.97,1.,.94),vec3(1.,.77,.39),dusk);
 light=mix(light,vec3(.56,.88,1.),night);

 if(pool){
  vec2 delta=abs(p-vec2(6.5,7.25));
  float edge=min(3.7-delta.x,2.2-delta.y);
  vec2 d=p-vec2(6.5,7.25);
  vec2 q=p+.044*vec2(chop,bend)+.019*vec2(waves,bend+chop);
  vec2 grid=abs(fract(q*3.5)-.5);
  float grout=smoothstep(.449,.50,max(grid.x,grid.y));
  float ripple=sin(q.y*12.-clock+bend+sin(q.x*9.));
  float web=cos(q.x*10.+q.y*3.+chop+sin(q.y*11.));
  float beads=pow(abs(.5*ripple+.5*web),6.);
  vec3 c=mix(vec3(.14,.64,.77),vec3(.38,.89,.86),.53+.27*bend+.19*chop);
  c+=vec3(.049,.087,.086)*grout+vec3(.15,.16,.16)*beads;
  c*=.67+.33*smoothstep(-.02,.39,edge);
  c=mix(c,vec3(.19,.91,.92),(1.-smoothstep(.0,.15,abs(edge-.092)))*.38);
  c=mix(c,vec3(.0,.29,.49)+.45*c,night*.75);
  float led=length(vec2(mod(d.x+1.1,2.2)-1.1,2.13-abs(d.y)));
  c+=(dusk*.47+night)*vec3(.28,.58,.67)/(1.+led*3.);
  vec2 ray=p-CAMERA_POSITION_WORLD.xz;
  float reflection=1.-smoothstep(-.15,.46,ray.y/max(.01,length(ray)));
  float posts=.72+.28*cos(q.x*4.+chop);
  c=mix(c,light,.18*reflection*posts+.56*shine);
  ALBEDO=c;
 }else{
  float r=length(p-vec2(0.,4.));
  float depth=length(p-CAMERA_POSITION_WORLD.xz);
  vec3 c=mix(vec3(.20,.79,.79),vec3(.16,.51,.73),smoothstep(15.,57.,r));
  c=mix(c,vec3(.38,.46,.68),.73*dusk);
  c=mix(c,vec3(.062,.19,.35),night);
  float spark=smoothstep(.944,.998,dot(normalize(p-CAMERA_POSITION_WORLD.xz),vec2(.6,.8))+.024*chop);
  float chop_far=smoothstep(.863,.99,sin(.63*p.x+2.21*p.y+bend))*smoothstep(.31,.86,chop);
  float sparkle=mix(shine,chop_far,smoothstep(22.,45.,depth));
  c=mix(c,light,.23*spark+sparkle*(.25+.46*spark));
  vec3 haze=mix(vec3(.75,.87,.91),vec3(.98,.74,.62),dusk);
  haze=mix(haze,vec3(.34,.42,.59),night);
  ALBEDO=mix(c,haze,smoothstep(51.,131.,depth));
 }
}
