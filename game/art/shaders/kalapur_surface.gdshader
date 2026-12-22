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
// Building walls (D-1262): 0 = off (ground, containers). On upright faces it breaks the photoscan's repeat (a second,
// turned sample blended in by a slow noise) and weathers the wall the way rain and damp do: damp rising from the
// ground with a pale tide line, dirt washed down under each floor's ledge (every 3 m), newer plaster patches and
// fine cracks.
uniform float weathering = 0.0;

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
	bool wall = weathering > 0.0 && n.y < 0.5;
	float along = wpos.x + wpos.z;
	if (wall) {
		vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.71 + vec2(0.37, 0.61);
		float mixer = smoothstep(0.35, 0.65, texture(puddle_noise, vec2(along, wpos.y) * 0.045).r);
		alb = mix(alb, texture(albedo_tex, uv2).rgb * brightness, mixer);
	}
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
	if (wall) {
		float fine = 1.0 - smoothstep(0.004, 0.03, length(fwidth(wpos)));   // fine detail fades out with distance
		// Damp rising from the ground, its top edge wavy, a pale salt line along it.
		float tide = 0.55 + 0.35 * texture(puddle_noise, vec2(along * 0.11, 0.3)).r;
		float damp = smoothstep(tide, tide - 0.45, wpos.y);
		float salt = exp(-pow((wpos.y - tide) / 0.035, 2.0)) * fine;
		alb *= mix(vec3(1.0), vec3(0.6, 0.64, 0.56), damp * weathering) * (1.0 + 0.22 * salt * weathering);
		// Dirt washed down under each floor's ledge: streaks in columns, longer in some places than others.
		float below = 3.0 * (1.0 - fract(wpos.y / 3.0));
		float level = floor(wpos.y / 3.0);
		float col = texture(puddle_noise, vec2(along * 0.9, level * 0.37)).r;
		float rill = texture(puddle_noise, vec2(along * 7.0, wpos.y * 0.25)).r;
		float reach = 0.4 + 1.6 * col * col;
		float streak = smoothstep(0.02, 0.12, below) * (1.0 - smoothstep(reach * 0.4, reach, below))
			* smoothstep(0.35, 0.8, col) * mix(0.55, 1.0, rill * fine) * step(1.0, wpos.y);
		alb *= 1.0 - 0.42 * streak * weathering;
		// Newer plaster patches: a few rectangles a little lighter and smoother than the wall round them.
		vec2 cell = floor(vec2(along / 2.3, wpos.y / 1.7));
		float hcell = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		vec2 inside = fract(vec2(along / 2.3, wpos.y / 1.7));
		vec2 lo = vec2(0.1 + 0.3 * fract(hcell * 7.1), 0.15 + 0.3 * fract(hcell * 3.7));
		vec2 hi = lo + vec2(0.35, 0.3) + 0.2 * fract(hcell * 13.3);
		float patch = step(hcell, 0.14) * step(lo.x, inside.x) * step(inside.x, hi.x) * step(lo.y, inside.y) * step(inside.y, hi.y);
		alb = mix(alb, vec3(dot(alb, vec3(0.333))) * vec3(1.08, 1.05, 1.0) * 1.12, patch * 0.7 * weathering);
		// Fine cracks: thin dark lines where a noise crosses its middle, only in some stretches.
		float cn = texture(puddle_noise, vec2(along, wpos.y) * 0.35).r;
		float crack = (1.0 - smoothstep(0.0, 0.008 + fwidth(cn) * 1.5, abs(cn - 0.5)))
			* smoothstep(0.62, 0.72, texture(puddle_noise, vec2(along, wpos.y) * 0.07 + 0.5).r) * fine;
		alb *= 1.0 - 0.45 * crack * weathering;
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
