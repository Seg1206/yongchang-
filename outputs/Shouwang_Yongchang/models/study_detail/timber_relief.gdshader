shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 timber : source_color = vec4(.42,.22,.13,1.0);
varying vec3 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 grain_uv = world_at.xz + vec2(world_at.y * .19, world_at.y * .78);
	float swells = sin(grain_uv.x * 11.5) * .66 + sin(grain_uv.x * 19.6 + grain_uv.y * 6.9) * .33;
	float growth_rings = sin(grain_uv.y * 186.0 + swells * 3.7 + sin(grain_uv.x*4.5));
	float fibers = sin(grain_uv.y * 1160.0 + grain_uv.x*49.0 + swells*8.7);
	float grain = growth_rings * .105 + fibers * .028;
	ALBEDO = timber.rgb * (1.0 + grain);
	ROUGHNESS = .51 + growth_rings * .075;
}
