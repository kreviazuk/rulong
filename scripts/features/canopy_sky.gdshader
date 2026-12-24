shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform vec3 rim;
uniform vec3 zenith;
uniform vec3 sun;
uniform vec3 moon;
uniform vec3 distant;
uniform float cover;
uniform float night;
varying vec3 ray;

void vertex() {
 ray = (mat3(MODEL_MATRIX)*VERTEX);
}

// Stereographic coordinates avoid a seam when turning through north.
float stars(vec3 d) {
 vec2 p = d.xz / (1.0 + d.y) * 43.;
 vec2 cell = floor(p);
 vec3 h = fract(vec3(cell.xyx) * vec3(.1031,.1030,.0973));
 h += dot(h,h.yzx + 33.33);
 h = fract((h.xxy+h.yzz)*h.zyx);
 vec2 q = abs(fract(p) - .14 - .72*h.xy);
 float size = .018 + .051 * h.z;
 float star = 1.0 - smoothstep(size*.18, size + .044, length(q));
 if(h.z > .97) {
  star += .56 * (1.0-smoothstep(.0,.19,max(q.x,q.y)+min(q.x,q.y)*4.0));
 }
 return star * smoothstep(.60,.88,h.z) * (.70+.22*sin(TIME*2.+h.x*90.));
}

void fragment() {
 vec3 d = normalize(ray);
 float up = clamp(d.y,0.,1.);
 vec3 sky = mix(rim,zenith,1.-exp(-up*4.7));
 float ds = distance(d,sun);
 float dm = distance(d,moon);
 float clear = 1.-cover*.94;
 float daylight = clear * (1.-night) * smoothstep(-.05,.035,sun.y);
 sky += (vec3(1.,.68,.24)*exp(-ds*6.)*.64 + vec3(1.,.87,.49)*exp(-ds*18.)*.61)*daylight;
 sky = mix(sky,vec3(1.,1.,.86), (1.-smoothstep(.045,.049,ds))*daylight);
 if(night>.01 && d.y>0.0) {
  float strength = night*clear;
  sky += vec3(.87,.94,1.) * stars(d) * strength * smoothstep(.015,.15,d.y);
  sky += vec3(.36,.51,.86)*exp(-dm*12.0)*strength;
  float lunar = 1.-smoothstep(.037,.040,dm);
  vec3 tint = vec3(.99,.98,.86);
  vec2 local = (d.xy-moon.xy)*26.;
  tint -= vec3(.08,.074,.067)*(1.-smoothstep(.14,.22,length(local-vec2(-.34,.24))));
  tint -= vec3(.074,.064,.061)*(1.-smoothstep(.20,.26,length(local-vec2(.27,-.31))));
  sky = mix(sky,tint,lunar*strength);
 }
 ALBEDO = mix(distant,sky,smoothstep(-.002,.001,d.y));
}
