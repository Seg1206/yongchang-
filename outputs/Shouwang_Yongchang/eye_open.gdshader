shader_type canvas_item;
uniform float opening = 0.0;
void fragment(){
	vec2 p = UV * 2.0 - 1.0;
	float aperture = opening * (1.46 - 0.32 * p.x * p.x);
	float lid = smoothstep(aperture - 0.07, aperture + 0.018, abs(p.y));
	COLOR = vec4(0.018, 0.012, 0.019, mix(1.0, lid, smoothstep(0.0, 0.035, opening)));
}
