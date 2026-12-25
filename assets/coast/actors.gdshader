shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

// One skinned surface per walker. Material classes 0 to 7 come from faces.py.
// mini_detail.py stores local eye coordinates in the fraction of UV.x and UV.y.
uniform int role;
uniform int hour;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float variant=0.0;
// Alpha zero keeps the original paint on the family and named residents.
uniform vec4 street_coat : source_color = vec4(0.0);
uniform vec4 street_hair : source_color = vec4(0.0);
// Linear RGB. Only Alex's own material enables these swatches.
uniform bool dress_alex=false;
uniform vec3 alex_coat;
uniform vec3 alex_sleeves;
uniform vec3 alex_shorts;
uniform vec3 alex_pack;
uniform vec3 alex_shoes;
uniform vec4 alex_locks=vec4(0.0);
uniform int alex_cut=0;
varying vec3 tint;
varying vec3 local;
varying flat int kind;
varying vec2 cornea;
varying float closure;
void vertex(){
 kind=int(floor(UV.x*16.0));
 tint=COLOR.rgb;
 local=VERTEX;
 if(kind==13 && dress_alex){
  // mini_alex stores linear 8-bit colours. Keep its buttons, soles and trim.
  vec3 swatch=round(COLOR.rgb*255.0);
  if(swatch==vec3(255.,139.,19.))tint=alex_coat*1.12;
  else if(swatch==vec3(255.,116.,4.))tint=abs(VERTEX.x)>.19?alex_sleeves:alex_coat;
  else if(swatch==vec3(175.,82.,5.))tint=alex_coat*.68;
  else if(swatch==vec3(255.,125.,15.))tint=alex_coat;
  else if(swatch==vec3(9.,24.,45.))tint=alex_shorts;
  else if(swatch==vec3(29.,48.,68.) || swatch==vec3(35.,55.,74.))tint=alex_shorts*1.36;
  else if(swatch==vec3(250.,237.,192.))tint=alex_shoes;
  else if(swatch.r<=9. && swatch.g>=35. && swatch.b>=36.)tint=alex_pack*clamp(swatch.g/67.,.52,1.62);
 }
 if(kind==14 && alex_locks.a>0.)tint=alex_locks.rgb*clamp(COLOR.b*15.,.72,1.4);
 if(kind==14 && alex_cut>0){
  VERTEX.y-=max(0.,VERTEX.y-1.48)*(alex_cut==1?.38:.22);
  if(alex_cut==1)VERTEX.y+=max(0.,1.4-VERTEX.y)*.45;
 }
 // Studio curls and ponytails have no material-class UV. Keep the gold tie.
 if(kind==0 && alex_cut>=2 && COLOR.b>COLOR.r){
  tint=alex_locks.rgb*(COLOR.b>.20?1.23:1.);
 }
 if(street_coat.a>0.0){
  if(kind==13 && max(tint.g,tint.b)>.22 && tint.b>tint.r*1.16){
   tint=street_coat.rgb*clamp(max(tint.g,tint.b)*2.1,.35,1.2);
  }
  if(kind==14)tint=mix(tint,street_hair.rgb*(.55+length(tint)),.82);
 }
 cornea=vec2((fract(UV.x*16.)-.5)*3.224,(UV.y-.5)*2.7273);
 if(kind==2 && UV.y>.501){
  float swing=UV.y-.5;
  VERTEX.x+=swing*.038*sin(TIME*3.8-swing*2.3);
  VERTEX.z+=swing*.010*sin(TIME*7.6-swing*2.3);
 }
 closure=0.;
 if((kind>=3 && kind<=6) || (kind>=8 && kind<=10)){
  // The entire eye, including both catchlights, must close on one beat.
  float offset=kind>=8?(kind==10?1.74:.28):(VERTEX.y>1.3?.28:1.74);
  float phase=mod(TIME+offset+variant*.73,4.31+variant*.39);
  float blink=1.-smoothstep(.022,.096,abs(phase-2.83));
  if(kind>=8)closure=blink;
  else VERTEX.y-=(UV.y-.5)*.05*blink;
 }
}
// One curved surface per eye. Filter the painted boundaries in screen pixels
// so distant glints and lashes cannot intersect, z-fight or shimmer.
vec3 paint_eye(vec2 p,float aa,vec3 skin,bool amber){
 float rim=1.-smoothstep(1.-aa,1.+aa,length(p));
 float iris=1.-smoothstep(.818-aa,.818+aa,length(p*vec2(1.,.91)));
 float pupil=1.-smoothstep(.645-aa,.645+aa,length((p-vec2(.0,.127))*vec2(1.,.925)));
 float crescent=smoothstep(.04,.79,-p.y);
 vec3 ink=vec3(.021,.012,.024);
 vec3 base=amber?vec3(.132,.033,.013):vec3(.013,.066,.11);
 vec3 light=amber?vec3(.71,.20,.054):vec3(.047,.375,.41);
 vec3 shade=mix(ink,mix(base,light,crescent),.88*(1.-smoothstep(.689-aa,.784+aa,length(p))));
 vec3 colour=mix(vec3(.93,.836,.787),mix(shade,ink,pupil),iris);
 float seam=.146*(1.-p.x*p.x);
 float gap=1.22*(1.-closure);
 float open_eye=1.-smoothstep(gap-aa,gap+aa,abs(p.y-seam*closure));
 float line=abs(p.y-mix(.87-.48*p.x*p.x,seam,closure));
 float width=amber?.076:.061;
 float lash=(1.-smoothstep(width-aa,width+aa,line))*(1.-smoothstep(.65,1.08,abs(p.x)));
 colour=mix(mix(skin,colour,rim*open_eye),ink,lash);
 float glint=1.-smoothstep(.232-aa,.232+aa,length((p-vec2(-.21,.37))*vec2(.88,1.)));
 glint+=1.-smoothstep(.097-aa,.097+aa,length((p-vec2(.24,-.337))*vec2(.92,1.)));
 return mix(colour,vec3(1.,.98,.936),min(glint,1.)*open_eye*(1.-closure));
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec3 c=tint;
 float rough=.74;
 float spec=.16;
 float fill=hour==0?.052:(hour==1?.091:.136);
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 float edge=0.;
 float softbox=0.;
 if(kind>=8){
  // Soft painted wood and lacquered eyes. Keep the warm bounce when the
  // café awning shades the features, without whitening the dark lashes.
  if(kind<=10){
   float aa=clamp(.48*length(fwidth(cornea)),.009,.275);
   c=paint_eye(cornea,aa,c*vec3(.92,.72,.75),kind==9);
   rough=.58;
   spec=.07;
   edge=.034;
   fill*=2.2;
  }else{
   rough=kind==14?.53:.79;
   spec=kind==14?.29:.085;
   edge=kind==12?.034:.018;
   fill*=kind==12?2.2:1.6;
   if(kind==12)c*=vec3(.92,.72,.75);
   if(kind==13){
    vec2 fabric=local.xy+local.z*vec2(.43,.66);
    c*=.89+.074*(texture(grain,fabric*2.1).r-.53);
    if(c.r>c.g*1.8 && c.g>c.b*6.)c.g*=.78;
   }
   if(kind==14){
    // A broad warm reflection follows the curved locks in close-ups.
    vec3 highlight=normalize(VIEW+vec3(-.87,.99,-.28));
    softbox=pow(max(dot(NORMAL,highlight),0.),13.)*(hour==0?.28:.17);
    edge=.034;
   }
   if(kind==13 && role==6 && c.g>c.r*1.45 && c.b>c.r*1.16){
    if(variant>.5)c=c.g*vec3(1.67,.457,.312);
    if(variant>1.5)c=c.g*vec3(.31,.55,1.08);
   }
  }
 }else if(kind==1){
  // Warm, broad bounce on the shadow side of faces and fingers.
  c*=vec3(.808,.722,.711);
  rough=.73;
  spec=.11;
  edge=.035;
  fill*=3.1;
 }else if(kind==2){
  rough=.52;
  spec=.27;
  edge=.024;
  fill*=1.35;
 }else if(kind>=3 && kind<=6){
  rough=.4;
  spec=.09;
  if(kind==3)fill*=.93;
  if(kind==6)fill=.83;
 }else if(kind==7){
  rough=.58;
  spec=.13;
  fill*=1.57;
 }else{
  if(role==6 && c.g>c.r*1.45 && c.b>c.r*1.16){
   if(variant>.5)c=c.g*vec3(1.75,.457,.312);
   if(variant>1.5)c=c.r*vec3(.31,.4,1.08);
  }
  vec2 woven=local.xy+local.z*vec2(.45,.64);
  c*=.895+.057*(texture(grain,woven*1.71).r-.5);
  edge=.015;
 }
 // A diffuse edge light from the upper left models the silhouette even
 // in the awning shadow, where the key light cannot reach the hair.
 float backlight=pow(max(0.,dot(NORMAL,vec3(-.71,.68,.18))),4.);
 if(kind>=8){
  float gain=kind==14?.48:(kind==13?.20:.12);
  softbox+=backlight*gain*(hour==0?1.:.62);
  if(kind==14)softbox+=.15*rim*smoothstep(-.25,.51,NORMAL.y);
 }
 vec3 bounce=c*fill+(rim*edge+softbox)*vec3(1.,.78,.56);
 ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
 EMISSION=OUTPUT_IS_SRGB?pow(bounce,vec3(.73))*.70:bounce;
 ROUGHNESS=rough;
 SPECULAR=spec;
}
