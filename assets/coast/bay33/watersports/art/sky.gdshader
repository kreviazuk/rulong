shader_type spatial;
render_mode cull_front, depth_draw_never, unshaded;
varying vec3 direction;
void vertex(){
 direction=VERTEX;
}
void fragment(){
 vec3 v=normalize(direction);
 vec3 air=mix(vec3(.985,.959,.81),vec3(.19,.67,.929),smoothstep(-.11,.47,v.y));
 float sun=distance(v,normalize(vec3(-.52,.32,-1.)));
 air=mix(air,vec3(1.,.94,.78),.47*exp(-5.*sun));
 ALBEDO=mix(air,vec3(1.,.99,.888),1.-smoothstep(.06,.061,sun));
}
