shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
uniform int hour;
uniform bool shell=false;
uniform vec2 dad;
uniform vec2 kid;
varying vec3 p;
varying vec3 tint;
void vertex(){
 p=VERTEX;
 tint=COLOR.rgb;
}
float shade(vec2 v,vec2 size){
 vec2 q=max(abs(v)-size,vec2(0.));
 return exp(-dot(q,q)*16.);
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec3 c=tint;
 float intensity=0.;
 float wood=step(1.23*c.b+.04,c.g)*step(1.28*c.g+.02,c.r);
 vec2 uv=vec2(p.x+p.z*.65,p.y+p.z);
 float fabric=texture(grain,uv*4.).r-.5;
 float streak=texture(grain,uv*vec2(.37,5.4)).r-.5;
 c*=1.+.092*fabric+.14*wood*streak;
 float ambient=1.;
 if(shell && p.y<=.004){
  vec2 floor_uv=vec2(p.x*.15,p.z*4.8);
  float grain_bend=.064*sin(p.x*1.43)+.021*fabric;
  c*=.96+.23*(texture(grain,floor_uv+vec2(0.,grain_bend)).r-.5)+.038*sin(84.*p.z+5.*streak);
  ambient-=.37*shade(p.xz-vec2(-4.38,.35),vec2(.81,.39));
  ambient-=.31*shade(p.xz-vec2(4.71,-2.54),vec2(.81,1.15));
  ambient-=.52*shade(p.xz-vec2(0.,-2.74),vec2(1.32,.49));
  ambient-=.35*shade(p.xz-vec2(1.66,.88),vec2(.38,.29));
  ambient-=.28*shade(p.xz-vec2(5.48,.62),vec2(.52,.42));
  ambient-=.24*shade(p.xz-vec2(-4.3,-3.34),vec2(1.68,.5));
  ambient-=.20*(1.-smoothstep(0.,.44,6.-abs(p.x)));
 }
 if(p.y<.10){
  ambient-=.46*shade((p.xz-dad)*vec2(1.15,1.6),vec2(.075,.031));
  ambient-=.39*shade((p.xz-kid)*vec2(1.66,2.08),vec2(.054,.036));
 }
 if(!shell && c.r>.86 && c.g>.56 && c.b<.61 && p.y>1.16){
  intensity=hour==2?.64:.095;
 }
 ambient*=.86+.14*smoothstep(.0,.20,p.y);
 c*=clamp(ambient,.20,1.);
 ALBEDO=OUTPUT_IS_SRGB?pow(max(c,vec3(0.)),vec3(.45455)):c;
 EMISSION=c*(intensity+.023);
 ROUGHNESS=.83-wood*.15;
 SPECULAR=.147;
}
