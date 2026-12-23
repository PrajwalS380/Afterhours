extends Control
## The one picture at the end of the speed test (K-01). Drawn for 1280 × 720 and scaled to the screen.

const COLOURS := {"fits": Color("0aac23"), "tight": Color("fbb315"), "too heavy": Color("dc3c3d")}
const SIGNS := {"fits": "✓", "tight": "!", "too heavy": "✕"}
const INK := Color("f2f2f2")
const SOFT := Color("a8a8a8")
const GRID := Color("303030")
const LINE := Color("5598e7")
const BACK := Color("191919")

var result := {}
var minutes := 10.0                      ## as long as the test


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var s := minf(size.x / 1280.0, size.y / 720.0)
	draw_set_transform((size - Vector2(1280, 720) * s) * 0.5, 0.0, Vector2(s, s))
	_write(Vector2(40, 48), "Speed test" + ("" if result.get("quick", 1.0) == 1.0 else " (short run, not valid)"), 30)
	_write(Vector2(40, 76), "%s  ·  %s  ·  %.1f GB  ·  %s  ·  %s" % [result.phone, result.chip, result.ram_gb, result.screen, result.system], 16, SOFT)
	_bars(Vector2(40, 120))
	_heat(Vector2(690, 120))
	_facts(Vector2(690, 482))


func _stage(id: String) -> Dictionary:
	for s: Dictionary in result.stages:
		if s.id == id:
			return s
	return {}


func _bars(at: Vector2) -> void:
	_write(at, "Time for one picture, in ms", 20)
	_write(at + Vector2(0, 22), "White line: the built world's share", 14, SOFT)
	var rows := ["weak", "middle", "strong", "", "bare", "lamps", "shadow", "rain"]
	var most := 1.0
	for id: String in rows:
		if id != "" and not _stage(id).is_empty():
			most = maxf(most, maxf(KvSpeedPlan.deciding_ms(_stage(id))[0], KvSpeedPlan.CLASSES[_stage(id)["class"]].may_ms))
	var y := at.y + 48
	var frame_only := false
	for id: String in rows:
		if id == "":
			y += 8
			_write(Vector2(at.x, y + 14), "What makes the middle load heavy", 14, SOFT)
			y += 30
			continue
		var s := _stage(id)
		if s.is_empty():
			continue
		var d := KvSpeedPlan.deciding_ms(s)
		frame_only = frame_only or d[1] == "frame"
		var may: float = KvSpeedPlan.CLASSES[s["class"]].may_ms
		var v := KvSpeedPlan.verdict(d[0], may)
		var main: bool = id in ["weak", "middle", "strong"]
		_write(Vector2(at.x, y + 17), str(s.words) if main else _big_first(str(s.words).trim_prefix("Middle: ")), 16)
		var x := at.x + 190
		var w := 270.0
		draw_rect(Rect2(x, y + 2, maxf(w * float(d[0]) / most, 2.0), 20), COLOURS[v] if main else LINE)
		if main:
			draw_line(Vector2(x + w * may / most, y - 3), Vector2(x + w * may / most, y + 27), INK, 2)
		_write(Vector2(x + w + 14, y + 18), "%.1f" % d[0], 18)
		if main:
			_write(Vector2(x + w + 66, y + 18), "%s %s" % [SIGNS[v], v], 16)
			_write(Vector2(at.x, y + 38), "%d draws · %dk triangles · slow pictures %.0f ms · app %d MB" % [s.draws, s.tris_k, s.slow, s.own_mb], 13, SOFT)
			y += 58
		else:
			y += 34
	if frame_only:
		_write(Vector2(at.x, y + 18), "No chip clock: waiting is included.", 13, SOFT)


func _heat(at: Vector2) -> void:
	var log: Array = result.heat
	var frames: Array[Vector2] = []
	var warm: Array[Vector2] = []
	for h: Dictionary in log:
		if h.stage == "heat":
			frames.append(Vector2(h.t, h.frame))
		if h.battery > 0:
			warm.append(Vector2(h.t, h.battery))
	_chart(at, "Battery, °C", warm, 41.0)
	_chart(at + Vector2(0, 180), "Picture time under full load, ms", frames, 1000.0 / KvSpeedPlan.CLASSES[result["class"]].fps)


