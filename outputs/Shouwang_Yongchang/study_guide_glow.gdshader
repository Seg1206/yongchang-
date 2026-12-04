shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform float strength = 0.0;
uniform float flower = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

vec2 spin(vec2 p, float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))) * p;
}

float leaf(vec2 p, vec2 center, vec2 radii, float angle) {
	vec2 q = spin(p-center,angle)/radii;
	return length(q);
}

float rim(float d) { return exp(-pow((d-1.0)*15.0,2.0)); }
float fill(float d) { return 1.0-smoothstep(.80,1.01,d); }

float filament(vec2 p, vec2 a, vec2 b) {
	vec2 axis = b-a;
	float t = clamp(dot(p-a,axis)/dot(axis,axis),0.0,1.0);
	return exp(-length(p-a-axis*t)*188.0);
}

void fragment() {
	vec2 uv = vec2(UV.x-.5,.5-UV.y);
	float beat = .46+.54*abs(cos(TIME*10.2));
	vec2 wing = vec2(abs(uv.x)/beat,uv.y);
	float upper = leaf(wing,vec2(.152,.085),vec2(.187,.100),-.65);
	float lower = leaf(wing,vec2(.118,-.097),vec2(.133,.074),.48);
	float thorax = leaf(uv,vec2(0,.004),vec2(.022,.132),0.0);
	float butterfly = max(fill(thorax)*.87, max(fill(upper)*.43+rim(upper)*.47,fill(lower)*.32+rim(lower)*.55));
	float veins = exp(-abs(wing.y-.58*wing.x+.016)*66.0)*fill(upper)*.61;
	butterfly = max(butterfly,veins);
	float antenna = filament(vec2(abs(uv.x),uv.y),vec2(.006,.097),vec2(.031,.162));
	antenna = max(antenna,filament(vec2(abs(uv.x),uv.y),vec2(.031,.162),vec2(.076,.193)));
	butterfly = max(butterfly,antenna*.82);

	float tall = leaf(uv,vec2(0,.054),vec2(.073,.231),0.0);
	vec2 fold = vec2(abs(uv.x),uv.y);
	float middle = leaf(fold,vec2(.102,.003),vec2(.070,.198),.56);
	float low = leaf(fold,vec2(.194,-.068),vec2(.054,.150),1.01);
	float bloom = max(fill(tall)*.68+rim(tall)*.54,max(fill(middle)*.42+rim(middle)*.58,fill(low)*.31+rim(low)*.53));
	float ripple = exp(-abs(length((uv+vec2(0,.198))*vec2(1.0,4.4))-.272)*43.0)*.68;
	float center = exp(-length((uv+vec2(0,.13))*vec2(1.0,2.7))*17.0)*1.02;
	float glow = exp(-length(uv*vec2(1.0,1.18))*8.0)*.28;
	float art = mix(butterfly, max(bloom, ripple)+center, flower);
	ALBEDO = mix(vec3(1.0,.47,.13),vec3(1.0,.92,.69),clamp(art+.1,0.0,1.0));
	ALPHA = clamp(art+glow,0.0,1.0)*strength;
}
