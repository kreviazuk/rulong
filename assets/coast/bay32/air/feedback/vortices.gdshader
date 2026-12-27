shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Each pair stores the actual left and right wingtip world positions.
// W holds the strength when laid down, so the wake detaches during flare.
uniform vec4 wake[96];
uniform int oldest;
uniform float drift;
uniform float fraction;
uniform float range_m;
uniform vec4 tint;
varying float opacity;

void vertex(){
 int i=min(int(VERTEX.x),oldest);
 int side=int(VERTEX.y);
 int idx=i*2+side;
 vec4 point=wake[idx];
 vec3 path=wake[min(idx+2,oldest*2+side)].xyz-wake[max(idx-2,side)].xyz;
 float age=i==0 ? 0. : (float(i)-1.+fraction)/46.;
 vec3 pos=point.xyz;
 // Downwash subsides as the vortices broaden and move with the air.
 pos.y-=age*(.92+.11*sin(pos.z*.33+pos.x*.19));
 pos.x+=drift*age*age+.22*age*sin(pos.x*.23+pos.z*.28);
 vec3 to_eye=CAMERA_POSITION_WORLD-pos;
 float d=length(to_eye);
 vec3 axis=cross(path,to_eye);
 axis=dot(axis,axis)>.00001 ? normalize(axis) : INV_VIEW_MATRIX[0].xyz;
 float width=.043+.42*age+min(.0031*d,.43);
 float fade=smoothstep(.0,.055,age)*(1.-smoothstep(.09,.999,age));
 opacity=fade*point.w*tint.a*(1.-smoothstep(.62*range_m,range_m,d));
 VERTEX=pos+axis*VERTEX.z*width;
}

void fragment(){
 float edge=abs(2.*UV.x-1.);
 ALBEDO=tint.rgb;
 ALPHA=opacity*(1.-smoothstep(.03,1.,edge));
}
