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
	if kind == "tin_tiger":
		_tiger(on, from, to, k, a, d)
		return
	if kind == "kite_cutter":
		_kite(on, from, to, k, a, d)
		return
	if kind == "three_seventeen":
		_clock(on, from, to, k, a, d)
		return
	if kind == "atlas_moth":
		_moth(on, from, to, k, a, d)
		return
	if kind == "stepwell":
		_drop(on, from, to, k, a, d)
		return
	if kind == "eelheart":
		_eel(on, from, to, k, a, d)
		return
	if kind == "last_tram":
		_tram(on, from, to, k, a, d)
		return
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


## The Tin Tiger comes along the wire, bites the lantern off, carries the light over between its teeth and spits it into the other one.
static func _tiger(on: CanvasItem, from: Vector2, to: Vector2, k: float, a: float, d: Dictionary) -> void:
	var u := clampf(from.distance_to(to) * 0.085, 7.0, 42.0)
	var side := signf(to.x - from.x) if absf(to.x - from.x) > 0.01 else 1.0
	var skin := Color(str(d.enamel_c))
	var dark := Color(str(d.enamel_low))
	var pale := Color(str(d.pale_c))
	var red := Color(str(d.paint_c))
	var light := Color(str(d.light_c))
	var there := smoothstep(0.0, 0.10, k) * smoothstep(1.0, 0.92, k) * a
	var bites := smoothstep(0.24, 0.32, k)
	var carries := smoothstep(0.36, 0.84, k)
	var spits := smoothstep(0.86, 0.94, k)
	var at := from.lerp(to, carries) + Vector2(-side * u * (1.5 - 0.9 * bites * (1.0 - spits)), -u * 0.15 - absf(sin(carries * PI * 4.0)) * u * 0.35)      # it hops
	var open := (1.0 - bites) * smoothstep(0.04, 0.2, k) + spits
	var f := func(x: float, y: float) -> Vector2: return at + Vector2(x * side, y) * u
	if bites > 0.5 and spits < 1.0:                                      # the light shines out between the teeth
		on.draw_circle(f.call(0.85, 0.25), u * 1.0, Color(light, 0.28 * there), true, -1.0, true)
		on.draw_circle(f.call(0.80, 0.25), u * 0.42, Color(light, 0.95 * there), true, -1.0, true)
	var jaw := 0.55 * open
	on.draw_colored_polygon(PackedVector2Array([f.call(-0.45, 0.30), f.call(0.80, 0.42 + jaw), f.call(0.72, 0.72 + jaw), f.call(-0.10, 0.86 + jaw * 0.5)]), Color(pale, there))
	on.draw_circle(f.call(-0.62, -0.72), u * 0.34, Color(dark, there), true, -1.0, true)                      # ear
	on.draw_circle(f.call(-0.62, -0.70), u * 0.20, Color(pale, there), true, -1.0, true)
	on.draw_circle(f.call(0, 0), u * 0.86, Color(skin, there), true, -1.0, true)
	for i in 4:                                                          # stripes from behind
		var w := PI * (0.80 + 0.20 * i)
		var out := Vector2(cos(w), sin(w))
		on.draw_colored_polygon(PackedVector2Array([f.call(out.x * 0.86 - out.y * 0.12, out.y * 0.86 + out.x * 0.12), f.call(out.x * 0.86 + out.y * 0.12, out.y * 0.86 - out.x * 0.12), f.call(out.x * 0.34, out.y * 0.34)]), Color(dark, there))
	on.draw_circle(f.call(0.62, 0.08), u * 0.40, Color(pale, there), true, -1.0, true)
	on.draw_circle(f.call(0.94, -0.18), u * 0.16, Color(red, there), true, -1.0, true)
	on.draw_circle(f.call(0.30, -0.36), u * 0.24, Color(1, 1, 1, there), true, -1.0, true)
	on.draw_circle(f.call(0.38, -0.36), u * 0.13, Color(dark, there), true, -1.0, true)
	for x: float in [0.46, 0.80]:                                        # teeth
		on.draw_colored_polygon(PackedVector2Array([f.call(x - 0.11, 0.38), f.call(x + 0.11, 0.38), f.call(x, 0.72)]), Color(1, 1, 1, there))
		on.draw_colored_polygon(PackedVector2Array([f.call(x - 0.10, 0.50 + jaw), f.call(x + 0.10, 0.50 + jaw), f.call(x, 0.24 + jaw)]), Color(1, 1, 1, there))
	if spits > 0.0:
		on.draw_circle(to, u * 0.55 * spits, Color(light, 0.35 * a), true, -1.0, true)


