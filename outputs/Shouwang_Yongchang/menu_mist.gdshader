shader_type canvas_item;
uniform float focus=0.;
uniform float gate=0.;
uniform float prefs=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(23.1,74.7)))*43758.54);}
void fragment(){
	vec2 uv=UV,p=(uv-.5)*vec2(1.777,1.);
	vec3 src=vec3(0.);
	for(int i=0;i<15;i++){float a=float(i)*2.4;src+=texture(TEXTURE,uv+vec2(cos(a),sin(a))*.009*sqrt(float(i))).rgb/15.;}
	vec3 col=mix(src*vec3(.94,.76,.69),vec3(.87,.64,.55),.22);
	vec2 edge=abs(p)-vec2(.285,.445);
	float panel=max(edge.x,edge.y);
	col=mix(col,vec3(.26,.19,.19),.46*(1.-smoothstep(-.002,.002,panel)));
	col+=vec3(.78,.58,.37)*exp(-abs(panel)*430.)*.7;
	col+=vec3(.35,.32,.29)*exp(-length(p-vec2(.55+.03*sin(TIME),-.3))*4.)*(.6+prefs);
	col*=1.-.72*smoothstep(.25,1.,length(p));
	float r=length(p),a=atan(p.y,p.x);
	float g=smoothstep(0.,.25,gate)*(1.-smoothstep(.76,1.,gate));
	col=mix(col,vec3(.11,.085,.066),g*.92);
	for(int i=0;i<4;i++){
		float k=float(i);vec2 q=p*(13.+10.*k)*(1.+gate*3.)+vec2(TIME*.08,TIME*(.13+k*.03));
		float star=exp(-dot(fract(q)-.5,fract(q)-.5)*(120.+60.*k))*pow(hash(floor(q)),5.);
		col+=vec3(.99,.92,.82)*star*(.5+prefs*.3+g);
		float rad=.06+.043*k+gate*gate*.34;
		col+=vec3(.96,.84,.62)*exp(-abs(r-rad)*430.)*g*(.6+.4*cos(a*(k+1.)-TIME));
	}
	col+=vec3(.6,.33,.11)*g*exp(-9.*r)*(1.-exp(-42.*r));
	COLOR=vec4(mix(col,vec3(.89,.79,.62),smoothstep(.83,1.,gate)),1.);
}
