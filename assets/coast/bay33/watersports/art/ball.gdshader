shader_type spatial;
varying vec3 unit;
void vertex(){unit=normalize(VERTEX);}
void fragment(){
 vec3 p=normalize(unit);
 vec3 a=abs(p);
 float phase=0.;
 if(a.x>max(a.z,a.y)){phase=p.y+.20*p.z*p.z;}
 else if(a.z>a.y){phase=p.x+.20*p.y*p.y;}
 else{phase=p.z+.20*p.x*p.x;}
 vec3 clay=phase<-.22?vec3(.06,.29,.77):(phase>.26?vec3(1.,.41,.086):vec3(1.,.985,.8));
 ALBEDO=clay;
 ROUGHNESS=.62;
}
