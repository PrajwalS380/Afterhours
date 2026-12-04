extends "res://tests/test_case.gd"
## The Last Run (DR-051 AC5–AC8, D-1086): caches need a key and 10 s of holding, the city server's answer decides,
## the courier van loops then runs for the exit and can be stopped, escorts come out, police follow the phase table,
## and the siren ends it.

const PlayerScene := preload("res://game/actors/player.tscn")
const DT := 1.0 / 30.0


func _setup(key: bool, seconds := 255.0) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var p: PlayerBody = PlayerScene.instantiate()
	root.add_child(p)
	var van := CourierVan.new()
	van.with_lights = false
	van.route = LastRunConfig.VAN_LOOP
	root.add_child(van)
	van.set_physics_process(false)
	van.global_position = LastRunConfig.VAN_LOOP[0]
	var r := LastRunRules.new()
	root.add_child(r)
	r.set_physics_process(false)   # the test steps it (after add_child: ready would switch it back on)
	var said: Array[String] = []
	r.announced.connect(func(t: String, _k: String) -> void: said.append(t))
	r.start(p, [{"id": "c1", "spot": "cold_store", "pay": 1500}, {"id": "c2", "spot": "rail_bridge", "pay": 900}], key, seconds, van)
	p.global_position = LastRunConfig.SPOTS.cold_store
	return {"root": root, "rules": r, "player": p, "van": van, "said": said}


func _step(r: LastRunRules, seconds: float) -> void:
	for i in int(seconds / DT):
		r._physics_process(DT)


func test_config_police_and_spots() -> void:
	assert_eq(LastRunConfig.police_count(1.2), 2, "AC8: 2 × the Last Run's police multiplier")
	assert_eq(LastRunConfig.police_count(2.0), 4)
	assert_eq(LastRunConfig.police_count(0.2), 1)
	var a := LastRunConfig.practice_caches(5)
	assert_eq(a, LastRunConfig.practice_caches(5), "the same caches for a seed")
	assert_between(a.size(), 6, 10)
	var used := []
	for c in a:
		var pos := LastRunConfig.spot_pos(c.spot, used)
		assert_false(used.has(pos), "one cache per spot")
		used.append(pos)
	assert_eq(LastRunConfig.spot_pos("pier4_yard", []), LastRunConfig.SPOTS.pier4_yard)
	assert_true(LastRunConfig.SPOTS.values().has(LastRunConfig.spot_pos("someone_elses_spot", [])), "unknown spots get a real spot")
	assert_near(LastRunConfig.RUN_S, 17.0 * 15.0, 0.01, "17 city minutes")


func test_a_cache_opens_after_holding_10_seconds_with_a_key() -> void:
	var s := _setup(true)
	var r: LastRunRules = s.rules
	var p: PlayerBody = s.player
	p.interact_held = true
	_step(r, 9.0)
	assert_eq(r.cache_by_id("c1").state, "closed", "not before 10 s")
	assert_true(LastRunScene().objective_line(r).begins_with("Opening the cache…"))
	p.interact_held = false
	_step(r, 0.1)
	assert_eq(r.hold, 0.0, "letting go starts over")
	p.interact_held = true
	_step(r, 10.1)
	assert_eq(r.cache_by_id("c1").state, "opened", "practice: opens")
	assert_false(r.have_key, "the key is used up")
	assert_eq(r.caches_left(), 1)
	s.root.queue_free()


func test_without_a_key_nothing_opens() -> void:
	var s := _setup(false)
	var r: LastRunRules = s.rules
	(s.player as PlayerBody).interact_held = true
	_step(r, 12.0)
	assert_eq(r.cache_by_id("c1").state, "closed")
	assert_true((s.said as Array).has("You need tonight's cache key. Contracts give one."))
	s.root.queue_free()


