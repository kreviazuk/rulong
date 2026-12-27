shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec2 half_size;
uniform float seconds;
uniform float throttle;
uniform float visibility = 1.0;
uniform bool night;
// World XZ of stern and its transverse axis, from now back through the turn.
// UV.x spans the beam; UV.y indexes the hull (-16..0) and history (0..24).
uniform vec4 history[25];
varying vec2 world;
varying float foam;

void vertex() {
 float beam = half_size.x;
 float u = clamp(1.+UV.y/16.,0.,1.);
 float age = max(0.,UV.y/24.);
 vec4 mark = history[int(max(0.,UV.y))];
 vec2 axis = mark.zw;
 vec2 forward = vec2(axis.y,-axis.x);
 float flare = sin(u*3.14159);
 float chine = smoothstep(.0,.37,u);
 float width = beam*(.12+1.58*chine+.17*flare)+age*(2.+4.5*throttle);
 // The head wave starts just ahead of the stem, then rolls out either side.
 world = mark.xy+forward*((1.-u)*half_size.y*1.93)+axis*UV.x*width;
 float pulse = sin(dot(world,vec2(1.3,1.7))+seconds*3.8);
 float decay = (1.-smoothstep(.08,1.,age))*smoothstep(0.,.064,u);
 float shoulder = smoothstep(.0,.18,u)*(1.-smoothstep(.21,.67,u));
 float lip = 1.-smoothstep(.0,.28,abs(abs(UV.x)-.618));
 VERTEX.xz = world;
 VERTEX.y += .043+decay*throttle*lip*(.133+.287*shoulder+.054*pulse);
 foam = decay*(.65+.35*throttle);
}

void fragment(){
 vec2 p = world+vec2(.072,-.049)*seconds;
 float g = texture(grain,p*.43).r-.5;
 float fine = texture(grain,p*1.89+seconds*.133).r-.5;
 float s = abs(UV.x)+.19*g+.096*fine;
 float age = max(.0,UV.y/24.);
 float shoulder = 1.-smoothstep(-12.,-.5,UV.y);
 float lip = 1.-smoothstep(.015,.215,abs(s-.637));
 float ripple = sin(UV.y*2.17-s*9.+g*4.-seconds*2.5);
 float froth = smoothstep(-1.8,.82,UV.y)*(1.-smoothstep(.04,.52,s));
 float wash = mix(.57,1.,smoothstep(-.27,.2,g+fine*.57+.17*ripple));
 float edge = smoothstep(.13,.31,s)*(1.-smoothstep(.73,.98,s));
 float body = .39*edge+lip*(.57+.3*shoulder)+froth*(.89-.42*age);
 vec3 c = mix(vec3(.16,.67,.72),vec3(.99,1.,.97),clamp(body*wash*1.42,.0,1.));
 if (night) c *= vec3(.19,.29,.51);
 ALBEDO = OUTPUT_IS_SRGB ? pow(c,vec3(.45455)) : c;
 ALPHA = clamp(body*wash*foam,.0,.97)*visibility*smoothstep(.0,.46,throttle);
}
