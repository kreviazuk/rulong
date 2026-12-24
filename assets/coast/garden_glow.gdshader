shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float warmth = 0.;
varying float strength;
varying float spread;
varying float pavement;

void vertex() {
 vec4 centre = MODELVIEW_MATRIX[3];
 strength = warmth * INSTANCE_CUSTOM.z * smoothstep(.42, 1.3, -centre.z);
 if (INSTANCE_CUSTOM.w > .5) {
  // Face the camera, with the brightest point just in front of the glass.
  centre.xy += VERTEX.xy * INSTANCE_CUSTOM.x;
  centre.z += INSTANCE_CUSTOM.y;
  POSITION = PROJECTION_MATRIX * centre;
  spread = 22.;
  pavement = 10.;
 } else {
  // The light falling on the stones fades out at the kerb.
  vec3 local = vec3(VERTEX.x * INSTANCE_CUSTOM.x, 0., VERTEX.y * INSTANCE_CUSTOM.y);
  POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(local, 1.));
  spread = 1.6;
  pavement = MODEL_MATRIX[3].x + local.x;
 }
}

void fragment() {
 vec2 delta = UV * 2. - 1.;
 float r2 = dot(delta, delta);
 float falloff = max(0., 1. - r2);
 ALBEDO = vec3(1., .445, .134);
 ALPHA = strength * smoothstep(6.54, 6.79, pavement) * falloff * falloff / (1. + r2 * spread);
}
