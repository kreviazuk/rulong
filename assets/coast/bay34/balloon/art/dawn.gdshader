shader_type sky;
uniform sampler2D clouds : filter_linear, repeat_enable;
uniform float dusk;
uniform bool compat;
uniform vec3 sun_dir;
void sky(){
 vec3 d=EYEDIR;
 vec2 uv=vec2(atan(d.x,-d.z)/TAU,.5-max(.005,asin(d.y))/PI);
 vec3 cloud=texture(clouds,uv).rgb;
 float h=smoothstep(.015,.64,d.y);
 float glow=max(0.,dot(d,sun_dir));
 vec3 zenith=mix(vec3(.12,.54,1.38),vec3(.122,.102,.36),dusk);
 vec3 horizon=mix(vec3(1.88,.91,.55),vec3(1.78,.34,.21),dusk);
 vec3 blue=mix(horizon,zenith,sqrt(h));
 vec3 vapor=mix(vec3(1.36,.89,.79),vec3(.94,.27,.39),dusk);
 vec3 c=blue*.76+min(cloud,vec3(3.))*vapor*.42;
 c+=vec3(1.69,.73,.18)*pow(glow,43.)+vec3(3.2,1.47,.36)*pow(glow,591.);
 c+=vec3(4.,3.7,2.9)*smoothstep(.99935,.99948,glow);
 if(AT_CUBEMAP_PASS)c=min(c,vec3(4.3));
 COLOR=compat?pow(max(c,vec3(0.)),vec3(.45455)):c;
}
