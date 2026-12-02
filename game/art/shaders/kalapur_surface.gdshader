shader_type spatial;
// The Kalapur master surface (Realism Book Ch 21, 25): world-aligned PBR textures, optional recolour
// (container paints), rain wetness (porous surfaces darken, water film lowers roughness) and puddles
// that turn the ground into a mirror. One shader for streets, walls, containers and roofs.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D puddle_noise : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float uv_scale = 0.35;            // texture repeats per metre
uniform vec2 uv_offset = vec2(0.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float brightness = 1.0;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.8;
uniform float porosity : hint_range(0.0, 1.0) = 0.5;
uniform float puddles : hint_range(0.0, 1.0) = 0.0;
uniform float normal_strength = 1.0;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(wnorm);
	vec2 uv;
	if (n.y >= n.x && n.y >= n.z) {
		uv = wpos.xz;
	} else if (n.x >= n.z) {
		uv = vec2(wpos.z, -wpos.y);
	} else {
		uv = vec2(wpos.x, -wpos.y);
	}
	uv = uv * uv_scale + uv_offset;
	vec3 alb = texture(albedo_tex, uv).rgb * brightness;
	float lum = dot(alb, vec3(0.299, 0.587, 0.114));
	alb = mix(alb, lum * tint.rgb * 2.2, tint_amount);
	float r = texture(rough_tex, uv).r;
	float up = clamp(wnorm.y, 0.0, 1.0);
	// Walls get streaky wetness, tops get soaked.
	float streak = texture(puddle_noise, vec2(wpos.x * 0.9 + wpos.z * 0.9, wpos.y * 0.08)).r;
	float w = wetness * mix(0.35 + 0.65 * streak, 1.0, up);
	float p = 0.0;
	if (puddles > 0.0) {
		float nz = texture(puddle_noise, wpos.xz * 0.06).r;
		p = smoothstep(0.6 - puddles * 0.3, 0.72 - puddles * 0.3, nz) * up;
	}
	ALBEDO = alb * (1.0 - 0.5 * porosity * w) * mix(1.0, 0.6, p);
	ROUGHNESS = mix(mix(r, 0.12, w * (1.0 - 0.45 * porosity)), 0.015, p);
	METALLIC = metal;
	SPECULAR = 0.5;
	NORMAL_MAP = mix(texture(normal_tex, uv).rgb, vec3(0.5, 0.5, 1.0), p);
	NORMAL_MAP_DEPTH = normal_strength;
	AO = texture(ao_tex, uv).r;
	AO_LIGHT_AFFECT = 0.25;
}
