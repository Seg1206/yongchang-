shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float rate = 1.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float angle = atan(p.y, p.x);
	float time = TIME * rate;
	float radius = length(p);
	float trace = 0.73 + 0.045 * sin(angle * 2.0 + time * 1.12);
	float tip = pow(0.5 + 0.5 * cos(angle - time * 2.7), 6.0);
	float tail = pow(0.5 + 0.5 * cos(angle - time * 2.7 + 0.96), 3.0);
	float thread = exp(-pow((radius - trace) / 0.020, 2.0));
	float halo = exp(-pow((radius - trace) / 0.075, 2.0));
	float echo = exp(-pow((radius - trace * 0.82) / 0.018, 2.0));
	float knot = pow(0.5 + 0.5 * cos(angle - time * 2.7), 116.0) * halo;
	ALBEDO = mix(vec3(1.0, 0.56, 0.43), vec3(1.0, 0.94, 0.66), tip);
	ALPHA = intensity * (thread * (0.18 + 0.58 * tail) + halo * tip * 0.17
		+ echo * (1.0 - tail) * 0.15 + knot * 0.60);
}
