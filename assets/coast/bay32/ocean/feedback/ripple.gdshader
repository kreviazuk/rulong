shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;

void fragment(){
 // Thin leading crest and an irregular inner skirt on a real annulus.
 float u=UV.x*6.2831853+COLOR.r*13.0;
 float noise=.5+.22*sin(11.*u)+.18*sin(23.*u)+.1*sin(32.*u);
 float d=UV.y+.13*(noise-.5);
 float crest=smoothstep(.46,.77,d)*(1.-smoothstep(.77,1.,d));
 float foam=smoothstep(.08,.27,d)*(1.-smoothstep(.27,.5,d))*noise;
 ALPHA=COLOR.a*clamp(crest+foam,0.,1.)*smoothstep(.10,.56,noise);
 ALBEDO=vec3(.69,.96,1.);
 ROUGHNESS=.41;
}
