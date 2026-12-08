extends "res://tests/test_case.gd"
## Heist scouting and the plan board (DR-055 AC1, AC2; D-1092): scouts see no twists, the photo tool logs guards,
## cameras, keycards, blueprints, the locker and the alarm test; plans open from findings; the job's phones get the
## crew's intel; the staff locker only works when the smart plan is open.

const HeistScene := preload("res://game/modes/heist/heist_scene.gd")
const ScoutScene := preload("res://game/modes/heist/heist_scout_scene.gd")


func _scout_match() -> HeistMatch:
	var h := HeistLayout.from_dict(ScoutScene.scout_view(HeistLayout.practice(1)))
	var g := HeistMatch.new()
	g.with_environment = false
	g.scouting = true
	add_child(g)
	assert_true(g.setup(h, 3))
	return g


func _empty() -> Dictionary:
	return {"guards": [], "cameras": [], "keycards": [], "blueprints": false, "disguise": false, "alarm": false}


func test_scouts_see_no_twists() -> void:
	var real := HeistLayout.practice(1)
	assert_true(real.twists.has("extra_patrol"), "practice layout 1 has an extra guard tonight")
	var v := HeistLayout.from_dict(ScoutScene.scout_view(real))
	assert_eq(v.twists, [])
	assert_eq(v.guards.size(), real.guards.size() - 1, "the extra guard is a surprise for the job")
	assert_eq(v.sealed, [])
	for c in v.cameras:
		assert_false(c.always)


func test_a_scouting_match_is_you_and_the_guards_and_being_seen_ends_it() -> void:
	var g := _scout_match()
	assert_eq(g.crew.size(), 1)
	assert_eq(g.bodies.size(), 1 + g.guards.size(), "no crew bots, no police")
	assert_true(g.rules.scouting)
	var me: PlayerBody = g.crew[0]
	var raised := []
	g.rules.alarm_raised.connect(func(w: String) -> void: raised.append(w))
	me.global_position = g.building.room_center(g.layout.guard_at(0, 0)) + Vector3(1.0, 0.2, 1.0)
	g.guards[0].global_position = g.building.room_center(g.layout.guard_at(0, 0)) + Vector3(0, 0.2, 0)
	for i in int((HeistConfig.SPOT_S + 0.3) * 30):
		g.rules.tick(1.0 / 30.0)
	assert_eq(raised.size(), 1, "seen too long: caught")
	assert_true((g.brain_of[g.guards[0]] as BotBrain).calm, "guards don't open fire on a scout")
	assert_eq(g.rules.keys.vault, false, "scouts pick nothing up")
	g.queue_free()
	await get_tree().process_frame


func test_the_photo_tool() -> void:
	var g := _scout_match()
	var me: PlayerBody = g.crew[0]
	var f := _empty()
	# A guard, aimed at from his own room.
	var gb: PlayerBody = g.guards[0]
	var room := g.layout.guard_at(0, 0)
	gb.global_position = g.building.room_center(room) + Vector3(0, 0.2, 0)
	me.global_position = gb.global_position + Vector3(0, 0, 2.5)
	var aim := gb.global_position + Vector3(0, 1.3, 0) - me.eye_position()
	var t := ScoutScene.photo_target(g, me, aim, f)
	assert_eq(t.id, "guard:0")
	assert_eq(ScoutScene.photo_target(g, me, -aim, f).get("id", ""), "" if room != g.layout.disguise else "locker", "looking away: no guard")
	ScoutScene.record(f, t.id)
	assert_eq(f.guards, [0])
	assert_false(ScoutScene.photo_target(g, me, aim, f).get("id", "") == "guard:0", "already logged")
	# The blueprints desk in the security office.
	me.global_position = ScoutScene.blueprints_pos(g) + Vector3(1.0, 0.2, 0)
	t = ScoutScene.photo_target(g, me, Vector3.FORWARD, f)
	assert_eq(t.id, "blueprints")
	assert_eq(t.need, 3.0)
	ScoutScene.record(f, t.id)
	assert_true(f.blueprints)
	# The uniform locker.
	me.global_position = g.building.locker_pos() + Vector3(1.0, 0.2, 0)
	assert_eq(ScoutScene.photo_target(g, me, Vector3.UP, f).id, "locker")
	# A street door's alarm panel.
	me.global_position = g.building.entry_door(g.layout.entries[0]) + Vector3(0, 0.2, 0)
	assert_eq(ScoutScene.photo_target(g, me, Vector3.UP, f).id, "alarm")
	ScoutScene.record(f, "alarm")
	assert_true(f.alarm)
	assert_eq(ScoutScene.findings_line(f, g), "Guards 1/%d · Cameras 0/%d · Keycards 0 · Blueprints: yes · Locker: no" % [g.guards.size(), g.layout.cameras.size()])
	var lines := ScoutScene.result_lines(f, "caught", true)
	assert_eq(lines[0], "You were seen. The target is on alert: police will come sooner on the job.")
	assert_eq(lines[lines.size() - 1], "Practice scouting: nothing is kept.")
	g.queue_free()
	await get_tree().process_frame


