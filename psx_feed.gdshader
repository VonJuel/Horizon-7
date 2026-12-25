shader_type canvas_item;
render_mode unshaded;
uniform bool effects = true;
uniform bool thermal = false;
// PSX Shader Pack: signal, film dust, slices and thermal palette.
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

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}


vec3 thermal_palette(float v) {
  v = clamp(v, 0.0, 1.0);
  vec3 c0 = vec3(0.05, 0.02, 0.25);
  vec3 c1 = vec3(0.55, 0.05, 0.45);
  vec3 c2 = vec3(0.95, 0.25, 0.05);
  vec3 c3 = vec3(1.00, 0.90, 0.20);
  vec3 c4 = vec3(1.00, 1.00, 1.00);

  if (v < 0.25) return mix(c0, c1, v / 0.25);
  if (v < 0.50) return mix(c1, c2, (v - 0.25) / 0.25);
  if (v < 0.75) return mix(c2, c3, (v - 0.50) / 0.25);
  return mix(c3, c4, (v - 0.75) / 0.25);
}


float rand_film(vec2 co) {
  return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}


vec3 pack_film(vec3 col,vec2 uv) {
  float t = floor(TIME * 12.);

  float line_pos = rand_film(vec2(t, 1.7));
  float scratch = 0.0;
  if (abs(uv.y - line_pos) < 0.0025 * .16) {
    float line_mask = step(1.0 - .16 * 0.6, rand_film(vec2(floor(uv.x * 40.0), t)));
    scratch = line_mask * 0.22;
  }

  float dust_cell = rand_film(floor(uv * vec2(180.0, 120.0)) + vec2(t * 3.1, t * 7.4));
  float dust = step(1.0 - .007 * 0.08, dust_cell) * 0.21;

  vec3 final_col = clamp(col + vec3(scratch + dust), 0.0, 1.0);
  return final_col;
}

void fragment() {
	vec3 col = texture(TEXTURE, UV).rgb;
	if (thermal) {
		col = thermal_palette(dot(col, vec3(.299, .587, .114)));
	} else if (effects) {
		vec2 uv = UV;
		float band = hash12(vec2(floor(uv.y * 120.0), floor(TIME * 24.0)));
		uv.x += (band - .5) * .001;
		float split = .00125 + pack_glitch(uv, .16);
		col.g = texture(TEXTURE, uv).g;
		col.r = texture(TEXTURE, uv + vec2(split, .0)).r;
		col.b = texture(TEXTURE, uv - vec2(split, .0)).b;
		col += (hash12(uv * vec2(640.0, 480.0) + vec2(TIME * 17.3, TIME * 31.7)) - .5) * .038;
		col = pack_film(col, UV);
	}
	COLOR = vec4(col, 1.0);
}
