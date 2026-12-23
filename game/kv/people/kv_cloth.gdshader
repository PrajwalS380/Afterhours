shader_type spatial;
render_mode cull_disabled;
// Cloth (chapter 25): folds and seams from the picture, our own dye, thread up close, and rain that darkens it from the
// shoulders down. Vertex colour: red = shirt, green = trousers.
uniform sampler2D folds : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 top : source_color = vec3(0.2);
uniform vec3 bottom : source_color = vec3(0.1);
uniform float wear : hint_range(0.0, 1.0) = 0.5;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float tall = 1.75;
varying float near;
varying vec3 at;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	near = 1.0 - smoothstep(0.5, 1.6, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	at = VERTEX;
}

void fragment() {
	float f = texture(folds, UV).r;
	vec3 c = COLOR.r * top + COLOR.g * bottom;
	float old = noise(UV * 9.0) * 0.6 + noise(UV * 31.0) * 0.4;
	vec3 grey = vec3(dot(c, vec3(0.3, 0.6, 0.1)));
	c = mix(c, mix(grey, vec3(0.30, 0.28, 0.25), 0.25), wear * 0.35 * old);             // sun and washing
	vec2 w = UV * 2600.0;
	float thread = (step(0.5, fract(w.x * 0.5 + floor(w.y) * 0.5)) - 0.5) * near * 0.16 * (1.0 - smoothstep(0.35, 0.9, fwidth(w.x)));
	float line = 1.0 - clamp(at.y / tall, 0.0, 1.0);
	float soaked = smoothstep(line + noise(UV * 14.0) * 0.25 - 0.15, line + 0.15, wet * 1.35);
	ALBEDO = c * (f * 1.05 + 0.06) * (1.0 + thread) * mix(1.0, 0.45, soaked);
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.1, 0.7, soaked);
	ROUGHNESS = mix(0.92, 0.60, soaked * (0.5 + 0.5 * noise(UV * 60.0)));
	SPECULAR = mix(0.2, 0.32, soaked);
	RIM = 0.12 * (1.0 - soaked);
	RIM_TINT = 0.8;
}
