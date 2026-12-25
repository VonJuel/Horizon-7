shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform sampler2D ripples : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float water_level = .1;
uniform float ceiling_on = 1.;
varying vec3 world_pos;

void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// Reflect the two rows of fittings in the water, without an extra camera.
// In D the ceiling lights are 8 m apart and emergency lights are 12 m apart.
vec3 reflected_lamps(vec3 eye, vec2 slope){
	vec3 ray=reflect(-eye,normalize(vec3(slope.x,1.,slope.y)));
	vec2 project=ray.xz/max(.09,ray.y);
	vec2 ceiling=world_pos.xz+project*(2.93-water_level);
	float index=floor((-ceiling.y+4.)/8.);
	vec2 delta=vec2(ceiling.x,ceiling.y+8.*index);
	float pool=exp(-dot(delta*vec2(1.4,2.05),delta*vec2(1.4,2.05)));
	vec3 tint=mix(vec3(.78,.93,1.),vec3(1.,.78,.51),step(2.5,mod(index,4.)));
	float on=step(0.,index)*step(index,25.)*ceiling_on;
	vec2 side=world_pos.xz+project*(2.1-water_level);
	float lamp=floor((-side.y-2.)/12.);
	vec2 v=vec2(side.x-1.75,side.y+8.+12.*lamp)*vec2(4.,2.64);
	float red=exp(-dot(v,v))*step(0.,lamp)*step(lamp,16.);
	float strength=smoothstep(.08,.22,ray.y)*(1.-smoothstep(.45,1.,eye.y));
	return (tint*pool*on+vec3(1.,.135,.05)*red*1.38)*strength;
}

void fragment(){
	// World coordinates keep the ripple phase continuous across mesh joins.
	vec2 p=world_pos.xz;
	vec2 flow=vec2(.028,.019)*TIME;
	vec2 a=texture(ripples,p*.47+flow).rg;
	vec2 b=texture(ripples,p.yx*.29-flow*.71).gr;
	float wave=a.g+b.r;
	vec2 slope=(a-b.yx)*.28;
	slope+=vec2(sin(p.x*6.+p.y*2.8+TIME),cos(p.y*8.-TIME*.85))*.009;
	vec3 n=normalize(vec3(slope.x,1.,slope.y));
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	float grazing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float deep=smoothstep(.0,.63,water_level);
	float edge=smoothstep(1.72,1.91,abs(p.x));
	ALBEDO=mix(vec3(.087,.26,.294),vec3(.055,.143,.187),deep)+wave*vec3(.26,.32,.34);
	ALBEDO+=edge*wave*.52;
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world_pos);
	EMISSION=reflected_lamps(eye,slope)*.92;
	ROUGHNESS=.22+wave*.22;
	SPECULAR=.67;
	ALPHA=(.28+.21*deep+.165*grazing+.087*wave)*smoothstep(.0,.032,water_level);
}