## The wire was a kite string: a kite dives in and cuts it, both ends fall, and the lantern sails over on the kite.
static func _kite(on: CanvasItem, from: Vector2, to: Vector2, k: float, a: float, d: Dictionary) -> void:
	var u := clampf(from.distance_to(to) * 0.085, 7.0, 42.0)
	var pink := Color(str(d.enamel_c))
	var lime := Color(str(d.storm_c))
	var blue := Color(str(d.paint_c))
	var light := Color(str(d.light_c))
	var wood := Color(str(d.pale_c))
	var cut := smoothstep(0.24, 0.30, k)
	var sails := smoothstep(0.30, 0.88, k)
	var there := smoothstep(0.0, 0.08, k) * smoothstep(1.0, 0.93, k) * a
	var up := (from - to).orthogonal().normalized()
	if up.y > 0.0:
		up = -up
	var lamp := from.lerp(to, sails) + up * u * 2.2 * sin(PI * sails)
	var kite := lamp + Vector2(0, -u * 2.0) + Vector2(sin(k * 26.0), cos(k * 19.0)) * u * 0.14
	kite = (from + Vector2(0, -u * 5.0)).lerp(kite, smoothstep(0.0, 0.24, k)) + Vector2(0, -u * 3.0 * smoothstep(0.90, 1.0, k))
	if cut < 1.0 or sails < 0.5:                                         # the two loose ends curl away
		for end: Array in [[from, to], [to, from]]:
			var line := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				var p: Vector2 = (end[0] as Vector2).lerp(end[1], t * (0.5 - 0.30 * cut))
				line.append(p + Vector2(0, -u * 0.55) + Vector2(sin(t * 9.0 + k * 20.0) * 0.25, t * t * 3.4) * u * cut)
			on.draw_polyline(line, Color(pink, there * (1.0 - smoothstep(0.42, 0.62, k))), maxf(u * 0.075, 1.0), true)
	if cut > 0.0 and k < 0.40:                                           # the cut: one bright cross
		var flash := smoothstep(0.40, 0.27, k) * a
		for w: float in [0.6, 2.2]:
			var ray := Vector2(cos(w), sin(w)) * u * 0.9 * flash
			on.draw_line(from + Vector2(0, -u * 0.55) - ray, from + Vector2(0, -u * 0.55) + ray, Color(light, flash), maxf(u * 0.10, 1.0), true)
	if cut > 0.0 and k < 0.93:                                           # the light hangs on its string
		on.draw_line(kite, lamp, Color(wood, there), maxf(u * 0.05, 1.0), true)
		on.draw_circle(lamp, u * 0.95, Color(light, 0.26 * there), true, -1.0, true)
		on.draw_circle(lamp, u * 0.40, Color(light, 0.95 * there), true, -1.0, true)
	var lean := 0.35 * signf(to.x - from.x) * (0.4 + 0.6 * sin(PI * sails)) + 0.14 * sin(k * 31.0)
	var f := func(x: float, y: float) -> Vector2: return kite + Vector2(x, y).rotated(lean) * u
	var tail := PackedVector2Array()
	for i in 9:
		tail.append(f.call(0.16 * sin(i * 0.9 - k * 34.0) * i * 0.25, 0.95 + i * 0.16))
	on.draw_polyline(tail, Color(wood, there), maxf(u * 0.05, 1.0), true)
	for i: int in [3, 5, 7]:
		var p := tail[i]
		var c: Color = [lime, pink, blue][i / 2 - 1]
		on.draw_colored_polygon(PackedVector2Array([p, p + Vector2(-0.24, -0.13) * u, p + Vector2(-0.24, 0.13) * u]), Color(c, there))
		on.draw_colored_polygon(PackedVector2Array([p, p + Vector2(0.24, 0.13) * u, p + Vector2(0.24, -0.13) * u]), Color(c, there))
	on.draw_colored_polygon(PackedVector2Array([f.call(0, -1.05), f.call(0.92, -0.10), f.call(0, 0.95), f.call(-0.92, -0.10)]), Color(pink, there))
	on.draw_colored_polygon(PackedVector2Array([f.call(0, -1.05), f.call(0.44, -0.60), f.call(-0.44, -0.60)]), Color(lime, there))
	on.draw_colored_polygon(PackedVector2Array([f.call(0, 0.95), f.call(0.40, 0.49), f.call(-0.40, 0.49)]), Color(blue, there))
	on.draw_circle(f.call(0, -0.08), u * 0.26, Color(light, there), true, -1.0, true)
	on.draw_line(f.call(0, -1.12), f.call(0, 1.0), Color(wood, there), maxf(u * 0.07, 1.0), true)
	on.draw_polyline(PackedVector2Array([f.call(-0.92, -0.10), f.call(-0.5, -0.32), f.call(0, -0.40), f.call(0.5, -0.32), f.call(0.92, -0.10)]), Color(wood, there), maxf(u * 0.07, 1.0), true)


