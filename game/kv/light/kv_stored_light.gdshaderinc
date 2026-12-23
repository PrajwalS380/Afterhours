// Reads our own stored light (K-02, chapter 49): one picture for 20 cm steps with four lamp groups in its four channels, and
// strips of 2.5 cm steps along inner edges. Three samples in all.
// UV2: where in the picture. CUSTOM0: the strips of the four sides, 0 = nothing stands there. CUSTOM1: metres from the
// face's corner, size of the face. CUSTOM2: the four groups (255 = none).
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform sampler2D edge_tex : filter_linear, repeat_disable;
uniform float light_most = 1.0;                // candela-metres of a full white dot, times the scene's scale
uniform vec4 group_light[32];                  // colour times level; 0 when the lamp is off
varying flat vec4 kv_strip;
varying vec4 kv_where;
varying flat vec4 kv_groups;
varying vec3 kv_flat;                          // the surface without its small slopes, for light()

vec3 group_of(float id) {
	return id < 31.5 ? group_light[int(id + 0.5)].rgb : vec3(0.0);
}

float strip_at(float id, float along, float cells, float away) {
	if (id < 0.5 || away > 0.25) {
		return 1.0;
	}
	vec2 slot = vec2(mod(id, 8.0), floor(id / 8.0 + 0.001)) * vec2(64.0, 10.0);
	vec2 at = slot + vec2(clamp(along * cells, 0.5, cells - 0.5), clamp(away / 0.025, 0.5, 9.5));
	return textureLod(edge_tex, at / vec2(textureSize(edge_tex, 0)), 0.0).r * 1.99219;
}

vec3 stored_light(vec2 uv2) {
	vec4 s = textureLod(light_tex, uv2, 0.0);
	s *= s;
	vec2 p = kv_where.xy;
	vec2 size = kv_where.zw;
	vec2 cells = max(floor(size / 0.2 + 0.5), vec2(1.0));
	bool right = p.x > size.x * 0.5;
	bool high = p.y > size.y * 0.5;
	float line = strip_at(right ? kv_strip.y : kv_strip.x, p.y / size.y, cells.y, right ? size.x - p.x : p.x);
	line = min(line, 1.0) * strip_at(high ? kv_strip.w : kv_strip.z, p.x / size.x, cells.x, high ? size.y - p.y : p.y) * max(line, 1.0);
	return (group_of(kv_groups.x) * s.x + group_of(kv_groups.y) * s.y + group_of(kv_groups.z) * s.z + group_of(kv_groups.w) * s.w) * line * light_most;
}
