shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

// A short exposure behind each solid blade. Both meshes use the same phase
// from the simulation, even while paused or when stepping through a landing.
uniform vec2 rotor;
uniform float view_range;
varying vec2 blade_xy;
varying float opacity;

void vertex(){
 float s=sin(rotor.x);
 float c=cos(rotor.x);
 blade_xy=mat2(vec2(c,-s),vec2(s,c))*VERTEX.xy;
 float depth=distance(MODEL_MATRIX[3].xyz,CAMERA_POSITION_WORLD);
 opacity=rotor.y*(1.-smoothstep(view_range*.72,view_range,depth));
}

void fragment(){
 float radius=length(blade_xy);
 float rim=smoothstep(.134,.201,radius)*(1.-smoothstep(.684,.724,radius));
 // Match the propeller's swept profile and fade before the next blade.
 float bend=mix(-.04,.103,smoothstep(.34,.72,radius));
 float lag=mod(atan(blade_xy.x,blade_xy.y+.00001)+bend+.23,TAU/3.)-.23;
 float arc=mix(.59,1.68,rotor.y);
 float streak=smoothstep(-.21,.04,lag)*(1.-smoothstep(.04,arc,lag));
 // Ivory band and gold tips leave warmer, slightly brighter trails.
 float stripe=smoothstep(.567,.598,radius);
 float tip=smoothstep(.602,.636,radius);
 vec3 color=mix(vec3(.012,.038,.055),vec3(1.,.876,.647),stripe);
 color=mix(color,vec3(1.,.469,.036),tip);
 if(!FRONT_FACING)NORMAL=-NORMAL;
 ALBEDO=OUTPUT_IS_SRGB ? pow(color,vec3(.45455)) : color;
 ROUGHNESS=.78;
 ALPHA=opacity*rim*(.064*rotor.y+streak*(.32+.11*tip))*smoothstep(.25,.85,length(VERTEX));
}
