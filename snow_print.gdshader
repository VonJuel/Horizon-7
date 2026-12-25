shader_type spatial;
render_mode blend_mul,unshaded,fog_disabled,depth_draw_never,cull_disabled;
uniform float clock;
uniform float lifetime = 180.;
varying vec4 stamp;
varying vec2 ground;

void vertex(){
	stamp = INSTANCE_CUSTOM;
	ground = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

float tread(float x, float width){
	float aa = clamp(fwidth(x)*.52,.015,.35);
	return 1.-smoothstep(width-aa,width+aa,abs(fract(x)-.5));
}

void fragment(){
	float age = clamp((clock-stamp.z)/lifetime,0.,1.);
	float fade = 1.-smoothstep(.25,1.,age);
	if(fade<.003) discard;
	vec2 p = UV*2.-1.;
	vec2 grain_uv=floor(ground*95.);
	float grain=fract(52.982*fract(dot(grain_uv,vec2(.06711056,.00583715))))-.5;
	float x = abs(p.x)+.042*grain;
	float depth;
	float rim;
	if(stamp.x<.5){
		// Separate toe and heel blocks with a rounded waist and instep.
		float arch = smoothstep(-.16,.35,p.y)*smoothstep(-.76,.43,-p.x*stamp.y);
		float toe = length(pow(abs(vec2(p.x/.85,(p.y+.34)/.61)),vec2(1.55)))+.46*arch;
		float heel = length(pow(abs(vec2(p.x/.72,(p.y-.67)/.30)),vec2(1.7)));
		// The second walker has lost the heel of the right boot.
		if(stamp.w>.5 && stamp.y>0.) heel=2.;
		float outline = min(toe,heel)+grain*.085;
		float edge = 1.-smoothstep(.92,1.04,outline);
		float lugs = tread(UV.y*10.+x*.66,.28);
		depth = edge*(.43+.42*lugs+.07*step(.61,x));
		rim = smoothstep(.91,1.06,outline)*(1.-smoothstep(1.06,1.24,outline));
	}else{
		float tread_v = UV.y-.51*x+.14*step(.0,p.x);
		float lugs = tread(tread_v,.239)*smoothstep(.025,.13,x);
		float shoulder = smoothstep(.59,.64,x);
		float edge = .80+.095*lugs;
		depth = (1.-smoothstep(edge-.08,edge+.025,x))*(.23+.46*lugs+.08*shoulder);
		rim = smoothstep(edge-.03,edge+.04,x)*(1.-smoothstep(edge+.04,1.,x));
	}
	// Darken the actual ground so moonlight, torch shadows and snow texture survive.
	float strength=stamp.x<.5 ? .64 : .32;
	float mark=depth*strength*(1.+grain*.46)+rim*.04;
	ALBEDO=vec3(1.)-vec3(1.,.91,.77)*fade*mark;
	ALPHA=1.;
}
