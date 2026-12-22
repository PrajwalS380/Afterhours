extends "res://tests/test_case.gd"
## DR-016 "Job" match (Stage A cut, D-1050): stages as data, breach two ways, the drill, bags, rivals, results.

const PlayerScene := preload("res://game/actors/player.tscn")

var _spawned: Array[PlayerBody] = []


func _body(team: int, at: Vector3, parent: Node) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.team = team
	parent.add_child(b)
	b.global_position = at
	return b


func _job(approach := "quiet", rivals := 0) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var map := GlassTowersMap.new()
	root.add_child(map)
	map.build(false, false)
	var crew: Array[PlayerBody] = []
	for i in 2:
		var b := _body(JobConfig.CREW_TEAM, map.zones.start + Vector3(i * 2, 0, 0), root)
		b.display_name = "Crew %d" % i
		crew.append(b)
	var rules := JobRules.new()
	rules.rivals_queued = rivals
	_spawned = []
	rules.spawn_bot = func(kind: String, pos: Vector3) -> PlayerBody:
		var t := JobConfig.RIVAL_TEAM if kind == "rival" else JobConfig.HOSTILE_TEAM
		var g := _body(t, pos + Vector3(0, 0, 200), root)        # far away unless a test moves them
		g.set_meta("job_kind", kind)
		_spawned.append(g)
		return g
	root.add_child(rules)
	rules.set_physics_process(false)
	rules.start(crew, map, approach)
	return {"root": root, "map": map, "crew": crew, "rules": rules}


func _run(r: JobRules, seconds: float) -> void:
	for i in int(seconds * 10.0):
		r.step(0.1)


func _at(b: PlayerBody, p: Vector3, hold := false) -> void:
	b.global_position = p
	b.interact_held = hold


func test_stages_are_data_and_run_in_order() -> void:
	assert_eq(JobConfig.STAGES.map(func(s: Dictionary) -> String: return s.id), ["approach", "breach", "vault", "escape"])
	var j := _job()
	var r: JobRules = j.rules
	assert_eq(r.stage_id(), "approach")
	_at(j.crew[0], j.map.zones.entry)
	r.step(0.1)
	assert_eq(r.stage_id(), "breach", "reaching the front door ends the approach")
	j.root.free()


func test_approach_sets_guards_alarm_and_police_timer() -> void:
	var quiet := _job("quiet")
	assert_eq(_spawned.size(), 4)
	assert_eq(quiet.rules.alarm, "silent")
	assert_eq(quiet.rules.police_due, INF, "quiet: no police until the alarm")
	quiet.root.free()
	var loud := _job("loud")
	assert_eq(_spawned.size(), 6, "loud: more guards (AC2)")
	assert_eq(loud.rules.alarm, "loud")
	assert_eq(loud.rules.police_due, 30.0, "loud: police come sooner")
	loud.root.free()


func test_hack_is_interrupted_by_damage_and_resumes() -> void:
	var j := _job()
	var r: JobRules = j.rules
	var hacker: PlayerBody = j.crew[0]
	_at(hacker, j.map.zones.entry)
	r.step(0.1)
	_at(hacker, j.map.zones.panel, true)
	_run(r, 5.0)
	var got: float = r.hack.progress
	assert_true(got > 4.5 and got < 5.5, "hacking (%s)" % got)
	hacker.damaged.emit(10.0, null)
	_run(r, 1.0)
	assert_true(absf(r.hack.progress - got) < 0.15, "a hit pauses the hack (AC3)")
	_run(r, 12.0)
	assert_true(j.map.is_open("front"), "and it resumes where it was")
	assert_eq(r.stage_id(), "vault")
	assert_eq(r.alarm, "silent", "a hack is quiet")
	assert_true(r.stats[hacker].puzzle_s > 13.0, "puzzle time per role (AC9)")
	j.root.free()


func test_breach_charge_works_too_and_is_loud() -> void:
	var j := _job()
	var r: JobRules = j.rules
	_at(j.crew[0], j.map.zones.entry)
	r.step(0.1)
	_at(j.crew[0], j.map.zones.door, true)
	_run(r, JobConfig.CHARGE_PLANT_S + JobConfig.CHARGE_FUSE_S + 0.5)
	assert_true(j.map.is_open("front"))
	assert_eq(r.alarm, "loud")
	assert_true(r.police_due < INF, "a blown door brings the police")
	j.root.free()


func _to_vault(j: Dictionary) -> JobRules:
	var r: JobRules = j.rules
	_at(j.crew[0], j.map.zones.entry)
	r.step(0.1)
	_at(j.crew[0], j.map.zones.panel, true)
	_run(r, JobConfig.PUZZLE_S + 0.5)
	return r


