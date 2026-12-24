shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 coord;
uniform float breeze : hint_range(0., 2.) = 1.;
varying vec3 leaf_normal;
varying float transmittance;

void vertex() {
    coord=VERTEX;
    // GLB attributes are linear; Compatibility lighting uses sRGB.
    vec3 tint = clamp(COLOR.rgb, vec3(0.), vec3(1.));
    if (OUTPUT_IS_SRGB) {
        tint = mix(12.92 * tint, 1.055 * pow(tint, vec3(1.0 / 2.4)) - .055, step(vec3(.0031308), tint));
    }
    COLOR.rgb = tint;
    transmittance = smoothstep(-.03, .15, tint.g - tint.r);
    leaf_normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
    vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
    float wave = sin(TIME*1.54 + dot(at.xz, vec2(.78, .25)));
    float rush = sin(TIME*2.65 + dot(at, vec3(3.65, 1.02, 2.52)));
    float crown = smoothstep(.72, 4.6, VERTEX.y);
    float ground = smoothstep(.015, .34, abs(VERTEX.y)) * (1. - smoothstep(.4, .8, VERTEX.y));
    vec3 wind = vec3(wave + .35*rush, .11*rush, .33*wave - .2*rush);
    VERTEX += (wind*mat3(MODEL_MATRIX)) * (.038*crown + .014*ground) * breeze;
}

void fragment() {
    // Retain the soft crown normals on both sides of the shoots.
    NORMAL = normalize(leaf_normal);
    vec3 color = COLOR.rgb;
    bool bark = color.r>color.g*1.22 && color.r<.61 && color.b<.36;
    if(bark) {
        vec2 uv=vec2((coord.x+.78*coord.z)*5.8,coord.y*.48);
        vec3 fleck=texture(grain,uv).rgb-.5;
        color*=1.+fleck.r*.97+fleck.g*.095;
    } else if(coord.y<.016) {
        vec3 soil=texture(grain,coord.xz*2.65).rgb-.5;
        color*=.91+soil.r*.88+soil.g*.39;
    } else {
        color=mix(color,vec3(dot(color,vec3(.31,.56,.13))),.054);
    }
    ALBEDO = color;
    ROUGHNESS = .96;
}

void light() {
    float n = dot(NORMAL, LIGHT);
    float wrap = max(n, 0.);
    float backlit = max(-n, 0.);
    vec3 filtered = mix(vec3(wrap), vec3(.24 + .76*wrap) + vec3(.52,.43,.13)*backlit, transmittance);
    DIFFUSE_LIGHT += (LIGHT_COLOR/PI) * ATTENUATION * filtered;
}
