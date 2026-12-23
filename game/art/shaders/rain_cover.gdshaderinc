// Where it can't rain (realism pass, D-1237): a top-down map of roof heights (RainCover), so the rain stops at roofs
// and floors under a roof stay dry. rain_cover_rect = (min x, min z, 1 / width, 1 / depth) in metres; z = 0 means no
// map (every other scene): nothing is covered.
global uniform sampler2D rain_cover : filter_nearest;
global uniform vec4 rain_cover_rect;

// Height of the roof over this point in metres, or -1000 where it is open sky.
float rain_cover_top(vec2 xz) {
	if (rain_cover_rect.z <= 0.0) {
		return -1000.0;
	}
	vec2 uv = (xz - rain_cover_rect.xy) * rain_cover_rect.zw;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return -1000.0;
	}
	float h = textureLod(rain_cover, uv, 0.0).r * 64.0;
	return h > 0.01 ? h : -1000.0;
}

// 1 under a roof (a little below its top, so the roof itself still gets wet), 0 in the open.
float rain_covered(vec3 wp) {
	return wp.y < rain_cover_top(wp.xz) - 0.2 || wp.y < -3.0 ? 1.0 : 0.0;       // 3 m under the street is a drain (C-09)
}
