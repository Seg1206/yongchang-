shader_type canvas_item;

uniform float softness : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float river = smoothstep(0.60, 0.66, uv.y) * (1.0 - smoothstep(0.76, 0.81, uv.y));
	river *= smoothstep(0.29, 0.36, uv.x) * (1.0 - smoothstep(0.66, 0.78, uv.x));
	float wave = sin(uv.y * 390.0 + TIME * 1.15) * sin(uv.x * 40.0 - TIME * 0.7);
	uv.x += river * wave * 0.0009;
	vec3 art = texture(TEXTURE, uv).rgb;
	vec2 gap = TEXTURE_PIXEL_SIZE * 7.0 * softness;
	vec3 side = (
		texture(TEXTURE, uv + vec2(gap.x, 0.0)).rgb +
		texture(TEXTURE, uv - vec2(gap.x, 0.0)).rgb +
		texture(TEXTURE, uv + vec2(0.0, gap.y)).rgb +
		texture(TEXTURE, uv - vec2(0.0, gap.y)).rgb) * 0.25;
	art = mix(art, side, softness * 0.66);
	art *= 1.0 + river * 0.042 * wave;
	float lantern = exp(-23.0 * distance(UV, vec2(0.087, 0.662)));
	art += vec3(1.0, 0.58, 0.33) * lantern * (0.015 + 0.014 * sin(TIME * 2.4));
	COLOR = vec4(art * (1.0 - 0.25 * softness), 1.0);
}
