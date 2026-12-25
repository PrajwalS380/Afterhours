shader_type spatial;
render_mode cull_back, specular_disabled;
// Fur as thin coats over each other (K-45). UV.x: which coat, 0 the skin to 1 the tips. TANGENT: the way it lies.
// COLOR: r how long, g hollow, b old and yellow (on bare skin: an eye), a bare skin. CUSTOM0: where the point is at rest, in metres.

uniform sampler2D hairs : filter_linear_mipmap, repeat_enable;      // r single hairs, g locks
uniform float longest = 0.105;           // m
uniform vec3 tips : source_color = vec3(0.93, 0.915, 0.86);
uniform vec3 roots : source_color = vec3(0.76, 0.71, 0.60);
uniform vec3 old_tone : source_color = vec3(0.72, 0.62, 0.42);
uniform vec3 wind = vec3(0.0);           // m that the tips are blown aside
uniform float locks : hint_range(0.0, 1.0) = 0.30;      // how much it lies in locks. Few coats: less, or it looks spotted
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float soaked : hint_range(0.0, 1.0) = 0.0;     // belly and legs, from walking in snow: up to `soaked_to` metres
uniform float soaked_to = 0.62;
uniform float shut : hint_range(0.0, 1.0) = 0.0;       // its eyes
uniform float eye_at = 1.051;            // m, how high they are at rest
uniform float snowed : hint_range(0.0, 1.0) = 0.0;     // what lies on its back

// Wolf and snow leopard (K-46): COLOR.b goes from `pale` over `tips` to `old_tone`; the leopard has rings and spots
uniform float tones = 0.0;
uniform vec3 pale : source_color = vec3(0.85);
uniform vec3 iris : source_color = vec3(0.0);
uniform float eye_big = 0.026;           // m, how high the lid has to come down
uniform float spotted = 0.0;
uniform sampler2D spots : filter_linear_mipmap, repeat_enable;
uniform float bristle = 0.0;             // its neck and back stand up

varying vec3 at_rest;
varying vec3 faces;
varying float coat;
varying float hair;
varying float thin;
varying float up;
varying float drenched;
varying float eye;
varying float top;

