// Paper and paint on the streets' walls (C-07, D-3009). One material: a block's posters, paste marks and painted
// adverts are one draw. The words and pictures come from StreetPrint's sheet; age comes from here.
//   UV      = place on the sheet
//   UV2     = place on this piece, 0–1 (0,0 = top left)
//   COLOR.r = this piece's own number, COLOR.g = what it is (0 poster, 0.15 moss, 0.35 paste mark, 0.6 painted advert,
//             0.9 the shade under a lifted corner), COLOR.b = how torn, COLOR.a = how far it stands off the wall
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
global uniform float rain_amount;

void fragment() {
	float id = COLOR.r;
	float kind = COLOR.g;
	vec2 q = UV2;
	vec3 n1 = texture(grain_tex, q * 0.55 + vec2(id * 7.3, id * 3.1)).rgb;
	vec3 n2 = texture(grain_tex, q * 0.13 + vec2(id * 1.7, id * 9.1)).rgb;
	float rough = n1.x * 0.65 + n2.y * 0.35;
	ROUGHNESS = 0.8 - 0.3 * rain_amount;
	SPECULAR = 0.35;
	float e = min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y));
	if (kind > 0.75) {                        // the soft shade behind paper that has come away
		ALBEDO = vec3(0.0);
		ALPHA = 0.55 * smoothstep(0.0, 0.4, e);
	} else if (kind > 0.5) {                  // painted on the plaster: flaked, sun-bleached, streaked by rain
		vec4 t = texture(sheet, UV);
		float run = texture(grain_tex, vec2(q.x * 0.9 + id, q.y * 0.05)).x;
		float flake = texture(grain_tex, q * vec2(1.6, 0.8) + id).x * 0.5 + texture(grain_tex, q * vec2(0.4, 0.2) + id * 2.0).y * 0.5;
		vec3 c = mix(t.rgb, vec3(dot(t.rgb, vec3(0.3, 0.6, 0.1))), 0.3) * mix(0.62, 0.95, run);
		ALBEDO = c * 0.8;
		ALPHA = t.a * smoothstep(0.36, 0.5, flake + 0.12 * smoothstep(0.0, 0.5, q.y - 0.0)) * 0.86 * smoothstep(0.0, 0.012, e);
	} else if (kind > 0.2) {                  // where another poster was: a skin of old paste and paper fluff
		float edge = smoothstep(0.0, 0.05, e - 0.05 * rough);
		float left = smoothstep(0.52, 0.6, rough);
		ALBEDO = mix(vec3(0.3, 0.28, 0.24), vec3(0.62, 0.59, 0.52), left);
		ALPHA = edge * mix(0.28, 0.9, left);
	} else if (kind > 0.1) {                  // damp and moss creeping up from the ground
		float fine = texture(grain_tex, q * vec2(1.9, 1.1) + id * 4.0).x;
		float side = smoothstep(0.0, 0.35, min(q.x, 1.0 - q.x));
		float grow = q.y * q.y * side + (rough - 0.5) * 1.5;
		float moss = smoothstep(0.38, 0.62, grow + (fine - 0.5) * 0.9);
		ALBEDO = mix(vec3(0.035, 0.035, 0.028), mix(vec3(0.05, 0.065, 0.025), vec3(0.11, 0.13, 0.05), smoothstep(0.4, 0.65, fine)), moss);
		ALPHA = max(smoothstep(0.1, 0.6, grow) * 0.45, moss * 0.85) * side * smoothstep(0.0, 0.15, q.y);
	} else {
		float torn = COLOR.b;
		vec4 t = texture(sheet, UV);
		// what is left of it: a wavering edge, and a bite out of one corner
		vec2 corner = vec2(step(0.5, fract(id * 5.0)), step(0.35, fract(id * 11.0)));
		float bite = length((q - corner) * vec2(1.0, 0.8 + fract(id * 3.0))) - torn * (0.35 + 0.75 * rough);
		float strip = abs(q.x - fract(id * 17.0)) + 0.5 * q.y - torn * 0.42 * rough;      // a strip pulled down from the top
		float m = min(e - 0.012 * n1.y - 0.004, min(bite * 0.8, mix(1.0, strip, step(0.45, torn))));
		float w = fwidth(m) + 0.002;
		float core = 1.0 - smoothstep(0.012, 0.03 + 0.02 * n1.x, m);     // torn paper shows its white inside
		vec3 paper = vec3(0.7, 0.67, 0.58);
		float lum = dot(t.rgb, vec3(0.3, 0.6, 0.1));
		float age = 0.08 + 0.4 * fract(id * 23.0) * fract(id * 23.0);
		vec3 c = mix(t.rgb, mix(vec3(lum), paper, 0.45), age);            // washed out
		c *= mix(0.72, 1.0, smoothstep(0.3, 0.6, rough));                 // damp blotches
		c *= mix(1.0, 0.8, smoothstep(0.45, 0.65, n2.x) * step(0.5, fract(id * 31.0)));
		c = mix(c, paper, core * step(0.001, torn) * 0.9);
		float dirt = smoothstep(0.75, 1.0, q.y) * 0.25;
		if (!FRONT_FACING) { c = paper * 0.8; }
		ALBEDO = c * (1.0 - dirt);
		ALPHA = smoothstep(0.0, w, m) * t.a;
		// paste under it dried in ripples; the wall's grain shows through
		vec2 r = (texture(grain_tex, q * vec2(0.5, 0.16) + id).xy - 0.5) * 0.7 + (n1.xy - 0.5) * 0.35;
		NORMAL = normalize(NORMAL + (TANGENT * r.x + BINORMAL * r.y) * 0.45);
	}
}

void vertex() {
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL) + vec3(1e-4, 0.0, 0.0));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}
