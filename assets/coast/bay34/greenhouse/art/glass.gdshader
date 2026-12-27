shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;
uniform float rain;
uniform float clock;
varying vec3 p;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 ray=p.xy;
 float g=smoothstep(.79,.83,sin(3.7*ray.x-1.32*ray.y));
 float rim=1.-max(0.,dot(NORMAL,VIEW));
 vec2 uv=vec2(ray.x,ray.y+clock*.17)*vec2(8.,4.8);
 float seed=fract(sin(floor(uv.x)*17.+floor(uv.y)*8.95)*365.81);
 vec2 q=fract(uv)-vec2(.24+.55*seed,.29+.41*seed);
 float bead=rain*step(.73,seed)*(1.-smoothstep(.044,.098,length(q)));
 ALBEDO=vec3(.53,.85,.94)+g*.12+bead*.37;
 ALPHA=.046+g*.033+.19*rim+.54*bead;
}
