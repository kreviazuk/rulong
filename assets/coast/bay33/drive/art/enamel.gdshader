shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float night;
uniform float level;
uniform bool docked;

void fragment() {
    vec3 paint = COLOR.rgb;
    vec3 light = vec3(0.);
    float rough = .36;
    float metal = .14;
    if (UV.x > 3.5) {
        metal = .67;
        rough = .19;
    } else if (UV.x > 2.5) {
        float on = step(UV.y,level);
        paint *= mix(.23,1.,on);
        light = paint * on * .74;
    } else if (UV.x > 1.5) {
        if (docked) paint = vec3(.24,1.,.62);
        light = paint * (.21 + .63*night);
    } else if (UV.x > .5) {
        light = paint * (.42 + .61*night);
    }
    if (!OUTPUT_IS_SRGB) {
        paint = pow(paint, vec3(2.2));
        light = pow(light, vec3(2.2));
    }
    METALLIC = metal;
    ALBEDO = paint;
    ROUGHNESS = rough;
    EMISSION = light;
}
