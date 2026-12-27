shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float seconds;
uniform float crest_z;
uniform vec4 keel; // centre of wake, power and drift
uniform vec2 heading;
uniform vec3 flyer;
varying vec3 pos;
varying vec2 slope;
varying float foam;

// Mirror Race.water_height, including the shoulders of the breaking wave.
void vertex(){
 vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 float depth=clamp((78.+p.y)/6.,0.,1.);
 float shoulder=p.y-crest_z-.32*sin(.55*p.x);
 float crest=1.05*exp(-.48*shoulder*shoulder);
 vec2 phase=vec2(.69*p.x+.31*p.y,1.14*p.y)+seconds*vec2(1.8,2.7);
 vec2 w=vec2(.06,.095);
 vec2 grad=cos(phase)*w;
 VERTEX.y=(dot(sin(phase),w)+crest)*depth;
 slope=depth*(vec2(grad.x*.69,dot(grad,vec2(.31,1.14)))+
              crest*shoulder*vec2(.169*cos(.55*p.x),-.96));
 foam=crest*depth;
 pos=vec3(p.x,VERTEX.y,p.y);
}
void fragment(){
 float t=seconds;
 vec2 p=pos.xz;
 vec3 diff=CAMERA_POSITION_WORLD-pos;
 float d=length(diff);
 vec3 ray=normalize(diff);
 float chop=sin(p.x*.64+p.y*.8+1.55*t)+sin(p.x*.29-p.y*1.2-1.3*t);
 float a=sin(p.y*3.4+p.x*.83+2.*t+chop);
 float b=sin(p.y*6.+p.x*3.4-2.3*t+2.*a);
 float ripple=(a*.62+b*.38)*(1.-.7*smoothstep(11.,77.,d));
 vec3 n=normalize(vec3(-slope.x+.098*ripple,1.,-slope.y+.13*ripple));
 float fresnel=pow(1.-max(0.,dot(n,ray)),3.);
 float sand=80.+p.y+.17*chop+.12*sin(p.x*.47+t);
 vec3 water=mix(vec3(.40,.89,.78),vec3(.003,.49,.72),smoothstep(.5,45.,sand));
 water+=vec3(.10,.14,.16)*(.53*ripple+.22*chop+pos.y);
 water=mix(water,vec3(.68,.88,.97),.78*fresnel);
 float shine=dot(reflect(-ray,n),normalize(vec3(-.5,.78,-1.)));
 water+=vec3(1.,.926,.753)*(.25*smoothstep(.91,.991,shine)+.62*smoothstep(.982,.999,shine));
 vec2 q=p-keel.xy;
 float v=dot(q,heading);
 float w=abs(dot(q,vec2(heading.y,-heading.x))+.17*ripple);
 float wake=keel.z*clamp(v+.1,0.,1.)*(1.-smoothstep(1.5,9.,v));
 float side=abs(w-(.4+.27*v));
 float froth=wake*(1.-smoothstep(.07,.56,side)+.47*(1.-smoothstep(.1,1.7,w)));
 froth=clamp(froth+.15*ripple,0.,1.);
 float crest=smoothstep(.68,.97,foam+.09*chop+.17*ripple);
 float bank=1.-smoothstep(.0,.67,abs(sand-1.-.4*sin(t*2.+p.x*.97))-.17*ripple);
 water=mix(water,vec3(.93,1.,.96),max(max(crest,bank),froth));
 float shade=1.-smoothstep(.17,1.0,length(q*vec2(1.1,.56)));
 float parachute=1.-smoothstep(.1,2.1,length((p-flyer.xy)*vec2(.7,1.)));
 water*=1.-.38*shade-.24*parachute*flyer.z;
 ALBEDO=mix(water,vec3(.69,.86,.94),smoothstep(75.,185.,d));
}
