shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Angles in radians. No TIME here: wheels, controls and prop stop with the game.
uniform vec4 drive;
uniform vec4 surfaces;
uniform float far_limit = 235.;
varying float coverage;
varying flat int finish;

mat2 turn(float a){
 return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex(){
 // Joint and paint codes match the single indexed surface baked by skipper.py.
 int code=int(round(UV.x));
 int joint=code%10;
 finish=code/10;
 float depth=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
 coverage=1.-smoothstep(.85*far_limit,far_limit,depth);
 if(joint==1){
  mat2 spin=turn(drive.x);
  vec2 hub=vec2(0.,.857);
  VERTEX.xy=hub+spin*(VERTEX.xy-hub);
  NORMAL.xy=spin*NORMAL.xy;
 }else if(joint==2 || joint==3 || joint==4){
  vec2 hub=joint==2 ? vec2(.156,0.) : vec2(.122,-1.237);
  if(joint!=4){
   mat2 roll=turn(joint==2 ? drive.y : drive.z);
   VERTEX.yz=hub+roll*(VERTEX.yz-hub);
   NORMAL.yz=roll*NORMAL.yz;
  }
  if(joint!=2){
   mat2 steer=turn(drive.w);
   VERTEX.zx=hub.yx*vec2(1.,0.)+steer*(VERTEX.zx-hub.yx*vec2(1.,0.));
   NORMAL.zx=steer*NORMAL.zx;
  }
 }else if(joint>=5 && joint<=7){
  vec2 hinge=vec2(.62+.062*abs(VERTEX.x),.125);
  float deflect=joint==5 ? surfaces.x : surfaces.y*sign(VERTEX.x);
  if(joint==7){
   hinge=vec2(1.03,2.117);
   deflect=surfaces.z;
  }
  mat2 tilt=turn(deflect);
  VERTEX.yz=hinge+tilt*(VERTEX.yz-hinge);
  NORMAL.yz=tilt*NORMAL.yz;
 }else if(joint==8){
  mat2 yaw=turn(surfaces.w);
  vec2 pivot=vec2(2.215,0.);
  VERTEX.zx=pivot+yaw*(VERTEX.zx-pivot);
  NORMAL.zx=yaw*NORMAL.zx;
 }
}

void fragment(){
 float threshold=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
 if(coverage*smoothstep(.25,.85,length(VERTEX))<=threshold)discard;
 vec3 c=COLOR.rgb;
 float rough=.38;
 float metal=.09;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 if(finish==1){
  // The sloped glazing picks up a broad highlight from the sky above the bay.
  vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
  float sky=smoothstep(-.08,.33,ray.y);
  c*=mix(vec3(.29,.34,.43),vec3(1.24,1.53,1.49),sky);
  c+=vec3(.18,.26,.31)*pow(1.-max(0.,dot(VIEW,NORMAL)),3.);
  rough=.139;
  metal=.31;
 }else if(finish==2){
  metal=.66;
  rough=.223;
 }else if(finish==3){
  metal=0.;
  rough=.82;
 }
 ALBEDO=OUTPUT_IS_SRGB ? pow(c,vec3(.45455)) : c;
 METALLIC=metal;
 ROUGHNESS=rough;
}
