extends RefCounted

# All light phases use the simulation clock. A suspended viewport can be
# redrawn for the menu without moving the surge, refraction or dust.
const WATER = """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float clock;
uniform vec3 vehicle;
uniform vec3 forward;
uniform bool simple;
varying vec3 at;
varying vec3 norm;
void vertex() {
 float flex = COLOR.a < 0.08 ? 0.0 : 1.0 - COLOR.a;
 vec3 w = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
 float tide = sin(clock * 1.36 + w.x * 1.7 + w.z * 1.15);
 VERTEX.xz += flex * flex * vec2(.18 + .23*tide, .08*tide);
 at = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
 norm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float shafts(vec3 point) {
 vec2 p = point.xz + point.y * vec2(.45,-.28);
 vec2 q = p + .14 * vec2(sin(1.5*p.y + .27*clock), cos(.71*p.x+.32*clock));
 float width = cos(.78*q.x + .38*q.y - .25*clock);
 float bands = .53 + .18 * cos(3.6*q.x + .51*q.y - .34*clock)
                    + .15 * cos(5.6*q.x - 2.44*q.y + .2*clock)
                    + .14 * sin(8.66*q.x + .45*q.y - .18*clock);
 return bands * bands * smoothstep(-.56, .94, width);
}

float caustic(vec2 p) {
 float t = .48*clock;
 p = p*4.4 + .38*vec2(sin(p.y*4.9-t), cos(p.x*4.4+t));
 vec2 a = p + vec2(.74*cos(1.41*p.y+t), .71*sin(p.x-.8*t));
 vec2 b = sin(a + vec2(t,-t)) + .45*cos(1.73*a.yx + .65*t);
 float cell = abs(b.x + b.y);
 float edge = .68*(1.-smoothstep(.015,.28,cell))+.32*(1.-smoothstep(.035,.57,cell));
 return edge * (.58 + .35*sin(a.x-.7*a.y+.34*t));
}

void fragment() {
 vec3 ray = at - CAMERA_POSITION_WORLD;
 float dist = length(ray);
 vec3 vn = normalize(ray);
 vec3 n = normalize(norm);
 if (dot(n,vn) > 0.) n = -n;
 vec3 sun = normalize(vec3(-.45,1.,.28));
 float sunlit = clamp(dot(n,sun),0.,1.);
 float rim = pow(1.-max(0.,dot(n,-vn)),3.);
 float gloss = pow(max(0.,dot(reflect(vn,n),sun)),34.);
 float shade = .56 + .44 * sin(.72*at.x + .27*at.y - .13*clock) * cos(.88*at.z);
 float light = (.76 + .24*shade)*sunlit;
 vec3 color = COLOR.rgb;
 vec2 p = at.xz + at.y * vec2(.45,-.28);
 float lines = caustic(p) * (1.-smoothstep(6.,17.,dist)) * (simple ? .45 : 1.);
 if (at.y < .002 && n.y > .98) {
  float sand = sin(9.6*at.z + 3.14*at.x + .75*sin(2.*at.x) + sin(.9*at.z));
  color *= .94 + .048*sand + .023*sin(.7*at.z+at.x);
  vec2 delta = (at.xz-vehicle.xz) / (vec2(.79,.83) + vehicle.y*.19);
  color *= 1.- .41*(1.-smoothstep(.1,1.5,dot(delta,delta)))*(1.-smoothstep(.75,3.5,vehicle.y));
 }
 vec3 lit = color * (vec3(.43,.59,.67) + vec3(.52,.48,.40)*light);
 lit += (.13 + .35*color) * vec3(.72,1.,.89) * (light+.07) * lines;
 lit += vec3(.21,.50,.63)*rim*(.09 + .24*sunlit) + vec3(.13,.18,.17)*gloss;
 // A pair of projectors diverges slightly from the bow.
 vec3 offset = at-vehicle;
 float along = dot(offset,forward);
 float lateral = abs(dot(offset,vec3(-forward.z,0.,forward.x)));
 vec2 spot = vec2(lateral-.276,offset.y + .29*along - .235);
 float beam = (1.-smoothstep(.07,.19+.29*max(.001,along),length(spot)))
           * smoothstep(.35,.66,along)*(1.-smoothstep(.75,4.85,along));
 lit += (.12+.44*color)*vec3(1.,.94,.68)*beam;
 if (COLOR.a < .08) lit = color;
 float elevation = smoothstep(-1.,9.,at.y);
 vec3 mist = mix(vec3(.032,.245,.344),vec3(.056,.693,.774),elevation);
 float haze = 1.-exp(-pow(max(.001,dist-.42)*.090,1.45));
 lit *= vec3(exp(-.066*dist),exp(-.013*dist),1.);
 lit = mix(lit,mist,haze);
 float rays = shafts(at);
 if (!simple) {
  rays += shafts(mix(at,CAMERA_POSITION_WORLD,.24));
  rays += shafts(mix(at,CAMERA_POSITION_WORLD,.54));
  rays += shafts(mix(at,CAMERA_POSITION_WORLD,.78));
  rays *= .25;
 }
 lit += vec3(.51,.97,.96) * (.72*rays+.06) * smoothstep(.86,10.,dist) * (.52+elevation);
 if (at.y > 9.5) {
  float shimmer = caustic(at.xz*.42);
  lit += vec3(.42,.64,.57)*(.18 + .45*shimmer) * smoothstep(.01,.79,vn.y);
 }
 ALBEDO = OUTPUT_IS_SRGB ? lit : pow(lit,vec3(2.2));
}
"""

const DUST = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec4 shade;
void vertex() {
 shade = COLOR;
 vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.0);
 mat4 billboard = mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
 MODELVIEW_MATRIX = VIEW_MATRIX * billboard;
 VERTEX *= scale;
}
void fragment() {
 vec2 p = UV*2. - 1.;
 float r = length(p);
 float soft = 1. - smoothstep(.13,1.,r);
 if (shade.b > .93 && shade.r < .77) {
  soft = .12*soft + .58*smoothstep(.68,.91,r)*(1.-smoothstep(.91,1.,r))
          + .93*(1.-smoothstep(.07,.30,length(p-vec2(-.41,-.42))));
 }
 ALBEDO = shade.rgb;
 ALPHA = soft * shade.a * smoothstep(.10,.61,-VERTEX.z);
}
"""

const SHADOW = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
 float d = length(UV*2. - 1.);
 ALBEDO = vec3(.016,.132,.20);
 ALPHA = .59 * (1.-smoothstep(.25,1.,d)) * (1.-smoothstep(5.,14.,-VERTEX.z));
}
"""

const GLOW = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
varying float fraction;
void vertex() {fraction=VERTEX.y+.5;}
void fragment() {
 ALBEDO = vec3(1.,.96,.69);
 ALPHA = .105 * pow(1.-clamp(fraction,0.,1.),1.65);
}
"""

static func create(code: String) -> ShaderMaterial:
 var paint = ShaderMaterial.new()
 paint.shader = Shader.new()
 paint.shader.code = code
 return paint
