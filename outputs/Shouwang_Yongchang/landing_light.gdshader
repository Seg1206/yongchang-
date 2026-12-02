shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform float progress = 1.0;

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float wave = 0.13 + progress * 0.79;
	float ring = exp(-pow((r-wave)/0.040, 2.0));
	float second = exp(-pow((r-wave+0.09)/0.023, 2.0));
	float halo = exp(-r*r*8.0) * (1.0-progress);
	float fade = 1.0 - smoothstep(0.08, 1.0, progress);
	ALBEDO = mix(vec3(1.0,0.60,0.35), vec3(1.0,0.89,0.65), ring);
	ALPHA = (ring*0.42 + second*0.13 + halo*0.10) * fade;
}