func test_the_locker_needs_the_smart_plan_open() -> void:
	var h := HeistLayout.practice(1)
	var b := HeistBuilding.new()
	add_child(b)
	b.build(h, false, false)
	var me: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	add_child(me)
	me.global_position = b.locker_pos() + Vector3(1.0, 0.2, 0)
	var r := HeistRules.new()
	r.start(h, b, [me] as Array[PlayerBody], [] as Array[PlayerBody])
	assert_eq(r.use_target(me, h.disguise).get("id", ""), "locker")
	r.smart_ok = false
	assert_eq(r.use_target(me, h.disguise), {}, "nobody found the locker or bribed a worker")
	r.free()
	b.queue_free()
	me.queue_free()


func test_intel_for_the_job() -> void:
	var h := HeistLayout.practice(1)
	var extra := h.guards.size() - 1
	var it := ServerMatch.heist_intel(h, {"guards": [0, extra, 99, "x"], "keycards": ["vault", "vault", "nope"], "blueprints": true})
	assert_eq(it.guards.keys(), [0], "never the extra guard, never odd indices")
	assert_eq(it.keycards, ["vault"])
	var clean := HeistClientMatch.clean_intel(it, h)
	assert_eq(clean.guards[0], h.guards[0].steps)
	assert_eq(HeistClientMatch.clean_intel({"guards": {0: [999]}, "keycards": "x"}, h), {"guards": {}, "keycards": [], "blueprints": false})
	var line := HeistScene.intel_line(h, clean, 1.0)
	var parts := line.split("\n")
	assert_eq(parts.size(), 2)
	assert_eq(parts[0], "Vault: %s · Vault card: %s" % [HeistScene.room_name(h, h.vault_room), HeistScene.room_name(h, h.keycard_vault)])
	assert_true(parts[1].begins_with("Guard 1: " + HeistScene.room_name(h, h.guard_at(0, 0))))
	assert_eq(HeistScene.intel_line(h, {}, 0.0), "")


