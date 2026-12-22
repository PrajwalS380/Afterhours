shader_type spatial;
render_mode cull_disabled;
// Clothes in matches (L-517): the picture holds only folds and seams; the colours are the player's. Vertex colour:
// red = top, green = trousers, blue = the shirt under a jacket. Fine weave up close, soft fuzz of light at the edges.
uniform sampler2D folds : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 top : source_color = vec3(0.1);
uniform vec3 bottom : source_color = vec3(0.1);
varying float near;

void vertex() {
	near = 1.0 - smoothstep(1.5, 4.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	float f = texture(folds, UV).r;
	vec3 c = COLOR.r * top + COLOR.g * bottom + COLOR.b * vec3(0.5, 0.49, 0.47);
	vec2 w = UV * 900.0;
	float thread = (sin(w.x + w.y) * 0.5 + 0.5) * 0.10 * near;
	ALBEDO = c * (f * 1.55 + 0.04) * (1.05 - thread);
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
	RIM = 0.18;
	RIM_TINT = 0.7;
}
