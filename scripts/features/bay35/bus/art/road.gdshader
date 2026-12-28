shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D asphalt : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D bump : hint_normal,repeat_enable,filter_linear_mipmap;
uniform vec2 centre;
uniform vec2 across;
uniform bool wet;
varying vec2 pos;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float band(float x,float half_width){
 float aa=max(.001,fwidth(x))*.57;
 return 1.-smoothstep(half_width-aa,half_width+aa,abs(x));
}
// Reflect the camera ray to the lanterns' height, then stretch their
// highlights in the view direction and break them with the wet normal.
float lamp_image(vec2 world, vec2 eye, vec2 beam, float scatter) {
 float x=floor((world.x+3.)/12.)*12.+3.;
 float z=4.2*smoothstep(24.,44.,x)*(1.-smoothstep(44.,68.,x))-8.*smoothstep(102.,142.,x);
 z+=mix(-48.,-18.,step(-33.,world.y-z));
 vec2 offset=world-vec2(x,z+sign(world.y-z)*4.14);
 float w=dot(offset,vec2(beam.y,-beam.x))+scatter*.71;
 float h=dot(offset,beam);
 float blur=1.+.018*length(world-eye);
 return (1.-smoothstep(3.1,7.7,abs(h)))/(1.+12.*w*w/blur+h*h*.149);
}
void fragment(){
 vec2 uv=pos;
 uv.y-=4.2*smoothstep(24.,44.,uv.x)*(1.-smoothstep(44.,68.,uv.x))-8.*smoothstep(102.,142.,uv.x);
 vec2 rd=abs(mod(uv-vec2(32.,12.)+vec2(18.,15.),vec2(36.,30.))-vec2(18.,15.));
 float crossway=step(rd.x,rd.y);
 float s=mix(uv.x,uv.y,crossway);
 float lane=min(rd.x,rd.y);
 float dist=max(rd.x,rd.y);
 float dirt=texture(grain,pos*.58).r-.5;
 float fine=texture(grain,pos*2.91).r-.5;
 float puddle=texture(grain,pos*.087).r-.5;
 vec2 groove=texture(bump,pos*.197).rg*2.-1.;
 vec3 tarmac=texture(asphalt,pos*.197).rgb;
 if(OUTPUT_IS_SRGB)tarmac=pow(tarmac,vec3(2.2));
 vec3 paint=tarmac*.58+vec3(.023,.023,.026);
 float zebra=band(dist-4.44,.591)*band(mod(lane+.31,.62)-.31,.172)*band(lane,2.95);
 float edge=band(lane-3.098,.044)*step(3.4,dist);
 float divider=band(lane,.06)*band(mod(s,4.)-2.,1.16)*step(5.3,dist);
 float wear=smoothstep(-.396,.128,.16+dirt+fine*.41);
 paint=mix(paint,vec3(.972,.534,.096),divider*wear);
 paint=mix(paint,vec3(.934,.904,.772),max(zebra,edge)*wear);
 vec2 tile=uv*vec2(1.65,1.05);
 tile.y+=floor(tile.x)*.5;
 float seam=max(abs(fract(tile.x)-.5),abs(fract(tile.y)-.5));
 vec3 path=vec3(.46,.351,.257)*(1.-.34*smoothstep(.459,.493,seam));
 path*=1.+texture(grain,floor(tile)*.017).r*.29;
 vec2 g=abs(pos-vec2(86.,-33.));
 float lawn=step(g.x,14.)*step(g.y,11.)*step(1.84,min(g.x,g.y));
 path=mix(path,vec3(.257,.432,.113)*(1.+puddle),lawn);
 paint=mix(paint,path,smoothstep(3.34,3.36,lane));
 paint=mix(paint,vec3(.789,.716,.558),band(lane-3.43,.10));
 paint*=1.-.37*band(lane-3.284,.057);
 paint*=1.+dirt*.235+fine*.109+puddle*.183;
 vec2 delta=pos-centre;
 vec2 local=vec2(dot(delta,across),dot(delta,vec2(-across.y,across.x)));
 float shadow=1.-smoothstep(.025,.516,length(max(abs(local)-vec2(.823,2.48),vec2(0.))));
 vec3 gloss=vec3(0.);
 float water=0.;
 if(wet){
  water=clamp(.72+puddle*1.17+groove.x*.28+dirt*.61,.27,1.);
  vec3 eye=INV_VIEW_MATRIX[3].xyz;
  vec2 ray=pos-eye.xz;
  vec2 beam=normalize(ray+vec2(.0001));
  vec2 reflected=pos+ray*(2.525/max(eye.y,.49));
  float glare=lamp_image(reflected,eye.xz,beam,fine+dirt+groove.y*.49);
  // Fragmented warm spill beneath the kerb lights, blue sky at grazing angles.
  vec2 light=vec2(abs(mod(s+3.,12.)-6.)+dirt*.91,lane-3.72);
  float pool=1./(1.+dot(light,light)*.835);
  float streak=1./(1.+dot(light*vec2(.41,2.08),light*vec2(.41,2.08)));
  gloss=vec3(.96,.409,.114)*(pool*.149+streak*water*.313);
  gloss+=vec3(1.,.459,.117)*glare*water*(.66+fine*.65+groove.x*.26);
  vec2 cell=pos*1.64;
  float splash=fract(TIME*1.71+texture(grain,floor(cell)*.027).r*18.);
  float circle=length(fract(cell)-.5)-splash*.34;
  float ripple=(1.-smoothstep(.006,.035,abs(circle)))*(1.-splash);
  gloss+=vec3(.092,.106,.201)*ripple*water*water;
  gloss+=vec3(.116,.184,.306)*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.)*water;
  vec2 tail=(abs(local)-vec2(.831,3.14))*vec2(6.,1.37);
  if(local.y>2.67)gloss+=vec3(.39,.038,.012)*water/(1.+dot(tail,tail));
  gloss+=vec3(.46,.351,.142)*edge*.56;
 }
 ALBEDO=paint*(1.-.773*shadow)*(1.-water*.58);
 EMISSION=gloss*(1.-shadow);
 if(OUTPUT_IS_SRGB){
  ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.455));
  EMISSION=pow(max(EMISSION,vec3(.0)),vec3(.712));
 }
 NORMAL_MAP=vec3(.5+groove*(.247-.144*water),1.);
 ROUGHNESS=.917-.696*water;
 SPECULAR=.255;
}
