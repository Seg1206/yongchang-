shader_type canvas_item;
render_mode unshaded;

uniform float progress;
uniform vec2 center_uv = vec2(0.5);
uniform float aspect = 1.77;
uniform bool from_study = false;

void fragment() {
	vec2 p = (UV - center_uv) * vec2(aspect, 1.0);
	float distance_from_center = length(p);
	float softness = 0.025 * sin(p.x * 8.0 + p.y * 6.0 - progress * 4.0);
	float closing = smoothstep(0.10, 0.50, progress);
	float veil_radius = mix(-0.20, aspect + 0.28, closing * closing);
	float covered = smoothstep(-0.19, 0.13, veil_radius - distance_from_center + softness);
	float reveal_radius = mix(-0.29, aspect + 0.45, smoothstep(0.50, 1.0, progress));
	float cleared = smoothstep(-0.20, 0.23, reveal_radius - distance_from_center - softness);
	float cover = covered * (1.0 - cleared);
	float wave_radius = mix(0.044, 1.24, smoothstep(0.19, 0.77, progress));
	float wave = exp(-pow((distance_from_center - wave_radius) / 0.14, 2.0));
	float halo = exp(-distance_from_center * 4.0) * (1.0 - smoothstep(0.46, 0.76, progress));
	vec3 shadow = from_study ? vec3(0.095, 0.063, 0.077) : vec3(0.13, 0.061, 0.10);
	vec3 gold = vec3(0.86, 0.55, 0.40);
	COLOR = vec4(mix(shadow, gold, clamp(wave * 0.41 + halo * 0.56, 0.0, 1.0)), cover);
}
