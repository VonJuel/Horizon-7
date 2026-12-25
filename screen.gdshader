shader_type canvas_item;
render_mode unshaded;

uniform bool effects = true;
uniform float brightness = 1.0;
uniform vec4 state_fx = vec4(0.0);

// PSX Shader Pack: atmosphere, alert, pulse, ripple and horizontal slices.
float random(vec2 uv) {
    return fract(sin(dot(uv.xy, vec2(12.9898, 78.233)) + TIME * 12.0) * 43758.5453123);
}


vec3 pack_atmosphere(vec3 color,vec2 uv) {
    color = color * 1.0 + vec3(0.021);
    
    float gray = dot(color, vec3(0.299, 0.587, 0.114));
    color = mix(vec3(gray), color, 0.92);
    
    color = (color - 0.5) * 1.045 + 0.5;
    
    color *= vec3(.98,1.,1.025);
    
    float noise = (random(uv) - 0.5) * .006;
    color += noise;
    
    vec2 centered_uv = uv - 0.5;
    float vignette = 1.0 - dot(centered_uv, centered_uv) * .32 * 1.6;
    color *= clamp(vignette, 0.0, 1.0);
    
    return color;
}

vec3 pack_alert(vec3 col,float strength) {
  float wave = pow(0.5 + 0.5 * sin(TIME * 3.5), 2.0);
  float factor = wave * strength;

  vec3 tinted = mix(col, col * vec3(1.,.12,.08) * 1.8, factor);
  return tinted;
}

vec3 pack_pulse(vec3 base_col,vec2 uv,float strength) {
  vec2 centered = (uv - 0.5) * 2.0;
  float dist = clamp(length(centered), 0.0, 1.0);
  float edge_mask = pow(dist, 1.6);
  float wave = 0.75 + 0.25 * sin(TIME * 4.0);
  float alpha = clamp(edge_mask * strength * wave, 0.0, 1.0);

  vec3 final_col = mix(base_col, vec3(.65,.03,.025), alpha);
  return final_col;
}

vec2 pack_ripple(vec2 uv,float strength) {
  uv.x += sin(uv.y * 12. + TIME * 3.) * (.006*strength);
  uv.y += cos(uv.x * 12. * 0.8 + TIME * 3. * 0.9) * (.006*strength);

return uv;
}

float rand_line(float y, float t) {
  return fract(sin(dot(vec2(y, t), vec2(12.9898, 78.233))) * 43758.5453);
}


float pack_glitch(vec2 uv,float strength) {
  float t = floor(TIME * 12.);
  float band = floor(uv.y * 24.);
  float r = rand_line(band, t);

  float offset = 0.0;
  if (r > (1.0 - strength * 0.35)) {
    offset = (rand_line(band + 3.1, t) - 0.5) * 0.08 * strength;
  }

return offset;
}

void fragment() {
	vec2 uv = UV;
	float off = 0.0;
	float q = 0.0;
	if (effects) {
		if (state_fx.w > 0.0) {
			uv = pack_ripple(uv, state_fx.w * 0.28);
			q = smoothstep(0.75, 1.0, UV.y) * state_fx.w;
		}
		if (state_fx.z > 0.0) {
			off = pack_glitch(uv, state_fx.z * 0.28);
			uv.x += off;
		}
	}
	vec4 tex = texture(TEXTURE, uv);
	vec3 col = tex.rgb;
	if (effects) {
		if (off != 0.0) {
			col = vec3(texture(TEXTURE, uv + vec2(off, 0.0)).r, tex.g, texture(TEXTURE, uv - vec2(off, 0.0)).b);
		}
		if (q > 0.0) {
			col = mix(col, col * vec3(0.85, 1.0, 1.2), q * 0.5);
		}
		col = pack_atmosphere(col, uv);
		col = pack_alert(col, state_fx.x * 0.13);
		col = pack_pulse(col, UV, state_fx.y * 0.13);
	}
	COLOR = vec4(col * brightness, tex.a);
}