class FakeApi:
	var calls := []
	var board := {"target": "museum", "nights_used": 1, "nights_max": 3, "scouted_tonight": true, "can_scout": true, "ready": true,
		"found": {"guards": 1, "guards_total": 3, "cameras": 0, "cameras_total": 2, "keycards": ["vault"], "blueprints": false,
			"disguise": false, "alarm": true, "insider": false, "police_s": 66},
		"alert": 1, "plan": "loud", "bribe_cost": 1500,
		"plans": {"loud": {"ok": true, "missing": []}, "smart": {"ok": false, "missing": ["uniform_or_insider"]},
			"quiet": {"ok": false, "missing": ["blueprints", "guard_rounds:2"]}}}
	func heist_scout_board(w: String, t: String) -> Dictionary:
		calls.append(["board", w, t])
		return {"ok": true, "data": board}
	func heist_scout_bribe(_w: String, _t: String) -> Dictionary:
		calls.append(["bribe"])
		var b: Dictionary = board.duplicate(true)
		b.found.insider = true
		b.plans.smart = {"ok": true, "missing": []}
		return {"ok": true, "data": b}
	func heist_plan_set(_w: String, _t: String, p: String) -> Dictionary:
		calls.append(["plan", p])
		var b: Dictionary = board.duplicate(true)
		b.plan = p
		b.plans.smart = {"ok": true, "missing": []}
		return {"ok": true, "data": b}
	func heist_scout_start(_w: String, _t: String) -> Dictionary:
		calls.append(["start"])
		return {"ok": true, "data": {"token": "tok1", "layout": {"rooms": ["a"]}, "night": 4, "nights_used": 1}}
	func heist_play(w: String, t: String) -> Dictionary:
		calls.append(["play", w, t])
		return {"ok": true, "data": {"match": {"host": "127.0.0.1", "port": 7777, "token": "x"}}}


func test_the_plan_board() -> void:
	var ps := HeistPlanScreen.new()
	var api := FakeApi.new()
	ps.api = api
	ps.world_id = "kalapur"
	ps.target = "museum"
	var opened := []
	ps.start_scout = func() -> void: opened.append("scout")
	ps.start_heist = func() -> void: opened.append("heist")
	ps.join_match = func(_i: Dictionary) -> String: return ""
	add_child(ps)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq((ps.find_child("Nights", true, false) as Label).text, "Scouting nights: 1 of 3 · tonight is a scouting night")
	var lines := HeistPlanScreen.findings_lines(api.board)
	assert_eq(lines[0], "Guard rounds logged: 1 of 3")
	assert_eq(lines[2], "Keycards photographed: vault card")
	assert_true(lines.has("Alarm tested: police answer in 1:06"))
	assert_true(lines.has("The target is on alert: police will come sooner on the job."))
	assert_eq(HeistPlanScreen.plan_line("quiet", api.board.plans.quiet), "Quiet: never seen · needs the blueprints, 2 more guard rounds")
	assert_eq(HeistPlanScreen.plan_line("loud", api.board.plans.loud), "Loud: force it · ready")
	assert_true((ps.find_child("Plan_quiet", true, false) as Button).disabled, "a locked plan can't be chosen")
	assert_true((ps.find_child("Plan_loud", true, false) as Button).disabled, "already chosen")
	# The bribe says what it buys and costs first; only the second tap pays (D-200).
	var bribe: Button = ps.find_child("Bribe", true, false)
	assert_eq(bribe.text, "Bribe a worker (1500 money): a staff uniform is left for your crew")
	bribe.pressed.emit()
	assert_false(api.calls.any(func(c: Array) -> bool: return c[0] == "bribe"))
	assert_eq(bribe.text, "Tap again to pay 1500 money")
	bribe.pressed.emit()
	await get_tree().process_frame
	assert_true(api.calls.any(func(c: Array) -> bool: return c[0] == "bribe"))
	assert_false((ps.find_child("Plan_smart", true, false) as Button).disabled, "the bribe opened the smart plan")
	(ps.find_child("Plan_smart", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true((ps.find_child("Plan_smart", true, false) as Button).disabled, "chosen")
	(ps.find_child("Scout", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_eq(opened, ["scout"])
	assert_eq(ScoutScene.token_next, "tok1")
	assert_eq(ScoutScene.world_next, "kalapur")
	ScoutScene.token_next = ""
	ScoutScene.world_next = ""
	ScoutScene.layout_next = {}
	(ps.find_child("Play", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_eq(opened, ["scout", "heist"])
	assert_true(HeistScene.online_next)
	HeistScene.online_next = false
	HeistScene.target_next = ""
	ps.queue_free()
