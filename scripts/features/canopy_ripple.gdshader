shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

uniform float night;
uniform float wind;
varying float phase;

void vertex() {
 // The boat rocks independently. The ripple stays on the lagoon surface.
 vec4 world = MODEL_MATRIX*vec4(VERTEX,1.);
 world.y = -1.425;
 POSITION = PROJECTION_MATRIX*VIEW_MATRIX*world;
 phase = MODEL_MATRIX[3].x+TIME*1.78;
}

void fragment() {
 vec2 p = (UV-.5)*vec2(3.2,4.14);
 float wave = .042*sin(p.x*9.+phase)+.053*cos(p.y*8.7-phase);
 float distance_to_boat = length(p) + wave*(.65+wind);
 float shadow = .64*(1.-smoothstep(.86,1.42,distance_to_boat));
 float ridge = abs(distance_to_boat-1.13-.084*sin(phase));
 float glint = (1.-smoothstep(.01,.073,ridge))*(.46+.24*cos(phase+p.x*4.6-p.y*3.));
 ALBEDO = mix(vec3(.016,.125,.235),mix(vec3(.82,.98,1.),vec3(.29,.6,.92),night),glint);
 ALPHA = max(shadow,glint);
}
