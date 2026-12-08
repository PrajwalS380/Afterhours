// Rain on a window (Realism Book Ch 15.2 "rain on glass"): still drops that come and go, drops that run down
// leaving a broken trail of beads, and a light mist on the dry glass. Each drop is a tiny lens: it shows the
// city behind it bent and sharper, the misted glass between drops shows it softer. Our own maths, no textures.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float rain : hint_range(0.0, 1.0) = 1.0;
uniform float mist : hint_range(0.0, 4.0) = 1.6;     // blur (mip level) of the glass between drops
uniform vec3 tint : source_color = vec3(0.88, 0.92, 0.96);
uniform float flash = 0.0;                           // lightning lights the drops

varying vec3 lpos;

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// xy: how much the drop bends the view, z: how much drop covers this point.
vec3 still_drops(vec2 p, float scale, float t, float seed) {
	vec2 g = p * scale;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float n = h21(id + seed);
	vec2 c = vec2(0.25 + 0.5 * fract(n * 17.13), 0.25 + 0.5 * fract(n * 31.71));
	float r = mix(0.10, 0.30, fract(n * 53.3));
	float life = fract(t * 0.06 + n * 3.7);              // a drop lands, sits, then joins a runner
	float alive = step(0.4, fract(n * 91.7)) * smoothstep(0.0, 0.03, life) * smoothstep(1.0, 0.75, life);
	vec2 d = (f - c) / r;
	d.y *= 1.15;                                         // a little heavier at the bottom
	float m = smoothstep(1.0, 0.8, length(d)) * alive;
	return vec3(d * m, m);
}

vec3 runners(vec2 p, float t) {
	float cols = 7.0;
	float cx = floor(p.x * cols);
	float n = h21(vec2(cx, 7.31));
	float speed = 0.10 + 0.22 * fract(n * 13.7);
	float span = 2.2;
	float head = 1.6 - fract(t * speed / span + n) * span;   // metres, top to bottom of a 1.3 m pane and beyond
	float wob = sin(p.y * 9.0 + n * 6.0) * 0.012 + sin(p.y * 23.0) * 0.004;
	float x = (fract(p.x * cols) - (0.35 + 0.3 * n)) / cols - wob;
	float on = step(0.45, fract(n * 77.1));
	// The running drop itself.
	vec2 d = vec2(x / 0.016, (p.y - head) / 0.022);
	float m = smoothstep(1.0, 0.75, length(d)) * on;
	// The trail of little beads it leaves above.
	float above = p.y - head;
	float trail = step(0.0, above) * smoothstep(0.35, 0.0, above) * on;
	float beads = smoothstep(0.35, 0.1, abs(fract(above * 38.0 + n) - 0.5) * 2.0);
	vec2 bd = vec2(x / 0.006, (fract(above * 38.0 + n) - 0.5) * 2.0);
	float b = smoothstep(1.0, 0.6, length(bd)) * trail * beads;
	// Where a runner went, the mist is wiped away.
	float wiped = smoothstep(0.012, 0.004, abs(x)) * step(0.0, above) * smoothstep(1.2, 0.0, above) * on;
	return vec3(d.x * m + bd.x * b * 0.5, d.y * m, max(m, b * 0.8) + wiped * 0.001);
}

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec2 p = lpos.xy;
	float t = TIME;
	vec3 a = still_drops(p, 18.0, t, 0.0);
	vec3 b = still_drops(p + 3.17, 41.0, t * 1.4, 4.0);
	vec3 r = runners(p, t);
	vec2 bend = (a.xy * 0.9 + b.xy * 0.5 + r.xy) * rain;
	float cover = clamp(max(max(a.z, b.z * 0.9), r.z) * rain, 0.0, 1.0);
	// A drop is a wide-angle lens: it gathers a big, flipped patch of the street, so the lamps and windows
	// behind it sparkle inside it. The misted glass between drops shows the city softer.
	vec3 behind = textureLod(screen_tex, SCREEN_UV, mist * rain).rgb;
	vec2 lens_uv = clamp(SCREEN_UV - bend * vec2(0.09, -0.14), vec2(0.0), vec2(1.0));
	vec3 lens = textureLod(screen_tex, lens_uv, 1.2).rgb * 1.5 + textureLod(screen_tex, lens_uv, 3.5).rgb * 0.6;
	lens = max(lens, behind * 1.15);                                // a drop is never darker than the glass around it
	vec3 col = mix(behind, lens, cover) * tint;
	// Rim: a thin darker edge, and the room's tube light caught at the top of each drop.
	float len = length(bend);
	col *= 1.0 - cover * smoothstep(0.75, 1.0, len) * 0.35;
	vec2 dir = len > 0.001 ? bend / len : vec2(0.0);
	float spec = smoothstep(0.75, 1.0, dot(dir, normalize(vec2(-0.35, 0.94)))) * smoothstep(0.35, 0.8, len) * cover;
	col += vec3(0.85, 0.92, 1.0) * spec * (0.25 + flash * 1.5);
	col += vec3(0.02, 0.025, 0.03) * rain * (1.0 - 0.6 * cover);   // the mist (and the water) catch a little room light
	ALBEDO = col;
	ALPHA = 1.0;   // drawn after the city, so the screen copy holds what is behind the glass
}
