shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 float grit=texture(grain,p*.11).r;
 float shoal=1.-smoothstep(-84.,-80.,p.y+.39*sin(p.x));
 vec3 clay=mix(vec3(.82,.63,.41),vec3(1.,.85,.64),shoal);
 clay+=.17*(grit-.51)+.044*sin(p.y*4.9+sin(p.x*2.1)+grit*5.);
 ALBEDO=clay;
 ROUGHNESS=.98;
 SPECULAR=.06;
}
