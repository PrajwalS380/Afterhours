// D-3001: the auto-rickshaw's flat windscreen, seen from both sides: road dust everywhere but in the arc the wiper
// keeps clean, a line of dirt at the arc's edge, and the sky in the glass toward grazing angles. The dust is thin
// enough to see the road through and gathers at the corners, so it never hides anything.
// Works from the vertex position (x across, y up, in the auto's own metres). Pivot: AutoDash.WIPER.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 pivot = vec2(0.14, 1.085);
uniform vec2 sweep = vec2(0.1, 0.44);
global uniform float rain_amount;

varying vec2 at;

void vertex() {
	at = VERTEX.xy;
}

void fragment() {
	float d = length(at - pivot);
	float wiped = smoothstep(sweep.x - 0.006, sweep.x + 0.01, d) * (1.0 - smoothstep(sweep.y - 0.004, sweep.y + 0.004, d)) * step(pivot.y, at.y);
	float n = texture(grain_tex, at * 1.7).x * 0.6 + texture(grain_tex, at * 6.1 + 0.3).y * 0.4;
	float corner = smoothstep(0.25, 0.62, length((at - vec2(0.0, 1.33)) * vec2(1.0, 1.5)));
	float dust = (0.05 + 0.13 * corner) * (0.55 + 0.9 * n) * (1.0 - 0.45 * rain_amount);
	float ridge = exp(-pow((d - sweep.y) / 0.0045, 2.0)) * step(pivot.y, at.y) * 0.05 * smoothstep(0.35, 0.65, n);
	float streak = pow(0.5 + 0.5 * sin(d * 420.0 + n * 5.0), 10.0) * 0.022;       // what a worn blade leaves
	dust = mix(dust, 0.012 + streak, wiped) + ridge;
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	ALBEDO = mix(vec3(0.05, 0.07, 0.075), vec3(0.42, 0.38, 0.31), clamp(dust * 5.0, 0.0, 1.0));
	METALLIC = 0.0;
	ROUGHNESS = mix(0.04, 0.5, clamp(dust * 4.0, 0.0, 1.0));
	SPECULAR = 0.6;
	ALPHA = clamp(0.045 + dust + fres * 0.6, 0.0, 0.6);
}