## 3:17: the lantern stops in the middle of its swing. A dial opens round it, its hands run back, and when they stand the light is over there.
static func _clock(on: CanvasItem, from: Vector2, to: Vector2, k: float, a: float, d: Dictionary) -> void:
	var u := clampf(from.distance_to(to) * 0.085, 7.0, 42.0)
	var gold := Color(str(d.metal_c))
	var blue := Color(str(d.enamel_c))
	var red := Color(str(d.paint_c))
	var light := Color(str(d.light_c))
	var stands := smoothstep(0.10, 0.18, k)                              # it swings, and then it doesn't
	var swing := 0.55 * sin(minf(k, 0.16) * 24.0)
	var gone := smoothstep(0.52, 0.60, k)
	for side: Array in [[from, 1.0 - smoothstep(0.55, 0.68, k)], [to, smoothstep(0.50, 0.60, k) * (1.0 - smoothstep(0.90, 1.0, k))]]:
		var open_: float = side[1] * stands * a
		if open_ <= 0.0:
			continue
		var at: Vector2 = side[0]
		var r := u * 1.75 * (0.75 + 0.25 * open_)
		on.draw_circle(at, r, Color(0.02, 0.03, 0.08, 0.55 * open_), true, -1.0, true)
		on.draw_arc(at, r, 0.0, TAU, 48, Color(gold, open_), maxf(u * 0.16, 1.5), true)
		on.draw_arc(at, r * 0.80, 0.0, TAU, 48, Color(gold, 0.5 * open_), maxf(u * 0.04, 1.0), true)
		for i in 12:
			var ray := Vector2.from_angle(TAU * i / 12.0)
			on.draw_line(at + ray * r * 0.82, at + ray * r * 0.94, Color(light, open_), maxf(u * (0.12 if i % 3 == 0 else 0.06), 1.0), true)
		for i in 24:                                                     # its rim has teeth
			var ray := Vector2.from_angle(TAU * i / 24.0)
			on.draw_line(at + ray * r * 1.03, at + ray * r * 1.13, Color(gold, open_), maxf(u * 0.10, 1.0), true)
		var run := (1.0 - smoothstep(0.14, 0.52, k)) * TAU * 1.5 if side[0] == from else 0.0
		for hand: Array in [[0.148 + run / 12.0, 0.50, 0.17], [0.209 + run, 0.76, 0.10]]:
			var way := Vector2.from_angle(hand[0])                          # 3:17
			on.draw_line(at - way * r * 0.14, at + way * r * hand[1], Color(blue.lightened(0.35), open_), maxf(u * hand[2], 1.2), true)
		on.draw_circle(at, u * 0.16, Color(red, open_), true, -1.0, true)
	if gone < 1.0:                                                       # the flame, held
		var at := from + Vector2(swing * u * (1.0 - stands), 0)
		on.draw_circle(at, u * 0.95, Color(light, 0.22 * (1.0 - gone) * a), true, -1.0, true)
		on.draw_circle(at, u * 0.36, Color(light, 0.90 * (1.0 - gone) * a), true, -1.0, true)
	if gone > 0.0:
		on.draw_circle(to, u * 0.95, Color(light, 0.26 * gone * a), true, -1.0, true)
		on.draw_circle(to, u * 0.36, Color(light, 0.95 * gone * a), true, -1.0, true)
	var strokes := smoothstep(0.30, 0.52, k)                             # sixty seconds run over between them
	for i in 30:
		var t := (i + 1) / 31.0
		var on_ := smoothstep(0.0, 0.05, strokes - t) * (1.0 - smoothstep(0.56, 0.80, k)) * a
		if on_ > 0.0:
			var p := from.lerp(to, t)
			var aside := (to - from).orthogonal().normalized() * u * (0.34 if i % 5 == 2 else 0.18)
			on.draw_line(p - aside, p + aside, Color(light, on_), maxf(u * 0.07, 1.0), true)


