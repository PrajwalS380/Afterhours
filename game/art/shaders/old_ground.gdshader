// The Fort's ground (D-1588). Two kinds: packed earth with thin grass, pebbles and dried runnels; and old flagstones
// laid in uneven courses, each a shade apart, worn smooth in the middle, moss and dirt in the joints. Damp after rain,
// not flooded: a few shallow hollows shine a little. Rough on purpose, or moonlight turns the whole hill into snow.
shader_type spatial;

uniform bool flags = false;
uniform vec3 base_color : source_color = vec3(0.2, 0.15, 0.1);
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float broad = texture(grain_noise, p * 0.013).r;
	float mid = texture(grain_noise, p * 0.09 + 0.31).r;
	float fine = texture(grain_noise, p * 0.7).r;
	float grit = texture(grain_noise, p * 3.1).r;
	float hollow = smoothstep(0.62, 0.72, texture(grain_noise, p * 0.021 + 0.7).r);
	vec3 c;
	float rough;
	float relief;
	if (flags) {
		float row = floor(p.y / 0.82);
		float len = 0.95 + 0.5 * h21(vec2(row, 3.0));
		float u = p.x / len + h21(vec2(row, 9.0)) * 7.0;
		vec2 id = vec2(floor(u), row);
		vec2 f = vec2(fract(u) * len, fract(p.y / 0.82) * 0.82);
		float edge = min(min(f.x, len - f.x), min(f.y, 0.82 - f.y)) - 0.02 * fine;
		float aa = max(fwidth(p.x) + fwidth(p.y), 0.004);
		float joint = 1.0 - smoothstep(0.004, 0.016 + aa * 0.7, edge);
		joint *= 1.0 - smoothstep(0.1, 0.5, aa);                 // far joints melt into the stone's own tone
		float tone = 0.8 + 0.4 * h21(id);
		c = base_color * tone * (0.72 + 0.3 * mid + 0.28 * grit);
		c = mix(c, base_color * vec3(0.95, 1.0, 1.1) * tone, 0.3 * step(0.7, h21(id + 5.0)));
		vec3 moss = mix(vec3(0.05, 0.04, 0.028), vec3(0.045, 0.065, 0.022), smoothstep(0.45, 0.65, mid));
		c = mix(c, moss, joint * 0.9);
		c = mix(c, moss * 1.3, 0.55 * smoothstep(0.6, 0.72, broad) * smoothstep(0.4, 0.6, fine));   // moss creeping over
		rough = mix(0.78, 0.95, joint);
		relief = joint * -0.6 + fine * 0.35;
	} else {
		float grass = smoothstep(0.46, 0.6, broad * 0.55 + mid * 0.45);
		float pebble = smoothstep(0.64, 0.72, grit) * (1.0 - grass * 0.7);
		c = base_color * (0.55 + 0.5 * mid + 0.45 * fine);
		c = mix(c, vec3(0.075, 0.085, 0.032) * (0.5 + 1.1 * grit), grass * 0.8);
		c = mix(c, base_color * vec3(1.7, 1.75, 1.8), pebble * 0.55);
		rough = 0.94;
		relief = fine * 0.5 + pebble * 0.5;
	}
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.8, 0.78, 0.74), hollow * 0.55);   // damp: darker and grey, never a red-brown stain
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.7, hollow * 0.8);
	SPECULAR = mix(0.12, 0.2, hollow);
	// relief from the heights' slope on screen, fading out before it turns to noise
	float near = 1.0 - smoothstep(6.0, 22.0, length(VERTEX));
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 grad = sign(det) * (dFdx(relief) * r1 + dFdy(relief) * r2) * 0.02;
	NORMAL = normalize(mix(NORMAL, normalize(abs(det) * NORMAL - grad), near));
}
