shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The same displacement is applied to both native LODs and their fitted
// blossom / leaf / snow mesh. Wind is a world-space vector in the XZ plane.
uniform int role = 0; // broadleaf, detail, conifer tiers, trail flowers
uniform int season = 0;
uniform float clock = 0.0;
uniform vec2 wind = vec2(0.0);
uniform float damp = 0.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 albedo;
varying vec2 grain_uv;
varying float scatter;
varying float mantle;
varying vec3 sprays;

vec3 broadleaf(vec3 original, float growth, float patchiness, float tip, float exposure) {
 if (season == 0) {
  vec3 bud = mix(vec3(.35,.039,.104), vec3(1.,.60,.69), growth);
  vec3 green = original * vec3(.90,1.,.71);
  // Blooms gather in warm banks with gaps of fresh green at the edges.
  return mix(green, bud, smoothstep(.17,.43,patchiness + .12 * growth))
       * (.56 + .41 * tip);
 }
 if (season == 1) {
  return original * mix(vec3(.23,.46,.43),vec3(.82,.99,.67),tip)
       * (.77 + .26 * exposure);
 }
 if (season == 2) {
  float hue = clamp(.26 * growth + .80 * patchiness + .12 * tip,0.,1.);
  vec3 base = mix(vec3(.23,.009,.015),vec3(.90,.095,.011),smoothstep(.11,.60,hue));
  return mix(base,vec3(1.,.665,.046),smoothstep(.53,.97,hue))
       * (.46 + .58 * growth);
 }
 // Cool exposed undersides show through the uneven snow mantle.
 float ice = smoothstep(.32,.65,.48 * growth + .31 * tip + .40 * patchiness);
 vec3 blue = mix(vec3(.021,.046,.076),vec3(.103,.203,.244),growth);
 vec3 snow = mix(vec3(.38,.535,.72),vec3(.95,.98,1.),tip);
 return mix(blue, snow, ice);
}

