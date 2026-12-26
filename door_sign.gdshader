shader_type spatial;
render_mode specular_disabled;

uniform sampler2D sign_face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D patina : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lettering : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell;
uniform vec2 grid = vec2(4.,6.);
uniform float light_level = 1.;

void fragment(){
	// Retain the original two painted fields of SIGN_STORAGE04. Sample the
	// unprinted lower strip so the old English lettering cannot bleed through.
	vec2 uv=UV;
	vec3 base=textureLod(sign_face,vec2(uv.x,.735+.214*uv.y),.5).rgb;
	vec3 wear=texture(patina,uv*vec2(2.,1.)+cell*.25).rgb;
	float grit=dot(wear,vec3(.45,.42,.13));
	float right_side=step(2./3.,uv.x);
	float printed=texture(lettering,(cell+uv)/grid).r;
	vec3 paint=mix(vec3(.042,.036,.026),vec3(.99,.95,.8),right_side);
	vec3 c=mix(base,paint,printed);
	c*=.74+.45*grit;
	c=mix(c,wear,.14);
	// Narrow, rolled edge and four recessed fasteners in the metal.
	vec2 e=min(uv,1.-uv)*vec2(192.,64.);
	float rim=min(e.x,e.y);
	c*=.51+.49*smoothstep(.1,1.8,rim);
	float r=length(e-vec2(4.5,4.5));
	vec3 fastener=vec3(.19,.17,.135)+vec3(.42)*(1.-smoothstep(3.1,4.7,e.y));
	c=mix(c,fastener,1.-smoothstep(1.25,1.84,r));
	ALBEDO=c;
	ROUGHNESS=.91;
	EMISSION=c*.12*light_level;
}
