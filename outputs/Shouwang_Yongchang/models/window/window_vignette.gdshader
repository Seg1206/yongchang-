shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 centered = (UV - 0.5) * vec2(1.44, 1.0);
	float edge = smoothstep(0.38, 0.85, length(centered));
	COLOR = vec4(0.105, 0.057, 0.078, edge * 0.61);
}
