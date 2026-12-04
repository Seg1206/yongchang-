shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0);

float ring(float radius, float distance_to_center, float feather) {
	return 1.0 - smoothstep(feather * 0.22, feather, abs(radius - distance_to_center));
}

void fragment() {
	const float tau = 6.2831853;
	vec2 p = (UV - vec2(0.5, 0.47)) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float rise = smoothstep(0.06, 0.32, progress);
	float fall = 1.0 - smoothstep(0.69, 1.0, progress);
	float energy = rise * fall;
	float veil = smoothstep(0.05, 0.43, progress) * (1.0 - smoothstep(0.71, 1.0, progress));
	float expansion = smoothstep(0.11, 0.72, progress);
	float aperture = mix(0.025, 0.195, expansion);
	float core = exp(-1.8 * r) * (1.0 - smoothstep(aperture * 0.24, aperture * 0.60, r));
	vec3 paper = mix(vec3(0.044, 0.026, 0.043), vec3(0.013, 0.014, 0.033), smoothstep(0.18, 0.97, r));
	paper += vec3(0.39, 0.15, 0.14) * (exp(-5.2 * r) - exp(-26.0 * r)) * energy;

	float grain = 0.7 + 0.18 * cos(a * 36.0 + r * 26.0 + progress * 3.0)
		+ 0.12 * sin(a * 19.0 - r * 12.0 - progress * 2.0);
	float iris = ring(aperture, r, 0.0026) * grain + ring(aperture, r, 0.024) * 0.27;
	iris += ring(aperture * 0.65, r, 0.013) * grain * 0.36;
	iris += ring(aperture * 0.28, r, 0.0045) * 0.26;
	for (int i = 0; i < 5; i++) {
		float n = float(i);
		float rad = aperture + (n + 1.0) * (0.026 + 0.007 * expansion);
		float arc = smoothstep(-0.65, 0.63, cos(a * (2.0 + mod(n, 3.0)) + n * 1.94 + progress * (2.8 - n * 1.2)));
		iris += ring(rad, r, 0.0019) * arc * (0.89 - n * 0.11);
	}
	float scatter = 0.0;
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		vec2 grid = vec2(a / tau * (73.0 + n * 19.0), (r + progress * (0.44 + n * 0.11)) * (27.0 + n * 7.0));
		float spark = fract(sin(dot(floor(grid), vec2(22.54, 47.13))) * 49261.84);
		vec2 point = (fract(grid) - 0.5) * vec2(4.0, 1.0);
		scatter += exp(-90.0 * dot(point, point)) * smoothstep(0.76, 0.98, spark);
	}
	vec3 glow = vec3(1.0, 0.77, 0.50) * (iris * 0.85 + scatter * 0.57) * energy;
	float spill = exp(-9.0 * abs(r - aperture * 1.1)) * energy * 0.18;
	vec3 color = (paper + glow + vec3(1.0, 0.55, 0.37) * spill) * (1.0 - 0.31 * core);
	COLOR = vec4(color, max(veil * 0.978, min(0.94, glow.r * 1.05)));
}
