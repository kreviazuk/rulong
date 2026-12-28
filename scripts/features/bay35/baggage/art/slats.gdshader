shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float offset = 0.;
uniform float pitch = .22;

// The entire racetrack shares a single arc-length coordinate and an
// integral number of slats. Offset is game time, never shader TIME.
void fragment(){
 float s = (UV.x-offset)/pitch;
 float t = UV.y;
 float width = max(fwidth(s)*.63,.009);
 float groove = abs(fract(s+.5)-.5);
 float seam = 1.-smoothstep(.016-width,.016+width,groove);
 float edge = 1.-smoothstep(.048-width,.048+width,groove);
 float brushed = .014*cos(6.283185*fract(7.*s));
 vec3 rubber = mix(vec3(.083,.134,.17),vec3(.15,.213,.247),t)+brushed;
 rubber *= .83+.17*smoothstep(.0,.19,min(t,1.-t));
 vec3 plate = mix(rubber,vec3(.27,.37,.42),edge*.5);
 float line = 1.-smoothstep(.012,.023,abs(min(t,1.-t)-.065));
 float mark = abs(fract((s+abs(t-.50)*1.72)/12.)-.5)*12.;
 float guide = (1.-smoothstep(.113,.18,mark))*(1.-smoothstep(.151,.176,abs(t-.5)));
 plate = mix(plate,vec3(.92,.68,.19),max(guide,line)*.92);
 ALBEDO = mix(plate,vec3(.013,.023,.028),seam);
 ROUGHNESS = .49;
 SPECULAR = .34;
}
