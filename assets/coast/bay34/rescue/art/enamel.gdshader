shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

uniform float night;
uniform float mist;
uniform vec3 haze;
varying float veil;
varying float wet;

void vertex() {
 vec3 at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float d = length(CAMERA_POSITION_WORLD-at);
 veil = mix(.76*smoothstep(15.,265.,d),smoothstep(7.,115.,d),mist);
 wet = smoothstep(-.2,.52,at.y);
}
void fragment() {
 if (!FRONT_FACING) { NORMAL = -NORMAL; }
 float rim = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
 // Signal bulbs reserve 0x11, avoiding bright windows through thick fog.
 float bulb = 1.-step(.015,abs(COLOR.a-.06667));
 float glow = 1.-COLOR.a;
 ALBEDO = COLOR.rgb * mix(.63,1.,wet) * (1.-veil) * COLOR.a;
 EMISSION = mix(COLOR.rgb * glow + rim * vec3(.065,.10,.13),haze,veil*(1.-bulb*.68));
 ROUGHNESS = .56;
 SPECULAR = .24;
}
