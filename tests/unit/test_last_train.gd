extends "res://tests/test_case.gd"
## LAST TRAIN (FUT-006, D-1204): the train follows a fixed timetable, bridges and tunnels sweep the roof (crouch /
## lie flat), the strongbox opens after its cage timer, you win by stepping off onto a platform with it, and a
## partner can call a fallen teammate back from a station payphone.

const PlayerScene := preload("res://game/actors/player.tscn")
const C := preload("res://game/modes/last_train/last_train_config.gd")
const DT := 1.0 / 30.0


func _setup(n := 2) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var list: Array[PlayerBody] = []
	for i in n:
		var p: PlayerBody = PlayerScene.instantiate()
		p.display_name = "P%d" % i
		p.team = int(i / 2.0)
		root.add_child(p)
		p.set_physics_process(false)
		p.global_position = Vector3(i * 2.0, C.FLOOR_Y, 0.0)   # inside the middle coaches
		list.append(p)
	var r := LastTrainRules.new()
	root.add_child(r)
	r.set_physics_process(false)
	var said: Array[String] = []
	r.announced.connect(func(t: String, _k: String) -> void: said.append(t))
	r.start(list)
	return {"root": root, "rules": r, "bodies": list, "said": said}


func _step(r: LastTrainRules, seconds: float) -> void:
	for i in int(round(seconds / DT)):
		r.step(DT)


func test_the_timetable() -> void:
	var line := TrainLine.new()
	var st := line.state_at(1.0)
	assert_eq(st.kind, "station")
	assert_eq(st.station, "Dock Gate")
	assert_near(line.speed_at(1.0), 0.0, 0.001, "standing at the first stop")
	assert_near(line.speed_at(line.start_of(1) + 30.0), C.TOP_SPEED, 0.01, "full speed mid-run")
	assert_true(line.dist_at(100.0) > line.dist_at(50.0), "the train only moves forward")
	var names := []
	for i in C.SCHEDULE.size():
		if str(C.SCHEDULE[i][0]) == "station":
			names.append(C.SCHEDULE[i][2])
			assert_near(line.speed_at(line.start_of(i) + 1.0), 0.0, 0.01, "stopped at %s" % C.SCHEDULE[i][2])
	assert_eq(names, ["Dock Gate", "Harbour Road", "Mill Lane", "Sodium Bay"])
	assert_eq(line.state_at(C.total_s() + 1.0).kind, "end")
	assert_eq(line.state_at(line.start_of(1) - 2.0).next.kind, "bridge", "the next bridge, tunnel or stop is known ahead")


func test_crouch_under_a_bridge_and_lie_flat_in_a_tunnel() -> void:
	var s := _setup()
	var r: LastTrainRules = s.rules
	var p: PlayerBody = s.bodies[0]
	var bridge := -1
	var tunnel := -1
	for i in C.SCHEDULE.size():
		if C.SCHEDULE[i][0] == "bridge" and bridge < 0: bridge = i
		if C.SCHEDULE[i][0] == "tunnel" and tunnel < 0: tunnel = i
	p.global_position = Vector3(0.0, C.ROOF_Y, 0.0)
	assert_true(LastTrainRules.on_roof(p.global_position))
	assert_false(LastTrainRules.on_roof(Vector3(0.0, C.FLOOR_Y, 0.0)), "inside isn't the roof")
	var half := C.train_half()
	var at_middle := half / C.TOP_SPEED   # the bridge reaches the middle of the train after this long
	var st := r.line.state_at(r.line.start_of(bridge) + at_middle)
	assert_eq(st.kind, "bridge")
	p.stance = PlayerBody.Stance.STAND
	assert_true(r.roof_hit(st, at_middle, p), "AC: standing on the roof under a bridge knocks you off")
	p.stance = PlayerBody.Stance.CROUCH
	assert_false(r.roof_hit(st, at_middle, p), "crouching clears a bridge")
	p.global_position.x = -half + 1.0
	p.stance = PlayerBody.Stance.STAND
	assert_false(r.roof_hit(st, at_middle, p), "only the part of the train under the bridge")
	p.global_position.x = 0.0
	var tst := r.line.state_at(r.line.start_of(tunnel) + 6.0)
	p.stance = PlayerBody.Stance.CROUCH
	assert_true(r.roof_hit(tst, 6.0, p), "crouching isn't enough in a tunnel")
	p.stance = PlayerBody.Stance.PRONE
	assert_false(r.roof_hit(tst, 6.0, p), "lying flat clears a tunnel")
	p.global_position.y = C.FLOOR_Y
	p.stance = PlayerBody.Stance.STAND
	assert_false(r.roof_hit(tst, 6.0, p), "inside the train is always safe")
	s.root.queue_free()


