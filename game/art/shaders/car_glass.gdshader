shader_type spatial;
// Car windows (C-16): tinted and mirror-like, clearer face-on so the seats show; rain beads and runs on them; they star and
// craze as the car is hit.
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;

uniform sampler2D soft_tex : filter_linear_mipmap, repeat_enable;
instance uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float hurt = 0.0;
global uniform float rain_amount;

varying vec3 obj_pos;
varying vec3 obj_n;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	obj_pos = VERTEX;
	obj_n = NORMAL;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 3.0);
	vec3 col = vec3(0.05, 0.065, 0.075);
	float alpha = mix(0.7, 0.93, fres);
	float rough = 0.04;
	vec3 an = abs(obj_n);
	bool side = an.x > max(an.y, an.z);
	vec2 p = side ? obj_pos.zy : obj_pos.xy + vec2(0.0, obj_pos.z * 0.5);
	vec3 a = side ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	float px = max(fwidth(p.x), fwidth(p.y)) + 1e-6;
	vec2 bend = vec2(0.0);
	if (rain_amount > 0.02) {
		float near = 1.0 - smoothstep(0.0016, 0.0045, px);
		if (near > 0.0) {
			for (int i = 0; i < 2; i++) {
				vec2 q = p * (i == 0 ? vec2(100.0, 92.0) : vec2(52.0, 30.0));
				vec2 id = floor(q);
				float h = hash(id + float(i) * 11.0);
				vec2 d = fract(q) - vec2(0.3 + 0.4 * h, 0.3 + 0.4 * hash(id + 5.3));
				float r = 0.12 + 0.17 * hash(id + 2.2);
				float on = step(h, 0.6 * rain_amount) * step(length(d), r) * near;
				bend += d / r * on * 0.45;
				alpha = mix(alpha, 0.5, on * 0.5);
			}
		}
	}
	float light = 0.0;
	if (hurt > 0.2) {                       // stars: rays and rings round a few points, more of them the worse it is
		for (int i = 0; i < 3; i++) {
			if (hurt < 0.2 + float(i) * 0.25) { break; }
			vec2 c = side ? vec2(0.35 - float(i) * 0.75, 1.02 + 0.06 * float(i)) : vec2(-0.3 + float(i) * 0.42, 0.9 + 0.05 * float(i));
			vec2 d = p - c;
			d += (texture(soft_tex, p * 3.0).xx - 0.5) * 0.05;
			float r = length(d);
			float ang = atan(d.y, d.x) / 6.2832 * 13.0 + float(i) * 0.37;
			float ray = abs(fract(ang) - 0.5) * r * 0.48;
			float ring = abs(fract(r * 16.0 + hash(vec2(floor(ang + 0.5), float(i))) * 0.6) - 0.5) / 16.0;
			float reach = 0.16 + 0.35 * hurt;
			float w = 0.0009 + px * 0.6;
			float crack = max(smoothstep(w, 0.0, ray) * step(r, reach * (0.6 + 0.4 * hash(vec2(floor(ang), 4.0)))), smoothstep(w, 0.0, ring) * step(r, reach * 0.45));
			crack = max(crack, step(r, 0.016));
			light = max(light, crack);
		}
	}
	col = mix(col, vec3(0.5, 0.55, 0.56), light * 0.8);
	alpha = mix(alpha, 0.95, light);
	rough = mix(rough, 0.5, light);
	if (tint.a > 0.0) {
		col = mix(col, tint.rgb, tint.a);
		alpha = max(alpha, tint.a);
		rough = 0.8;
	}
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * (a * bend.x + vec3(0.0, bend.y, 0.0))));
	ALBEDO = col;
	METALLIC = 0.85 * (1.0 - light);
	ROUGHNESS = rough;
	ALPHA = alpha;
}
