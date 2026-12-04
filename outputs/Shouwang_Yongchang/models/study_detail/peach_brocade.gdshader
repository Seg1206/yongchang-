shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D pattern : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sprig : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 world_point;

float line_at(float point, float center, float width) {
	float aa = max(fwidth(point), 0.0001);
	return 1.0 - smoothstep(width * 0.35, width + aa, abs(point - center));
}

vec3 embroidered_sprig(vec3 cloth, vec2 at, vec2 center, float angle, float scale) {
	vec2 offset = at - center;
	if (dot(offset, offset) > scale * scale) {
		return cloth;
	}
	mat2 rotation = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	vec2 tile = (rotation * offset) / (scale * vec2(1.0, 1.0 / 3.0)) + vec2(0.5);
	if (any(lessThan(tile, vec2(0.0))) || any(greaterThan(tile, vec2(1.0)))) {
		return cloth;
	}
	vec4 threads = texture(sprig, tile);
	return mix(cloth, threads.rgb * vec3(0.91, 0.87, 0.81), threads.a * 0.92);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 cloth = texture(pattern, UV).rgb;
	// Sample the hand-worked pattern separately from the weave under it.
	vec2 texel = 1.0 / vec2(textureSize(pattern, 0));
	vec2 dx = vec2(texel.x, 0.0);
	vec2 dy = vec2(0.0, texel.y);
	vec3 around = (texture(pattern, UV + dx).rgb + texture(pattern, UV - dx).rgb
		+ texture(pattern, UV + dy).rgb + texture(pattern, UV - dy).rgb) * 0.25;
	cloth = clamp(cloth + clamp(cloth - around, vec3(-0.12), vec3(0.12)) * 0.60, 0.0, 1.0);
	// Small foreground sprigs have their own dense texture instead of stretching a single map across the room.
	cloth = embroidered_sprig(cloth, world_point.xz, vec2(-2.15, 1.39), -0.27, 0.61);
	cloth = embroidered_sprig(cloth, world_point.xz, vec2(-0.53, 1.78), 0.79, 0.45);
	cloth = embroidered_sprig(cloth, world_point.xz, vec2(2.18, 0.42), 2.4, 0.56);
	cloth = embroidered_sprig(cloth, world_point.xz, vec2(2.49, 1.82), -0.74, 0.49);

	// Group smaller yarns into an over-under pattern. Fade the yarns below a pixel.
	vec2 yarn = world_point.xz * vec2(387.0, 439.0);
	vec2 step_size = fwidth(yarn);
	float close = 1.0 - smoothstep(0.18, 0.93, max(step_size.x, step_size.y));
	vec2 thread = cos(yarn * 6.283185);
	float weave = cos(yarn.x * 3.141593) * cos(yarn.y * 3.141593 + 0.8);
	float over = 0.5 + 0.46 * weave;
	float thread_value = mix(thread.x, thread.y, over);
	float strand = sin(yarn.x * 0.167 + sin(yarn.y * 0.083) * 2.15);
	float peach = smoothstep(0.005, 0.14, cloth.r - cloth.g);
	float satin = sin((yarn.x * 0.79 - yarn.y * 0.63) * 6.283185 + strand);
	float yarn_color = close * (thread_value * mix(0.105, 0.061, peach) + satin * peach * 0.106 + strand * 0.029);
	float nap = sin(world_point.x * 42.0 + sin(world_point.z * 57.0) * 3.0)
		* sin(world_point.z * 24.0) * 0.021;

	vec2 edge = min(UV, 1.0 - UV) * vec2(7.4, 4.3);
	float hem = min(edge.x, edge.y);
	float along = edge.x < edge.y ? world_point.z : world_point.x;
	float binding = line_at(hem, 0.026, 0.012);
	float binding_shadow = line_at(hem, 0.045, 0.009);
	float stitches = line_at(hem, 0.071, 0.009)
		* smoothstep(-0.55, 0.27, cos(along * 167.0 + hem * 35.0));
	cloth = mix(cloth, cloth * vec3(0.82, 0.79, 0.70), binding_shadow * 0.45);
	cloth = mix(cloth, vec3(0.64, 0.53, 0.35), binding * 0.25 + stitches * 0.29);
	ALBEDO = cloth * (1.0 + yarn_color + nap);
	vec2 bump = vec2(sin(yarn.x * 6.283185) * (1.0 - over), sin(yarn.y * 6.283185) * over);
	NORMAL_MAP = vec3(bump * close * 0.115, 1.0) * 0.5 + 0.5;
	ROUGHNESS = 0.87 + thread_value * close * 0.046;
	SPECULAR = 0.22;
	AO = 0.97 - close * (1.0 - thread_value) * 0.058;
	AO_LIGHT_AFFECT = 0.31;
}
