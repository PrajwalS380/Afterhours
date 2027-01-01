shader_type spatial;
// The pack on somebody's back (chapter 74): canvas, wool, leather, brass and tin from one picture made in Blender.
global uniform float kv_clock;
uniform sampler2D colour_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D form_tex : filter_linear_mipmap_anisotropic;      // rg the lean, b how rough; above a half: metal
uniform float wet : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(colour_tex, UV).rgb;
	vec3 f = texture(form_tex, UV).rgb;
	float metal = smoothstep(0.48, 0.55, f.b);
	float rough = metal > 0.5 ? (f.b - 0.53) / 0.47 : f.b / 0.47;
	float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	float soaks = wet * mix(0.55 + 0.45 * up, 0.0, metal);
	float runs = wet * smoothstep(0.45, 0.9, fract(sin(floor(UV.x * 90.0) * 12.99) * 437.5)) * 0.4;      // thin streaks where water runs off
	ALBEDO = c * mix(1.0, 0.50, soaks);
	METALLIC = metal * 0.9;
	ROUGHNESS = clamp(mix(rough, 0.38, max(soaks * 0.6, runs * soaks)), 0.15, 1.0);
	SPECULAR = mix(0.35, 0.5, wet);
	NORMAL_MAP = vec3(f.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.1;
}