void vertex() {
	coat = UV.x;
	at_rest = CUSTOM0.xyz;
	faces = abs(NORMAL);
	top = NORMAL.y;
	up = clamp((MODEL_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	drenched = max(wet, soaked * smoothstep(soaked_to, soaked_to * 0.55, at_rest.y));
	float l = longest * COLOR.r * (1.0 - 0.45 * drenched) * (1.0 + 0.55 * bristle * clamp(NORMAL.y, 0.0, 1.0));
	vec3 blow = wind * coat * coat * COLOR.r;
	vec3 lies = normalize(TANGENT - NORMAL * dot(TANGENT, NORMAL) + 1e-4);
	vec3 grown = NORMAL * (0.62 * coat) + lies * (0.25 * coat + 0.75 * coat * coat);
	VERTEX += grown * l + blow;
}

void fragment() {
	// three pictures of hair, one from each side; the one that looks straight at it counts most
	vec3 w = pow(faces, vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = at_rest;
	// each hair about 3 mm; the locks are a hand wide and run the way the fur lies
	float strand = texture(hairs, p.zy * 1.3).r * w.x + texture(hairs, p.xz * 1.3).r * w.y + texture(hairs, p.xy * 1.3).r * w.z;
	float lock = texture(hairs, p.zy * vec2(0.55, 0.8)).g * w.x + texture(hairs, p.xz * vec2(0.8, 0.55)).g * w.y + texture(hairs, p.xy * 0.7).g * w.z;
	lock = smoothstep(0.25, 0.75, lock);
	float soft = clamp((strand - 0.5) * 1.35 + 0.5, 0.0, 1.0);
	float grows = mix(soft, 0.30 + 0.70 * lock, locks + 0.42 * drenched);               // wet fur stands in points
	float fur = 1.0 - COLOR.a;
	if (coat > 0.01 && (grows < coat * 0.80 + 0.04 || COLOR.r < 0.03)) {
		discard;
	}
	float depth = mix(0.80, 1.0, smoothstep(0.0, 0.8, coat));       // a little darker between the hairs
	vec3 c = mix(roots, mix(tips, old_tone, COLOR.b * 0.55), 0.25 + 0.75 * smoothstep(0.0, 0.6, coat));
	if (tones > 0.5) {
		float b = COLOR.b;
		if (spotted > 0.5) {
			vec2 s = texture(spots, p.zy * 1.65).rg * w.x + texture(spots, p.xz * 1.65).rg * w.y + texture(spots, p.xy * 1.65).rg * w.z;
			float ink = mix(s.r, s.g, smoothstep(0.34, 0.50, b)) * (1.0 - smoothstep(0.66, 0.80, b));
			b = mix((0.50 * smoothstep(0.1, 0.8, top) + 0.16) * (1.0 - smoothstep(0.64, 0.80, b)), 1.0, ink * (0.80 + 0.2 * coat));
		} else {
			b += (lock - 0.5) * 0.16 + (soft - 0.5) * 0.22 * coat;             // each hair is banded: dark at its end
		}
		vec3 t = b < 0.5 ? mix(pale, tips, max(b, 0.0) * 2.0) : mix(tips, old_tone, min(b * 2.0 - 1.0, 1.0));
		c = mix(roots * mix(vec3(1.0), t / max(tips, vec3(0.01)), 0.6), t, 0.30 + 0.70 * smoothstep(0.0, 0.6, coat));
	}
	c *= mix(0.84, 1.06, soft) * mix(0.96, 1.02, lock) * depth * (1.0 - 0.35 * COLOR.g) * (1.0 - 0.38 * drenched * (1.3 - 0.6 * lock));
	// snow keeps in the hair where it lies flat, in patches
	float patch_ = texture(hairs, p.xz * vec2(0.9, 0.6) + 0.3).g;
	float snow = snowed * smoothstep(0.55, 0.90, up) * smoothstep(0.42, 0.62, patch_ + 0.18 * (soft - 0.5)) * smoothstep(0.35, 0.8, coat) * (1.0 - smoothstep(0.35, 0.8, drenched));
	c = mix(c, vec3(0.88, 0.91, 0.95), snow);
	vec3 skin = mix(vec3(0.030, 0.027, 0.028), vec3(0.010, 0.006, 0.004), COLOR.b);
	skin = mix(skin, mix(vec3(0.055, 0.046, 0.055), vec3(0.56, 0.50, 0.38), smoothstep(0.7, 0.95, COLOR.g)), smoothstep(0.3, 0.45, COLOR.g) * (1.0 - COLOR.b));
	float is_eye = step(0.9, COLOR.a) * step(0.9, COLOR.b);
	skin = mix(skin, iris, is_eye * tones * smoothstep(0.08, 0.15, COLOR.g));
	float lid = is_eye * smoothstep(0.0, 0.004, p.y - eye_at + eye_big * 0.46 - eye_big * (1.0 - shut));      // comes down from above
	skin = mix(skin, vec3(0.20, 0.185, 0.165), lid);
	ALBEDO = mix(skin, c, fur);
	LIGHT_VERTEX = VERTEX + NORMAL * 0.14;                          // its own shadow body is right below: look for shadows further out
	ROUGHNESS = 0.9;
	hair = fur;
	thin = fur * coat;
	eye = is_eye * (1.0 - lid);
}

// The engine's own shine breaks beside cut-away hairs (everything turns dark), and hair does not shine like that:
// light wraps round it, some comes through at the edge, only the eye, nose and claws have a glint.
void light() {
	float n = dot(NORMAL, LIGHT);
	float round_it = clamp((n + 0.30) / 1.30, 0.0, 1.0);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * clamp(0.6 - dot(VIEW, LIGHT), 0.0, 1.0);
	vec3 l = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += l * mix(clamp(n, 0.0, 1.0), round_it, hair) + l * edge * thin * 0.9;
	// nose, claws and eye have a glint, the eye only from a lamp or a fire, and it throws light straight back at who carries it
	float lamp = LIGHT_IS_DIRECTIONAL ? 1.0 - eye : 1.0;
	SPECULAR_LIGHT += l * pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 90.0) * (1.0 - hair) * 1.6 * lamp;
	SPECULAR_LIGHT += l * vec3(1.0, 0.72, 0.34) * pow(clamp(dot(LIGHT, VIEW), 0.0, 1.0), 260.0) * eye * lamp * 5.0;
}
