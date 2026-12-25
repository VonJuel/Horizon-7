shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D surface_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D secondary : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int mapping;
uniform float repeats = 1.0;
uniform float gain = 1.0;
varying vec3 p;
varying vec3 n;
varying vec3 world;

void vertex(){
	p=VERTEX;
	n=NORMAL;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec2 uv=vec2((p.x*.25+.5)*repeats,1.-p.y/3.);
	float shade=1.;
	bool alt=false;
	if(mapping==0){
		// Wall projection continues across door surrounds and trim pieces.
		shade=.66+.34*smoothstep(.0,.52,min(p.y,3.-p.y));
		if(abs(n.z)<.5) shade*=.57;
	}else if(mapping==1 || mapping==2){
		uv=world.xz*repeats*.25;
		float edge=min(abs(abs(world.x)-2.),abs(abs(world.x)-10.));
		shade=mix(.55,1.,smoothstep(0.,.49,edge));
		if(mapping==1 && abs(world.x)<2.){
			// Recessed edge channels leave a clear strip for walking.
			if(abs(world.x)>1.58) {
				alt=true;
				uv=vec2((abs(world.x)-1.58)*2.,world.z*.8);
				shade*=.65;
			}
		}
	}else if(mapping==3){
		uv=vec2(p.x/1.6+.5,1.-p.y/2.4);
		uv=clamp(uv,vec2(.002),vec2(.998));
		float rim=min(.8-abs(p.x),min(p.y,2.4-p.y));
		shade=.45+.55*smoothstep(.0,.12,rim);
		if(abs(p.x)<.021 || abs(n.z)<.6) shade*=.24;
	}else if(mapping==4){
		uv=vec2(.5+p.x*.55,p.y*.55);
		if(abs(n.x)>.5) uv.x=p.z;
		// Worn steel with a pair of short high-visibility bands.
		alt=(p.y>.24 && p.y<.47)||(p.y>1.81 && p.y<2.04);
		if(alt) uv=vec2(abs(p.x)*1.3+p.z,.59+fract((p.y-.24)/1.57)*.81);
		if(abs(p.x)<.85 || p.y<.07) shade*=.55;
	}else if(mapping==7){
		uv=vec2(abs(n.x)>.6?p.z:p.x,p.y*.38);
		shade=.52+.48*smoothstep(.0,.6,min(p.y,3.-p.y));
	}
	vec3 c=texture(surface_map,uv,.33).rgb;
	vec3 detail=texture(secondary,uv,.42).rgb;
	if(alt) c=detail;
	if(mapping==4 && alt){
		float stripe=step(.52,fract((abs(p.x)+p.y+p.z)*5.5));
		c=mix(vec3(.076,.072,.067),detail*1.7,stripe);
	}
	float lum=dot(c,vec3(.27,.62,.11));
	c=mix(vec3(lum),c,.86);
	ALBEDO=clamp(c*gain*shade,vec3(.005),vec3(.94));
	ROUGHNESS=.86;
}
