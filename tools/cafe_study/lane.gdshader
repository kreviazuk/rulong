shader_type spatial;
render_mode diffuse_burley;
uniform vec2 alex;
uniform vec2 ruby;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 xyz;
void vertex() {
 xyz=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 COLOR.rgb=pow(max(COLOR.rgb,vec3(.001)),vec3(.51));
}
float falloff(vec2 at,vec2 size){
 vec2 q=at/size;
 return max(0.,1.-dot(q,q));
}
void fragment(){
 vec2 p=xyz.xz;
 vec3 grit=texture(grain,p*.76).rgb-.5;
 vec3 scatter=texture(grain,p*.26+vec2(.1,.44)).rgb-.5;
 float age=texture(grain,p*.12).r-.5;
 float road=smoothstep(4.02,4.1,p.y);
 vec3 base=COLOR.rgb;
 float noise=grit.r*.34 + scatter.r*.32+grit.g*.12 + scatter.g*.09+age*.44;
 base*=1.+noise*(.7+.64*road);
 base*=1.-smoothstep(.295,.41,scatter.b)*.1;
 // Slight recesses, traffic wear and pale quartz grains in the road.
 float kerb=1.-smoothstep(0.,.28,abs(p.y-3.86));
 float wear=smoothstep(.38,.84,abs(mod(p.y,2.)-1.));
 if (road>.5){
  if (base.r>.54) base*=smoothstep(-.35,-.04,scatter.r+grit.g*.14)*.5+.5;
  else base=mix(base,vec3(.48,.46,.42),.20+.06*wear);
 }
 float side=abs(mod(p.x+5.75,11.5)-5.75);
 float bed=1.-smoothstep(.75,1.46,abs(side-4.23)+max(p.y-.74,0.));
 float wall=1.-smoothstep(-.02,.97,p.y);
 float shade=1.-wall*.28-bed*.28-kerb*.21;
 shade-=.22*falloff(p-alex,vec2(.45,.29));
 shade-=.21*falloff(p-ruby,vec2(.33,.23));
 shade-=.21*falloff(p-vec2(3.43,2.91),vec2(1.07,.32));
 shade-=.26*falloff(p-vec2(-1.,1.2),vec2(.47,.42));
 shade-=.19*falloff(vec2(abs(p.x),p.y)-vec2(2.21,1.15),vec2(1.25,.58));
 shade-=.29*falloff(p-vec2(4.52,3.38),vec2(.53,.38));
 shade-=.29*falloff(p-vec2(-3.87,3.38),vec2(.53,.38));
 vec3 normal=normalize(vec3(-grit.g*.16,1.,-grit.b*.16));
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(normal.x,0.,normal.z));
 ALBEDO=base*max(shade,.29)*mix(.9,1.,road);
 ROUGHNESS=clamp(.81+age*.38+grit.b*.13,.64,1.);
 SPECULAR=.17;
}
