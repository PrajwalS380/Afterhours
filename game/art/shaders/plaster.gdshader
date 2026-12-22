// Painted lime plaster, the inside and outside of a chawl (Realism Book Ch 2): a coat of colour, patches where it
// has peeled to grey plaster, damp stains near the floor and at the ceiling from the monsoon, and fine grain.
shader_type spatial;

uniform vec3 paint : source_color = vec3(0.33, 0.50, 0.49);
uniform vec3 under : source_color = vec3(0.5, 0.51, 0.5);   // cement grey (warm grey read pink at night, D-1365)
uniform float floor_y = 0.0;         // world height of this room's floor
uniform float room_h = 3.0;
uniform float peel : hint_range(0.0, 1.0) = 0.35;
// Outside walls (D-1488): rain runs off each storey's ledge and sills and leaves grey-brown streaks down the paint,
// strongest just under the ledge; 0 for rooms.
uniform float outdoor : hint_range(0.0, 1.0) = 0.0;
uniform float storey = 3.0;          // m between ledges on an outside wall
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 p = n.y > 0.5 ? world_pos.xz : (n.x > 0.5 ? world_pos.zy : world_pos.xy);
	float g = texture(grain_noise, p * 2.3).r;
	float big = texture(grain_noise, p * 0.17).r;
	// Paint comes off in flakes gathered in a few areas, not an even speckle (small washed-out spots on a strong
	// colour read as its opposite: pink on teal, like spatter) (D-1369).
	float peeled = smoothstep(0.72 - peel * 0.22, 0.745 - peel * 0.22, big * 0.9 + g * 0.1);
	float h = world_pos.y - floor_y;
	float damp = smoothstep(0.7, 0.0, h) * (0.6 + 0.4 * texture(grain_noise, vec2(p.x * 0.8, h * 0.3)).r);
	// Seepage under each storey's slab (D-1365): a band under the ceiling line, storey by storey on a tall outside
	// wall. It used to cover everything above room_h, so an 8 m lane wall was blotched all over.
	float hs = mod(max(h, 0.0), room_h);
	float top = smoothstep(room_h - 0.5, room_h - 0.02, hs) * smoothstep(0.45, 0.7, big);
	// Under the top coat: old whitewash and cement, a lighter, washed-out version of the paint. A fixed grey read
	// pink-red against a green paint at night, like spatter (D-1365).
	float lum = dot(paint, vec3(0.3, 0.59, 0.11));
	vec3 old_coat = mix(under, mix(vec3(lum), paint, 0.6) * 1.1, 0.75);
	vec3 col = mix(paint * (0.88 + 0.24 * g), old_coat * (0.8 + 0.3 * g), peeled);
	float stain = clamp(damp + top, 0.0, 1.0);
	col = mix(col, col * vec3(0.6, 0.62, 0.52), stain);   // damp leaves a dull green-brown, not just a shadow
	if (outdoor > 0.0 && n.y < 0.5) {
		float below = storey - mod(max(h, 0.0), storey);   // metres under the next ledge
		// L-518: runs gather in a few places, wander a little and each stops at its own height. Evenly spaced straight
		// ones down the whole wall read as corrugated sheet.
		float wander = (texture(grain_noise, vec2(p.x * 0.4, h * 0.11)).r - 0.5) * 0.5;
		float where = texture(grain_noise, vec2(p.x * 0.09 + 0.2, floor(h / storey) * 0.37)).r;
		float run = texture(grain_noise, vec2((p.x + wander) * 0.33, h * 0.012)).r;
		float reach = storey * (0.25 + 1.3 * texture(grain_noise, vec2(p.x * 0.21, 0.71)).r);
		float streak = smoothstep(0.46, 0.66, run) * smoothstep(0.42, 0.62, where) * smoothstep(reach, reach * 0.15, below);
		col = mix(col, col * vec3(0.5, 0.49, 0.45), streak * outdoor * 0.7);
		// sun-faded and re-touched areas: broad, soft changes of shade
		col *= 0.86 + 0.3 * texture(grain_noise, p * 0.045 + 0.13).r;
		// hairline cracks, only close up and only in some stretches
		float cn = texture(grain_noise, p * 0.21 + 0.5).r;
		float fine_px = 1.0 - smoothstep(0.004, 0.03, length(fwidth(world_pos)));
		float crack = (1.0 - smoothstep(0.0, 0.006 + fwidth(cn), abs(cn - 0.5))) * smoothstep(0.55, 0.7, big) * fine_px;
		col *= 1.0 - 0.45 * crack;
		// a soot line along the street: exhaust and dust in the first metre and a half
		col *= mix(1.0, 0.78, smoothstep(1.6, 0.2, h) * outdoor);
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.82, 0.6, damp);
	SPECULAR = 0.35;
}
