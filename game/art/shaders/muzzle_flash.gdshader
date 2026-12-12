shader_type spatial;
// A muzzle flash (D-1269): seen along the shot, a white-hot core with four to six ragged petals of flame; seen from
// the side, a tongue of flame from the muzzle forward, hottest just past it. Each shot gets its own seed, so no two
// flashes have the same shape. Additive, unshaded, no shadows: it only lasts a frame or two.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(1.0, 0.72, 0.38, 1.0);
instance uniform float seed = 0.0;
instance uniform float mode = 0.0;      // 0: the star (along the shot), 1: the tongue (from the side)

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec3 hot = vec3(1.0, 0.96, 0.86);
	float a;
	float core;
	if (mode < 0.5) {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float ang = atan(p.y, p.x);
		float n = 4.0 + floor(hash(seed) * 3.0);                       // 4–6 petals
		float petal = pow(abs(cos(ang * n * 0.5 + seed * 3.1)), 5.0);
		float ragged = 0.75 + 0.25 * sin(ang * 13.0 + seed * 7.0) * sin(ang * 5.0 - seed * 2.0);
		float reach = (0.22 + 0.78 * petal) * ragged;
		a = smoothstep(reach, reach * 0.15, r) * 0.8;
		core = exp(-r * r * 30.0);
	} else {
		float x = UV.x;                                                  // 0 at the muzzle … 1 forward
		float y = abs(UV.y * 2.0 - 1.0);
		float width = sin(3.14159 * pow(x, 0.6)) * (0.55 + 0.45 * hash(seed + 1.0)) * (1.0 - 0.3 * x);
		width *= 0.85 + 0.15 * sin(x * 31.0 + seed * 5.0);
		a = smoothstep(width, width * 0.2, y) * (1.0 - smoothstep(0.55, 1.0, x)) * 0.75;
		core = exp(-pow((x - 0.18) * 5.0, 2.0) - y * y * 18.0);
	}
	vec3 col = mix(tint.rgb, hot, clamp(core * 1.5, 0.0, 1.0));
	ALBEDO = col * (1.2 + core * 3.0) * clamp(a + core, 0.0, 1.0);
	ALPHA = 1.0;
}
