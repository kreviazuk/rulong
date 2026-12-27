shader_type spatial;
render_mode diffuse_lambert_wrap, cull_disabled;

// UV.x measures sewn panels and UV.y measures height from the mouth.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float lift = 1.;
uniform float flame = 0.;
uniform float valve = 0.;
uniform float dusk = 0.;
void vertex(){
 float t=UV.y;
 // Unfurl from the bottom. Keep the mouth open around the burner.
 float slack=(1.-lift)*smoothstep(0.,.21,t);
 float pleat=sin(UV.x*18.85+16.*t)*.051+sin(t*42.+UV.x*3.14159)*.069;
 VERTEX.xz*=1.-slack*(.48+.17*t+pleat);
 VERTEX.y*=1.-slack*(.72+pleat*.61);
 VERTEX.y-=.21*valve*smoothstep(.94,.999,t);
}
float stroke(float v,float width,float aa){
 return 1.-smoothstep(width-aa,width+aa,abs(v));
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 float t=UV.y;
 float seam=abs(fract(UV.x)-.5);
 float fw=clamp(fwidth(t),.0001,.02);
 float sw=clamp(fwidth(UV.x),.001,.24);
 float panel=mod(floor(UV.x),4.);
 vec3 ivory=vec3(1.,.78,.47);
 vec3 poppy=vec3(.93,.069,.038);
 vec3 gold=vec3(1.,.46,.052);
 vec3 jade=vec3(.012,.225,.24);
 vec3 ink=vec3(.015,.073,.107);
 vec3 c=panel==0.?gold:(panel==2.?poppy:ivory);
 // A scalloped valance follows the deep, embroidered equatorial belt.
 float valance=.458+.06*seam*seam*4.;
 if(t<valance)c=mix(c,poppy,.18);
 c=mix(c,ink,stroke(t-valance,.009,fw));
 c=mix(c,gold,stroke(t-valance,.005,fw));
 if(t>.517&&t<.735){
  c=jade;
  vec2 st=vec2(fract(.5*UV.x)-.5,(t-.626)*3.09);
  float a=atan(st.y,st.x);
  float r=length(st);
  float petal=.183-.069*cos(6.*a);
  float blossom=1.-smoothstep(petal-.5*sw,petal+.5*sw,r);
  c=mix(c,ivory,blossom);
  c=mix(c,gold,1.-smoothstep(.062,.072,r));
  float diamond=abs(st.y)+abs(abs(st.x)-.42);
  c=mix(c,gold,1.-smoothstep(.062,.074,diamond));
 }
 float band=abs(t-.626)-.109;
 c=mix(c,ink,stroke(band,.02,fw));
 c=mix(c,gold,stroke(band,.011,fw));
 c=mix(c,ivory,stroke(band+.003,.0025,fw));
 if(t<.129||t>.955)c=jade;
 if(t<.054||t>.986)c=ink;
 c=mix(c,gold,stroke(t-.124,.009,fw)+stroke(t-.954,.008,fw));
 float hem=stroke(seam-.5,.012,sw);
 float folds=smoothstep(.34,.51,seam);
 float ripstop=texture(grain,UV*vec2(.71,4.5)).r;
 c*=1.01+.105*(ripstop-.5)-.13*folds-.18*hem;
 float rim=pow(1.-max(dot(NORMAL,VIEW),0.),3.);
 vec3 glow=c*(vec3(.097,.075,.051)+(.065+.11*dusk)*rim);
 glow+=c*vec3(1.24,.87,.46)*flame*(1.-smoothstep(.0,.59,t));
 ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
 EMISSION=OUTPUT_IS_SRGB?pow(glow,vec3(.73)):glow;
 ROUGHNESS=.77;
 SPECULAR=.19;
}
