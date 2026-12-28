shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float clock;
varying vec2 panel;
void vertex() {
 panel=VERTEX.xy;
}
void fragment() {
 // Work in actual glass metres. Dry the sector just traversed by each
 // blade, then progressively restore the bead field behind it.
 vec2 p=panel-vec2(panel.x<-.112?-.112:.754,1.256);
 float a=atan(-p.x,p.y);
 float phase=clock*4.37;
 float theta=acos(clamp((a-.82)/.738,-1.,1.));
 float age=min(mod(phase-theta,6.2832),mod(phase+theta,6.2832));
 float clean=step(.082,a)*step(a,1.558)*step(.25,length(p))*step(length(p),.725);
 vec2 uv=panel*vec2(29.,24.);
 uv.y+=clock*.28;
 vec2 cell=floor(uv);
 float seed=fract(dot(sin(cell*vec2(32.545,7.723)),vec2(3546.52,7856.68)));
 vec2 b=fract(uv)-vec2(.23+seed*.53,.2+fract(seed*7.2)*.6);
 float radius=.054+.193*seed;
 float fade=mix(1.,smoothstep(.22+seed*1.8,3.74,age),clean);
 float glint=1.-smoothstep(.02,.157,length(b+vec2(.033,.061)));
 ALBEDO=mix(vec3(.19,.32,.49),vec3(.92,.95,1.),glint);
 ALPHA=fade*(1.-smoothstep(radius*.38,radius,length(b)))*.6;
}
