shader_type spatial;
// The glass of a window on a solid wall (realism pass, D-1232). Each window decides from its own position whether
// someone is home: dark glass with a curtain faintly behind it, or lit from inside (a warm bulb or a cool tube
// light) with the curtain drawn part way. One material for every such window in a sector.
render_mode cull_back;

uniform float lit_share = 0.38;          // share of windows lit at night
uniform vec2 pane = vec2(1.46, 1.06);    // the glass's width and height (unit space), bottom-left at the origin offset
uniform vec2 origin = vec2(-0.73, 0.07);

varying vec3 lp;
varying float h1;
varying float h2;
varying float h3;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	lp = VERTEX;
	vec3 w = MODEL_MATRIX[3].xyz;
	h1 = hash(w.xz + w.y * 0.37);
	h2 = hash(w.zx * 1.7 + 3.1);
	h3 = hash(w.xy * 0.9 + 7.7);
}

void fragment() {
	vec2 uv = (lp.xy - origin) / pane;                 // 0..1 across and up the glass
	float lit = step(h1, lit_share);
	// Curtain: drawn from both sides, leaving a gap somewhere; folds as soft vertical bands.
	float gap_c = 0.3 + 0.4 * h2;
	float gap_w = 0.15 + 0.5 * h3;
	float open = smoothstep(gap_w * 0.5, gap_w * 0.5 - 0.04, abs(uv.x - gap_c));
	float folds = 0.75 + 0.25 * sin(uv.x * 70.0 + h2 * 6.0);
	vec3 cloth = mix(vec3(0.45, 0.12, 0.12), vec3(0.2, 0.3, 0.45), h3);
	cloth = mix(cloth, vec3(0.75, 0.68, 0.5), step(0.66, h2));
	// Dark: glass reflecting the sky, the curtain only just visible behind it.
	vec3 dark = mix(vec3(0.015, 0.018, 0.022), cloth * 0.05 * folds, 1.0 - open);
	// Lit: the room's light, brighter near the ceiling; the curtain glows where the light comes through it.
	vec3 bulb = mix(vec3(1.0, 0.68, 0.38), vec3(0.75, 0.86, 1.0), step(0.7, h3));
	vec3 room = bulb * (0.55 + 0.45 * uv.y) * (0.8 + 0.2 * h2);
	vec3 glow = mix(cloth * bulb * 0.45 * folds, room, open);
	ALBEDO = dark;
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	EMISSION = glow * lit * 1.4;
}
