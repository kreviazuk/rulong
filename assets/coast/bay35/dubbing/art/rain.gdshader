shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float clock;
varying vec2 drop;
void vertex(){
	drop=UV;
}
void fragment(){
	vec2 p=vec2(drop.x*178.-drop.y*15., drop.y*15.);
	float id=fract(sin(floor(p.x)*12.992)*438.31);
	p.y-=clock*(5.+id*4.)+id*67.;
	float band=1.-smoothstep(.005,.081,abs(fract(p.x)-.5));
	float streak=smoothstep(.14,.26,fract(p.y))*(1.-smoothstep(.26,.77,fract(p.y)));
	float fade=step(.48,fract(sin(floor(p.y)*91.+id)*145.12));
	ALBEDO=vec3(.72,.86,1.);
	ALPHA=.56*streak*band*fade;
}
