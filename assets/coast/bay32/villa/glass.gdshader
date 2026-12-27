shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform float night;
uniform float dusk;
void fragment(){
 vec3 ray=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
 float horizon=1.-smoothstep(.0,.33,abs(ray.y));
 float edge=pow(1.-max(dot(NORMAL,VIEW),0.),2.);
 vec3 c=mix(vec3(.33,.72,.86),vec3(.99,.76,.55),dusk);
 c=mix(c,vec3(.15,.24,.49),night);
 c+=vec3(.28,.22,.16)*horizon;
 float streak=smoothstep(.981,1.,sin(8.1*(ray.x-.56*ray.y)));
 ALBEDO=c+streak*.12;
 ALPHA=(.18+.12*horizon+edge*.45+streak*.054)*(1.-.47*night);
}
