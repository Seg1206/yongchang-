shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 blush : source_color = vec3(0.83, 0.34, 0.49);
uniform vec3 tip : source_color = vec3(1.0, 0.77, 0.76);

void fragment() {
	float toward_tip = 1.0 - UV.y;
	float edge = smoothstep(0.47, 0.93, abs(UV.x - 0.5) * 2.0);
	float veins = sin((UV.x + pow(toward_tip, 1.7) * (UV.x - 0.5) * 0.8) * 118.0);
	float wash = smoothstep(0.08, 0.84, toward_tip) + 0.22 * edge;
	vec3 color = mix(blush, tip, clamp(wash + veins*0.044, 0.0, 1.0));
	ALBEDO = color * 0.89;
	ROUGHNESS = 0.79;
	EMISSION = color * 0.22 + vec3(0.18, 0.067, 0.045) * edge * 0.40;
}
