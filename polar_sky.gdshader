shader_type sky;
uniform vec3 sun_dir = vec3(0.,.2,1.);
uniform vec3 moon_dir = vec3(0.,.5,-1.);
uniform float daylight = 0.;
uniform float twilight = 0.;
uniform float cloud_cover = 0.;
uniform vec2 drift = vec2(0.);
float hash21(vec2 p) {
	vec3 k=fract(p.xyx*vec3(.1031,.1030,.0973));
	k+=dot(k,k.yzx+33.33);
	return fract((k.x+k.y)*k.z);
}
float noise2(vec2 p){
	vec2 k=floor(p), u=fract(p);
	u=u*u*(3.-2.*u);
	vec4 a=vec4(hash21(k),hash21(k+vec2(1.,0.)),hash21(k+vec2(0.,1.)),hash21(k+1.));
	return mix(mix(a.x,a.y,u.x),mix(a.z,a.w,u.x),u.y);
}
void sky(){
	vec3 d=EYEDIR;
	float h=max(0.,d.y);
	float horizon = smoothstep(0.,.64,h);
	vec3 night=mix(vec3(.042,.074,.14),vec3(.002,.004,.014),horizon);
	vec3 day=mix(vec3(.78,.89,.98),vec3(.085,.32,.65),horizon);
	vec3 c=mix(night,day,daylight);
	float facing=max(0.,dot(d,sun_dir));
	float warmth=twilight*exp(-h*4.5)*(.41+.59*pow(facing,3.));
	c=mix(c,vec3(1.,.345,.14),warmth);
	float radius=distance(d,sun_dir);
	vec3 solar=mix(vec3(1.,.91,.65),vec3(1.,.48,.14),twilight);
	c+=solar*(1.6*(1.-smoothstep(.028,.032,radius))+.55*exp(-radius*6.))*smoothstep(-.08,.05,sun_dir.y);
	vec2 v=d.xz/max(.06,d.y+.16);
	float stripe=v.y+.42*sin(v.x*1.8+TIME*.07)+.27*sin(v.x*3.5+TIME*.03);
	float veil=noise2(v*vec2(27.,.45)+TIME*.052)*.54+.42;
	float glow=exp(-abs(stripe+2.38)*2.9)+.45*exp(-abs(stripe+2.98)*5.);
	c+=(1.-smoothstep(.0,.45,daylight))*mix(vec3(.009,.64,.37),vec3(.052,.28,.48),smoothstep(.12,.43,h))*glow*veil;
	float stars=step(.997,hash21(floor(v*193.)))*smoothstep(.08,.44,h);
	float moon=distance(d,moon_dir);
	c+=(1.-smoothstep(.0,.45,daylight))*vec3(.77,.92,1.)*(stars*.53+.67*(1.-smoothstep(.036,.039,moon))+.093*exp(-moon*7.));
	vec2 uv=d.xz/max(.06,d.y+.095)*1.25+drift;
	mat2 spin=mat2(vec2(.8,.6),vec2(-.6,.8));
	uv+=.7*vec2(noise2(uv*.9),noise2(uv*.7+3.));
	float cloud=.52*noise2(uv)+.28*noise2(spin*uv*2.38)+.14*noise2(uv*5.4)+.06*noise2(spin*uv*13.);
	float alpha=smoothstep(.8-.72*cloud_cover,1.08-.72*cloud_cover,cloud);
	vec3 haze=mix(vec3(.033,.052,.088),vec3(.72,.8,.9),daylight);
	haze=mix(haze,vec3(.9,.38,.24),twilight*(.24+.43*facing));
	c=mix(c,haze*(1.25-.61*cloud),alpha);
	COLOR=c;
}
