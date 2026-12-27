shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;

uniform float strength;
uniform vec2 drift;

vec3 spectrum(float x) {
 vec3 line = mix(vec3(0.57, 0.23, 0.97), vec3(0.12, 0.52, 1.0), smoothstep(0.09, 0.27, x));
 line = mix(line, vec3(0.28, 0.94, 0.61), smoothstep(0.28, 0.51, x));
 line = mix(line, vec3(1.0, 0.93, 0.27), smoothstep(0.51, 0.67, x));
 return mix(line, vec3(1.0, 0.26, 0.13), smoothstep(0.65, 0.92, x));
}

vec4 ribbon(float r) {
 float band = 1.0 - smoothstep(0.29, 0.58, abs(r));
 float veil = 1.0 - smoothstep(0.25, 1.7, abs(r));
 vec3 tint = mix(vec3(0.94, 0.97, 1.0), spectrum(r + 0.5), 0.87 * band);
 float opacity = 0.53 * band + 0.105 * veil;
 return vec4(tint * opacity, opacity);
}

void fragment() {
 // Red outside, violet inside. Let both pearl fringes fade independently
 // through the gap between the primary and the faint, reversed outer bow.
 vec4 arc = ribbon((UV.y - 143.0) / 12.5) + 0.19 * ribbon((164.0 - UV.y) / 10.0);
 float sun = 0.79 + 0.12 * sin(21.0 * UV.x + drift.x * 0.31)
                  + 0.09 * cos(46.0 * UV.x + drift.y * 0.17);
 float leg = smoothstep(0.056, 0.35, min(UV.x, 1.0 - UV.x));
 vec3 tint = arc.rgb / max(arc.a, 0.0001);
 ALBEDO = OUTPUT_IS_SRGB ? pow(tint, vec3(0.45455)) : tint;
 ALPHA = arc.a * strength * leg * sun;
}
