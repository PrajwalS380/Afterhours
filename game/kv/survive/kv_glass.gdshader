shader_type canvas_item;
// The picture through a rifle's glass (D-1866): sharp inside, a thin dark ring, and around it the world goes soft, never black.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float ring = 0.75;      // its radius, 1 = half the height of the picture
uniform float open = 1.0;       // 0…1: how much of the glass gives a picture already
uniform vec2 aside = vec2(0.0); // where the eye isn't quite behind it: the shadow comes in from that side
uniform vec2 centre = vec2(0.0);
uniform float wide = 2.2;       // width / height

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * 2.0 * vec2(wide, 1.0) - centre;
	float r = length(p) / ring;
	float px = fwidth(r);
	vec3 sharp = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 soft = textureLod(screen, SCREEN_UV, 2.6).rgb * 0.42 + textureLod(screen, SCREEN_UV + vec2(0.006, 0.004), 3.4).rgb * 0.24 + textureLod(screen, SCREEN_UV - vec2(0.006, 0.004), 3.4).rgb * 0.24;
	// the glass
	float edge = length(p / ring - aside);
	vec3 in_ = sharp * vec3(1.32, 1.30, 1.26);      // a wide glass gathers light
	in_ *= 1.0 - 0.92 * smoothstep(0.80, 1.0, edge);
	vec2 q = abs(p / ring);
	float w = max(0.0028, px * 0.75);
	float thin = max((1.0 - smoothstep(w, w + px, q.x)) * step(0.035, q.y), (1.0 - smoothstep(w, w + px, q.y)) * step(0.035, q.x));
	float thick = max((1.0 - smoothstep(0.011, 0.011 + px, q.x)) * step(0.46, q.y), (1.0 - smoothstep(0.011, 0.011 + px, q.y)) * step(0.46, q.x));
	in_ = mix(in_, vec3(0.012, 0.014, 0.016), max(thin * 0.86, thick * 0.95));
	in_ = mix(in_, vec3(1.0, 0.36, 0.12), (1.0 - smoothstep(0.010, 0.010 + px, length(q))) * 0.95);
	in_ *= 1.0 - smoothstep(open * 1.05 - 0.10, open * 1.05, r) * step(open, 0.999);
	// the ring: turned metal, a line of light above
	float k = clamp((r - 1.0) / 0.13, 0.0, 1.0);
	vec3 metal = vec3(0.020, 0.022, 0.025) + vec3(0.16, 0.17, 0.18) * pow(sin(k * 3.14159), 6.0) * (0.35 + 0.65 * smoothstep(-0.3, 1.0, -p.y / max(length(p), 0.001)));
	vec3 c = mix(in_, metal, smoothstep(1.0 - px, 1.0 + px, r));
	c = mix(c, soft, smoothstep(1.13 - px, 1.13 + px, r));
	COLOR = vec4(c, 1.0);
}
