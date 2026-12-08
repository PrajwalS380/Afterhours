extends "res://tests/test_case.gd"
## Night contracts (DR-051, D-1084): stages as data, all action, the rules for each kind, authority, time limits,
## the board's numbers matching the server.

const PlayerScene := preload("res://game/actors/player.tscn")


func _rules(kind: String) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var p: PlayerBody = PlayerScene.instantiate()
	root.add_child(p)
	p.global_position = ContractConfig.POINTS.start
	var spawned: Array[PlayerBody] = []
	var r := ContractRules.new()
	r.spawn_bot = func(k: String, pos: Vector3) -> PlayerBody:
		var b: PlayerBody = PlayerScene.instantiate()
		b.team = ContractConfig.PLAYER_TEAM if k in ["hacker", "courier"] else ContractConfig.HOSTILE_TEAM
		root.add_child(b)
		b.global_position = pos
		b.set_meta("contract_kind", k)
		spawned.append(b)
		return b
	root.add_child(r)
	r.set_physics_process(false)   # the test steps it (after add_child: ready would switch it back on)
	r.start(kind, p)
	return {"root": root, "rules": r, "player": p, "spawned": spawned}


func test_every_kind_is_action_and_named() -> void:
	# AC9 (D-94): no waiting objectives; AC10: every stage and kind has translated text.
	var allowed := ["take", "deliver", "reach", "escort", "defend", "photo", "leave", "tail"]
	for kind in ContractConfig.KINDS:
		assert_true(ContractConfig.kind_name(kind) != kind.capitalize(), "named: " + kind)
		var mins := int(ContractConfig.KINDS[kind].minutes)
		assert_true(mins >= 5 and mins <= 15, "5–15 minutes")
		for st in ContractConfig.KINDS[kind].stages:
			assert_true(allowed.has(str(st.objective)), "%s: %s" % [kind, st.objective])
			assert_true(ContractConfig.title(st) != "" and ContractConfig.title(st) != str(st.id), "text for " + str(st.id))


func test_minutes_match_the_server() -> void:
	# AC1/AC2: the board shows the server's minutes; the client's hard stop is the same number +30 %.
	var f := FileAccess.open("res://server/src/world/contracts.ts", FileAccess.READ)
	var src := f.get_as_text()
	for kind in ContractConfig.KINDS:
		var re := RegEx.create_from_string("  %s: \\{ minutes: (\\d+)," % kind)
		var m := re.search(src)
		assert_true(m != null, "server has " + kind)
		assert_eq(int(m.get_string(1)), int(ContractConfig.KINDS[kind].minutes), kind)
		assert_near(ContractConfig.max_seconds(kind), int(m.get_string(1)) * 60.0 * 1.3, 0.01)


func test_delivery_take_carry_drop_and_deliver() -> void:
	var t := _rules("delivery")
	var r: ContractRules = t.rules
	var p: PlayerBody = t.player
	assert_eq(t.spawned.size(), 2, "rivals on the route")
	p.global_position = ContractConfig.POINTS.parcel
	p.interact_held = true
	for i in 30:
		r.step(0.1)
	assert_eq(r.stage_id(), "deliver")
	assert_eq(r.carrying, p)
	assert_true(p.carry_slow > 0.0, "a parcel slows you a little")
	r._drop()
	assert_true(r.carrying == null and r.dropped_at != Vector3.INF)
	r.step(0.1)
	assert_eq(r.carrying, p, "picked back up (standing on it, holding use)")
	p.global_position = ContractConfig.POINTS.boat
	r.step(0.1)
	assert_false(r.running)
	assert_true(r.results.ok)
	assert_eq(p.carry_slow, 0.0)
	t.root.queue_free()


func test_only_authority_bodies_pick_up() -> void:
	# AC4: a predicted or puppet copy never completes a pick-up.
	var t := _rules("recover")
	var r: ContractRules = t.rules
	var p: PlayerBody = t.player
	p.authority = false
	p.global_position = ContractConfig.POINTS.lockup
	p.interact_held = true
	for i in 40:
		r.step(0.1)
	assert_eq(r.stage_id(), "lockup", "not on a non-authority body")
	t.root.queue_free()


