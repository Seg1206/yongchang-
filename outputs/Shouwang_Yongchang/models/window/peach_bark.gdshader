shader_type spatial;
render_mode diffuse_burley;
varying vec3 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float drift = sin(world_at.y * 13.1 + world_at.x * 6.9) * 2.0;
	float grain = sin(world_at.z * 130.0 + world_at.x * 51.0 + drift);
	float hairlines = sin(world_at.z * 490.0 - world_at.x * 193.0 - drift * 1.37);
	float grain_blend = grain * 0.19 + hairlines * 0.076 + 0.36;
	ALBEDO = mix(vec3(.073, .028, .023), vec3(.205, .087, .061), grain_blend);
	ROUGHNESS = 0.89;
}
