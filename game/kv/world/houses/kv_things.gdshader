shader_type spatial;
// Everything people own (K-09): one drawing for a whole house of things. The house maker puts the colour into the corners and
// says what each thing is made of: UV2.x = matt, wood, cloth, paint, metal, glaze, written. UV2.y = the pattern. UV = metres.
uniform sampler2D wood_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dust : hint_range(0.0, 1.0) = 0.35;

#include "res://game/kv/light/kv_fog.gdshaderinc"

#ifdef KV_FADE
instance uniform float share : hint_range(0.0, 1.0) = 1.0;         // things come dot by dot (K-11)
#endif

varying vec3 place;
varying vec3 facing;
varying flat vec2 made;

vec3 linear(vec3 c) {
	return pow(c, vec3(2.2));
}

float line(float at, float every, float thick, float soft) {
	float q = abs(fract(at / every + 0.5) - 0.5) * every;
	return (1.0 - smoothstep(thick - soft, thick + soft, q)) * clamp(1.4 - soft * 3.0 / every, 0.0, 1.0);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	made = UV2;
}

void fragment() {
#ifdef KV_FADE
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= share) {
		discard;
	}
#endif
	int kind = int(made.x + 0.5);
	int pattern = int(made.y + 0.5);
	vec3 c = linear(COLOR.rgb);
	float rough = COLOR.a;
	float metal = 0.0;
	float dot_m = max(length(fwidth(UV)), 1e-5);                 // how many metres one dot of the screen covers
	float near = 1.0 - smoothstep(0.0015, 0.006, dot_m);
	vec3 g = texture(grain_tex, UV * 2.5).rgb;
	vec3 fine = texture(grain_tex, UV * 13.0 + 0.3).rgb;
	vec2 slope = (g.rg - 0.5) * 0.35 * near;
	float tone = (g.b - 0.5) * 0.3 + (fine.b - 0.5) * 0.25 * near;
	if (kind == 1) {                                             // wood: our teak gives the grain, the corner gives the colour
		vec3 w = texture(wood_tex, UV * vec2(0.26, 0.8) + place.xz * 0.37).rgb;
		float t = dot(w, vec3(0.33)) / 0.12;
		c *= mix(0.55, 1.25, clamp(t * 0.6, 0.0, 1.0)) * (1.0 + tone * 0.5);
		rough += tone * 0.3;
	} else if (kind == 2) {                                      // cloth: threads when near, and what was woven or printed on it
		vec2 t = UV;
		float soft = dot_m * 0.8;
		vec3 light_ = mix(c, vec3(0.75, 0.68, 0.52), 0.65);
		if (pattern == 1) {
			c = mix(c, light_, line(t.x, 0.035, 0.0045, soft));
		} else if (pattern == 2) {
			c = mix(c, c * 0.45, 0.5 * line(t.x, 0.05, 0.012, soft) + 0.5 * line(t.y, 0.05, 0.012, soft));
		} else if (pattern == 3) {
			vec2 q = fract(t / 0.03 + vec2(floor(t.y / 0.03) * 0.5, 0.0)) - 0.5;
			c = mix(c, light_, (1.0 - smoothstep(0.17, 0.22 + soft * 20.0, length(q))) * clamp(1.0 - soft * 40.0, 0.25, 1.0));
		} else if (pattern == 4) {                               // a border of gold thread
			float border = line(t.y - 0.03, 0.42, 0.022, soft) - line(t.y - 0.03, 0.42, 0.012, soft) * 0.6;
			c = mix(c, vec3(0.52, 0.36, 0.11), clamp(border, 0.0, 1.0));
		}
		float weave = sin(UV.x * 5200.0) * sin(UV.y * 5200.0);
		c *= 1.0 + tone * 0.55 + weave * 0.12 * (1.0 - smoothstep(0.00012, 0.0004, dot_m));
		slope = (g.rg - 0.5) * 0.8;                               // creases
		rough = 0.95;
		SPECULAR = 0.25;
	} else if (kind == 3) {                                      // paint on steel, worn thin where edges are touched
		c *= 1.0 + tone * 0.4;
		c = mix(c, vec3(0.13, 0.07, 0.04), smoothstep(0.66, 0.74, fine.b * 0.5 + g.b * 0.5) * 0.7);
		rough += tone * 0.4;
	} else if (kind == 4) {
		metal = 0.75;
		c *= 1.0 + tone * 0.35;
		rough = clamp(rough + tone * 0.5, 0.12, 1.0);
	} else if (kind == 5) {
		rough = clamp(rough + (fine.b - 0.5) * 0.12, 0.04, 1.0);
	} else if (kind == 6) {                                      // written: words of a hand, printed days, marks of a tape
		float soft = dot_m * 0.7;
		vec3 ink = vec3(0.03, 0.035, 0.07);
		if (pattern == 0) {
			float row = floor(UV.y / 0.0085);
			float word = step(0.32, fract(sin(row * 17.3 + floor(UV.x / 0.013) * 5.1) * 437.5));
			float letters = 0.55 + 0.45 * sin(UV.x * 2900.0 + row * 9.0);
			c = mix(c, ink, 0.65 * line(UV.y, 0.0085, 0.0014, soft) * word * mix(letters, 0.5, smoothstep(0.0004, 0.001, dot_m)));
		} else if (pattern == 1) {                               // the edges of many pages
			c *= 0.82 + 0.18 * sin((abs(facing.y) > 0.5 ? UV.x : UV.x) * 5200.0) * (1.0 - smoothstep(0.0002, 0.0006, dot_m));
		} else if (pattern == 2) {
			c = mix(c, ink, line(UV.x, 0.01, 0.0007, soft) * 0.8);
		} else {
			vec2 q = floor(UV / vec2(0.036, 0.034));
			vec2 r = fract(UV / vec2(0.036, 0.034));
			float n = step(0.25, r.x) * step(r.x, 0.75) * step(0.25, r.y) * step(r.y, 0.75);
			vec3 day = fract(sin(q.x * 3.1 + q.y * 7.7) * 91.7) > 0.86 ? vec3(0.45, 0.04, 0.03) : ink;
			c = mix(c, day, n * 0.6 * step(0.35, fine.r * 0.5 + 0.5 * fract(sin(floor(UV.x * 900.0) + floor(UV.y * 700.0) * 13.0) * 77.0)));
		}
		c *= 1.0 + tone * 0.3;
	} else {
		c *= 1.0 + tone * 0.6;
	}
	// what lies still gets grey from above
	float lies = smoothstep(0.75, 0.97, facing.y) * dust * smoothstep(0.35, 0.7, g.b * 0.6 + texture(grain_tex, place.xz * 0.7).b * 0.6);
	c = mix(c, vec3(0.14, 0.125, 0.105), lies * 0.45);
	ALBEDO = c;
	ROUGHNESS = clamp(mix(rough, 0.95, lies * 0.6), 0.04, 1.0);
	METALLIC = metal * (1.0 - lies * 0.5);
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
