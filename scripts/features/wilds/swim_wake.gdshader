shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap;
// Localised surface layer. The town's ocean remains the reflecting plane.
uniform vec3 flow = vec3(0.0);
varying vec2 offset;
void vertex(){
 offset=VERTEX.xz+vec2(0.,1.);
}
void fragment(){
 vec2 p=offset;
 float r=length(p);
 float phase=flow.x;
 float effort=flow.y;
 float noise=sin(22.*p.x+4.*TIME)*cos(19.*p.y-2.*TIME);
 float rings=pow(max(0.,cos((r-.81*phase)*15.514+.74*noise)),9.);
 float ring_fade=smoothstep(.15,.33,r)*(1.-smoothstep(.44,1.38,r));
 float trail=max(p.y,0.);
 float width=.31+.31*trail;
 float wake=abs(abs(p.x)-width+.035*noise+.065*sin(6.*trail-6.283*phase));
 float falloff=smoothstep(-.45,.18,p.y)*(1.-smoothstep(.47,3.43,p.y));
 float bow=(1.-smoothstep(.008,.11,wake))*falloff*effort;
 float foam=clamp(rings*ring_fade*.57+bow*(.68+.29*noise),0.,1.);
 float shade=1.-smoothstep(.12,.58,length(vec2(p.x,p.y*.84)));
 ALBEDO=mix(vec3(.012,.15,.16),vec3(.68,.99,.97),smoothstep(.08,.36,foam));
 ALPHA=(.29*shade+.81*foam)*flow.z;
 ROUGHNESS=.42;
}
