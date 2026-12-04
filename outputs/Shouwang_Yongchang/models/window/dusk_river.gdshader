shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D view_art : source_color, filter_linear_mipmap, repeat_disable;
uniform bool water_surface = false;
uniform vec3 viewing_origin;
uniform vec3 art_center;
uniform vec2 art_size;
uniform float shore_v = 0.635;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float mirrored_u(float u) {
	return 1.0 - abs(mod(u, 2.0) - 1.0);
}

void fragment() {
	vec2 uv = UV;
	vec3 color;
	if (water_surface) {
		// Project the painted reflections onto the horizontal river surface.
		float t = (art_center.z - viewing_origin.z) / (world_position.z - viewing_origin.z);
		vec3 projected = viewing_origin + (world_position - viewing_origin) * t;
		uv = (projected.xy - art_center.xy) / art_size * vec2(1.0, -1.0) + 0.5;

		float distance_from_shore = max(0.0, world_position.z - art_center.z);
		float movement = smoothstep(0.0, 4.0, distance_from_shore);
		float wave = sin(world_position.z * 34.0 + world_position.x * 2.6 + TIME * 1.6);
		float cross_wave = sin(world_position.z * 57.0 - world_position.x * 9.2 - TIME * 2.19);
		// Compress the deeper projected rows to keep the image's fine wave texture.
		uv.y = shore_v + ((uv.y - shore_v) / (1.0 + max(0.0, uv.y - 0.91) * 3.3));
		uv.x += movement * (wave * 0.0032 + cross_wave * 0.0015);
		uv.y += movement * (cross_wave * 0.0026);
		uv.y = clamp(uv.y, shore_v - 0.004, 0.994);

		color = texture(view_art, vec2(mirrored_u(uv.x), uv.y)).rgb;
		float crest = pow(max(0.0, wave * 0.57 + cross_wave * 0.43), 5.0);
		float highlight = smoothstep(0.21, 0.6, dot(color, vec3(0.30, 0.57, 0.13)));
		color += vec3(1.0, 0.62, 0.40) * crest * highlight * movement * 0.085;
	} else {
		float sky = smoothstep(0.0, 0.26, -uv.y);
		float haze = smoothstep(0.02, 0.62, max(-uv.x, uv.x - 1.0));
		float sample_v = uv.y < 0.0 ? -uv.y * 0.65 : uv.y;
		color = texture(view_art, vec2(mirrored_u(uv.x), sample_v)).rgb;
		vec3 dusk = mix(vec3(0.70, 0.51, 0.53), vec3(0.51, 0.42, 0.56), smoothstep(-0.5, 0.55, 0.37 - uv.y));
		color = mix(color, dusk, max(sky, haze * 0.94));
	}
	ALBEDO = color;
}
