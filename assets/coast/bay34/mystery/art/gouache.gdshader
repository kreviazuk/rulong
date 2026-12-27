shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying float lift;

void vertex() {
 local=VERTEX;
 lift=clamp(NORMAL.y*.26+.72,.47,1.);
}

void fragment() {
 vec2 fibre=local.xy+local.z*vec2(-.31,.77);
 float fleck=texture(grain,fibre*2.7).r-.5;
 vec3 tint=COLOR.rgb;
 if(!OUTPUT_IS_SRGB){
 tint=mix(tint/12.92,pow((tint+.055)/1.055,vec3(2.4)),step(.04045,tint));
 }
 ALBEDO=tint*(.89+.16*lift+.086*fleck);
 ROUGHNESS=.67+.18*fleck;
 SPECULAR=.22;
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 EMISSION=tint*(.075+.135*rim);
}
