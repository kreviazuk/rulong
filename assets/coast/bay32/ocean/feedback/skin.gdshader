shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float bend;
uniform float kick;
uniform float phase;
uniform float size_m = 1.0;

void vertex(){
 // Bend along an arc of constant length. Animate the narrowing tail with
 // a travelling wave and rotate the normal into the local tangent frame.
 float z=VERTEX.z;
 float a=bend*z;
 float s=sin(a), c=cos(a);
 float h=VERTEX.y;
 if(abs(bend)>.0001){
  VERTEX.yz=vec2((c-1.0)/bend,s/bend)+vec2(c,s)*h;
 }
 float t=-z/size_m;
 float f=smoothstep(.12,1.44,t);
 float delay=phase-2.75*t;
 VERTEX.y+=kick*f*sin(delay);
 float slope=kick*f*2.75*cos(delay)/size_m;
 a-=slope;
 NORMAL.yz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*NORMAL.yz;
}

void fragment(){
 vec3 paint=COLOR.rgb;
 // Soft reflected sky on the wet flank.
 float rim=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.7);
 paint+=rim*vec3(.04,.075,.078);
 if(OUTPUT_IS_SRGB)paint=pow(paint,vec3(.45455));
 ALBEDO=paint;
 SPECULAR=.46;
 ROUGHNESS=.29;
}
