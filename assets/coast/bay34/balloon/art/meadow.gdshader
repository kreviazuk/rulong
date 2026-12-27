shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 at=p.xz*2.;
 float r=length(at);
 float grass=texture(grain,at*8.).r;
 float patches=texture(grain,at*.91).r;
 vec3 green=mix(vec3(.085,.284,.042),vec3(.39,.65,.108),patches);
 vec3 c=green*(.84+.31*grass);
 if(p.y<.48)c=vec3(.21,.126,.079)*(.7+grass*.53);
 else{
  float a=atan(at.y,at.x);
  float d=max(.002,.5*fwidth(r));
  float border=1.-smoothstep(.018-d,.018+d,abs(r-.934));
  float stripe=smoothstep(.08,.14,fract(a*3.81972));
  c=mix(c,vec3(.99,.89,.52),border*stripe);
  float petal=.194+.063*sin(6.*a);
  float flower=1.-smoothstep(petal-d,petal+d,r);
  c=mix(c,vec3(.96,.91,.67),flower);
  c=mix(c,vec3(1.,.38,.01),1.-smoothstep(.063-d,.063+d,r));
 }
 ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
 ROUGHNESS=.96;
}
