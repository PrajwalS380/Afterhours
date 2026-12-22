shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Overhead wires (D-1257): dark lines that swing gently in the wind. UV.x = how free the point is (0 at a pole, 1
// mid-span), UV.y = the span's phase. They swing further when it rains.
global uniform float rain_amount;

void vertex() {
	float h = UV.y;
	float gust = 0.5 + 0.9 * rain_amount;
	float swing = sin(TIME * 0.9 + h) * 0.7 + sin(TIME * 1.7 + h * 1.9) * 0.3;
	VERTEX.x += UV.x * swing * 0.12 * gust;
	VERTEX.z += UV.x * swing * 0.08 * gust;
	VERTEX.y += UV.x * abs(swing) * 0.03 * gust;
}

void fragment() {
	ALBEDO = vec3(0.004, 0.004, 0.005);   // darker than the night sky: a silhouette (D-1511)
}
