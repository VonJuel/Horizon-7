shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec4 tint : source_color;
uniform vec3 shelter;
uniform vec3 extent;
varying vec3 world;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	if (all(lessThan(abs(world-shelter),extent))) discard;
	float r=length(world-CAMERA_POSITION_WORLD);
	float a=smoothstep(.4,1.4,r)*(1.-smoothstep(4.,16.,r));
	ALBEDO=tint.rgb;
	ALPHA=a*tint.a;
}