## Last Tram: the flame gets in, and a small tram takes it along the wire. Its windows are lit by it, its arm sparks, at the other lantern it gets out.
static func _tram(on: CanvasItem, from: Vector2, to: Vector2, k: float, a: float, d: Dictionary) -> void:
	var u := clampf(from.distance_to(to) * 0.085, 7.0, 42.0)
	var cream := Color(str(d.pale_c))
	var red := Color(str(d.enamel_c))
	var gold := Color(str(d.metal_c))
	var light := Color(str(d.light_c))
	var spark := Color(str(d.storm_c))
	var way := (to - from).normalized()
	var up := way.orthogonal()
	if up.y > 0.0:
		up = -up
	var there := smoothstep(0.0, 0.12, k) * smoothstep(1.0, 0.90, k) * a
	var goes := smoothstep(0.20, 0.84, k)
	var on_board := smoothstep(0.12, 0.20, k) * (1.0 - smoothstep(0.84, 0.92, k))
	var at := (from - way * u * 1.2 * (1.0 - smoothstep(0.0, 0.14, k))).lerp(to, goes) - up * u * (0.55 + 0.05 * sin(goes * 40.0))
	var p := func(x: float, y: float) -> Vector2: return at + way * x * u + up * y * u
	var box := func(x0: float, y0: float, x1: float, y1: float, c: Color) -> void:
		on.draw_colored_polygon(PackedVector2Array([p.call(x0, y0), p.call(x1, y0), p.call(x1, y1), p.call(x0, y1)]), c)
	if on_board < 1.0 and k < 0.5:                                       # the flame, still in its lantern
		on.draw_circle(from, u * 0.36, Color(light, 0.9 * (1.0 - on_board) * a), true, -1.0, true)
	if there <= 0.0:
		return
	var beam := PackedVector2Array([p.call(1.42, 0.02), p.call(3.6, 0.55), p.call(3.6, -0.75)])      # its lamp goes ahead
	on.draw_polygon(beam, PackedColorArray([Color(light, 0.55 * there), Color(light, 0.0), Color(light, 0.0)]))
	for x: float in [-0.80, 0.80]:
		on.draw_circle(p.call(x, -0.52), u * 0.26, Color(0.05, 0.05, 0.07, there), true, -1.0, true)
		on.draw_arc(p.call(x, -0.52), u * 0.20, 0.0, TAU, 20, Color(gold, there), maxf(u * 0.06, 1.0), true)
		var w := goes * from.distance_to(to) / (u * 0.26)
		on.draw_line(p.call(x, -0.52) - Vector2.from_angle(w) * u * 0.18, p.call(x, -0.52) + Vector2.from_angle(w) * u * 0.18, Color(gold, there), maxf(u * 0.05, 1.0), true)
	on.draw_colored_polygon(PackedVector2Array([p.call(-1.38, -0.38), p.call(1.30, -0.38), p.call(1.46, -0.20), p.call(1.46, 0.10), p.call(-1.46, 0.10), p.call(-1.46, -0.24)]), Color(red, there))
	on.draw_colored_polygon(PackedVector2Array([p.call(-1.44, 0.10), p.call(1.44, 0.10), p.call(1.34, 0.66), p.call(1.05, 0.86), p.call(0.0, 0.94), p.call(-1.05, 0.86), p.call(-1.34, 0.66)]), Color(cream, there))
	on.draw_line(p.call(-1.48, 0.10), p.call(1.48, 0.10), Color(gold, there), maxf(u * 0.08, 1.0), true)
	for i in 5:                                                          # one window after the other gets light
		var x := -1.10 + 0.46 * i
		var lit := on_board * (0.75 + 0.25 * sin(k * 60.0 + i * 2.0))
		box.call(x, 0.22, x + 0.34, 0.60, Color(Color(0.10, 0.07, 0.06).lerp(light, lit), there))
	on.draw_circle(p.call(1.46, -0.02), u * 0.16, Color(Color(0.2, 0.18, 0.15).lerp(light.lightened(0.5), on_board), there), true, -1.0, true)
	var arm: Vector2 = p.call(-0.85, 1.50)
	on.draw_line(p.call(0.05, 0.92), arm, Color(0.12, 0.12, 0.15, there), maxf(u * 0.08, 1.2), true)
	var cut := floorf(k * 34.0)
	for i in 5:
		var q := fposmod(sin((i + cut * 5.0) * 12.9898) * 43758.5453, 1.0)
		if q > 0.35 and goes > 0.02 and goes < 0.98:
			on.draw_line(arm, arm + (up * (q - 0.45) - way * (0.3 + 0.5 * fposmod(q * 7.0, 1.0))) * u * 0.9, Color(spark.lightened(0.4), 0.95 * there), maxf(u * 0.05, 1.0), true)
	if k > 0.84:
		on.draw_circle(to, u * 0.95, Color(light, 0.26 * (1.0 - on_board) * a), true, -1.0, true)
		on.draw_circle(to, u * 0.36, Color(light, 0.95 * (1.0 - on_board) * a), true, -1.0, true)


