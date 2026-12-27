shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;

uniform float clock;
uniform vec2 wind;
uniform int season;
uniform float night;

varying vec2 leaf_uv;
varying float hue;
varying float shade;
varying float opacity;

void vertex() {
 // Use one face of the native streak box, visible from both sides. Collapse
 // the other five faces rather than blending a second, offset rectangle.
 vec2 corner = NORMAL.z > 0.5 ? sign(VERTEX.xy) : vec2(0.0);
 leaf_uv = corner;
 float id = float(INSTANCE_ID) + 1.0;
 hue = fract(id * 0.75487766);
 float phase = fract(id * 0.61803399) * TAU;
 float flutter = clock * (1.41 + hue * 1.6) + phase;
 float drop = mod(clock * (0.83 + 0.38 * sin(phase)) + fract(id * 0.3859) * 16.0, 16.0);
 vec3 center = MODEL_MATRIX[3].xyz;
 center.xz += wind * (drop - 8.0) * 1.29 + vec2(sin(flutter), cos(flutter * 0.72)) * 0.46;
 center.y += 8.0 - drop + 0.12 * sin(flutter * 1.63);
 float yaw = phase + flutter * 0.74;
 float pitch = sin(flutter) * 1.16 + 0.31;
 vec3 axis = vec3(cos(yaw), 0.0, sin(yaw));
 vec3 up = vec3(-axis.z * sin(pitch), cos(pitch), axis.x * sin(pitch));
 float spin = phase + flutter * (hue - 0.43);
 vec2 rotor = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * corner;
 float half_size = (season == 0 || season == 3 ? 0.034 : 0.051) * length(MODEL_MATRIX[0].xyz);
 vec3 point = center + half_size * (axis * rotor.x + up * rotor.y);
 VERTEX = (VIEW_MATRIX * vec4(point, 1.0)).xyz;
 // Fade before a wrap, near the lens and at the water line.
 opacity = smoothstep(0.0, 1.2, min(drop, 16.0 - drop))
         * smoothstep(1.35, 2.97, distance(CAMERA_POSITION_WORLD, center))
         * smoothstep(-0.84, 0.0, center.y);
 shade = (0.88 + 0.12 * cos(flutter)) * (1.0 - 0.38 * night);
}

float twig(vec2 p, vec2 a, vec2 b) {
 vec2 v = b - a;
 return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0.0, 1.0));
}

float lobe(vec2 p, vec2 axis, float span, float width) {
 float t = dot(p, axis) / span;
 float side = abs(dot(p, vec2(axis.y, -axis.x)));
 float tooth = max(0.0, 1.0 - 9.0 * abs(t - 0.69));
 return max(side - width * (1.0 - 1.84 * abs(t - 0.46) + tooth * 0.42), -t);
}

void fragment() {
 vec2 p = leaf_uv;
 float sdf;
 vec3 tint;
 if (season == 0) {
  // A curved petal with a shallow split at the broad end.
  p.x += 0.105 * p.y * p.y;
  sdf = length(vec2(p.x / (0.68 + 0.22 * p.y), p.y / 0.89)) - 1.0;
  sdf = max(sdf, p.y - 0.68 - abs(p.x) * 1.52);
  tint = mix(vec3(1.0, 0.43, 0.59), vec3(1.0, 0.90, 0.91),
             smoothstep(-1.2, 0.98, p.y + hue * 0.46));
 } else if (season == 1) {
  p.x -= 0.1 * (1.0 - p.y * p.y);
  float y = (p.y - 0.1) / 0.79;
  sdf = min(abs(p.x) - 0.51 * (1.0 - y * y), twig(p, vec2(0.0, -0.91), vec2(0.0, -0.51)) - 0.031);
  tint = mix(vec3(0.26, 0.61, 0.25), vec3(0.79, 0.89, 0.38), hue);
  tint += 0.11 * (1.0 - smoothstep(0.0, 0.045, abs(p.x))) + p.x * 0.15;
 } else if (season == 2) {
  // Three tapered lobes mirrored around the stalk form a five-point maple.
  vec2 q = vec2(abs(p.x), p.y + 0.29);
  sdf = lobe(q, vec2(0.0, 1.0), 1.19, 0.243);
  sdf = min(sdf, lobe(q, vec2(0.81, 0.5864), 1.025, 0.236));
  sdf = min(sdf, lobe(q, vec2(0.985, -0.1725), 0.69, 0.174));
  sdf = min(sdf, twig(p, vec2(-0.144, -0.9), vec2(0.0, -0.16)) - 0.034);
  tint = mix(vec3(0.91, 0.22, 0.095), vec3(1.0, 0.71, 0.16), hue);
  tint += 0.13 * p.y + 0.09 * (1.0 - smoothstep(0.0, 0.04, abs(p.x)));
 } else {
  // Fold six arms into one sector, then reflect its two side branches.
  float angle = mod(atan(p.y, p.x + 0.00001) + PI / 6.0, PI / 3.0) - PI / 6.0;
  vec2 q = vec2(abs(sin(angle)), cos(angle)) * length(p);
  sdf = min(max(q.x - 0.07, q.y - 0.9), twig(q, vec2(0.0, 0.42), vec2(0.24, 0.66)) - 0.06);
  sdf = min(sdf, length(q) - 0.19);
  tint = mix(vec3(0.74, 0.89, 1.0), vec3(0.98, 1.0, 1.0), hue);
 }
 float edge = clamp(fwidth(sdf) * 0.53, 0.014, 0.34);
 vec3 color = clamp(tint * shade, vec3(0.0), vec3(1.0));
 ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
 ALPHA = opacity * (1.0 - smoothstep(-edge, edge, sdf));
}
