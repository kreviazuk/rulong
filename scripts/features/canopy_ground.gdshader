shader_type spatial;
render_mode diffuse_lambert;
uniform int season;
uniform bool rain;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec2 pavement;
varying float asphalt;
void vertex() {
 pavement=VERTEX.xz;
 vec3 base=COLOR.rgb;
 asphalt=0.;
 if (base.g > max(base.r,base.b)) {
  // Flower beds, lawns and ground cover use the seasonal grass palette.
  base=pow(max(base,vec3(.001)),vec3(.53));
  if (season == 0) base*=vec3(.91,.90,.79);
  if (season == 1) base*=vec3(.77,.86,.94);
  if (season == 2) base=mix(base,vec3(.85,.53,.22),.74);
  if (season == 3) base=mix(base,vec3(.70,.79,.89),.96);
 } else {
  asphalt=step(base.r,base.b);
  base=pow(max(base,vec3(.001)),vec3(.50));
  base=mix(base,vec3(dot(base,vec3(.3,.57,.13))),.28);
  base=mix(base,vec3(.415,.415,.44),asphalt*.58);
  if (season == 3 && VERTEX.y>.01 && VERTEX.y<.066 && base.r>.65 && base.b>.54 && base.b<.77) {
   float edge=abs(mod(VERTEX.z+4.,16.)-6.);
   base=mix(base,vec3(.74,.79,.89),.62+.25*smoothstep(.65,1.1,edge));
  }
 }
 if (rain && VERTEX.y<.1) base*=vec3(.76,.80,.87);
 COLOR.rgb=base;
}
void fragment() {
 vec2 p=pavement;
 float rough=texture(grain,p*.44).r-.5;
 float dust=texture(grain,p*2.36).r-.5;
 float shade=1.+rough*.145+dust*.12;
 // Match the 11.5 m storefront spacing and 16 m streets in art/bay.py.
 vec2 block=mod(p+vec2(5.75,10.),vec2(11.5,16.))-vec2(5.75,8.);
 float kerb=1.-smoothstep(.02,.25,abs(abs(block.y)-5.83));
 vec2 corner=max(abs(block)-vec2(3.21,2.14),vec2(0.));
 float wall=1.-smoothstep(.07,1.08,length(corner));
 float bed=1.-smoothstep(.25,1.33,abs(abs(block.x)-4.2)+max(abs(block.y)-1.65,0.));
 float lamp=1.-smoothstep(.02,.54,length(block-vec2(-3.26,5.48)));
 shade*=1.-.18*kerb-.34*wall-.27*bed-.26*lamp;
 ALBEDO=COLOR.rgb*shade*.95*(1.-.10*asphalt);
 ROUGHNESS=rain ? .47 : .84;
 SPECULAR=rain ? .39 : .14;
}
