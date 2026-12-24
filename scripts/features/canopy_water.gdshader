shader_type spatial;
render_mode unshaded;

uniform float wind;
uniform vec3 rim;
uniform vec3 distant;
uniform vec3 sun;
uniform vec3 moon;
uniform float dusk;
uniform float cover;
uniform float night;
uniform int season;
uniform bool rain;
varying vec2 point;
varying float glint;

void vertex() {
 // The lagoon is a single plane with separate little strips of foam.
 // Keep them just above the plane while the swells drift.
 point = VERTEX.xz;
 glint = 0.;
 if (VERTEX.y > -1.476) {
  float cycle = TIME*1.5+dot(VERTEX.xz,vec2(.26,1.14));
  VERTEX.x += (.13+.16*wind)*sin(cycle);
  VERTEX.z += .11*cos(cycle*.66);
  glint = (.38+.3*sin(cycle))*(.1+COLOR.r);
 }
}

void fragment() {
 vec3 sea = season==3 ? vec3(.33,.71,.82) : vec3(.09,.74,.79);
 if (rain) sea = mix(sea,vec3(.25,.43,.51),.58);
 float drift = sin(point.x*.95+point.y*.81+TIME*.57);
 float chop = sin(dot(point,vec2(1.56,-1.73))+TIME*1.2);
 float ridge = sin(5.7*point.y + drift*1.43 + TIME*1.7);
 float band = smoothstep(.81,1.,ridge)*smoothstep(-.3,.78,chop+drift*.53);
 float shore = max(abs(point.x)-33.4,abs(point.y)-26.4);
 float foam = 1.-smoothstep(.12,.39,abs(shore-2.1-.33*drift-.09*ridge));
 sea = mix(sea,vec3(.045,.38,.66),smoothstep(.5,18.,shore));
 sea = mix(sea,vec3(.055,.17,.36),night*.88);
 vec2 offset = point-CAMERA_POSITION_WORLD.xz;
 float depth = max(.01,length(offset));
 vec2 dir = offset/depth;
 float shore_light = 1.-smoothstep(.5,14.,shore);
 float sunlight = max(0.,dot(dir, normalize(sun.xz)));
 float moonlight = max(0.,dot(dir, normalize(moon.xz)));
 float shine = mix(sunlight,moonlight,night);
 float path = smoothstep(.965,.999,shine+.004*chop)*(1.-cover);
 vec3 light = mix(mix(vec3(.87,1.,.94), vec3(1.,.79,.42),dusk),vec3(.66,.86,1.),night);
 sea = mix(sea,rim,dusk*.27*(1.-.83*shore_light));
 sea = mix(sea,light,path*(.14+dusk*.22));
 float long_wave = sin(depth*3.1+chop+TIME*.87);
 band = mix(band,smoothstep(.62,1.,long_wave)*smoothstep(-.56,.78,drift),smoothstep(8.,31.,depth));
 float still = 1.-smoothstep(34.,70.,depth);
 sea = mix(sea,light,clamp(.34*foam+(.19+.65*path)*band*still+glint,0.,1.));
 ALBEDO = mix(sea,distant,smoothstep(22.,125.,depth));
}
