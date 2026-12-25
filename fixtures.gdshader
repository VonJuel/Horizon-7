shader_type spatial;
render_mode specular_disabled;
uniform sampler2D face_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D side_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cap_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float glow = 0.;
uniform vec2 repeats = vec2(1.);
varying float side;
void vertex(){
	// The unit cube is scaled per instance. Map one full image to each brush face.
	if(abs(NORMAL.y)>.6){
		side=2.;
		UV=vec2(VERTEX.x,VERTEX.z*NORMAL.y)+.5;
	} else if(abs(NORMAL.x)>.6){
		side=1.;
		UV=vec2(-VERTEX.z*NORMAL.x,-VERTEX.y)+.5;
	} else {
		side=0.;
		UV=vec2(VERTEX.x*NORMAL.z,-VERTEX.y)+.5;
	}
	UV*=repeats;
}
void fragment(){
	vec3 c;
	if(side>1.5) c=texture(cap_map,UV,.22).rgb;
	else if(side>.5) c=texture(side_map,UV,.22).rgb;
	else c=texture(face_map,UV,.22).rgb;
	ALBEDO=c*.93;
	EMISSION=c*glow;
	ROUGHNESS=.91;
}
