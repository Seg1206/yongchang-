shader_type canvas_item;
render_mode unshaded;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE;
	vec4 center = texture(TEXTURE, UV);
	vec3 neighbors = (
		texture(TEXTURE, UV + vec2(step_uv.x, 0.0)).rgb +
		texture(TEXTURE, UV - vec2(step_uv.x, 0.0)).rgb +
		texture(TEXTURE, UV + vec2(0.0, step_uv.y)).rgb +
		texture(TEXTURE, UV - vec2(0.0, step_uv.y)).rgb) * 0.25;
	vec3 detail = center.rgb + clamp(center.rgb - neighbors, vec3(-0.10), vec3(0.10)) * 0.68;
	// Use the neighboring blank ink wash where the live quote is drawn.
	float quote = smoothstep(0.121, 0.133, UV.x) * (1.0 - smoothstep(0.306, 0.322, UV.x));
	quote *= smoothstep(0.511, 0.526, UV.y) * (1.0 - smoothstep(0.663, 0.683, UV.y));
	vec3 ink = mix(texture(TEXTURE, vec2(0.129, UV.y)).rgb,
		texture(TEXTURE, vec2(0.325, UV.y)).rgb, smoothstep(0.125, 0.325, UV.x));
	COLOR = vec4(mix(clamp(detail, vec3(0.0), vec3(1.0)), ink, quote), center.a) * tint;
}