func test_falling_off_puts_you_out_and_drops_the_strongbox() -> void:
	var s := _setup()
	var r: LastTrainRules = s.rules
	var p: PlayerBody = s.bodies[0]
	r.case_state = "carried"
	r.case_carrier = p
	_step(r, 60.0)   # running between stations
	assert_eq(r.state().kind, "run")
	p.global_position = Vector3(0.0, C.FELL_Y - 1.0, 4.0)
	_step(r, DT)
	assert_true(p.is_dead(), "off the train is out of the fight")
	assert_eq(r.case_state, "lost", "a strongbox that falls off is lost for a while")
	assert_true(s.said.any(func(t: String) -> bool: return t.contains("fell from the train")))
	_step(r, C.CASE_RETURN_S + 0.5)
	assert_eq(r.case_state, "cage", "then it comes back to its cage")
	s.root.queue_free()


func test_the_cage_opens_late_and_takes_a_hold() -> void:
	var s := _setup()
	var r: LastTrainRules = s.rules
	var p: PlayerBody = s.bodies[0]
	p.global_position = C.cage_pos()
	p.interact_held = true
	_step(r, C.CAGE_OPENS_S - 1.0)
	assert_eq(r.case_state, "cage", "the cage stays shut until the timer")
	assert_true(LastTrainScene.objective_line(r, p).contains("cage opens in"))
	_step(r, 1.0 + C.CASE_HOLD_S * 0.5)
	assert_true(r.case_progress(p) > 0.2)
	assert_true(LastTrainScene.objective_line(r, p).begins_with("Opening the cage"))
	_step(r, C.CASE_HOLD_S * 0.5 + 0.2)
	assert_eq(r.case_state, "carried")
	assert_eq(r.case_carrier, p)
	assert_true(LastTrainScene.objective_line(r, p).contains("next station"))
	s.root.queue_free()


func test_step_off_at_a_station_with_the_strongbox_to_win() -> void:
	var s := _setup(4)
	var r: LastTrainRules = s.rules
	var p: PlayerBody = s.bodies[0]
	var ended := [{}]
	r.match_ended.connect(func(res: Dictionary) -> void: ended[0] = res)
	r.case_state = "carried"
	r.case_carrier = p
	# Dock Gate (the first stop) doesn't count: you have to ride the train.
	var st0 := r.state()
	p.global_position = Vector3(0.0, C.FLOOR_Y, int(st0.side) * (C.WIDTH * 0.5 + 2.0))
	_step(r, 3.0)
	assert_false(p.extracted, "no getting off at the first stop")
	p.global_position = Vector3(0.0, C.FLOOR_Y, 0.0)
	var harbour := -1
	for i in range(1, C.SCHEDULE.size()):
		if C.SCHEDULE[i][0] == "station":
			harbour = i
			break
	_step(r, r.line.start_of(harbour) + 2.0 - r.time)
	var st := r.state()
	assert_eq(st.station, "Harbour Road")
	assert_true(LastTrainScene.objective_line(r, p).contains("platform"))
	p.global_position = Vector3(0.0, C.FLOOR_Y, -int(st.side) * (C.WIDTH * 0.5 + 2.0))
	_step(r, 2.0)
	assert_false(p.extracted, "the wrong side of the train isn't the platform")
	p.global_position = Vector3(0.0, C.FLOOR_Y, int(st.side) * (C.WIDTH * 0.5 + 2.0))
	_step(r, C.EXTRACT_S + 0.2)
	assert_true(p.extracted)
	assert_eq(ended[0].get("reason"), "strongbox")
	assert_eq(ended[0].get("winner_team"), 0)
	assert_true(LastTrainScene.result_lines(ended[0], 0)[0].contains("You win"))
	assert_true(LastTrainScene.result_lines(ended[0], 1)[0].contains("got off with the strongbox"))
	s.root.queue_free()


func test_a_payphone_calls_a_fallen_partner_back() -> void:
	var s := _setup()
	var r: LastTrainRules = s.rules
	var a: PlayerBody = s.bodies[0]
	var b: PlayerBody = s.bodies[1]
	_step(r, 60.0)
	b.global_position.y = C.FELL_Y - 2.0
	_step(r, DT)
	assert_true(b.is_dead())
	assert_true(LastTrainScene.objective_line(r, b).contains("payphone"))
	var harbour := 0
	for i in range(1, C.SCHEDULE.size()):
		if C.SCHEDULE[i][0] == "station":
			harbour = i
			break
	b.global_position = Vector3(0, -20, 0)   # far below: stays out
	_step(r, r.line.start_of(harbour) + 1.0 - r.time)
	var st := r.state()
	a.global_position = LastTrainRules.payphone_pos(int(st.side)) + Vector3(0.0, 0.0, -0.3)
	a.interact_held = true
	_step(r, C.RESCUE_HOLD_S + 0.2)
	assert_false(b.is_dead(), "AC: a partner at the payphone calls you back")
	assert_true(s.said.any(func(t: String) -> bool: return t.contains("called")))
	s.root.queue_free()


