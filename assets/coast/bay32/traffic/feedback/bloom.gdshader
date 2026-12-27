shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 signals;
uniform float spire;
uniform float dusk;
uniform int weather;
varying vec3 halo_color;
varying float strength;

void vertex(){
 vec4 centre = MODELVIEW_MATRIX[3];
 float diameter = INSTANCE_CUSTOM.x;
 int marker = int(INSTANCE_CUSTOM.z + .5);
 float energy = dusk;
 halo_color = vec3(1., .53, .17);
 if (marker < 4) {
  energy = signals[marker];
 } else if (marker == 4) {
  halo_color = vec3(1., .14, .055);
  energy = spire;
 } else if (marker == 6 || marker == 7) {
  halo_color = vec3(1., .14, .055);
  energy = dusk * .42 + .64 * (marker == 6 ? signals.x : signals.z);
 }
 float mist = weather == 1 || weather == 2 ? 1. : 0.;
 strength = energy * INSTANCE_CUSTOM.y * (1. + .14 * mist)
          * (1. - .75 * smoothstep(145., 345., -centre.z));
 centre.xy += VERTEX.xy * diameter * (1. + .17 * mist);
 // Just ahead of the local housing. Shoreline geometry still occludes it.
 centre.z += diameter > 10. ? 2.2 : .56;
 POSITION = PROJECTION_MATRIX * centre;
}

void fragment(){
 vec2 p = UV * 2. - 1.;
 float r2 = dot(p,p);
 float edge = max(0., 1. - r2);
 ALBEDO = halo_color;
 ALPHA = strength * edge * edge / (1. + r2 * 9.);
}
