shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, cull_back;

uniform bool storm = false;
uniform bool simple = false;
uniform int hour = 0;
uniform float strength = 0.0;
uniform float pulse = 0.0;
uniform vec3 origin;
uniform vec2 drift;

varying vec3 local;
varying vec3 center;
varying vec3 radii;

void vertex() {
 local = VERTEX;
 center = MODEL_MATRIX[3].xyz;
 radii = vec3(MODEL_MATRIX[0].x, MODEL_MATRIX[1].y, MODEL_MATRIX[2].z);
}

// Lattice noise advects with the seasonal wind. No global TIME dependency.
float hash(vec2 p) {
 vec3 v = fract(p.xyx * vec3(0.11369, 0.13787, 0.10987));
 v += dot(v, v.yzx + 19.19);
 return fract((v.x + v.y) * v.z);
}

float field(vec2 p) {
 vec2 base = floor(p);
 vec2 f = fract(p);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(hash(base), hash(base + vec2(1.0, 0.0)), f.x),
            mix(hash(base + vec2(0.0, 1.0)), hash(base + vec2(1.0)), f.x), f.y);
}

void fragment() {
 // Project the sightline onto the unit ball in each cell's local space.
 // Optical depth follows its chord. From the mountain the banks flatten
 // naturally into pools, with no crossed quads or camera-facing sheets.
 vec3 ray = normalize(local - (CAMERA_POSITION_WORLD - center) / radii);
 vec3 foot = local - dot(local, ray) * ray;
 float chord = max(0.0, 1.0 - dot(foot, foot));
 vec3 p = center + foot * radii;
 vec2 offset = p.xz - drift * (storm ? 2.8 : 1.62);
 vec2 uv = (vec2(offset.y - offset.x * 0.6, p.y + offset.x * 0.21)
           * (storm ? vec2(0.077, 0.094) : vec2(0.127, 0.52)));
 float detail = field(uv) * 0.63 + field(uv * 2.44 + drift * 0.075) * 0.26;
 if (!simple) {
  detail += field(uv * 5.19 - drift * 0.17) * 0.11;
 } else {
  detail += 0.055;
 }
 float depth = smoothstep(0.01, 0.84, chord) * smoothstep(-0.23, 0.79, detail);
 vec3 tint;
 if (storm) {
  vec3 shadow = hour == 0 ? vec3(0.24, 0.38, 0.52) :
                (hour == 1 ? vec3(0.12, 0.13, 0.26) : vec3(0.018, 0.021, 0.08));
  vec3 light = hour == 0 ? vec3(0.74, 0.83, 0.96) :
               (hour == 1 ? vec3(0.79, 0.46, 0.36) : vec3(0.11, 0.14, 0.27));
  // Only the upper billows catch the sun. Wind pushes a thin, cooler
  // trailing shelf below the cloud base, still lit by the nearby discharge.
  float cap = smoothstep(63.0, 86.0, p.y);
  tint = mix(shadow, light, cap * smoothstep(-0.08, 1.12, foot.y + detail * 0.62));
  float flash = 1.0 - smoothstep(1.0, 23.0, length((p - origin) * vec3(0.24, 1.0, 1.0)));
  tint += pulse * flash * vec3(0.33, 0.41, 0.57);
  ALPHA = depth * (0.59 + strength * 0.32) * mix(0.68, 1.0, cap);
 } else {
  tint = mix(vec3(0.61, 0.77, 0.87), vec3(1.0, 0.96, 0.89),
             smoothstep(-0.4, 1.2, foot.y + detail * 0.67));
  if (hour == 1) tint *= vec3(0.91, 0.62, 0.59);
  if (hour == 2) tint *= vec3(0.11, 0.14, 0.29);
  float shore = smoothstep(-0.84, -0.34, center.y + local.y * radii.y);
  ALPHA = depth * strength * 0.91 * shore;
 }
 ALBEDO = OUTPUT_IS_SRGB ? pow(tint, vec3(0.45455)) : tint;
}
