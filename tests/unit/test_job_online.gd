extends "res://tests/test_case.gd"
## DR-016 online (D-1052): the pooled job match keeps one body list for the whole match, the job state travels by
## seat, the phone's mirror reads it, and the report has no placements (no MMR).


func _pooled(humans := {0: "Ana"}) -> JobMatch:
	var g := JobMatch.new()
	g.with_environment = false
	g.pooled = true
	g.approach = "loud"
	g.human_seats = humans
	add_child(g)
	g.setup(5)
	return g


func test_pooled_match_has_a_fixed_body_list_and_wakes_parked_bots() -> void:
	var g := _pooled()
	var total := JobConfig.CREW_SIZE + 6 + JobConfig.POLICE_MAX + JobConfig.RIVALS
	assert_eq(g.bodies.size(), total, "every body is made at the start")
	var awake := g.bodies.filter(func(b: PlayerBody) -> bool: return b.get_meta("job_kind", "crew") == "guard" and not b.extracted)
	assert_eq(awake.size(), int(JobConfig.APPROACHES.loud.guards), "only the approach's guards are in play")
	var before := g.bodies.size()
	var cop: PlayerBody = g._spawn_bot("police", Vector3(10, 0, 60))
	assert_true(cop != null and not cop.extracted and cop.is_alive(), "a parked officer comes into play")
	assert_eq(g.bodies.size(), before, "no new body")
	assert_true(g.brain_of[cop].is_physics_processing(), "its brain wakes too")
	for i in JobConfig.RIVALS:
		g._spawn_bot("rival", Vector3.ZERO)
	assert_true(g._spawn_bot("rival", Vector3.ZERO) == null, "an empty pool sends nobody")
	assert_eq(g.teams().size(), total)
	assert_eq(g.teams()[0], JobConfig.CREW_TEAM)
	g.queue_free()


func test_job_state_is_by_seat_and_the_phone_mirror_reads_it() -> void:
	var g := _pooled({0: "Ana", 1: "Ben"})
	var r: JobRules = g.rules
	r.carried[g.bodies[1]] = 2
	r.dropped.append({"pos": Vector3(1, 0, 2), "count": 1})
	r.secured = 1
	g.map.open_door("front")
	var ev := ServerMatch.job_state(g)
	assert_eq(ev.carried, {1: 2}, "seats, never nodes")
	assert_true(ev.doors.has("front") and not ev.doors.has("vault"))
	var c := JobClientMatch.new()
	c.with_environment = false
	add_child(c)
	var join := ev.duplicate()
	join.merge({"type": "join", "seat": 1, "names": g.bodies.map(func(b): return b.display_name), "teams": g.teams(),
		"kinds": g.bodies.map(func(b): return str(b.get_meta("job_kind", "crew"))), "approach": "loud", "tick": 0})
	c._on_join(join)
	assert_true(c.joined_ok and c.mode == "job")
	assert_eq(c.bodies.size(), g.bodies.size())
	assert_eq(c.crew_bodies.size(), JobConfig.CREW_SIZE)
	assert_true(c.glass.is_open("front") and not c.glass.is_open("vault"), "the opened door is open on the phone too")
	assert_eq(int(c.job.carried.get(c.me, 0)), 2)
	assert_true(is_equal_approx(c.me.carry_slow, JobConfig.BAG_SLOW * 2), "the phone predicts with the same bag slow")
	assert_eq(c.job.secured, 1)
	assert_eq(c.job.dropped.size(), 1)
	c.apply_job_state({"stage": 99, "carried": {"7": 5, "999": 1}, "dropped": [["x", 1]]})
	assert_eq(c.job.stage_index, c.job.stages.size(), "stage clamped")
	assert_eq(int(c.job.carried.get(c.bodies[7], 0)), JobConfig.MAX_CARRY, "carry clamped")
	assert_eq(c.job.dropped.size(), 0, "bad entries dropped")
	assert_true(_status_line(c.job, c.me) != "", "the HUD line works on the mirror")
	c.queue_free()
	g.queue_free()


func _status_line(r: JobRules, me: PlayerBody) -> String:
	return load("res://game/modes/job/job_scene.gd").status_line(r, me)


func test_a_job_report_has_no_placements() -> void:
	var rep := MatchReport.new()
	rep.mode = "job"
	var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	add_child(b)
	rep.setup([b], {b: "tick.et"})
	var out := rep.build({}, "job-1-x", "tok", {}, {})
	assert_eq(out.mode, "job")
	assert_true(not (out.players[0] as Dictionary).has("placement"), "no placement → no MMR on Nakama")
	b.queue_free()


func test_a_parked_puppet_comes_back_when_the_server_wakes_it() -> void:
	var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	b.authority = false
	b.puppet = true
	add_child(b)
	b.set_net_state(PlayerBody.Stance.STAND, Vitals.Life.ALIVE, true)
	assert_true(b.extracted)
	b.set_net_state(PlayerBody.Stance.STAND, Vitals.Life.ALIVE, false)
	assert_true(not b.extracted and b.visible, "back in play")
	b.queue_free()


func test_boot_offers_the_online_job_and_plans_can_target_it() -> void:
	var boot_src := FileAccess.get_file_as_string("res://game/scenes/boot/boot.gd")
	assert_true(boot_src.contains('["job", "The Glass Towers Job · Online"'))
	assert_true(RoleCallCard.TARGET_NAMES.has("job"))
