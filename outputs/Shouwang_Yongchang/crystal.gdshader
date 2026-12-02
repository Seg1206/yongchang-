shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform sampler2D art : source_color;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec3 c=texture(art,UV).rgb;
	ALBEDO=c*1.18;
	ALPHA=smoothstep(.58,.86,c.r)*smoothstep(.32,.59,c.g);
}
