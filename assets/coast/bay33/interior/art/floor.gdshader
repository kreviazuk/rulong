shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform int finish;
varying vec2 floor_point;
varying vec3 tint;
varying flat int zone;

void vertex() {
 floor_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 zone=int(round(COLOR.a*10.));
 tint=COLOR.rgb;
}

float hash21(vec2 p) {
 vec3 b=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 b+=dot(b,b.yzx+33.33);
 return fract((b.x+b.y)*b.z);
}

void fragment() {
 vec2 p=floor_point+vec2(9.,6.);
 vec3 color=tint;
 float rough=.69;
 // Each course continues through adjacent cells, including rotated cuts.
 if(finish==2 || (finish==0 && (zone==3 || zone==4))) {
  vec2 tile=p*1.5;
  vec2 xy=fract(tile)-.5;
  vec2 cell=floor(tile);
  float alternate=mod(cell.x+cell.y,2.);
  vec2 dist=.5-abs(xy);
  float seam=smoothstep(.0,.027,min(dist.x,dist.y));
  float fleck=hash21(floor(p*24.));
  color=mix(color,vec3(.988,.948,.83),alternate*.65);
  color=mix(vec3(.67,.58,.49),color,seam);
  if(finish==2){
   float diamond=abs(dist.x)+abs(dist.y);
   float edge=1.-smoothstep(.132,.162,diamond);
   vec3 inlay=mix(vec3(.21,.44,.48),vec3(.78,.53,.32),smoothstep(.079,.094,diamond));
   color=mix(color,inlay,edge);
   color*=.98+.055*fleck;
  }
  rough=.36;
 } else {
  float width=finish==1?.28:.34;
  vec2 board=vec2(p.x/2.41,p.y/width);
  board.x+=.37*floor(board.y);
  vec2 uv=fract(board);
  vec2 dist=min(uv,1.-uv);
  float variation=hash21(floor(board));
  float stripe=texture(grain,p*vec2(.16,4.1)+variation).r;
  float fine=texture(grain,p*vec2(.73,13.)).r;
  color*=.817+variation*.116+stripe*.135+fine*.071;
  float edge=min(dist.x*2.41,dist.y*width);
  color*=.75+.25*smoothstep(.0,.017,edge);
  rough=.55+fine*.12;
 }
 color*=.73+.27*smoothstep(.02,.62,p.y);
 ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
 ROUGHNESS=rough;
 SPECULAR=.22;
}
