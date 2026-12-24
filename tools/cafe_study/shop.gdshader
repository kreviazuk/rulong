shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
varying vec3 eye;
varying float bulb;

void vertex() {
    p = VERTEX;
    n = NORMAL;
    eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD,1.)).xyz;
    vec3 c = pow(max(COLOR.rgb,vec3(.0004)),vec3(.47));
    bulb = 1.-step(.028,length(c-vec3(1.,.866,.568)));
    COLOR.rgb = c;
}

// Project the view ray onto the pane. Interior geometry stays depth-tested
// while all objects behind a pane share one moving reflection.
vec3 glass(vec2 q, vec3 ray) {
    vec2 v = q*.17 + vec2(ray.x,-ray.y)*.92;
    float canopy = texture(grain,v*1.37).r-.5;
    float sky = smoothstep(.08,.46,v.y + canopy*.41);
    float street = smoothstep(.55,.64,v.x+v.y*.43+.07*canopy);
    return mix(vec3(.106,.155,.145),vec3(.38,.57,.67),sky)
         + vec3(.17,.161,.135)*street + canopy*vec3(.082,.17,.123);
}

void fragment() {
    vec2 u = vec2(p.x+.76*p.z,p.y-.38*p.z);
    vec3 ray = normalize(eye-p);
    vec3 c = COLOR.rgb;
    float broad = texture(grain,u*.54).r-.5;
    float fine = texture(grain,u*5.72).r-.5;
    float wood = texture(grain,vec2(u.x*3.5,u.y*.43)).r-.5;
    bool canvas = p.z>2.17 && p.y>2.32 && p.y<2.94;
    bool plaster = c.r>.68 && c.g>.61 && p.y<2.75;
    float age = broad*.24 + fine*.173;
    if (plaster) age+=fine*.22;
    if (p.y>3.965 && p.z<2.32) age+=broad*.27+fine*.19;
    if (p.z>1.86 && p.z<2.08 && p.y<2.64) age+=wood*.24;
    if (canvas) age+=fine*.19;
    c*=1.+age;
    float ax = abs(p.x);
    float occlusion = .59+.41*smoothstep(.0,.435,p.y);
    if(p.z>1.76 && p.z<2.11) {
        occlusion *= 1.-.27*smoothstep(2.045,2.78,p.y)*(1.-smoothstep(2.78,3.015,p.y));
        occlusion *= 1.-.21*(1.-smoothstep(.0,.14,abs(p.y-3.815)));
        occlusion *= 1.-.31*(1.-smoothstep(.0,.17,abs(p.y-.539)))*(1.-smoothstep(.81,.93,abs(ax-1.86)));
    }
    ROUGHNESS=.78;
    SPECULAR=.23;
    EMISSION = bulb*vec3(.78,.448,.185);
    if(canvas) c*=.91;
    if (p.z>2.138 && p.y>3.18 && p.y<5.2) {
        ROUGHNESS=.47;
        SPECULAR=.41;
        EMISSION+=c*.127;
    }
    bool inside = p.z>.31 && p.z<1.804 && ax>.88 && ax<2.845 && p.y>.61 && p.y<2.58;
    bool entry = p.z>1.971 && p.z<1.976 && ax<.481 && p.y>1.013 && p.y<2.215;
    if ((inside || entry) && ray.z>.026) {
        vec2 q = p.xy + (1.91-p.z)*ray.xy/ray.z;
        vec3 refl = glass(q,ray);
        float f = pow(1.-abs(ray.z),2.);
        if (inside) {
            float warm = 1.-smoothstep(.03,.54,length(vec2(abs(ax-1.86)-.506,p.y-1.87)));
            EMISSION+=c*vec3(.52,.359,.24)*(.7+.52*warm)+refl*(.18+f);
            c*=.57;
        } else {
            EMISSION+=vec3(.119,.065,.033)+refl*(.31+f);
        }
        ROUGHNESS=.32;
    }
    if (ax>3.32 && ax<3.331 && p.y>.87 && p.y<2.49) {
        EMISSION+=glass(p.zy,ray.zyx)*.28;
        ROUGHNESS=.22;
    }
    ALBEDO=c*occlusion;
}
