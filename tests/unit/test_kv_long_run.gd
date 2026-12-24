extends "res://tests/test_case.gd"
## K-24: the sums of the 40 minutes, and a bot that really gets round.

const Long := preload("res://game/kv/lab/long_run.gd")


func _log(change: Callable) -> Array:
	var out := []
	for i in 481:
		var h := {"t": i * 5.0, "frame": 33.4, "battery": 36.0 + i / 240.0, "own_mb": 900.0 + (60.0 if i > 20 else 0.0), "charge": 80 - i / 48}
		change.call(h)
		out.append(h)
	return out


func test_a_good_phone_fits() -> void:
	var r := Long.judge(_log(func(_h: Dictionary) -> void: pass), "weak")
	assert_eq(r.map(func(q: Array) -> String: return q[3]), ["fits", "fits", "fits", "fits"])
	assert_near(r[2][1], 0.0, 0.01, "what it loads in the first minutes is no growth")
	assert_eq(r[3][1], 10.0)


func test_faults_are_named() -> void:
	var r := Long.judge(_log(func(h: Dictionary) -> void:
		h.own_mb += h.t / 60.0 * 5.0
		h.frame = 33.4 if h.t < 1500.0 else 45.0
		h.battery = 43.0 if h.t > 2000.0 else 38.0
		h.charge = -1), "weak")
	assert_eq(r.map(func(q: Array) -> String: return q[3]), ["too heavy", "too heavy", "too heavy", "not told"])
	assert_near(r[2][1], 125.0, 1.0)
	assert_eq(Long.table(_log(func(_h: Dictionary) -> void: pass)).count("\n"), 482)


func test_memory_is_compared_when_every_place_was_seen() -> void:
	var grown := func(change: Callable) -> Array: return Long.judge(_log(change), "weak")[2]
	assert_eq(grown.call(func(h: Dictionary) -> void: h.own_mb += 300.0 if h.t > 560.0 else 0.0)[3], "fits", "steps while it loads")
	assert_eq(grown.call(func(h: Dictionary) -> void: h.own_mb += 50.0 if h.t > 1200.0 else 0.0)[3], "tight", "a jump later on")
	assert_eq(grown.call(func(h: Dictionary) -> void: h.own_mb += h.t / 60.0 * 1.7)[3], "tight", "a slow leak")
	var short := _log(func(_h: Dictionary) -> void: pass).filter(func(h: Dictionary) -> bool: return h.t < 1000.0)
	assert_eq(Long.judge(short, "weak")[2][3], "not told")


func test_the_bot_gets_round() -> void:
	await get_tree().process_frame
	var l: Node = Long.new()
	l.out_dir = "user://test_kv_long"
	get_tree().root.add_child(l)
	var was: Array = l._way.duplicate()
	assert_eq(was.size(), Long.ways(l.night.lane.plan, 0).size())
	for i in 30 * 40:
		await get_tree().physics_frame
	assert_true(l._i >= 1 or l._loop > 0, "it went on")
	assert_eq(l._stuck.size(), 0)
	assert_true(l.log_.size() >= 1)
	assert_true(l.log_[0].own_mb > 0.0)
	l.free()