func test_recon_photo_needs_aim_and_range() -> void:
	var t := _rules("recon")
	var r: ContractRules = t.rules
	var p: PlayerBody = t.player
	p.global_position = ContractConfig.POINTS.overlook
	r.step(0.1)
	assert_eq(r.stage_id(), "photo")
	var deal: Vector3 = ContractConfig.POINTS.deal
	var to := deal - (p.global_position + Vector3(0, 1.6, 0))
	p.rotation.y = atan2(-to.x, -to.z)
	p.pitch = asin(to.normalized().y)
	p.is_ads = false
	for i in 40:
		r.step(0.1)
	assert_eq(r.stage_id(), "photo", "no photo without aiming down sights")
	p.is_ads = true
	p.rotation.y += 0.5
	for i in 40:
		r.step(0.1)
	assert_eq(r.stage_id(), "photo", "looking the wrong way")
	p.rotation.y -= 0.5
	for i in 35:
		r.step(0.1)
	assert_eq(r.stage_id(), "clear", "3 s on target")
	p.global_position = deal + Vector3(0, 0, 70)
	r.step(0.1)
	assert_true(r.results.ok)
	t.root.queue_free()


func test_stakeout_band_spotted_and_catch() -> void:
	var t := _rules("stakeout")
	var r: ContractRules = t.rules
	var p: PlayerBody = t.player
	r.step(0.1)
	var c: PlayerBody = r.courier
	assert_true(c != null and c.team == ContractConfig.PLAYER_TEAM, "the courier doesn't fight")
	assert_true(r.courier_goal().walk, "walks calmly while not spotted")
	p.global_position = c.global_position + Vector3(0, 0, 50)
	for i in 50:
		r.step(0.1)
	assert_near(r.progress, 0.0, 0.001, "too far: nothing")
	p.global_position = c.global_position + Vector3(0, 0, 15)
	for i in 50:
		r.step(0.1)
	assert_near(r.progress, 5.0, 0.15, "in the band: tailing")
	p.global_position = c.global_position + Vector3(0, 0, 3)
	for i in 20:
		r.step(0.1)
	assert_true(r.spotted, "too close for 1.5 s")
	assert_false(r.courier_goal().walk, "now they run")
	p.global_position = c.global_position + Vector3(1, 0, 0)
	p.interact_held = true
	r.step(0.1)
	assert_true(r.results.ok, "caught")
	t.root.queue_free()


func test_escort_fails_if_the_hacker_dies_and_time_runs_out() -> void:
	var t := _rules("escort")
	var r: ContractRules = t.rules
	r.step(0.1)
	assert_true(r.hacker != null)
	for i in 4:
		r.hacker.take_hit(9999.0, "torso", null)   # down, then out
	assert_true(r.hacker.is_out())
	r.step(0.1)
	assert_false(r.running)
	assert_false(r.results.ok)
	t.root.queue_free()
	var t2 := _rules("delivery")
	var r2: ContractRules = t2.rules
	r2.step(ContractConfig.max_seconds("delivery") + 1.0)
	assert_eq(r2.results.reason, "time")
	t2.root.queue_free()


func test_hud_line_and_result_card() -> void:
	var t := _rules("stakeout")
	var r: ContractRules = t.rules
	var line: String = load("res://game/modes/contracts/contract_scene.gd").status_line(r)
	assert_true(line.contains("Tailing 0%"), line)
	assert_true(line.contains("6:30 left"), line)
	var lines: Array[String] = load("res://game/modes/contracts/contract_scene.gd").result_lines({"ok": true, "seconds": 95}, {"pay": 300})
	assert_eq(lines[0], "Contract done.")
	assert_eq(lines[1], "Time: 1:35")
	t.root.queue_free()