## One line over the ten minutes, with a dashed line for the limit.
func _chart(at: Vector2, title: String, points: Array[Vector2], limit: float) -> void:
	_write(at, title, 20)
	var box := Rect2(at.x + 40, at.y + 18, 470, 110)
	if points.is_empty():
		_write(box.position + Vector2(0, 40), "This phone doesn't tell.", 16, SOFT)
		return
	var low := limit
	var high := limit
	for p in points:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	low = floorf(low * 0.9)
	high = ceilf(high * 1.05)
	var to := func(p: Vector2) -> Vector2:
		return box.position + Vector2(box.size.x * p.x / (minutes * 60.0), box.size.y * (1.0 - (p.y - low) / (high - low)))
	for v: float in [low, high]:
		var y: float = to.call(Vector2(0, v)).y
		draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), GRID, 1)
		_write(Vector2(at.x, y + 5), "%d" % v, 13, SOFT)
	var ly: float = to.call(Vector2(0, limit)).y
	draw_dashed_line(Vector2(box.position.x, ly), Vector2(box.end.x, ly), SOFT, 1, 6)
	_write(Vector2(box.end.x + 6, ly + 5), "%d" % limit, 13, SOFT)
	for k: float in [0.0, 0.5, 1.0]:
		_write(Vector2(box.position.x + box.size.x * k - 4, box.end.y + 18), "%d min" % roundi(minutes * k), 13, SOFT)
	var line := PackedVector2Array()
	for p in points:
		line.append(to.call(p))
	if line.size() > 1:
		draw_polyline(line, LINE, 2, true)
	draw_circle(line[-1], 4, LINE)
	_write(line[-1] + Vector2(-34, -10), "%.1f" % points[-1].y, 15)


func _facts(at: Vector2) -> void:
	var loads: Array = result.loads
	var y := at.y
	_write(Vector2(at.x, y), "Answers", 20)
	var rows := []
	if loads.is_empty():
		rows.append(["One square of the city", "none finished"])
	else:
		var ms := PackedFloat32Array()
		for l: Dictionary in loads:
			ms.append(l.ms)
		rows.append(["One square of the city (%d MB)" % result.square_mb, "%.1f s, %d loaded" % [KvSpeedPlan.share(ms, 0.5) / 1000.0, loads.size()]])
		rows.append(["Slowest picture while loading", "%.0f ms (without: %.0f ms)" % [_stage("load").get("worst", 0.0), _stage("middle").get("worst", 0.0)]])
	var warm := KvSpeedPlan.warm_after_s(result.heat)
	var tells: bool = result.heat.any(func(h: Dictionary) -> bool: return h.status >= 0 or h.battery > 0)
	rows.append(["First heat warning", "the phone doesn't tell" if not tells else "none in 10 minutes" if warm < 0 else "after %d min %02d s" % [int(warm) / 60, int(warm) % 60]])
	var worst := -1
	for h: Dictionary in result.heat:
		worst = maxi(worst, h.status)
	rows.append(["Highest heat step", "the phone doesn't tell" if worst < 0 else "%d of 6, %s" % [worst, KvSpeedPhone.STEPS[clampi(worst, 0, 6)]]])
	for id: String in KvSpeedProbe.ASK:
		if result.probe.has(id):
			var p: Dictionary = result.probe[id]
			rows.append([KvSpeedProbe.WORDS[id], str(p.count) if p.has("count") else "yes" if p.works else "no"])
	for r: Array in rows:
		y += 25
		_write(Vector2(at.x, y), r[0], 15, SOFT)
		_write(Vector2(at.x + 260, y), r[1], 15)


static func _big_first(w: String) -> String:
	return w.left(1).to_upper() + w.substr(1)


func _write(at: Vector2, words: String, px: int, c := INK) -> void:
	draw_string(get_theme_default_font(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