func test_bots_board_and_ride() -> void:
	var g := LastTrainMatch.new()
	g.player_is_bot = true
	g.with_environment = false
	add_child(g)
	g.setup(7)
	assert_eq(g.bodies.size(), 6, "three duos")
	for i in 30 * 20:
		await get_tree().physics_frame
	var aboard := 0
	for b in g.bodies:
		if LastTrainRules.inside_train(b.global_position):
			aboard += 1
	assert_true(aboard >= 5, "bots get on the train at Dock Gate (%d of 6 aboard)" % aboard)
	assert_false(LastTrainScene.status_line(g.rules).is_empty())
	g.queue_free()


func test_online_seats_keep_room_duos_together() -> void:
	assert_eq(ServerMatch.train_seats(["a", "b", "a", "b"]), [0, 2, 1, 3], "each room duo sits together")
	assert_eq(ServerMatch.train_seats(["a", "", ""]), [0, 2, 3], "players without a key pair up away from a keyed duo")
	assert_eq(ServerMatch.train_seats(["a", "b", "c", "d", "", "", ""]).slice(3), [1, 3, 5, -1], "seven people: no seat for the last")
	assert_eq(LastTrainMatch.weapons_for(7).size(), 6)
	assert_eq(LastTrainMatch.weapons_for(7), LastTrainMatch.weapons_for(7), "the phone picks the same guns as the server")


func test_phone_mirror_follows_the_server() -> void:
	var g := LastTrainMatch.new()
	g.player_is_bot = true
	g.with_environment = false
	add_child(g)
	g.setup(4)
	g.rules.set_physics_process(false)
	for b in g.bodies:
		b.set_physics_process(false)
	assert_eq(str(g.bodies[3].current_weapon().data.resource_path), str(LastTrainMatch.weapons_for(4)[3]))
	g.rules.time = 70.0
	g.rules.case_state = "carried"
	g.rules.case_carrier = g.bodies[3]
	var ev := LastTrainMatch.state_event(g.rules)
	ev.merge({"type": "join", "seed": 4, "seat": 2, "names": g.bodies.map(func(b: PlayerBody) -> String: return b.display_name),
		"avatars": [], "teams": g.teams(), "tick": 5, "mode": "last_train"}, true)
	var c := LastTrainClientMatch.new()
	c.with_environment = false
	add_child(c)
	c._on_join(ev)
	assert_true(c.joined_ok)
	assert_eq(c.me.team, 1)
	assert_eq(c.train.case_carrier, c.bodies[3])
	assert_near(c.train.time, 70.0, 0.01)
	assert_true(LastTrainScene.objective_line(c.train, c.me).contains("partner"), "my partner has it")
	c.train.time = 70.1
	c._on_event(1, {"type": "last_train", "time": 70.0, "case": "cage", "carrier": 3})
	assert_near(c.train.time, 70.1, 0.01, "small drift is kept (smooth)")
	assert_eq(c.train.case_carrier, null, "a carrier only while carried")
	c._on_event(1, {"type": "last_train", "time": 90.0, "case": "nonsense", "case_pos": Vector3(9999, 0, 0)})
	assert_near(c.train.time, 90.0, 0.01, "a big gap snaps to the server")
	assert_eq(c.train.case_state, "cage", "odd values are ignored")
	assert_true(c.train.case_pos.length() < 500.0)
	c.queue_free()
	g.queue_free()


## D-1583: a city section fits its 40 m, stays off both tracks and is light enough for a phone.
func test_city_sections_stay_off_the_tracks() -> void:
	assert_eq(fposmod(LastTrainMap.LOOP, TracksideParts.L), 0.0, "the loop is a whole number of sections")
	for i in [0, 3, 9]:
		var mesh := TracksideParts.section(i)
		var box := mesh.get_aabb()
		assert_true(box.position.x > -TracksideParts.L * 0.5 - 1.5 and box.end.x < TracksideParts.L * 0.5 + 1.5, "section %d keeps to its 40 m" % i)
		var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		assert_true(verts.size() / 3 < 16000, "%d triangles" % (verts.size() / 3))
		var on_track := 0
		for v in verts:
			if v.z > -6.0 and v.z < 9.0 and v.y > -1.9:
				on_track += 1
		assert_eq(on_track, 0, "nothing stands on the tracks")
