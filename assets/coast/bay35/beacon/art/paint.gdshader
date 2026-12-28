shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float mist;
uniform float intensity;
uniform vec3 aim; // direction x,z, optical range
uniform vec2 spread; // half-width, half-depth at optical range
varying vec3 point;
varying vec3 world_normal;
varying float veil;

void vertex(){
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = mat3(MODEL_MATRIX) * NORMAL;
	float d = length(point - CAMERA_POSITION_WORLD);
	veil = 0.69 * smoothstep(52., 220., d);
	veil += mist * (1.0 - veil) * smoothstep(12., 89., d) * 0.94;
}

void fragment(){
	vec3 v = normalize(CAMERA_POSITION_WORLD - point);
	vec3 n = normalize(world_normal);
	if (dot(v, n) < 0.) n = -n;
	float metal = step(0.55, COLOR.a) * (1. - step(0.8, COLOR.a));
	float glow = 1. - step(0.45, COLOR.a);
	float lamp = 1. - step(0.09, COLOR.a);
	float near_tower = 1. - smoothstep(3.5, 6.5, length(point.xz));
	vec3 delta = vec3(0., 13.55, 0.) - point;
	float dist = length(delta);
	vec3 l = delta / max(0.01, dist);
	vec3 moon = normalize(vec3(-0.54, 0.87, -0.57));
	float moonlight = max(0., dot(n, moon));
	float rim = pow(1. - max(0., dot(n, v)), 3.);
	float sun = max(0., dot(n, l));
	float brass = pow(max(0., dot(n, normalize(l + v))), 32.);
	float edge = pow(max(0., dot(n, normalize(moon + v))), 54.);
	vec3 warm = vec3(1., 0.61, 0.27);
	vec3 base = vec3(0.34, 0.43, 0.65) + vec3(0.42, 0.49, 0.53) * moonlight;
	// Spiral landing lamps spaced vertically inside the drum.
	float indoor = near_tower * (1. - smoothstep(10., 11.5, point.y));
	float spacing = fract((point.y - 2.65)/3.0) - 0.5;
	float pool = 1. - abs(spacing) * 1.85;
	float inward = clamp(-dot(point.xz, n.xz) * 0.42 + n.y * 0.43, 0., 1.);
	// The five sconces on each landing warm nearby masonry. The broad blue
	// fill is subdued here so a white wall never outshines a lamp or face.
	float radius = length(point.xz);
	float azimuth = atan(point.x, point.z + 0.0001);
	float bay = fract(azimuth / 1.25663706) - 0.5;
	float level = clamp(floor((point.y - 2.44) / 3.), 0., 2.);
	vec3 offset = vec3(3.30 * bay * 1.25663706, point.y - 3.94 - 3.0 * level, radius - 3.30);
	float sconce = 1. - smoothstep(0.04, 1.75, length(offset));
	float wall = smoothstep(2.83, 3.36, radius);
	vec3 soft = vec3(0.24, 0.35, 0.51) + vec3(0.23, 0.25, 0.33) * moonlight;
	soft += warm * (0.17 + 0.41 * inward + 0.14 * pool) * (1. - 0.70 * wall);
	soft += warm * 0.75 * sconce;
	base = mix(base, soft, indoor);
	base += warm * (0.23 + 1.65 * sun) * (1. - smoothstep(0., 6.3, dist));
	vec2 ground = point.xz;
	float along = dot(ground, aim.xy);
	float across = dot(ground, vec2(aim.y, -aim.x));
	vec2 uv = vec2(across, along - aim.z) / spread;
	float spot = (1. - smoothstep(0.67, 1.33, max(abs(uv.x), abs(uv.y)))) * intensity;
	base += spot * vec3(0.98, 0.95, 0.72);
	base *= mix(0.45, 1., smoothstep(0., 0.72, point.y));
	vec3 tint = base * COLOR.rgb + vec3(0.09, 0.145, 0.21) * rim;
	float polish = mix(1., 0.43, indoor);
	tint += (0.05 + metal) * polish * (vec3(0.64, 0.87, 1.) * edge + warm * brass);
	tint += metal * warm * polish * (0.19 + 0.30 * max(0., n.y) + 0.22 * rim);
	// Roll off only the brightest highlights, before mixing the emissive glass.
	vec3 excess = max(tint - vec3(0.78), vec3(0.));
	tint = mix(tint, tint - excess + excess / (1. + 4.6 * excess), indoor);
	tint = mix(tint, COLOR.rgb, glow);
	vec3 haze = mix(vec3(0.18,0.32,0.50), vec3(0.37,0.52,0.65), mist);
	ALBEDO = mix(tint, haze, veil * (1. - lamp * 0.89));
}
