shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform float dusk;
uniform float weather;
uniform bool low;
varying vec3 colour;
varying float strength;
varying float spread;

void vertex() {
    float end = UV2.x;
    float side = UV2.y;
    vec3 lamp = INSTANCE_CUSTOM.xyz;
    float lit = max(smoothstep(0.04, 0.66, dusk), weather * 0.54);
    strength = lit * INSTANCE_CUSTOM.a;
    colour = end > 0.0 ? vec3(1.0, 0.67, 0.26) : vec3(1.0, 0.075, 0.018);
    vec2 corner = UV * 2.0 - 1.0;
    if (side == 0.0) {
        // A tapered pool in the car's own lane. Low quality keeps only
        // the glints and collapses these quads before rasterisation.
        float u = UV.x;
        float reach = end > 0.0 ? 4.6 : 1.7;
        float ahead = end * (lamp.x + reach * u);
        vec3 local = vec3(ahead, 0.039, corner.y * (1.0 + 0.34 * u));
        if (low) local = vec3(0.0);
        POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(local, 1.0);
        strength *= (end > 0.0 ? 0.58 : 0.37) * (1.0 + 0.46 * weather);
        spread = 1.6;
    } else {
        vec3 local = vec3(end * lamp.x, lamp.y, side * lamp.z);
        vec4 anchor = MODELVIEW_MATRIX * vec4(local, 1.0);
        vec3 eye = -normalize(anchor.xyz);
        float head_on = dot(eye, MODELVIEW_MATRIX[0].xyz * end);
        strength *= smoothstep(-0.75, 0.20, head_on);
        float extent = (end > 0.0 ? 1.16 : 0.91) + weather * 0.18;
        anchor.xy += corner * vec2(extent, extent * 0.84);
        anchor.z += 0.23;
        POSITION = PROJECTION_MATRIX * anchor;
        spread = 14.0;
    }
}

void fragment() {
    vec2 d = UV * 2.0 - 1.0;
    float r2 = dot(d, d);
    float edge = max(0.0, 1.0 - r2);
    ALBEDO = colour;
    ALPHA = strength * edge * edge / (1.0 + spread * r2);
}