## Eelheart: it rises out of the flame, winds round the wire all the way over, the light in its belly, and goes down into the other lantern.
static func _eel(on: CanvasItem, from: Vector2, to: Vector2, k: float, a: float, d: Dictionary) -> void:
	var u := clampf(from.distance_to(to) * 0.085, 7.0, 42.0)
	var blue := Color(str(d.storm_c))
	var light := Color(str(d.light_c))
	var warm := Color(str(d.paint_c)).lightened(0.35)
	var way := (to - from).normalized()
	var up := way.orthogonal()
	if up.y > 0.0:
		up = -up
	var far := from.distance_to(to)
	var long_ := far * 0.62
	var head := lerpf(-0.05 * far, far + long_, smoothstep(0.02, 0.98, k))      # m along its way: out of one, into the other
	var left_ := 1.0 - smoothstep(0.10, 0.30, k)
	if left_ > 0.0:
		on.draw_circle(from, u * 0.36, Color(warm, 0.9 * left_ * a), true, -1.0, true)
	var there := smoothstep(0.70, 0.90, k)
	if there > 0.0:
		on.draw_circle(to, u * 0.95, Color(warm, 0.26 * there * a), true, -1.0, true)
		on.draw_circle(to, u * 0.36, Color(warm, 0.95 * there * a), true, -1.0, true)
	var wire := up * u * 0.62                                             # the wire hangs over the lanterns
	var n := 46
	var pts: Array[Vector2] = []
	var over: Array[bool] = []
	var wide := PackedFloat32Array()
	for i in n + 1:
		var t := float(i) / n                                            # 0 its head
		var s := head - long_ * t
		if s < 0.0 or s > far:
			continue
		var out_ := smoothstep(0.0, 0.14 * far, s) * smoothstep(far, far - 0.14 * far, s)
		var w := s / far * TAU * 4.5 - k * 5.0
		pts.append(from + way * s + wire * out_ + up * sin(w) * u * 0.34 * out_)
		over.append(cos(w) > 0.0)
		wide.append(u * (0.30 * smoothstep(1.0, 0.45, t) * (0.72 + 0.28 * smoothstep(0.0, 0.05, t)) + 0.05))
	for turn in 2:                                                       # what is behind the wire first, then the wire, then the rest of it
		for i in pts.size() - 1:
			if over[i] != (turn == 1):
				continue
			on.draw_line(pts[i], pts[i + 1], Color(0.02, 0.03, 0.06, a), wide[i] * 2.0, true)
			on.draw_circle(pts[i], wide[i], Color(0.02, 0.03, 0.06, a), true, -1.0, true)
			on.draw_line(pts[i] + up * wide[i] * 0.55, pts[i + 1] + up * wide[i + 1] * 0.55, Color(blue.lightened(0.25), 0.85 * a), maxf(u * 0.045, 1.0), true)
			var run := pow(0.5 + 0.5 * sin(i * 0.55 + k * 40.0), 4.0)
			on.draw_line(pts[i], pts[i + 1], Color(blue.lerp(light, run), (0.25 + 0.75 * run) * a), maxf(wide[i] * 0.45, 1.0), true)
		if turn == 0 and pts.size() > 1:
			on.draw_line(from + wire, to + wire, Color(0.10, 0.10, 0.13, 0.8 * a), maxf(u * 0.05, 1.0), true)
	if pts.size() > 6 and head < far:                                    # its head: eye, open jaw
		var p := pts[0]
		var to_ := (pts[0] - pts[2]).normalized()
		var side := to_.orthogonal()
		if side.dot(up) < 0.0:
			side = -side
		for q: float in [0.35, -0.55]:
			on.draw_colored_polygon(PackedVector2Array([p + side * u * 0.26 * signf(q), p + to_ * u * 0.62 + side * u * q * 0.50, p - to_ * u * 0.05]), Color(0.03, 0.05, 0.10, a))
			on.draw_line(p + side * u * 0.26 * signf(q), p + to_ * u * 0.62 + side * u * q * 0.50, Color(blue.lightened(0.3), a), maxf(u * 0.05, 1.0), true)
		on.draw_circle(p + side * u * 0.10, u * 0.10, Color(light, a), true, -1.0, true)
	if pts.size() > 14:                                                  # the flame it carries, seen through its skin
		var b := pts[mini(13, pts.size() - 1)]
		on.draw_circle(b, u * 0.70, Color(warm, 0.28 * a), true, -1.0, true)
		on.draw_circle(b, u * 0.24, Color(warm, 0.95 * a), true, -1.0, true)


