shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;
uniform float night;
uniform float mist;
uniform vec3 haze;
varying vec3 sky;
void vertex() {
 sky=VERTEX;
}
void fragment() {
 vec3 d=normalize(sky);
 vec3 zenith=mix(vec3(.16,.61,.923),vec3(.027,.059,.19),night);
 vec3 air=mix(haze,mix(zenith,haze,mist*.55),smoothstep(-.02,.31,d.y));
 float orb=distance(d,normalize(vec3(-.45,.236,-1.)));
 vec3 glow=mix(vec3(1.,.928,.682),vec3(.69,.83,1.),night);
 air+=glow*.41*exp(-6.*orb)*(1.-.73*mist);
 air=mix(air,glow, (1.-mist)*(1.-smoothstep(.041,.043,orb)));
 vec2 cell=d.xy/(abs(d.z)+.31)*82.;
 float rnd=fract(sin(dot(floor(cell),vec2(23.,17.)))*4321.);
 float stars=(1.-smoothstep(.037,.139,distance(fract(cell),vec2(.5))))*step(.935,rnd);
 ALBEDO=air+stars*.82*night*smoothstep(.053,.18,d.y);
}
