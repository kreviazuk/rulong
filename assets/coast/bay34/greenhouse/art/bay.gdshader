shader_type spatial;
render_mode unshaded;
uniform float clock;
uniform float night;
uniform float dusk;
uniform float rain;
varying vec3 world;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 p=world.xz;
 float wave=sin(p.x*1.23+p.y*2.71-clock*1.52)+.7*cos(p.y*3.46+p.x*.61+clock*.76);
 float crest=sin(p.y*6.51+wave+clock*1.3);
 float flare=smoothstep(.76,1.,crest)*smoothstep(.29,1.44,wave);
 float r=length(p);
 vec3 c=mix(vec3(.13,.76,.77),vec3(.15,.54,.71),smoothstep(12.,36.,r));
 c=mix(c,vec3(.64,.84,.88),smoothstep(38.,83.,r));
 c=mix(c,vec3(.83,.51,.47),dusk*.57);
 c=mix(c,vec3(.084,.211,.37),night);
 c=mix(c,vec3(.38,.55,.62),rain*.45);
 float gleam=1.-smoothstep(.07,.65,abs((p.x+3.)/r));
 c+=vec3(.97,.86,.56)*gleam*gleam*(.19+.32*dusk)*(1.-.8*rain-.6*night);
 ALBEDO=c*(.98+.03*wave)+vec3(1.,.97,.92)*flare*(.095+.35*gleam);
}
