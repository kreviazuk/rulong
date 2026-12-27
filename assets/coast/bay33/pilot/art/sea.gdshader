shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir;
uniform int hour;
uniform float seconds;
varying vec3 world;

void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float shelf(vec2 p, vec2 center, vec2 radius){
 return 1.-smoothstep(.8,1.52,length((p-center)/radius));
}

void fragment(){
 vec2 p=world.xz;
 vec3 ray=normalize(CAMERA_POSITION_WORLD-world);
 float dist=length(CAMERA_POSITION_WORLD-world);
 float cloud=texture(grain,p*.005+vec2(.002*seconds,0.)).r;
 float shoal=max(shelf(p,vec2(-67.,-23.),vec2(84.,104.)),shelf(p,vec2(58.,-52.),vec2(127.,137.)));
 shoal=max(shoal,shelf(p,vec2(-79.,-162.),vec2(120.,74.)));
 float shallow=clamp(.74*shoal+cloud*.63-.24,0.,1.);
 vec3 water=mix(vec3(.024,.19,.39),vec3(.047,.59,.57),shallow);
 vec3 horizon=vec3(.66,.86,.98);
 vec3 glint=vec3(1.36,1.14,.72);
 if(hour==1){
  water*=vec3(1.03,.48,.74);
  horizon=vec3(.95,.48,.44);
  glint=vec3(2.,.58,.23);
 }else if(hour==2){
  water*=vec3(.24,.22,.38);
  horizon=vec3(.13,.18,.38);
  glint=vec3(.42,.56,.86);
 }
 vec2 uv=p*vec2(.041,.184);
 vec2 fine=texture(grain,uv+seconds*vec2(-.011,.048)).rg-.5;
 vec2 swell=texture(grain,uv*.39+vec2(.017,.016)*seconds).rg-.5;
 vec2 normal=.28*fine+.47*swell;
 vec3 n=normalize(vec3(normal.x,1.,normal.y));
 float fresnel=pow(1.-max(dot(n,ray),0.),3.1);
 vec3 c=mix(water,horizon,min(.59,fresnel*.67));
 c*=.88+.22*cloud+normal.y*.39;
 // Keep a warm ribbon on the sea when the sun drops behind the mountains.
 vec3 half_dir=normalize(ray+sun_dir);
 float light=max(dot(half_dir,n),0.);
 c+=glint*(.27*pow(light,37.)+.93*pow(light,290.));
 c=mix(c,horizon,smoothstep(155.,730.,dist));
 ALBEDO=OUTPUT_IS_SRGB?pow(max(c,vec3(0.)),vec3(.45455)):c;
}
