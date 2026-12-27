shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir;
uniform float seconds;
uniform float dusk;
varying vec3 p;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 ray=normalize(CAMERA_POSITION_WORLD-p);
 float depth=length(CAMERA_POSITION_WORLD-p);
 vec2 uv=p.xz*vec2(.027,.115);
 float shelf=texture(grain,p.xz*.011+vec2(.001*seconds,0.)).r;
 vec2 swell=texture(grain,uv+seconds*.028).rg-.5;
 vec2 wave=texture(grain,uv*3.-vec2(.011,.069)*seconds).rg-.5;
 vec3 n=normalize(vec3(.34*swell+.23*wave,1.).xzy);
 vec3 sea=mix(vec3(.011,.13,.31),vec3(.059,.68,.51),shelf);
 sea*=vec3(1.,1.-.49*dusk,1.-.16*dusk);
 vec3 sky=mix(vec3(.96,.82,.65),vec3(.93,.42,.35),dusk);
 float fresnel=pow(1.-max(0.,dot(n,ray)),3.);
 vec3 color=mix(sea,sky,fresnel*.42);
 color*=.96+.25*swell.y+.12*wave.y;
 float gleam=max(0.,dot(n,normalize(ray+sun_dir)));
 color+=vec3(1.79,.98-.49*dusk,.35)*(.25*pow(gleam,68.)+.88*pow(gleam,395.));
 color=mix(color,sky,smoothstep(161.,621.,depth));
 ALBEDO=OUTPUT_IS_SRGB?pow(color,vec3(.45455)):color;
}