func test_drill_is_stopped_by_guards_and_restarted() -> void:
	var j := _job()
	var r := _to_vault(j)
	_at(j.crew[0], j.map.zones.drill, true)
	_run(r, 10.0)
	assert_true(r.drill.running and r.drill.progress > 9.0)
	assert_eq(r.alarm, "tripped", "the drill sets off the alarm")
	_at(j.crew[0], j.map.zones.start)                  # the crew leaves the drill...
	_at(_spawned[0], j.map.zones.drill)                # ...and a guard walks up to it
	r.step(0.1)
	assert_false(r.drill.running, "guards stop the drill (AC4)")
	assert_eq(r.drill.jams, 1)
	_spawned[0].global_position = Vector3(0, 0, 300)
	_at(j.crew[0], j.map.zones.drill, true)
	_run(r, JobConfig.DRILL_S)
	assert_true(j.map.is_open("vault"))
	assert_eq(r.stage_id(), "escape")
	j.root.free()


func test_bags_slow_the_carrier_and_only_authority_bodies_take_them() -> void:
	var j := _job()
	var r := _to_vault(j)
	r.drill.progress = JobConfig.DRILL_S
	_at(j.crew[0], j.map.zones.drill, true)
	r.step(0.1)
	var carrier: PlayerBody = j.crew[0]
	var other: PlayerBody = j.crew[1]
	other.authority = false                            # a predicted/puppet copy never picks anything up (AC6)
	_at(other, j.map.zones.bags, true)
	_at(carrier, j.map.zones.bags, true)
	_run(r, JobConfig.BAG_TAKE_S * 2 + 0.3)
	assert_eq(int(r.carried.get(carrier, 0)), 2)
	assert_eq(int(r.carried.get(other, 0)), 0)
	assert_eq(carrier.carry_slow, JobConfig.BAG_SLOW * 2, "−10% per bag (AC5)")
	_run(r, 3.0)
	assert_eq(int(r.carried.get(carrier, 0)), JobConfig.MAX_CARRY, "at most two bags each")
	j.root.free()


func test_carry_slow_is_applied_inside_apply_command() -> void:
	var root := Node3D.new()
	add_child(root)
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(200, 1, 200)
	floor.add_child(shape)
	root.add_child(floor)
	floor.position.y = -0.5
	var speeds := []
	for slow in [0.0, 0.2]:
		var b := _body(0, Vector3(0, 0.1, 0), root)
		b.carry_slow = slow
		for i in 40:
			var cmd := InputCommand.new()
			cmd.tick = i + 1
			cmd.move = Vector2(0, 1)
			b.apply_command(cmd, 1.0 / 30.0)
			await get_tree().physics_frame
		speeds.append(Vector2(b.velocity.x, b.velocity.z).length())
		b.free()
	assert_true(absf(speeds[1] / speeds[0] - 0.8) < 0.03, "two bags walk at 80%% (%s)" % [speeds])
	root.free()


func test_rivals_get_a_warning_then_take_dropped_bags() -> void:
	var j := _job("quiet", 1)
	var r := _to_vault(j)
	r.drill.progress = JobConfig.DRILL_S
	_at(j.crew[0], j.map.zones.drill, true)
	r.step(0.1)
	var escape_at := r.time
	var carrier: PlayerBody = j.crew[0]
	_at(carrier, j.map.zones.bags, true)
	_run(r, JobConfig.BAG_TAKE_S + 0.2)
	var warned := []
	r.announced.connect(func(t: String, k: String) -> void:
		if k == "rivals":
			warned.append(t))
	_run(r, escape_at + JobConfig.RIVAL_WARN_S - 1.0 - r.time)
	assert_eq(r.rivals.size(), 0, "nobody arrives during the 10 s warning (AC7)")
	_run(r, 1.5)
	assert_eq(r.rivals.size(), JobConfig.RIVALS, "then they arrive")
	assert_true(warned.size() >= 1)
	# A rival downs the carrier: the bag drops; the rival takes it and gets out.
	carrier.interact_held = false
	r._drop_bags(carrier)
	assert_eq(r.dropped.size(), 1)
	var rival: PlayerBody = r.rivals[0]
	_at(rival, r.dropped[0].pos)
	_run(r, JobConfig.BAG_TAKE_S + 0.2)
	assert_eq(int(r.carried.get(rival, 0)), 1)
	_at(rival, j.map.zones.rivals)
	r.step(0.1)
	assert_eq(r.hijacked, 1)
	j.root.free()


