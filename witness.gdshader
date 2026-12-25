shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D skin_tex : source_color, filter_nearest_mipmap;
uniform float t;
uniform float talk;
uniform float run;

mat3 rx(float a){float c=cos(a),s=sin(a);return mat3(vec3(1.,0.,0.),vec3(0.,c,s),vec3(0.,-s,c));}
mat3 ry(float a){float c=cos(a),s=sin(a);return mat3(vec3(c,0.,-s),vec3(0.,1.,0.),vec3(s,0.,c));}
float hs(float n){return fract(sin(n)*43758.5453);}

void vertex(){
	vec3 p=vec3(VERTEX.x,VERTEX.z-.000473,-VERTEX.y)*90.;
	float y0=p.y,ph=t*12.,sg=p.x>=0.?1.:-1.,inv=1.-run;
	p.z+=.008*sin(t*1.7)*smoothstep(.95,1.25,y0)*inv; // дыхание грудью
	float br=inv*(.11+.012*sin(t*1.7))+run*.22;       // сутулость / наклон в беге
	mat3 B=rx(br);vec3 hp=vec3(0.,.83,0.);            // таз
	float wb=smoothstep(.80,.90,y0);
	p=mix(p,hp+B*(p-hp),wb);
	vec3 sh=hp+B*(vec3(sg*.21,1.39,0.)-hp);           // плечо едет с корпусом
	vec3 nk=hp+B*(vec3(0.,1.50,0.)-hp);               // шея едет с корпусом
	float wa=smoothstep(.225,.245,abs(p.x))*smoothstep(.74,.78,y0); // отделение рук
	float tk=talk*step(0.,sg)*inv;                    // talk — только правая рука
	float swing=.07*sin(t*1.3+sg*1.7);                   // покой: ленивое покачивание
	swing=mix(swing,-.41+.04*sin(t*23.),tk)+run*sg*.9*sin(ph);
	mat3 A=rx(swing);
	p=mix(p,sh+A*(p-sh),wa);
	vec3 el=sh+A*(vec3(sg*.28,1.12,0.)-sh);
	float ae=mix(-.15,-.95+.05*sin(t*27.),tk)-run*(.6+.6*max(0.,-sg*sin(ph)));
	mat3 elbow=rx(ae);
	p=mix(p,el+elbow*(p-el),wa*(1.-smoothstep(1.10,1.14,y0))); // предплечье+кисть
	float wl=(1.-max(wb,wa))*smoothstep(.02,.09,abs(p.x)); // ноги, без рук
	vec3 hf=vec3(sg*.10,.83,0.);
	mat3 H=rx(-run*.75*sin(ph)*sg);                   // бедро, противофаза рукам
	p=mix(p,hf+H*(p-hf),wl);
	vec3 kn=hf+H*(vec3(sg*.10,.49,0.)-hf);
	mat3 K=rx(run*(.30+1.05*max(0.,-sg*sin(ph-.9)))); // сгиб колена на переносе
	p=mix(p,kn+K*(p-kn),wl*(1.-smoothstep(.46,.52,y0)));
	float k=mod(floor(t/1.4),64.),f=fract(t/1.4);     // резкий взгляд + пауза
	float yaw=mix(hs(k)*2.-1.,hs(k+1.)*2.-1.,smoothstep(0.,.14,f))*1.15*(1.-.8*talk)*inv;
	float pit=.08*inv+talk*.06*sin(t*9.)-run*.28;     // кивки/компенсация наклона
	mat3 Hd=ry(yaw)*rx(pit);
	p=mix(p,nk+Hd*(p-nk),smoothstep(1.50,1.54,y0));
	p+=vec3(sin(t*33.),sin(t*37.+1.7),sin(t*29.+4.4))*.004*inv*smoothstep(.6,1.05,y0); // дрожь
	p.y+=run*.06*abs(sin(ph));                        // вертикальный отскок
	VERTEX=vec3(p.x,-p.z,p.y)/90.+vec3(0.,0.,.000473);
}

void fragment(){
	ALBEDO=texture(skin_tex,UV).rgb*vec3(.54,.62,.65);
	ROUGHNESS=1.0;
}
