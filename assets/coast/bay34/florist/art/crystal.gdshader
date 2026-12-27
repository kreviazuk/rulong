shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;
varying float height;
void vertex() {
 height = VERTEX.y;
}
void fragment() {
 vec3 n = normalize(NORMAL);
 float fresnel = pow(1.0-clamp(dot(n,VIEW),0.,1.), 2.);
 float line = 1.-smoothstep(.004,.023,abs(height-.63));
 float water = 1.-smoothstep(.626,.634,height);
 vec3 glass = mix(vec3(.72,.96,.99),vec3(.23,.83,.81),water*.8);
 // Paired reflections of the window and its mullion on curved glass.
 float pane = (1.-smoothstep(.045,.062,abs(n.x+.57))) +
              (1.-smoothstep(.011,.021,abs(n.x+.44)));
 float streak = smoothstep(.14,.33,height)*(1.-smoothstep(.72,.91,height));
 float rim = (1.-smoothstep(.021,.048,abs(n.x-.74)))*smoothstep(.48,.89,height);
 float reflectivity=clamp(.68*pane*streak+.73*rim+.51*line+fresnel,0.,1.);
 ALBEDO=mix(glass,vec3(1.,1.,.95),reflectivity);
 ALPHA=.135+.17*water+.68*reflectivity;
}