func test_the_city_server_decides() -> void:
	var s := _setup(true)
	var r: LastRunRules = s.rules
	var asked := []
	r.claim = func(id: String) -> void: asked.append(id)
	(s.player as PlayerBody).interact_held = true
	_step(r, 10.1)
	assert_eq(asked, ["c1"])
	assert_eq(r.cache_by_id("c1").state, "claiming", "waits for the answer")
	r.claim_result("c1", false, 0, "Your crew has opened 2 caches tonight.")
	assert_eq(r.cache_by_id("c1").state, "taken")
	assert_true(r.have_key, "a refused claim keeps the key")
	assert_true((s.said as Array).has("Your crew has opened 2 caches tonight."))
	r.claim_result("c2", true, 1350, "")
	assert_eq(r.paid, 1350)
	assert_true((s.said as Array).has("Cache open: +1350"))
	s.root.queue_free()


func test_the_van_loops_then_runs_for_the_exit() -> void:
	var s := _setup(true)
	var van: CourierVan = s.van
	van.depart()
	var slowest_corner := INF
	var fastest := 0.0
	for i in 30 * 400:
		van.drive(DT)
		fastest = maxf(fastest, van.speed)
		if van.state == "escaped":
			break
		var near_corner := false
		for c in LastRunConfig.VAN_LOOP:
			if van.global_position.distance_to(c) < 1.0:
				near_corner = true
		if near_corner:
			slowest_corner = minf(slowest_corner, van.speed)
	assert_eq(van.state, "escaped", "after its laps it leaves through the exit")
	assert_near(fastest, LastRunConfig.VAN_SPEED, 0.01)
	assert_true(slowest_corner <= LastRunConfig.VAN_CORNER_SPEED + 0.01, "slows for the corners")
	s.root.queue_free()


func test_stopping_the_van_brings_out_the_escorts() -> void:
	var s := _setup(true)
	var r: LastRunRules = s.rules
	var van: CourierVan = s.van
	var out := []
	r.spawn_escorts = func(at: Vector3) -> void: out.append(at)
	van.depart()
	assert_false(van.take_hit(500.0, "head", null), "the engine takes 1.5×: 750 of 900")
	assert_near(van.health, 150.0, 0.01)
	assert_true(van.take_hit(150.0, "torso", null), "stopped")
	assert_eq(van.state, "stopped")
	assert_true(r.courier_stopped)
	assert_eq(out.size(), 1, "escorts jump out")
	assert_false(van.take_hit(100.0, "torso", null), "already stopped")
	var speed_before := van.speed
	van.drive(DT)
	assert_eq(speed_before, 0.0)
	s.root.queue_free()


func test_the_siren_ends_it() -> void:
	var s := _setup(true, 3.0)
	var r: LastRunRules = s.rules
	var got := []
	r.match_ended.connect(func(x: Dictionary) -> void: got.append(x))
	_step(r, 3.1)
	var res: Dictionary = got[0]
	assert_false(r.running)
	assert_eq(res.reason, "siren")
	assert_true(res.ok)
	var lines: Array[String] = LastRunScene().result_lines(res, true)
	assert_eq(lines[0], "The siren went. You made it through the Last Run.")
	assert_eq(lines[3], "Practice run: nothing is paid. The real Last Run pays at 3:00 on the city server.")
	s.root.queue_free()


func test_hud_lines() -> void:
	var s := _setup(true)
	var r: LastRunRules = s.rules
	r.time = 100.0
	assert_eq(LastRunScene().status_line(r), "Siren in 2:35 · Caches 2 left · Key: yes · Van: loading")
	assert_eq(LastRunScene().objective_line(r), "Find a cache and hold use for 10 seconds")
	r.have_key = false
	(s.van as CourierVan).depart()
	assert_eq(LastRunScene().objective_line(r), "Stop the courier van")
	s.root.queue_free()


func LastRunScene() -> GDScript:
	return load("res://game/modes/last_run/last_run_scene.gd")


func test_numbers_match_the_city_server() -> void:
	var ts := FileAccess.get_file_as_string("res://server/src/world/lastrun.ts")
	assert_true(ts.contains("const LR_COURIER_PAY = %d;" % LastRunConfig.VAN_CASH), "the courier's pay is the same on both sides")
	assert_true(ts.contains("const LR_FROM_MIN = 7 * 60;") and ts.contains("const LR_SIREN_MIN = 7 * 60 + 17;"), "3:00 to 3:17")
	assert_true(ts.contains("const LR_CREW_MAX = 2;"), "AC6")
