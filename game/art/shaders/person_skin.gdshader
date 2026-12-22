shader_type spatial;
// Skin for the people in matches (L-517), hero_skin plus hair close to the skin: vertex colour red = jaw, green = upper
// lip, blue = scalp. Otherwise the same as for the lobby people (D-1556): photo skin tinted to the player's tone, with the soft red glow real skin has
// where light wraps past the shadow edge, a pore-fine break-up of the highlight, and oilier skin toward the camera.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tone : source_color = vec3(1.0);
uniform float wrap = 0.22;
uniform vec3 hair : source_color = vec3(0.02);
uniform float beard = 0.0;
uniform float moustache = 0.0;
uniform float crop = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb * tone;
	float grow = max(max(COLOR.r * beard, COLOR.g * moustache), COLOR.b * crop);
	float strand = hash(floor(UV * vec2(900.0, 420.0)));
	grow = clamp(grow * (0.72 + 0.5 * strand), 0.0, 0.96);
	c = mix(c, hair * (0.7 + 0.6 * strand), grow);
	ALBEDO = c;
	float lum = dot(c, vec3(0.3, 0.6, 0.1));
	ROUGHNESS = clamp(0.56 - lum * 0.12 + (hash(floor(UV * 1400.0)) - 0.5) * 0.12, 0.35, 0.75);
	ROUGHNESS = mix(ROUGHNESS, 0.8, grow);
	SPECULAR = 0.42;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float hard = clamp(nl, 0.0, 1.0);
	float soft = clamp((nl + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
	vec3 scatter = vec3(1.0, 0.34, 0.2);   // red light travels farthest under the skin
	vec3 lit = mix(vec3(hard), vec3(soft), scatter * vec3(0.62, 0.7, 0.6));
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float d = nh * nh * (a * a - 1.0) + 1.0;
	float f = 0.034 + 0.966 * pow(1.0 - clamp(dot(VIEW, h), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += vec3(min(a * a / (PI * d * d) * f * 0.25, 4.0)) * hard * ATTENUATION * LIGHT_COLOR / PI * SPECULAR_AMOUNT * 2.0;
}