func test_escape_results_pay_humans_only_and_log_roles() -> void:
	var j := _job()
	var r := _to_vault(j)
	j.crew[1].is_bot = true
	r.drill.progress = JobConfig.DRILL_S
	_at(j.crew[0], j.map.zones.drill, true)
	r.step(0.1)
	_at(j.crew[0], j.map.zones.bags, true)
	_run(r, JobConfig.BAG_TAKE_S + 0.2)
	var got := {}
	r.match_ended.connect(func(res: Dictionary) -> void: got.merge(res))
	_at(j.crew[0], j.map.zones.escape_boat)
	r.step(0.1)
	r.bags_in_vault = 0
	r.step(0.1)
	assert_true(got.success)
	assert_eq(got.bags_secured, 1)
	assert_eq(got.dirty_cash, JobConfig.BAG_VALUE, "dirty in-game cash for the crew bank (AC10)")
	assert_eq(got.players[0].share, JobConfig.BAG_VALUE)
	assert_eq(got.players[1].share, 0, "bot slots earn no share (AC11)")
	assert_true(got.players[0].getaway_s >= 0.0 and got.players[0].has("vault_defence") and got.players[0].has("revives"))
	j.root.free()


func test_rain_stops_under_the_bank_roof() -> void:
	var m := GlassTowersMap.new()
	assert_true(m.is_indoors(Vector3(0, 1.7, 0)) and m.is_indoors(Vector3(0, 1.7, -20)), "lobby and vault")
	assert_false(m.is_indoors(Vector3(0, 1.7, 40)) or m.is_indoors(Vector3(0, 1.7, -60)), "street and alley")
	m.free()


func test_watchdog_moves_a_stuck_stage_on() -> void:
	var j := _job()
	var r: JobRules = j.rules
	_at(j.crew[0], j.map.zones.entry)
	r.step(0.1)
	_run(r, JobConfig.STAGES[1].max_s + JobConfig.WATCHDOG_GRACE + 1.0)
	assert_eq(r.stage_id(), "vault")
	assert_true(j.map.is_open("front"))
	assert_eq(r.watchdog_log.size(), 1, "and logs it")
	j.root.free()


func test_scene_starts_with_the_objective_on_screen_and_results_read_well() -> void:
	var scene: Node = load("res://game/modes/job/job.tscn").instantiate()
	add_child(scene)
	for i in 3:
		await get_tree().physics_frame
	var obj: Label = scene.find_child("Objective", true, false)
	await get_tree().process_frame
	assert_true(obj != null and obj.text.begins_with("Approach"), "the first stage is on screen (%s)" % [obj.text if obj else ""])
	assert_eq(scene.game.crew.size(), 4, "you and three crew bots")
	assert_false(scene.game.crew[0].is_bot, "seat 0 is you")
	scene.free()
	var lines: Array[String] = load("res://game/modes/job/job_scene.gd").result_lines({"success": true, "bags_secured": 3,
		"bags_hijacked": 1, "dirty_cash": 75000, "players": [{"name": "You", "role": "scout", "bags": 2, "revives": 1,
		"puzzle_s": 14.0, "vault_defence": 2}]})
	assert_eq(lines[0], "Clean getaway.")
	assert_true(lines[2].contains("75000") and lines[2].contains("in-game money"))


func test_boot_offers_the_job_with_a_quiet_or_loud_approach() -> void:
	Settings.load_from_disk("user://test_job_settings.cfg")
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	var page: Control = lobby.open_job_approach()
	assert_true(page.find_child("Approach_quiet", true, false) != null and page.find_child("Approach_loud", true, false) != null)
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute("user://test_job_settings.cfg")


## D-1579: the plaza's trees leave the doors, the panel and the guards' posts clear, and every parked car is in a bay row.
func test_glass_towers_forecourt_keeps_the_way_in_clear() -> void:
	var map := GlassTowersMap.new()
	add_child(map)
	map.build(false, false)
	for tree in GlassTowersMap.TREES:
		assert_true(absf(tree.x) > GlassTowersMap.DOOR_W, "nothing stands in front of the doors")
		assert_true(tree.z > GlassTowersMap.BANK_FRONT and tree.z < GlassTowersMap.PLAZA_FRONT, "trees stand on the plaza")
		for z in map.zones:
			assert_true(tree.distance_to(map.zones[z]) > 3.0, "the %s zone is clear" % z)
	assert_true(map.get_node_or_null("PlazaTrees") != null and map.get_node_or_null("ForecourtPaint") != null, "trees and paint are drawn")
	map.free()
