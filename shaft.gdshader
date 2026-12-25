shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float travel = 0.;
uniform float lamp = 1.;
uniform sampler2D lining : source_color, repeat_enable, filter_linear_mipmap;

void fragment() {
	// The shaft lining moves behind fixed wire glass and steel protection bars.
	vec2 p = UV - vec2(.5);
	vec2 sight = vec2(dot(VIEW,TANGENT), dot(VIEW,BINORMAL));
	vec2 q = p - sight*.20;
	q.y += travel;
	vec3 c = texture(lining, q*vec2(.87,.54)).rgb*.16;
	float rail = abs(abs(q.x)-.34);
	if (rail < .028) c = vec3(rail < .008 ? .11 : .052);
	float beam = fract(q.y*.82);
	if (beam < .11) c *= .16;
	if (beam < .011) c += vec3(.085,.093,.101);
	float mark = abs(fract(q.y*.41+.18)-.5);
	float strip = abs(q.x+.08);
	float halo = exp(-mark*31. - max(strip-.115,0.)*16.);
	c += lamp*vec3(1.,.43,.105)*(halo*.48+float(mark<.014 && strip<.098));
	float wire = min(abs(fract((p.x+p.y*.56)*10.)-.5),abs(fract((p.x-p.y*.56)*10.)-.5));
	c *= mix(.44,1.,smoothstep(.015,.075,wire));
	c *= 1.-smoothstep(.36,.55,max(abs(p.x),abs(p.y)));
	ALBEDO = c*(.1+.90*lamp);
}
