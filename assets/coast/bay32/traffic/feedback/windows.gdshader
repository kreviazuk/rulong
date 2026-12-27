shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform int hour;
uniform int weather;
uniform bool blackout;
uniform vec3 sun_dir;
uniform vec4 rooms;
uniform vec4 signals;
uniform float spire;
varying vec3 tint;
varying float pane_y;

// East has three terraces. Identify a pane by its baked paint, facade
// orientation and floor. All four vertices share a schedule, even on a
// rotated wall. No UVs, duplicate panes or extra reflection draw required.
vec3 light_at(vec3 p, vec3 n, vec3 paint, vec3 base_color, out float height){
 height = -1.;
 bool amber = distance(paint, vec3(1.,.6105,.1714)) < .014;
 bool ivory = distance(paint, vec3(1.,.7991,.3813)) < .014;
 bool glass = distance(paint, vec3(.147,.319,.381)) < .014;
 bool dark = distance(paint, vec3(.061,.134,.181)) < .014;
 if (distance(paint, vec3(1.,.117,.0595)) < .014) {
  return base_color + spire * vec3(1.94,.084,.027);
 }
 if (!amber && !ivory && !glass && !dark) return base_color;
 // Four pairs of gold caps at the end of the piers.
 if (amber && p.x < 206. && abs(abs(p.y - 3.5) - .38) < .04) {
  int pier = p.z < -137. ? 0 : (p.z < -56. ? 1 : (p.z < 22. ? 2 : 3));
  return base_color + vec3(1.76,.68,.17) * signals[pier];
 }
 // Keep the ferry clock and the lantern readable independently of the flats.
 if (p.x > 216. && p.x < 226. && abs(p.z + 29.) < 10. && (amber || ivory)) {
  float power = hour == 2 ? 1. : .49;
  return base_color + power * (ivory ? vec3(1.68,.88,.29) : vec3(1.46,.46,.105));
 }
 float base = p.x < 232. ? 2.82 : (p.x < 251. ? 4.82 : 8.7);
 float storey = floor((p.y - base) / 3.05 + .5);
 height = step(base + storey * 3.05, p.y);
 float seed = fract(dot(n.xz, vec2(13.45, 27.78)) + storey * .367
                + base * .563 + (ivory ? .31 : (glass ? .63 : 0.)));
 // The baked amber paint identifies a room, not the unlit glass. Reflect
 // the sky in every dark pane so sunset alone cannot switch the lights on.
 vec3 sky = hour == 1 ? vec3(.057,.111,.229) : vec3(.009,.025,.092);
 vec3 reflection = sky * mix(.56,1.21,height) * (.81 + .34 * seed);
 if (dark || (glass && seed > .38)) return reflection;
 float on = rooms[int(seed * 4.)];
 float warmth = fract(seed * 5.3);
 vec3 lamp = amber ? mix(vec3(1.07,.32,.087), vec3(1.19,.61,.17), warmth)
                   : mix(vec3(1.12,.63,.27), vec3(1.08,.90,.59), warmth);
 if (glass) lamp = mix(vec3(.94,.39,.26), vec3(.37,.61,.76), step(.2,seed));
 // A brighter ceiling and a warmer pool of light below the transom.
 lamp *= mix(vec3(.68,.49,.40), vec3(1.09), height);
 return mix(reflection, lamp, on);
}

void vertex(){
 // Same sun, waterline and weather haze as the non-ridge part of vista.
 vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
 vec3 n = MODEL_NORMAL_MATRIX * NORMAL;
 float sun = max(dot(n,sun_dir),0.);
 float overcast = weather == 2 ? .74 : (weather == 1 ? .55 : (weather == 3 ? .42 : 0.));
 vec3 ambient = hour == 0 ? vec3(.51,.62,.74) : (hour == 1 ? vec3(.36,.28,.42) : vec3(.041,.064,.142));
 vec3 direct = hour == 0 ? vec3(.76,.68,.52) : (hour == 1 ? vec3(1.12,.42,.17) : vec3(.124,.143,.31));
 vec3 mist = hour == 0 ? vec3(.70,.88,.94) : (hour == 1 ? vec3(.86,.42,.38) : vec3(.085,.081,.216));
 vec3 c = COLOR.rgb * (ambient * (.92 + .22*n.y) + direct * sun * (1. - overcast));
 c *= mix(.53,1.,smoothstep(-.8,3.,world.y));
 float height = -1.;
 if (!blackout && hour > 0) c = light_at(world,n,COLOR.rgb,c,height);
 pane_y = height;
 float depth = distance(CAMERA_POSITION_WORLD,world);
 float haze = .86 * (1. - exp(-max(depth - 28.,0.) * (.00165 + .0026 * overcast)));
 tint = mix(c,mist,haze);
 if (OUTPUT_IS_SRGB) tint = pow(tint,vec3(.45455));
}

void fragment(){
 // Fade the thin frame away below a few pixels per window, especially
 // in the reduced-resolution mirror. Non-pane vertices carry -1.
 float detail = 1. - smoothstep(.09,.22,fwidth(pane_y));
 float transom = 1. - smoothstep(.026,.093,abs(pane_y - .72));
 float lintel = smoothstep(.84,1.,pane_y);
 ALBEDO = tint * (1. - detail * (.40 * transom + .20 * lintel));
}
