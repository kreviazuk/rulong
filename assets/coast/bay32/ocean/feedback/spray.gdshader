shader_type spatial;
render_mode shadows_disabled, depth_draw_never;

void fragment(){
 float facing=max(0.0,dot(NORMAL,VIEW));
 float mist=1.0-COLOR.r;
 NORMAL=normalize(mix(NORMAL,VIEW,mist*.86));
 ALPHA=COLOR.a*mix(smoothstep(.02,.72,facing),pow(facing,1.53),mist);
 EMISSION=vec3(.23,.29,.32)*mist;
 ALBEDO=vec3(.77,.95,1.);
 ROUGHNESS=.28;
}
