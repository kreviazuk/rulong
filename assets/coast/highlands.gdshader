shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
uniform vec2 footprint=vec2(10000.);
uniform float humidity;
varying vec3 world;
varying vec3 swatch;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 swatch=COLOR.rgb;
}

void fragment(){
 // The baked UVs measure metres from the road and the shore. Irregular
 // verges and fine wind ripples remain stable as the walking lens turns.
 vec2 p=world.xz;
 vec2 rock=p+vec2(.42,.71)*world.y;
 float grain1=texture(grain,rock*.19).r-.5;
 float grain2=texture(grain,rock*1.82).r-.5;
 float dirt=1.-smoothstep(1.78,2.31,UV.x+.53*grain1+.2*grain2);
 float sand=smoothstep(-91.,-69.,p.x);
 vec3 clay=mix(vec3(.68,.428,.206),vec3(.91,.675,.345),sand);
 float rim=smoothstep(1.59,1.69,UV.x)-smoothstep(1.71,1.78,UV.x);
 clay*=.988+.15*rim-.115*smoothstep(1.1,1.9,UV.x);
 vec3 color=mix(swatch,clay,dirt);
 color=mix(vec3(.75,.53,.31),color,smoothstep(.4,2.5,UV.y));
 color*=1.+.31*grain1+.227*grain2+.023*sand*sin(dot(p,vec2(7.,21.))+grain1*3.);
 color*=1.-.58*(1.-smoothstep(.045,.48,length((p-footprint)*vec2(.91,1.))));
 float wet=humidity*(.39+.46*dirt);
 color*=1.-.46*wet;
 ALBEDO=OUTPUT_IS_SRGB?pow(max(color,vec3(.001)),vec3(.455)):color;
 ROUGHNESS=.94-.43*wet;
 SPECULAR=.21;
}
