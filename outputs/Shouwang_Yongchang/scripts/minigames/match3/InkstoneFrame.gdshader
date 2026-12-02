shader_type canvas_item;
render_mode unshaded;
uniform vec2 dimensions = vec2(540., 408.);
void fragment() {
	vec2 p = UV * dimensions;
	vec2 edge = min(p, dimensions - p);
	float distance_to_edge = min(edge.x, edge.y);
	float line = exp(-pow((distance_to_edge - 2.5) / 1.7, 2.));
	float light = pow(max(0., cos((UV.x + UV.y * .7 - TIME * .16) * 6.283)), 16.);
	float corner = exp(-min(edge.x + edge.y, 100.) * .053);
	COLOR = vec4(1., .7 + light * .18, .39 + light * .24, line * (.20 + .65 * light + .25 * corner));
}