void vertex() {
 vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
 grain_uv = vec2(world.x*.85+world.z,world.y+world.z*.13-world.x*.37);
 vec3 c = COLOR.rgb;
 scatter = 0.;
 mantle = 0.;
 sprays = vec3(0.);
 if (role < 2) {
  // The original palette separates green leaves from cedar and bare twigs.
  bool leaf = c.g > c.r * 1.08 && c.g > c.b;
  if (role == 1 || leaf) {
   float tip = smoothstep(1.61,4.47,VERTEX.y);
   float phase = dot(world.xz,vec2(.69,.33));
   float wave = sin(clock*1.52 + phase) + .34 * sin(clock*3.75 + phase*2.37 + world.y);
   float amplitude = (season == 3 ? .027 : .064) * smoothstep(.97,4.6,VERTEX.y);
   vec3 local_wind = vec3(wind.x,0.,wind.y) * mat3(MODEL_MATRIX);
   VERTEX += local_wind * (wave * amplitude / length(MODEL_MATRIX[0].xyz));
   if (role == 0) {
    // Break up the large facets of the middle-distance tufts. Anchor all
    // pattern coordinates before sway, then fade before blades get subpixel.
    float distance_m = distance(MODEL_MATRIX[3].xyz,CAMERA_POSITION_WORLD);
    sprays.xy = vec2(VERTEX.x + .53*VERTEX.z, VERTEX.y - .39*VERTEX.z) * 4.21;
    sprays.z = smoothstep(9.,13.,distance_m)*(1.-smoothstep(21.,34.,distance_m));
    float exposure = smoothstep(.15,1.77,length(VERTEX.xz));
    float growth = clamp(c.g * 1.33,0.,1.);
    float patchiness = .5 + .30 * sin(2.12 * world.x + 1.42 * world.z)
                          + .20 * sin(world.z * 3.31 - 1.83 * world.y);
    c = broadleaf(c, growth, patchiness, tip, exposure);
   }
   scatter = season == 3 ? .095 : .25;
   if (role == 1 && season == 3) {
    // Settle the wide caps into the outer shoots. Leave the thin ridges
    // along the inner forks and the small drifts at the trunk in place.
    VERTEX.y -= .065 * smoothstep(.33,1.1,length(VERTEX.xz)) * smoothstep(1.8,2.73,VERTEX.y);
    c = mix(c,vec3(.76,.85,.94),.65*(1.-smoothstep(.28,.90,c.r)));
    scatter = .32;
   }
  } else {
   c *= .77;
  }
 } else if (role == 2) {
  // The three original tapered boughs retain their silhouette and basal colour.
  float lift = VERTEX.y+.5;
  float patchiness = sin(world.x*.61 + world.z*.41);
  if (season == 0) {
   c = mix(c,vec3(.48,.71,.175),smoothstep(.52,.94,lift)*.61);
  } else if (season == 1) {
   c *= vec3(.72,1.,.94);
  } else if (season == 2) {
   vec3 larch = mix(vec3(.43,.113,.021),vec3(.98,.51,.037),lift);
   c = mix(c,larch,smoothstep(-.35,.76,patchiness));
  } else {
   // A cone has just two rings. Interpolate depth into the snow here
   // and shape its lower lip per pixel so each tier has its own ledge.
   mantle = lift - .32 + .09 * patchiness + .10 * c.g;
   c *= vec3(.47,.72,.92);
  }
  scatter = .09;
 } else {
  // The trail batch contains five florets over each broad cushion of
  // leaves. Close the original gap between the heads and their foliage.
  bool flower = c.r > .29;
  if (flower) {
   VERTEX.y -= .52;
   if (season == 0) c = mix(c,vec3(1.,.39,.61),.55);
   if (season == 2) c = mix(vec3(.74,.06,.007),vec3(1.,.54,.035),c.g);
   if (season == 3) c = vec3(.86,.93,1.);
  } else {
   VERTEX.y *= 1.24;
   if (season == 2) c = vec3(.18,.207,.027);
   if (season == 3) {
    mantle = VERTEX.y-.16;
    c = vec3(.045,.111,.126);
   }
  }
  if (flower && season == 3) mantle = .41;
 }
 albedo = c;
}

// Folded leaves, each rotated and offset slightly within its cell. Two
// overlapping sprays shade the opaque surface without alpha cuts or dithering.
float blade(vec2 uv) {
 vec2 seed = textureLod(grain,(floor(uv)+.5)/512.,0.).gb - .5;
 vec2 p = fract(uv) - .5 + seed*.15;
 vec2 axis = normalize(vec2(seed.x*2.4,.58));
 float along = dot(p,axis);
 float across = dot(p,vec2(-axis.y,axis.x));
 float shape = 1. - 4.7*along*along - abs(across)*3.64;
 return smoothstep(-.14,.16,shape)*(.55 + .33*seed.y + along + .21*smoothstep(-.06,.06,across));
}

void fragment() {
 if (!FRONT_FACING) NORMAL = -NORMAL;
 float g = texture(grain,grain_uv*.48).r-.5;
 vec3 c = albedo * (.92 + .31*g - .11*damp);
 if (sprays.z > 0.) {
  float a = blade(sprays.xy);
  float b = blade(vec2(sprays.x*.84+sprays.y*.75,sprays.y*.84-sprays.x*.75)+.46);
  float dapple = .72 + .54*max(a,b);
  c *= mix(1.,dapple,sprays.z);
 }
 if (role >= 2 && season == 3) {
  float seam = mantle + .063 * sin(grain_uv.x*11. + grain_uv.y*2.) + .068 * g;
  float cover = smoothstep(-.055,.023,seam);
  vec3 snow = mix(vec3(.39,.54,.72),vec3(.97,.99,1.),smoothstep(-.01,.19,seam));
  c = mix(c,snow*(.96+.13*g),cover);
 }
 ALBEDO = OUTPUT_IS_SRGB ? pow(max(vec3(.0),c),vec3(.45455)) : c;
 BACKLIGHT = c*scatter;
 ROUGHNESS = .66 - .24*damp;
}