## Atlas Moth: it lands on the lantern, takes the light under its wings, flutters over, never straight, and settles where it wants to burn.
static func _moth(on: CanvasItem, from: Vector2, to: Vector2, k: float, a: float, d: Dictionary) -> void:
	var u := clampf(from.distance_to(to) * 0.085, 7.0, 42.0)
	var rust := Color(str(d.enamel_c))
	var dark := Color(str(d.enamel_low))
	var pale := Color(str(d.pale_c))
	var amber := Color(str(d.paint_c))
	var light := Color(str(d.light_c))
	var way := (to - from).normalized()
	var up := way.orthogonal()
	if up.y > 0.0:
		up = -up
	var go := smoothstep(0.16, 0.80, k)
	var lifts := smoothstep(0.10, 0.24, k) * smoothstep(0.92, 0.74, k)
	var at := from.lerp(to, go) + up * u * (0.62 * lifts + (0.42 * sin(k * 29.0) + 0.20 * sin(k * 53.0)) * lifts)
	var there := smoothstep(0.0, 0.10, k) * smoothstep(1.0, 0.90, k) * a
	for i in 12:                                                          # gold falls from its wings all the way
		var born := 0.18 + i * 0.05
		var age := (k - born) / 0.30
		if age <= 0.0 or age >= 1.0:
			continue
		var p := from.lerp(to, smoothstep(0.16, 0.80, born)) + up * u * (0.62 + 0.42 * sin(born * 29.0)) - up * u * age * 1.5 + way * u * 0.3 * sin(i * 2.4 + age * 4.0)
		on.draw_circle(p, u * 0.055 * (1.0 - 0.5 * age), Color(light, (1.0 - age) * 0.9 * a), true, -1.0, true)
	var glow := 1.0 if k < 0.90 else 1.0 + 0.6 * sin((k - 0.90) * 31.0)
	on.draw_circle(at - up * u * 0.10, u * 0.95 * glow, Color(amber, 0.22 * a), true, -1.0, true)
	on.draw_circle(at - up * u * 0.10, u * 0.36, Color(light, 0.95 * a), true, -1.0, true)
	if there <= 0.0:
		return
	var beat := 0.45 + 0.55 * absf(cos(k * 46.0)) if lifts > 0.05 else 0.9 + 0.1 * sin(k * 40.0)
	var lean := 0.30 * sin(k * 21.0)
	var x := Vector2.RIGHT.rotated(lean)
	var y := Vector2.UP.rotated(lean)
	for side: float in [-1.0, 1.0]:
		var w := x * side * beat * u
		var lower := PackedVector2Array()
		var upper := PackedVector2Array()
		for q: Vector2 in [Vector2(0.05, -0.02), Vector2(0.62, -0.10), Vector2(0.74, -0.42), Vector2(0.56, -0.74), Vector2(0.34, -0.80), Vector2(0.12, -0.42)]:
			lower.append(at + w * q.x + y * u * q.y)
		for q: Vector2 in [Vector2(0.04, 0.16), Vector2(0.50, 0.56), Vector2(0.98, 0.72), Vector2(1.18, 0.56), Vector2(1.12, 0.38), Vector2(0.98, 0.34), Vector2(0.92, 0.02), Vector2(0.62, -0.14), Vector2(0.05, -0.06)]:
			upper.append(at + w * q.x + y * u * q.y)
		for wing: PackedVector2Array in [lower, upper]:
			on.draw_colored_polygon(wing, Color(rust, 0.92 * there))
			wing.append(wing[0])
			on.draw_polyline(wing, Color(amber, there), maxf(u * 0.05, 1.0), true)
		on.draw_polyline(PackedVector2Array([at + w * 0.60 + y * u * 0.58, at + w * 0.70 + y * u * 0.30, at + w * 0.62 - y * u * 0.10]), Color(pale, 0.9 * there), maxf(u * 0.06, 1.0), true)
		on.draw_circle(at + w * 0.46 + y * u * 0.26, u * 0.10, Color(light, there), true, -1.0, true)
		on.draw_circle(at + w * 0.42 - y * u * 0.46, u * 0.08, Color(light, there), true, -1.0, true)
		on.draw_line(at + y * u * 0.34, at + y * u * 0.68 + x * side * u * 0.22, Color(pale, there), maxf(u * 0.04, 1.0), true)
	on.draw_line(at + y * u * 0.30, at - y * u * 0.48, Color(dark.lerp(pale, 0.35), there), maxf(u * 0.20, 2.0), true)
	on.draw_circle(at + y * u * 0.32, u * 0.12, Color(pale, there), true, -1.0, true)


