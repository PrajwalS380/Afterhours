shader_type spatial;
render_mode cull_back;
// Dry floors and ceilings inside buildings (D-1593), mapped in world metres so rooms of any size line up.
// kind: 0 marble slabs, 1 carpet tiles, 2 oak planks, 3 steel tread plate, 4 painted concrete, 5 ceiling tiles on a T-bar grid,
// 6 vinyl.

uniform int kind = 0;
uniform vec3 color : source_color = vec3(0.6);
uniform sampler2D grain_noise : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9173.17);
}

// How much of a pixel is joint: 1 on the line. Fades out far away instead of shimmering.
float joint(vec2 uv, vec2 size, float w) {
	vec2 f = abs(fract(uv / size) - 0.5) * size;
	vec2 d = size * 0.5 - f;
	vec2 aa = fwidth(uv) + 0.0005;
	vec2 l = 1.0 - smoothstep(vec2(w), vec2(w) + aa, d);
	l *= clamp(w * 2.0 / aa, 0.0, 1.0);
	return max(l.x, l.y);
}

void fragment() {
	vec2 p = wpos.xz;
	float n1 = texture(grain_noise, p * 0.11).r;
	float n2 = texture(grain_noise, p * 0.73 + 0.37).r;
	float wear = smoothstep(0.35, 0.75, n1);
	vec3 c = color;
	float rough = 0.5;
	float spec = 0.5;
	float metal = 0.0;
	if (kind == 0) {
		vec2 id = floor(p / 0.9);
		float chk = mod(id.x + id.y, 2.0);
		float t = hash(id);
		vec2 q = p + t * 7.0;
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(texture(grain_noise, q * 0.21 + n2 * 0.05).r - 0.5));
		c = mix(color, color * 0.55, chk) * (0.9 + 0.2 * t);
		c = mix(c, color * (chk > 0.5 ? 1.25 : 0.62), vein * 0.45);
		float j = joint(p, vec2(0.9), 0.0025);
		c = mix(c, color * 0.25, j);
		rough = mix(0.16, 0.34, wear) + j * 0.4;
	} else if (kind == 1) {
		vec2 id = floor(p / 0.5);
		float t = hash(id);
		float turn = mod(id.x + id.y, 2.0);
		float rib = 0.5 + 0.5 * sin((turn > 0.5 ? p.x : p.y) * 420.0);
		float keep = 1.0 - clamp(fwidth(p.x) * 160.0, 0.0, 1.0);
		c *= (0.86 + 0.16 * t) * (0.92 + 0.16 * mix(0.5, rib, keep)) * (0.86 + 0.28 * n2);
		rough = 0.97;
		spec = 0.12;
	} else if (kind == 2) {
		float row = floor(p.y / 0.14);
		vec2 q = vec2(p.x + hash(vec2(row, 3.0)) * 2.2, p.y);
		vec2 id = vec2(floor(q.x / 2.2), row);
		float t = hash(id);
		float g = texture(grain_noise, vec2(q.x * 0.12, q.y * 2.1) + t * 5.0).r;
		c *= (0.7 + 0.5 * t) * (0.72 + 0.56 * g);
		float j = joint(q, vec2(2.2, 0.14), 0.0014);
		c *= 1.0 - 0.7 * j;
		rough = mix(0.32, 0.5, wear) + 0.1 * g;
	} else if (kind == 3) {
		vec2 s = p / 0.05;
		vec2 id = floor(s);
		vec2 f = fract(s) - 0.5;
		float turn = mod(id.x + id.y, 2.0);
		vec2 r = turn > 0.5 ? vec2(f.x + f.y, f.x - f.y) : vec2(f.x - f.y, f.x + f.y);
		float bar = 1.0 - smoothstep(0.8, 1.0, length(r * vec2(1.3, 4.6)));
		bar *= 1.0 - clamp(fwidth(p.x) * 26.0, 0.0, 1.0);
		c *= (0.72 + 0.5 * n1) * (1.0 + 0.7 * bar);
		float j = joint(p, vec2(2.4, 1.2), 0.004);
		c *= 1.0 - 0.6 * j;
		rough = mix(0.58, 0.36, bar);
		metal = 0.35;
	} else if (kind == 4) {
		c *= 0.78 + 0.34 * n1 + 0.12 * n2;
		c = mix(c, vec3(0.12, 0.115, 0.11), smoothstep(0.66, 0.74, n2 * 0.55 + n1 * 0.45) * 0.55);
		c *= 1.0 - 0.45 * joint(p, vec2(5.0), 0.004);
		rough = mix(0.32, 0.6, wear);
	} else if (kind == 5) {
		vec2 id = floor(p / 0.6);
		float pits = smoothstep(0.62, 0.7, texture(grain_noise, p * 4.3).r);
		pits *= 1.0 - clamp(fwidth(p.x) * 60.0, 0.0, 1.0);
		c *= (0.94 + 0.08 * hash(id)) * (1.0 - 0.35 * pits);
		float stain = hash(id + 9.0) > 0.95 ? smoothstep(0.5, 0.62, n2) : 0.0;
		c = mix(c, c * vec3(0.8, 0.7, 0.5), stain * 0.6);
		float bar = joint(p, vec2(0.6), 0.012);
		c = mix(c, vec3(0.62), bar);
		float edge = joint(p, vec2(0.6), 0.02) - bar;
		c *= 1.0 - 0.55 * clamp(edge, 0.0, 1.0);
		rough = 0.95;
		spec = 0.2;
	} else {
		c *= 0.9 + 0.2 * n1;
		float fleck = smoothstep(0.62, 0.68, texture(grain_noise, p * 2.7).r);
		c = mix(c, c * 1.5, fleck * 0.35 * (1.0 - clamp(fwidth(p.x) * 40.0, 0.0, 1.0)));
		c *= 1.0 - 0.3 * joint(p, vec2(2.0, 8.0), 0.002);
		rough = mix(0.28, 0.5, wear);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	METALLIC = metal;
}
