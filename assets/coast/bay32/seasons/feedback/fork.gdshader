shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;

uniform float strength;
void fragment() {
 float distance_to_filament = abs(UV.x);
 float core = 1.0 - smoothstep(0.08, 0.29 + fwidth(UV.x) * 0.28, distance_to_filament);
 float halo = 1.0 - smoothstep(0.03, 1.0, distance_to_filament);
 ALBEDO = mix(vec3(0.51, 0.67, 1.0), vec3(1.0, 0.99, 1.0), core);
 ALPHA = min(1.0, 0.76 * core + 0.34 * halo) * UV.y * strength;
}
