shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Original coupe material inputs stay driven by coast_motor_car.motion.
uniform vec3 paint : source_color;
uniform bool brake;
uniform bool lit;
uniform float steer;
uniform float spin;
uniform bool reversing;
uniform float dirt;
uniform float sweep;
uniform float rinse;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;

mat2 rotate2(float a) {
    return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

void vertex() {
    p = VERTEX;
    // Model-space measurements from the coupe's hub and tyre profile.
    // The .395 m arch stays stationary while the .342 m tyres turn inside it.
    vec3 hub = vec3(sign(p.x)*.816,.342,sign(p.z)*1.45);
    vec3 r = p-hub;
    if (abs(r.x)<.15 && dot(r.yz,r.yz)<.119) {
        mat2 roll = rotate2(-spin);
        r.yz = roll*r.yz;
        NORMAL.yz = roll*NORMAL.yz;
        if (p.z<0.) {
            mat2 yaw = rotate2(steer*.43);
            r.xz = yaw*r.xz;
            NORMAL.xz = yaw*NORMAL.xz;
        }
        VERTEX = hub+r;
    }
}

bool tint(vec3 v, vec3 target) {
    return distance(v,target)<8.;
}

void fragment() {
    if (!FRONT_FACING) NORMAL=-NORMAL;
    vec3 v=(pow(max(COLOR.rgb,vec3(.00005)),vec3(1./2.4))*1.055-.055)*255.;
    vec3 c=COLOR.rgb;
    float edge=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
    float metal=.16;
    float rough=.49;
    vec3 glow=vec3(0.);
    if (reversing && p.z>2.394 && abs(abs(p.x)-.392)<.061 && abs(p.y-.668)<.09) {
        c=vec3(.79,.92,1.);
        glow=vec3(2.6,3.,3.2);
        rough=.16;
    } else if (tint(v,vec3(18,98,104)) || tint(v,vec3(11,70,77)) || tint(v,vec3(35,121,128))) {
        // Road dust clings to the rocker panel. The wet leading edge travels
        // along the same local Z axis as the spinning cloth drum.
        vec2 uv=vec2(p.x+p.y*.73,p.z+p.y*.49);
        vec2 grit=texture(grain,uv*.61).rg;
        float grainy=texture(grain,uv*4.1).r;
        float cleaned=smoothstep(-.08,.08,sweep-(p.z*.201+.5)+grit.y*.015)*step(.001,sweep);
        float wet=cleaned*rinse;
        float sill=1.-smoothstep(.21,.96,p.y);
        float dust=clamp((grit.x*.5+grainy*.78)*(.6+sill),0.,1.);
        float mud=clamp(dirt*(1.-cleaned)*dust*1.26,0.,.91);
        vec3 lacquer=paint*clamp((v.g-70.)*.008+.72,.7,1.2);
        c=mix(lacquer,vec3(.39,.245,.142)*(.5+grit.y),mud);
        rough=mix(.21-.12*wet,.86,mud);
        metal=.29*(1.-mud);
        glow=(.12*paint+edge*vec3(.16,.21,.27))*(1.-mud);
        glow+=wet*(.04+smoothstep(.78,.94,grainy)) * vec3(.5,.89,.99);
        CLEARCOAT=.85*(1.-mud);
        CLEARCOAT_ROUGHNESS=.14;
    } else if (tint(v,vec3(27,48,59)) || tint(v,vec3(41,68,82))) {
        vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
        vec3 ray=reflect(-normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz),n);
        c*=.48;
        glow=(lit?.11:1.)*mix(vec3(.018,.028,.05),vec3(.10,.23,.32),smoothstep(.16,.74,ray.y))*(.39+edge);
        rough=.1;
        metal=.4;
    } else if (tint(v,vec3(255,52,37)) || tint(v,vec3(191,27,26))) {
        glow=vec3(1.,.02,.004)*(brake?2.4:(lit?.94:.09));
        rough=.17;
    } else if (tint(v,vec3(255,243,212))) {
        glow=vec3(1.,.89,.61)*(lit?3.1:.23);
    } else if (c.r>.27) {
        metal=.55;
        rough=.21;
    }
    ALBEDO=c;
    METALLIC=metal;
    ROUGHNESS=rough;
    EMISSION=glow;
}
