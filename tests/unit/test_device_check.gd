extends "res://tests/test_case.gd"
## D-1174: the Device check screen (HUB-001 AC2, GFX-003, DATE-006 AC4 on a real phone).


func test_summary_of_frame_times() -> void:
	var frames := []
	for i in 99:
		frames.append(1000.0 / 60.0)
	frames.append(100.0)   # one hitch
	var s := DeviceCheck.summarise(frames)
	assert_eq(s.frames, 100)
	assert_near(float(s.low1_fps), 10.0, 0.01, "the slowest 1% is the hitch")
	assert_near(float(s.worst_ms), 100.0, 0.01)
	assert_between(float(s.avg_fps), 50.0, 60.0)
	assert_eq(DeviceCheck.summarise([]).frames, 0)


func test_pass_rules() -> void:
	assert_true(DeviceCheck.passes({"avg_fps": 59.5, "low1_fps": 45.0}, 60))
	assert_false(DeviceCheck.passes({"avg_fps": 52.0, "low1_fps": 45.0}, 60), "average too low")
	assert_false(DeviceCheck.passes({"avg_fps": 60.0, "low1_fps": 30.0}, 60), "steady drops")
	assert_true(DeviceCheck.passes({"avg_fps": 29.0, "low1_fps": 22.0}, 30))


func test_report_text() -> void:
	var r := {"lobby_ms": 3200, "night_market": {"avg_fps": 58.7, "low1_fps": 44.0, "worst_ms": 31.0, "draw_calls": 210}}
	var t := DeviceCheck.make_report(r, {"model": "Phone X", "gpu": "GPU Y", "ram_gb": "8.0", "tier": "medium",
		"target": 60, "build": "v1", "memory_mb": 512})
	assert_true(t.contains("Phone X · GPU Y"))
	assert_true(t.contains("Lobby load: 3.2 s (budget 5 s) PASS"))
	assert_true(t.contains("night_market: avg 59 fps, 1% low 44 fps, worst frame 31 ms, 210 draw calls PASS"))
	assert_true(t.contains("Memory: 512 MB"))
	assert_true(DeviceCheck.make_report({"lobby_ms": 6000}, {}).contains("FAIL"))


func test_runs_all_places_and_offers_the_report() -> void:
	var d: DeviceCheck = preload("res://game/scenes/device_check/device_check.tscn").instantiate()
	d.leave_to = ""
	d.time_lobby = false
	d.measure_s = 0.2
	d.warmup_s = 0.05
	add_child(d)
	var waited := 0
	while not d.done and waited < 300:
		await get_tree().process_frame
		waited += 1
	assert_true(d.done)
	for p in DeviceCheck.PLACES:
		assert_true(d.results.has(p), p)
		assert_true(int(d.results[p].frames) > 0)
	assert_true(d.report.begins_with("AFTERHOURS device check"))
	assert_true((d.find_child("Copy", true, false) as Button).visible)
	d.free()
