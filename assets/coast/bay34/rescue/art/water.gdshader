shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float clock;
uniform float night;
uniform float mist;
uniform vec3 haze;
uniform vec4 yacht; // x,z, unit aft
uniform vec4 skiff;
uniform vec2 wakes;
uniform vec2 search;
uniform vec2 second;
uniform vec2 third;
uniform float home;
uniform float radius;
varying vec3 point;
varying vec2 slope;

// Match sea.gd's _wave at each keel. The dense mesh covers a camera-relative
// square snapped to whole grid steps, so crests stay put when driving.
void vertex(){
 vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 vec3 phase=vec3(.39*p.x+.63*p.y,.73*p.x-.34*p.y,.23*p.x+1.24*p.y)
           +clock*vec3(1.27,-1.93,2.12);
 vec3 amp=vec3(.089,.058,.034)*(1.+mist*.31+night*.51);
 VERTEX.y=dot(sin(phase),amp);
 vec3 grad=cos(phase)*amp;
 slope=vec2(dot(grad,vec3(.39,.73,.23)),dot(grad,vec3(.63,-.34,1.24)));
 point=vec3(p.x,VERTEX.y,p.y);
}

vec2 trail(vec2 p,vec4 hull,float power,float size,float ripple) {
 vec2 q=(p-hull.xy)/size;
 float z=dot(q,hull.zw);
 float x=abs(dot(q,vec2(hull.w,-hull.z))+.113*ripple);
 float wake=clamp(z+1.3,0.,1.)*(1.-smoothstep(1.88,13.,z))*power;
 float froth=(1.-smoothstep(.09,.63,abs(x-(1.04+.22*z)-.13*ripple)));
 froth+=smoothstep(1.8,2.6,z)*.81*(1.-smoothstep(.27,1.1,x));
 float shade=1.-smoothstep(.81,1.69,length(vec2(x,z*.49)));
 return vec2(wake*clamp(froth+.22*ripple,0.,1.),shade);
}

// Small shafts of reflected light oriented toward the eye.
float reflection(vec2 p,vec2 at,vec2 eye,float r) {
 vec2 d=p-at;
 float width=abs(dot(d,vec2(eye.y,-eye.x))+.53*r);
 float len=dot(d,eye);
 return (1.-smoothstep(.3,1.4,width))*
        smoothstep(-1.,.6,len)*(1.-smoothstep(.5,13.,len));
}

void fragment(){
 vec2 p=point.xz;
 vec3 diff=CAMERA_POSITION_WORLD-point;
 float distance_to_eye=length(diff);
 vec3 ray=normalize(diff);
 float a=sin(dot(p,vec2(.9,.29))+clock*1.2)+sin(dot(p,vec2(.29,-1.17))-clock*1.13);
 float b=sin(4.6*p.y+2.42*p.x-2.14*clock+a);
 float c=sin(7.56*p.y-1.54*p.x+1.9*clock+1.45*b);
 float crest=(.64*b+.36*c)*(1.-.8*smoothstep(12.,76.,distance_to_eye));
 vec3 n=normalize(vec3(-slope.x+.113*crest,1.,-slope.y+.091*crest));
 float edge=pow(1.-clamp(dot(n,ray),0.,1.),3.);
 float d=length(p);
 vec3 deep=mix(vec3(.017,.41,.67),vec3(.06,.13,.295),night);
 vec3 shallow=mix(vec3(.11,.766,.762),vec3(.012,.349,.421),night);
 vec3 base=mix(shallow,deep,smoothstep(4.,73.,d+3.5*a));
 base=mix(base,vec3(.208,.51,.608),mist*.58);
 base+=(.16*crest+.116*a+.51*point.y)*mix(vec3(.23,.33,.33),vec3(.11,.16,.23),night);
 vec3 sea=mix(base,haze,edge*.73);
 float glint=dot(reflect(-ray,n),normalize(vec3(-.45,.63,-1.)));
 vec3 sun=mix(vec3(1.,.91,.698),vec3(.57,.859,1.),night);
 sea+=sun*(.17*smoothstep(.88,.974,glint)+.74*smoothstep(.973,1.,glint))*(1.-mist*.7);
 vec2 churning=trail(p,yacht,wakes.x,1.,crest)+trail(p,skiff,wakes.y,.75,crest);
 float shade=1.-smoothstep(.68,1.72,min(length(p-second),length(p-third)));
 sea*=1.-.42*clamp(churning.y+shade,0.,1.);
 vec3 foam=mix(vec3(.90,1.,.975),vec3(.62,.88,1.),night);
 sea=mix(sea,foam,min(1.,churning.x));
 vec2 axis=p-yacht.xy;
 float lengthwise=dot(axis,search);
 float radial=abs(dot(axis,vec2(search.y,-search.x))-.52);
 float beam=(1.-smoothstep(.52,1.,radial/max(.1,.27*lengthwise)))*
             smoothstep(2.,7.,lengthwise)*(1.-smoothstep(7.,20.,lengthwise));
 sea+=beam*vec3(.57,.54,.29)*(.89+crest*.4)*max(mist,night);
 vec2 eye=normalize(ray.xz+vec2(.00001));
 float glitter=reflection(p,skiff.xy,eye,crest)+reflection(p,second,eye,crest)+reflection(p,third,eye,crest);
 glitter+=reflection(p,vec2(-50.,28.),eye,crest)*1.73+reflection(p,vec2(-49.,-166.),eye,crest);
 sea+=vec3(1.,.64,.19)*glitter*(.26+.21*crest)*max(.12,max(mist,night));
 float pool=1.-smoothstep(.104,.292,abs(d-radius+.09*a));
 sea=mix(sea,vec3(.32,1.,.78),pool*home*.88);
 float fog=mix(smoothstep(65.,207.,distance_to_eye),smoothstep(8.,96.,distance_to_eye),mist);
 ALBEDO=mix(sea,haze,fog);
}
