shader_type spatial;
render_mode diffuse_burley;
uniform bool walk=false;
uniform float strength=1.;
varying vec3 local_pos;
varying flat float front;
void vertex(){
 local_pos=VERTEX;
 front=abs(NORMAL.x)>.99 && abs(abs(local_pos.x)-.116)<.001 ? sign(NORMAL.x) : 0.;
}
float sd_circle(vec2 p, vec2 c, float r) {
 return length(p - c) - r;
}

float sd_capsule(vec2 p, vec2 a, vec2 b, float r) {
 vec2 pa = p - a;
 vec2 ba = b - a;
 float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
 return length(pa - ba * h) - r;
}

float sd_taper(vec2 p, vec2 a, vec2 b, float ra, float rb) {
 vec2 pa = p - a;
 vec2 ba = b - a;
 float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
 return length(pa - ba * h) - mix(ra, rb, h);
}

float sd_round_box(vec2 p, vec2 c, vec2 b, float r) {
 vec2 q = abs(p - c) - b;
 return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float smin(float a, float b, float k) {
 float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
 return mix(b, a, h) - k * h * (1.0 - h);
}

float sdf_coverage(float d) {
 float aa = max(fwidth(d), 1e-4);
 return 1.0 - smoothstep(-0.55 * aa, 0.55 * aa, d);
}

// Swinging arms and a wide stride keep the figure readable across the road.
float walk_glyph(vec2 p) {
 p.x*=.79;
 float head = sd_circle(p, vec2(0.08, 0.75), 0.15);

 float torso = sd_taper(p, vec2(0.04, 0.44), vec2(-0.04, -0.02), 0.125, 0.115);

 float arm_f = min(
  sd_taper(p, vec2(0.07, 0.43), vec2(0.24, 0.22), 0.078, 0.076),
  sd_taper(p, vec2(0.24, 0.22), vec2(0.45, 0.30), 0.076, 0.071)
 );
 float arm_b = min(
  sd_taper(p, vec2(-0.02, 0.42), vec2(-0.24, 0.20), 0.078, 0.076),
  sd_taper(p, vec2(-0.24, 0.20), vec2(-0.37, -0.02), 0.076, 0.071)
 );

 float leg_f = min(
  sd_taper(p, vec2(-0.01, -0.04), vec2(0.22, -0.42), 0.104, 0.093),
  sd_taper(p, vec2(0.22, -0.42), vec2(0.36, -0.82), 0.093, 0.084)
 );
 float leg_b = min(
  sd_taper(p, vec2(-0.07, -0.04), vec2(-0.20, -0.44), 0.104, 0.093),
  sd_taper(p, vec2(-0.20, -0.44), vec2(-0.46, -0.81), 0.093, 0.084)
 );

 float body = smin(torso, min(arm_f, arm_b), 0.03);
 body = smin(body, min(leg_f, leg_b), 0.03);
 float d = min(body, head);
 return sdf_coverage(d);
}

// Blend only at the base of each finger, so the fingertips stay separate.
float stop_glyph(vec2 p) {
 vec2 q = p * vec2(.785,1.) - vec2(.06,.0);

 float f_index = sd_capsule(q, vec2(-0.17, 0.06), vec2(-0.18, 0.72), 0.072);
 float f_mid   = sd_capsule(q, vec2(0.02, 0.08),  vec2(0.02, 0.82),  0.074);
 float f_ring  = sd_capsule(q, vec2(0.21, 0.06),  vec2(0.22, 0.74),  0.072);
 float f_pinky = sd_capsule(q, vec2(0.39, 0.00),  vec2(0.41, 0.54),  0.066);
 float fingers = min(min(f_index, f_mid), min(f_ring, f_pinky));

 float palm  = sd_round_box(q, vec2(0.11, -0.26), vec2(0.24, 0.25), 0.13);
 float wrist = sd_round_box(q, vec2(0.08, -0.66), vec2(0.16, 0.14), 0.09);
 float hand  = smin(palm, wrist, 0.08);

 hand = smin(hand, fingers, 0.025);

 float thumb = min(
  sd_taper(q, vec2(-0.16, -0.36), vec2(-0.38, -0.12), 0.120, 0.085),
  sd_taper(q, vec2(-0.38, -0.12), vec2(-0.53, 0.12),  0.085, 0.076)
 );
 float d = smin(hand, thumb, 0.06);
 return sdf_coverage(d);
}

void fragment(){
 vec3 c=vec3(.887,.384,.017);
 vec3 glow=vec3(0.);
 ROUGHNESS=.47;
 METALLIC=.18;
 if(front!=0.){
  vec2 q=vec2(-local_pos.z*front,local_pos.y)/.377;
  float panel=1.-smoothstep(.952,1.,max(abs(q.x),abs(q.y)));
  vec3 hue=walk?vec3(.001,.88,.082):vec3(1.,.036,.015);
  float glyph=walk?walk_glyph(q):stop_glyph(q);
  c=mix(c,vec3(.006,.009,.009)+glyph*hue*strength*.4,panel);
  glow=hue*glyph*strength*2.;
  METALLIC=.03;
  ROUGHNESS=.72;
 }
 ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
 EMISSION=OUTPUT_IS_SRGB?pow(glow,vec3(.48)):glow;
}