## Stepwell: a drop swallows the flame, hangs from the wire, runs along it with the light in its belly, falls into the other lantern, and rings go out.
static func _drop(on: CanvasItem, from: Vector2, to: Vector2, k: float, a: float, d: Dictionary) -> void:
	var u := clampf(from.distance_to(to) * 0.085, 7.0, 42.0)
	var teal := Color(str(d.storm_c))
	var light := Color(str(d.light_c))
	var warm := Color(str(d.paint_c)).lightened(0.30)
	var way := (to - from).normalized()
	var up := way.orthogonal()
	if up.y > 0.0:
		up = -up
	var climbs := smoothstep(0.04, 0.18, k)
	var falls := clampf((k - 0.80) / 0.10, 0.0, 1.0)
	var go := smoothstep(0.16, 0.80, k)
	var hangs := up * u * 0.62 * climbs * (1.0 - falls * falls)
	var at := from.lerp(to, go) + hangs - up * u * 0.18 * climbs * (1.0 - falls)
	if climbs > 0.0 and falls < 1.0:                                     # the wire is wet where it was
		on.draw_line(from + up * u * 0.62, from.lerp(to, go) + up * u * 0.62, Color(light, 0.55 * a * (1.0 - falls)), maxf(u * 0.06, 1.0), true)
	for i in 5:                                                          # small ones that stay behind, and drip
		var born := 0.24 + i * 0.11
		var age := (k - born) / 0.22
		if age > 0.0 and age < 1.0:
			var p := from.lerp(to, smoothstep(0.16, 0.80, born)) + up * u * (0.55 - 2.2 * maxf(age - 0.4, 0.0) * maxf(age - 0.4, 0.0) * 4.0)
			on.draw_circle(p, u * 0.09, Color(light, 0.8 * (1.0 - age) * a), true, -1.0, true)
	if falls < 1.0:
		var fast := sin(clampf((k - 0.16) / 0.64, 0.0, 1.0) * PI) * climbs
		var body := PackedVector2Array()
		for i in 25:                                                     # a drop: round below, pulled long behind while it runs
			var t := TAU * i / 24.0
			var r := u * 0.46 * (1.0 + 0.04 * sin(t * 3.0 + k * 60.0))
			var high := maxf(sin(t), 0.0)
			body.append(at + way * (cos(t) * r * (1.0 - 0.45 * high) - high * fast * u * 0.35) + up * (sin(t) * r + high * high * u * 0.22 * climbs))
		on.draw_colored_polygon(body, Color(teal, 0.55 * a))
		on.draw_circle(at, u * 0.85, Color(warm, 0.20 * a), true, -1.0, true)
		on.draw_circle(at - up * u * 0.04, u * 0.24, Color(warm, 0.95 * a), true, -1.0, true)
		on.draw_polyline(body, Color(light, 0.9 * a), maxf(u * 0.05, 1.0), true)
		on.draw_arc(at, u * 0.32, up.angle() - 0.2, up.angle() + 0.8, 10, Color(1, 1, 1, 0.85 * a), maxf(u * 0.07, 1.0), true)
	else:
		var age := (k - 0.90) / 0.10
		on.draw_circle(to, u * 0.95, Color(warm, 0.26 * a), true, -1.0, true)
		on.draw_circle(to, u * 0.36, Color(warm, 0.95 * a), true, -1.0, true)
		for i in 3:
			var r := u * (0.45 + 0.9 * age - 0.28 * i)
			if r > u * 0.3:
				on.draw_arc(to, r, 0.0, TAU, 40, Color(light, 0.85 * (1.0 - age) * a), maxf(u * 0.06, 1.0), true)
