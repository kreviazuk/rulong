shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform bool high_contrast;
uniform vec2 walker;
uniform vec2 trolley;
varying vec3 pos;
varying vec3 local;
varying vec3 tint;
varying flat int kind;
varying vec3 normal_w;

void vertex(){
 pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
 local = VERTEX;
 normal_w = MODEL_NORMAL_MATRIX*NORMAL;
 tint = COLOR.rgb;
 kind = int(COLOR.a*10.+.5);
}

float hash(vec2 seed){
 vec3 p = fract(seed.xyx * vec3(.1031,.1030,.0973));
 p += dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}

// Rain trails stick to the outside of the glass, while the far skyline
// shifts slightly with the observer. No screen copy or reflection viewport.
vec3 window_view(vec2 uv, vec3 observer){
 vec2 pane=uv+observer.xy*.14;
 float h=clamp((pane.y-1.)*.28,0.,1.);
 vec3 sky=mix(vec3(.25,.47,.70),vec3(.065,.098,.244),h);
 for (int i=0; i<2; i++){
  float t=float(i);
  float x=pane.x*(1.38-t*.38)+t*4.;
  float height=1.56+hash(vec2(floor(x),t))*1.94-t*.70;
  if (pane.y<height){
   vec2 grid=vec2(x*4.,pane.y*5.6);
   float lit=hash(floor(grid));
   vec2 cell=abs(fract(grid)-.5);
   float dot_mask=1.-smoothstep(.19,.32,max(cell.x,cell.y));
   sky=mix(vec3(.10,.19,.35),vec3(.064,.105,.197),t);
   sky+=dot_mask*(lit>.80?vec3(.91,.56,.25):vec3(.04,.093,.154));
  }
 }
 vec2 streak=uv*vec2(31.,2.4);
 streak.y+=clock*.78;
 streak.x+=.52*streak.y;
 vec2 f=abs(fract(streak)-.5);
 float line=(1.-smoothstep(.03,.12,f.x))*(1.-smoothstep(.05,.30,f.y));
 sky+=.27*line*step(.86,hash(floor(streak)));
 return sky;
}

float pool(vec3 d){
 return 1./(1.+dot(d,d));
}

void fragment(){
 vec3 c=tint;
 vec3 n=normalize(normal_w);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
 float side=step(.65,abs(n.x));
 vec3 lamp=vec3(1.,.615,.274);
 vec3 warm=vec3(1.,.781,.564);
 float row=clamp(round((pos.z+5.)*.25),0.,2.)*4.-5.;
 float under=pool(vec3(max(0.,abs(pos.x)-1.45),pos.y-1.95,pos.z-row-.46)*1.92);
 float desk=pool((pos-vec3(6.55,1.39,2.78))*1.49);
 float reader=pool((pos-vec3(4.92,2.35,2.13))*.91);
 float table=pool(vec3(abs(pos.x-5.75)-.992,pos.y-1.2,pos.z+6.)*1.38);
 float sconces=pool(vec3(abs(pos.x)-1.71,pos.y-2.63,pos.z-row)*3.46);
 vec3 beam=warm*(.462*under+.329*reader)+lamp*(.622*desk+.77*sconces+.62*table);
 float edge=pow(1.-clamp(dot(n,eye),0.,1.),3.);
 vec3 glow=.024*edge*warm;
 float rough=.78;
 float spec=.17;
 if(kind==1 || kind==5){
  vec2 grain_uv=vec2(pos.x+pos.y*.31,pos.z+pos.y);
  grain_uv=mix(grain_uv,pos.yz,side);
  float wood=texture(grain,grain_uv*vec2(.37,2.9)).r;
  c*=.949+.113*wood;
  rough=.58;
  if(kind==5){
   // Floor runner, cast contact shadows and warm reflection under the sconces.
   vec2 plank=vec2(pos.x/1.88,pos.z/.38);
   plank.x+=floor(plank.y)*.43;
   vec2 seam=abs(fract(plank)-.5);
   c*=.89+.135*hash(floor(plank));
   c*=1.-.23*smoothstep(.479,.50,max(seam.y,seam.x));
   beam+=lamp*(.34*pool(vec3(max(0.,abs(pos.x)-1.4)*1.8,0.,(pos.z-row-.66)*1.54))+
                .37*pool(vec3((pos.x-5.62)*1.4,0.,pos.z-3.7)));
  }
 } else if(kind==2){
  rough=.32;
  spec=.69;
  glow+=.18*warm*(edge+.3);
 } else if(kind==3){
  glow=c;
  c=vec3(0.);
 } else if(kind==4){
  glow=window_view(vec2(mix(pos.x,pos.z,side),pos.y),eye);
  c=vec3(0.);
  spec=0.;
 } else if(kind==6){
  c*=.9+.19*texture(grain,local.xy*4.).r;
  beam+=vec3(.245);
  rough=.55;
  if(high_contrast)c=c*.35+vec3(0.,.027,.068);
 } else if(kind==7){
  glow+=c*(high_contrast?.99:.447);
 } else if(kind==8){
  c*=.8+.38*texture(grain,pos.xz*3.).r;
 }
 if(kind==8 || kind==5){
  float shade=.73*pool(vec3((pos.xz-walker)*vec2(4.7,6.4),0.));
  shade+=.62*pool(vec3((pos.xz-trolley)*vec2(2.89,4.46),0.));
  shade+=.69*pool(vec3(max(0.,abs(pos.x)-1.92)*7.,0.,(pos.z-row)*3.));
  shade+=.69*pool(vec3(max(0.,abs(pos.x-5.55)-1.15)*5.,0.,(pos.z-3.)*2.9));
  c*=1.-min(shade,.81);
 }
 // Godot Compatibility works in sRGB, Mobile and Forward+ expect linear.
 ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
 EMISSION=OUTPUT_IS_SRGB?glow+c*beam:pow(glow,vec3(2.2))+ALBEDO*beam;
 SPECULAR=spec;
 ROUGHNESS=rough;
}
