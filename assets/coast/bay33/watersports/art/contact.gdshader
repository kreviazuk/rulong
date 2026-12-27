shader_type spatial;
render_mode unshaded, depth_draw_never;
void fragment(){
 float d=length(UV-.5);
 ALBEDO=vec3(.38,.23,.19);
 ALPHA=.47*(1.-smoothstep(.035,.494,d));
}
