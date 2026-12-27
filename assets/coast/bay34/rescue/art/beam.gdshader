shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back;
void fragment() {
 ALBEDO=vec3(1.,.926,.596);
 ALPHA=.17*pow(1.-UV.y,1.66);
}
