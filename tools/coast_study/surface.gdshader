shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int role;
uniform int hour;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
uniform float variant=0.;
varying vec3 w;
varying vec3 p;
varying vec3 ref;
bool like(vec3 col,vec3 c){return distance(col*255.,c)<6.1;}
void vertex(){
 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 p=VERTEX;
 ref=clamp(COLOR.rgb,vec3(.0),vec3(1.));
}
float hash(vec2 u){return fract(sin(dot(u,vec2(25.17,57.87)))*1537.513);}
void fragment(){
 vec3 c=ref;
 vec3 v=pow(max(c,vec3(.00005)),vec3(1./2.4))*1.055-.055;
 vec3 glow=vec3(0.);
 float dark=hour==2?1.:(hour==1?.33:0.);
 float rough=.676;
 float met=0.;
 vec2 uv=vec2(w.x*.85+w.z,w.y+w.z*.13-w.x*.37);
 float g=texture(grain,uv*.48).r-.5;
 float b=texture(grain,uv*2.71).r-.5;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 if(role==1){
  // automotive paint, smoked safety glass, chrome, bare rubber and lamp lenses
  if(like(v,vec3(18,98,104))||like(v,vec3(11,70,77))||like(v,vec3(35,121,128))){
   c*=.86;
   if(variant>.2)c=mix(vec3(.21,.046,.022),vec3(.32,.27,.199),variant>.6?1.:0.);
   met=.55;rough=.188+b*.07;CLEARCOAT=.94;CLEARCOAT_ROUGHNESS=.105;
  }else if(like(v,vec3(206,191,167))||like(v,vec3(179,163,137))||like(v,vec3(230,219,198))){met=.45;rough=.21;CLEARCOAT=.85;CLEARCOAT_ROUGHNESS=.158;
  }else if(like(v,vec3(27,48,59))||like(v,vec3(41,68,82))){
   rough=.113;met=.46;c*=.64;CLEARCOAT=.87;CLEARCOAT_ROUGHNESS=.12;
  }else if(like(v,vec3(255,52,37))||like(v,vec3(191,27,26))){
   float f=step(.6,c.r);
   glow=vec3(1.,.004,.001)*(.036+1.5*dark)*(.32+f);
   met=.23;rough=.204;
  }else if(like(v,vec3(255,243,212))){glow=vec3(1.,.82,.54)*(.14+2.987*dark);rough=.14;
  }else if(like(v,vec3(255,151,45))){glow=vec3(1.8,.39,.02)*dark;rough=.14;
  }else if(v.r>.47 && !like(v,vec3(242,232,199))){met=.875;rough=.19+b*.13;}
  else if(v.b>.18){met=.31;rough=.372;}
 }else if(role==2){
  // architectural lights share one palette across the waterfront
  if(like(v,vec3(255,66,125))){glow=vec3(1.,.018,.14)*(dark*6.1+.075);}
  else if(like(v,vec3(74,255,242))){glow=vec3(.009,.834,1.)*(dark*4.781+.088);}
  else if(like(v,vec3(255,226,160))){glow=vec3(1.,.56,.185)*dark*3.;}
  else if(like(v,vec3(34,67,88))||like(v,vec3(54,97,118))||like(v,vec3(84,131,150))||like(v,vec3(241,180,115))||like(v,vec3(255,226,168))){
   float warm=step(.71,v.r);
   float lit=hash(floor(vec2(w.x+w.z+.31,w.y-.43)/vec2(3.87,3.13)));
   c=vec3(.026,.059,.076)*(.62+.72*lit);
   rough=.155;met=.51;
   vec3 lineofsight=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
   float u=w.x+w.z+(lineofsight.z+lineofsight.x)*1.34;
   float y=w.y-lineofsight.y*1.34;
   vec2 room=fract(vec2(u*.288,y*.318));
   float shutter=.38+.26*step(.21,room.x)+.18*step(.16,room.y)+.17*sin(u*32.);
   float top=smoothstep(.715,.99,room.y);
   float lamp=1.-smoothstep(.0,.15,distance(room,vec2(.41,.696)));
   float office=(.31+shutter*.45+top*.27+lamp*1.58);
   float slats=step(.61,fract(w.y*8.55))*step(.6,lit);
   c*=office+.15*slats;
   glow=mix(vec3(1.,.495,.24),vec3(.38,.625,.87),step(.887,lit))*dark*(warm*.586+step(.84,lit)*.32)*(.71+.3*lit)*office*(1.-.36*slats);
  }else{c*=(.736+g*.55+b*.23)*(.73+.27*smoothstep(.09,1.05,p.y));}
 }else if(role==3){
  c*=.87+.357*g+.175*b;
  rough=.536;
  if(v.g>v.r*.88&&v.g>v.b*1.15){BACKLIGHT=c*.53; c*=vec3(.98,.93,.84);}
 }else{
  c*=.861+g*.535+b*.23;
  if(role==6 && v.g>v.r*1.1 && v.b>v.r*1.06){
   if(variant>.5)c=c.g*vec3(1.75,.457,.312);
   if(variant>1.5)c=c.r*vec3(.31,.4,1.08);
  }
  if((role==5&&like(v,vec3(255,241,193)))||(role==4&&like(v,vec3(255,223,148))))glow=vec3(1.,.674,.33)*(.24+dark*7.1);
  if(like(v,vec3(57,255,152)))glow=vec3(.02,3.,1.17);
  if(role==4 && p.z>1.13&&p.z<1.8&&p.y>.72&&p.y<2.59&&abs(p.x)>1.)glow+=ref*vec3(.285,.141,.048);
  if(role==4 && p.z>2.08&&p.y>3.1&&v.r>.87)glow=ref*.96*dark;
  if(role==5&&abs(v.r-v.b)<.073){met=.57;rough=.39;}
 }
 ALBEDO=OUTPUT_IS_SRGB?pow(max(c,vec3(.0)),vec3(.45455)):c;
 METALLIC=met;
 ROUGHNESS=rough;
 EMISSION=OUTPUT_IS_SRGB?pow(glow,vec3(.48)):glow;
}
