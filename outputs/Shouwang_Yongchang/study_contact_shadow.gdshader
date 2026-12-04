shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float distance_from_center = length((UV - vec2(0.5)) * 2.0);
	float soft_edge = 1.0 - smoothstep(0.12, 1.0, distance_from_center);
	ALBEDO = vec3(0.041, 0.033, 0.030);
	ALPHA = soft_edge * soft_edge * strength;
}
