shader_type spatial;
render_mode specular_disabled;
varying vec3 snow_pos;
void vertex() {
 snow_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
 // Filter out the grooming ridges before they shimmer in the distance.
 float stripe = snow_pos.x * 8.0;
 float wave = cos(6.283185 * stripe);
 float strength = (1.0 - smoothstep(0.15, 0.6, fwidth(stripe)));
 float grains = fract(52.982 * fract(dot(floor(snow_pos.xz * 34.0), vec2(0.06711, 0.00583))));
 float ice = 1.0 - smoothstep(0.56, 0.68, COLOR.r);
 float packed = (1.0 - step(0.91, COLOR.r)) * (1.0 - ice);
 vec2 cut = vec2(snow_pos.x + 1.28 * snow_pos.z, snow_pos.x - snow_pos.z * 0.35);
 float glint = 1.0 - smoothstep(0.016, 0.062, abs(fract(cut.x * 0.43) - 0.5));
 glint *= smoothstep(0.52, 0.94, cos(cut.y * 1.9 + sin(cut.x)));
 glint *= 1.0 - smoothstep(0.04, 0.21, fwidth(cut.x));
 float furrow = wave * strength * 0.033 * packed;
 ALBEDO = COLOR.rgb * (0.937 + grains * 0.035 + furrow) + vec3(0.28, 0.16, 0.08) * glint * ice;
 ROUGHNESS = 0.9;
}
