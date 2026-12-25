shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;

varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	// The atlas packs 16 tiles without gutters. Inset each mip individually
	// so the yellow and red swatches never leak onto neighbouring surfaces.
	vec2 tile=UV2;
	vec2 px=UV*256.;
	vec2 dx=dFdx(px), dy=dFdy(px);
	float footprint=max(length(dx),length(dy));
	float lod=clamp(log2(max(1.,footprint))-.18,0.,4.);
	float edge=.505*exp2(ceil(lod))/256.;
	vec2 pixel_uv=(floor(px)+smoothstep(vec2(.11),vec2(.89),fract(px)))/256.;
	vec2 uv=mix(pixel_uv,UV,smoothstep(.15,.9,footprint));
	vec3 base=textureLod(atlas,clamp(uv,tile+edge,tile+.25-edge),lod).rgb;
	if (tile.x>.7 && tile.y<.2) {
		base=mix(vec3(.236,.25,.254),base,.56);
	}
	// Soft contact shading along skirtings and ceiling seams.
	float height=world.y;
	float edge_dist=min(abs(abs(world.x)-2.),abs(abs(world.x)-10.));
	float ao=mix(.61,1.,smoothstep(0.,.48,edge_dist));
	ao=mix(1.,ao,abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y));
	ao*=mix(.67,1.,smoothstep(.03,.73,min(height,3.-height)));
	ALBEDO=base*mix(1.,ao,.83);
	ROUGHNESS=.91;
}

