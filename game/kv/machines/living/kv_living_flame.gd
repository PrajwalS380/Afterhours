class_name KvLivingFlame
extends RefCounted
## How the light goes over from one lantern to the other (K-51, the power Flame), drawn on the screen. k: 0 still there … 1 arrived.
## Cloudburst: a small cloud gathers over the lantern and rains into it until it is dark, then a bolt goes over.

const RAINS := 0.45
const HEAPS := [[-0.86, 0.10, 0.30], [-0.46, -0.10, 0.44], [0.06, -0.30, 0.58], [0.56, -0.06, 0.42], [0.92, 0.12, 0.26], [0.10, 0.08, 0.46]]      # x, y, r


static func draw(kind: String, on: CanvasItem, from: Vector2, to: Vector2, k: float, a := 1.0, design := 0) -> void:
	if k <= 0.0 or k >= 1.0:
		return
	var d: Dictionary = KvLiving.KINDS[kind].designs[design]
	var light := Color(str(d.light_c))
	var storm := Color(str(d.storm_c))
	var u := clampf(from.distance_to(to) * 0.085, 7.0, 42.0)
	var cloud := from + Vector2(0, -u * 1.7)
	var there := smoothstep(0.0, 0.16, k) * smoothstep(1.0, 0.74, k) * a
	if k < RAINS + 0.12:                                                 # rain, slanting a little
		for i in 9:
			var x := (fposmod(i * 0.618, 1.0) - 0.5) * u * 1.7
			var y := fposmod(k * 7.0 + i * 0.37, 1.0)
			var p := cloud + Vector2(x - y * u * 0.12, u * (0.3 + y * 1.6))
			on.draw_line(p, p + Vector2(-u * 0.05, u * 0.34), Color(light, 0.85 * there * (1.0 - y * 0.5)), maxf(u * 0.055, 1.0), true)
	for coat in 3:                                                       # one cloud: all its dark first, then its body, then the light on top
		for h: Array in HEAPS:
			var r: float = h[2] * u * (0.55 + 0.45 * there)
			var p := cloud + Vector2(h[0], h[1] + 0.03 * sin(k * 9.0 + h[0] * 5.0)) * u
			if coat == 0:
				on.draw_circle(p + Vector2(0, u * 0.09), r * 1.06, Color(storm.darkened(0.70), there), true, -1.0, true)
			elif coat == 1:
				on.draw_circle(p, r, Color(storm.darkened(0.30), there), true, -1.0, true)
			else:
				on.draw_circle(p - Vector2(-r * 0.10, r * 0.26), r * 0.66, Color(storm.lerp(light, 0.55), 0.55 * there), true, -1.0, true)
	if k > RAINS:                                                        # the bolt: it grows, flares, is gone
		var far := smoothstep(RAINS, 0.78, k)
		var fade := smoothstep(1.0, 0.86, k) * a
		var pts := PackedVector2Array([cloud + Vector2(0, u * 0.2)])
		var aside := (to - cloud).orthogonal().normalized()
		var cut := floorf(k * 22.0)
		for i in range(1, 12):
			var t := i / 11.0
			var z := (fposmod(sin((i + cut * 5.0) * 12.9898) * 43758.5453, 1.0) - 0.5) * u * 0.9 * sin(PI * t)
			if t > far:
				break
			pts.append(cloud.lerp(to, t) + aside * z)
		if pts.size() > 1:
			on.draw_polyline(pts, Color(light, 0.22 * fade), maxf(u * 0.42, 4.0), true)
			on.draw_polyline(pts, Color(light, 0.75 * fade), maxf(u * 0.16, 2.0), true)
			on.draw_polyline(pts, Color(1, 1, 1, fade), maxf(u * 0.07, 1.2), true)
			on.draw_circle(pts[-1], u * 0.22, Color(1, 1, 1, 0.9 * fade), true, -1.0, true)
			on.draw_circle(pts[-1], u * 0.55, Color(light, 0.25 * fade), true, -1.0, true)
