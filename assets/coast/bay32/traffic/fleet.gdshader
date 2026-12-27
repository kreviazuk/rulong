shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform float dusk;
uniform float weather;
varying vec3 tint;
varying float coverage;

// Vertex lighting keeps all the faceted coachwork in a single pass.
// UV.x selects the finish defined by coachwork.gd.
void vertex() {
    int finish = int(UV.x + 0.5);
    vec3 paint = INSTANCE_CUSTOM.rgb;
    vec3 base = paint;
    vec3 lit = vec3(0.0);
    float lamps = max(smoothstep(0.04, 0.66, dusk), weather * 0.54);
    if (finish == 1) base *= 0.36;
    if (finish == 2) base = vec3(0.98, 0.88, 0.69);
    if (finish == 3 || finish == 8 || finish == 12) {
        float sky = UV.y + (finish == 12 ? 0.25 : 0.0);
        base = mix(vec3(0.012, 0.036, 0.062), vec3(0.073, 0.219, 0.315), sky);
        lit = mix(vec3(0.005, 0.008, 0.024), vec3(0.066, 0.139, 0.185), sky) * (1.0 - 0.75 * dusk);
        if (finish == 8) lit += vec3(0.75, 0.35, 0.092) * (0.52 + 0.66 * sky) * lamps;
    }
    if (finish == 4) base = vec3(0.018, 0.022, 0.033);
    if (finish == 5) base = vec3(0.55, 0.59, 0.63);
    if (finish == 6) {
        base = vec3(0.94, 0.91, 0.83);
        lit = vec3(1.96, 1.16, 0.46) * lamps;
    }
    if (finish == 7) {
        base = vec3(0.72, 0.022, 0.007);
        lit = vec3(1.94, 0.036, 0.008) * lamps;
    }
    if (finish == 9) {
        base = vec3(0.75, 0.30, 0.048);
        lit = vec3(1.23, 0.52, 0.064) * lamps;
    }
    if (finish == 10) base = mix(vec3(0.004, 0.006, 0.012), vec3(0.058, 0.088, 0.11), UV.y);
    if (finish == 11) base = vec3(0.061, 0.083, 0.109);
    if (finish == 13) {
        base = vec3(0.86, 0.76, 0.52);
        lit = lamps * vec3(0.11, 0.073, 0.026);
    }
    vec3 normal = MODEL_NORMAL_MATRIX * NORMAL;
    float sunset = 1.0 - abs(2.0 * dusk - 1.0);
    vec3 ambient = mix(vec3(0.59, 0.71, 0.81), vec3(0.086, 0.105, 0.24), dusk);
    vec3 direct = mix(vec3(0.78, 0.70, 0.59), vec3(0.21, 0.22, 0.41), dusk);
    direct += vec3(0.59, 0.13, 0.0) * sunset;
    float sun = max(dot(normal, vec3(-0.61, 0.72, -0.33)), 0.0);
    vec3 shade = ambient * (0.93 + 0.24 * normal.y) + direct * sun * (1.0 - weather);
    vec3 mist = mix(vec3(0.70, 0.88, 0.94), vec3(0.085, 0.081, 0.216), dusk);
    mist = mix(mist, vec3(0.86, 0.42, 0.38), sunset);
    float depth = length(MODELVIEW_MATRIX[3].xyz);
    coverage = INSTANCE_CUSTOM.a;
    if (finish >= 14) {
        // MeshInstance (not a car): blend into the original deck swatch
        // before its fine lines become sub-pixel and start to sparkle.
        vec3 eye = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
        depth = length(eye);
        float slope = abs(CAMERA_POSITION_WORLD.y - MODEL_MATRIX[3].y) / max(depth, 0.1);
        float weight = smoothstep(0.02, 0.16, slope) * (1.0 - smoothstep(46.0, 110.0, depth));
        vec3 stripe = finish == 14 ? vec3(0.61, 0.49, 0.274) : vec3(0.40, 0.45, 0.45);
        base = mix(vec3(0.065, 0.100, 0.125), stripe, weight);
        coverage = 1.0;
    }
    float haze = 0.86 * (1.0 - exp(-max(depth - 28.0, 0.0) * (0.00165 + 0.0026 * weather)));
    tint = mix(base * shade + lit, mist, haze);
    if (OUTPUT_IS_SRGB) tint = pow(tint, vec3(0.45455));
}

void fragment() {
    // Fade only in the short approach to each anchor, without putting
    // the overlapping lanes in the transparent draw queue.
    if (coverage < 1.0) {
        float threshold = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
        if (coverage <= threshold) discard;
    }
    ALBEDO = tint;
}
