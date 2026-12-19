// Painted lime plaster, the inside and outside of a chawl (Realism Book Ch 2): a coat of colour, patches where it
// has peeled to grey plaster, damp stains near the floor and at the ceiling from the monsoon, and fine grain.
shader_type spatial;

uniform vec3 paint : source_color = vec3(0.33, 0.50, 0.49);
uniform vec3 under : source_color = vec3(0.5, 0.51, 0.5);   // cement grey (warm grey read pink at night, D-1365)
uniform float floor_y = 0.0;         // world height of this room's floor
uniform float room_h = 3.0;
uniform float peel : hint_range(0.0, 1.0) = 0.35;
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
	ALBEDO = col;
	ROUGHNESS = mix(0.82, 0.6, damp);
	SPECULAR = 0.35;
}
