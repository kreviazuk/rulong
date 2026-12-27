// A close-up version of the coast puppets' paint. The bind mesh tags each
// curved cornea in UV.x. Move the iris under its eyelids, never the whole eye.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 gaze;
uniform float blink;
uniform float speech;
uniform float brow;
varying flat int kind;
varying vec2 eye;
varying vec3 local;

void vertex() {
 kind = int(floor(UV.x * 16.0));
 eye = vec2((fract(UV.x * 16.) - .5) * 3.224, (UV.y - .5) * 2.7273);
 local = VERTEX;
 // UV2 stores the signed distance from the rest smile, or a brow flag.
 // Cover every point in the lip ribbon, including Mia's pink lower lip.
 if (kind == 15) {
  VERTEX.y += UV2.x * speech + UV2.y * brow;
  VERTEX.z -= (UV2.x * speech - UV2.y * brow) * .54;
 }
}

float disc(vec2 p, float radius, float px) {
 return 1. - smoothstep(radius - px, radius + px, length(p));
}

vec3 paint(vec3 skin) {
 float px = clamp(.5 * length(fwidth(eye)), .008, .16);
 float seam = .15 * (1. - eye.x * eye.x);
 float open = 1. - smoothstep(1.19 * (1. - blink) - px, 1.19 * (1. - blink) + px, abs(eye.y - seam * blink));
 vec2 p = eye - gaze;
 vec3 ink = vec3(.023, .012, .021);
 bool amber = kind == 9;
 vec3 dark = amber ? vec3(.118, .036, .018) : vec3(.013, .066, .115);
 vec3 light = amber ? vec3(.78, .24, .067) : vec3(.045, .41, .43);
 vec3 iris = mix(dark, light, smoothstep(.05, .79, -p.y));
 iris = mix(iris, ink, disc((p - vec2(0., .125)) * vec2(1., .928), .607, px));
 iris = mix(ink, iris, disc(p * vec2(1., .93), .756, px));
 vec3 white = vec3(.96, .873, .834);
 vec3 color = mix(white, iris, disc(p * vec2(1., .91), .815, px));
 float spark = disc((p - vec2(-.22, .35)) * vec2(.89, 1.), .212, px);
 spark += disc(p - vec2(.24, -.325), .087, px);
 color = mix(color, vec3(1., .974, .931), spark * (1. - blink));
 color = mix(skin, color, open * disc(eye, 1., px) * (1. - pow(blink, 5.)));
 float lid = abs(eye.y - mix(.87 - .48 * eye.x * eye.x, seam, blink));
 float width = amber ? .074 : .065;
 return mix(color, ink, (1. - smoothstep(width - px, width + px, lid)) * (1. - smoothstep(.63, 1.08, abs(eye.x))));
}

void fragment() {
 if (!FRONT_FACING) NORMAL = -NORMAL;
 vec3 c = COLOR.rgb;
 bool hair = kind == 14;
 bool eyes = kind >= 8 && kind <= 10;
 if (eyes || kind == 12) c *= vec3(.92, .72, .75);
 if (eyes) c = paint(c);
 if (kind == 13) c *= .89 + .10 * (texture(grain, local.xy * 2.32 + local.z).r - .52);
 float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
 vec3 key = normalize(VIEW + vec3(-.87, .99, -.28));
 float glow = pow(max(0., dot(NORMAL, vec3(-.71, .68, .18))), 4.);
 float studio = hair ? .28 * pow(max(dot(NORMAL, key), 0.), 13.) + .15 * rim * smoothstep(-.25, .51, NORMAL.y) : 0.;
 vec3 fill = c * ((eyes || kind == 12) ? .114 : .078);
 fill += vec3(1., .77, .54) * (studio + rim * .023 + glow * (hair ? .42 : .14));
 ALBEDO = OUTPUT_IS_SRGB ? pow(c, vec3(.45455)) : c;
 EMISSION = OUTPUT_IS_SRGB ? pow(fill, vec3(.73)) * .70 : fill;
 ROUGHNESS = hair ? .53 : .78;
 SPECULAR = hair ? .27 : .078;
}
