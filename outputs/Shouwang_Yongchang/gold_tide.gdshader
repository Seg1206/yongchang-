shader_type canvas_item;
uniform float stage=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(27.17,91.37)))*43758.5);}
void fragment(){
	vec2 p=UV;float t=stage;
	float peak=sin(3.14159*clamp(t,0.,1.));
	float dust=0.;
	for(int i=0;i<4;i++){
		float k=float(i);vec2 q=p*vec2(380.,225.)/(1.+k*.55);
		q.x-=t*(55.+k*14.);q.y+=sin(p.x*9.-t*5.+k)*8.+t*13.;
		vec2 cell=floor(q);vec2 f=fract(q)-vec2(hash(cell),hash(cell+3.));
		float band=.5+.20*sin(p.x*5.-t*5.+k*.6)+.08*sin(p.x*11.+k);
		dust+=exp(-dot(f,f)*16.)*exp(-pow((p.y-band)/(.09+.23*peak),2.))*peak;
	}
	COLOR=vec4(mix(vec3(.85,.44,.11),vec3(1.,.91,.58),clamp(dust,0.,1.)),clamp(dust*1.9,0.,.98));
}
