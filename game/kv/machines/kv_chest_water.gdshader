shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
// The water that runs out of a sea chest (K-49). UV.x along its edge, UV.y down. COLOR.a: how much comes over the edge here.
uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform float runs = 0.0;                                       // 0 none … 1 all there is
uniform float at = 0.0;                                         // seconds since the lid moved

void fragment() {
	vec2 q = vec2(UV.x * 1.4, UV.y * 0.55 - at * 1.9);
	float a = texture(grain_tex, q * vec2(0.45, 0.10)).b;
	float b = texture(grain_tex, q * vec2(1.5, 0.22) + 0.4).b;
	float strand = a * 0.55 + b * 0.45;
	float much = runs * COLOR.a;
	float body = smoothstep(0.66 - much * 0.52 + UV.y * 0.14, 0.76 - much * 0.42 + UV.y * 0.14, strand);
	float foam = smoothstep(0.52, 0.66, b) * 0.6 + smoothstep(0.75, 1.0, UV.y) * 0.4;
	NORMAL = normalize(NORMAL + vec3((texture(grain_tex, q * vec2(1.1, 0.25)).rg - 0.5) * 1.5, 0.0));
	ALBEDO = mix(vec3(0.09, 0.12, 0.12), vec3(0.62, 0.66, 0.66), foam * 0.7);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	ALPHA = body * step(UV.y, at * 2.4) * mix(0.50, 0.85, foam) * step(0.001, much);
}
