shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void vertex(){
 VERTEX.y-=mod(TIME*8.+MODEL_MATRIX[3].y*1.43,16.)-8.;
}
void fragment(){
 ALBEDO=vec3(.65,.78,.94);
 ALPHA=.23;
}
