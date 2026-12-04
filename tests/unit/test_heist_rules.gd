extends "res://tests/test_case.gd"
## Heist rules (DR-055 AC4–AC7, D-1089): keycards, the security office, guards and cameras spotting the crew, the
## staff uniform, quiet vs forced doors, twists only when discovered, heavy bags, police after the alarm, and the
## crew bots' plans matching the city's checker.

const PlayerScene := preload("res://game/actors/player.tscn")
const FAR := Vector3(500, 0.2, 500)

var _texts: Array = []
var _police: Array = []
var _ended: Array = []


## Practice layout 1: bank vault, twists extra_patrol + inside_person + power_flicker; vault card and the security
## office in room 5, uniform locker in room 4 (guard 0 starts there), cameras in rooms 2 and 6.
func _setup(idx := 1, park_guards := false) -> Dictionary:
	_texts.clear()
	_police.clear()
	_ended.clear()
	var h := HeistLayout.practice(idx)
	var b := HeistBuilding.new()
	add_child(b)
	assert_true(b.build(h, false, false))
	var me: PlayerBody = PlayerScene.instantiate()
	add_child(me)
	me.global_position = FAR
	var crew: Array[PlayerBody] = [me]
	var guards: Array[PlayerBody] = []
	for g in h.guards.size():
		var gb: PlayerBody = PlayerScene.instantiate()
		gb.team = HeistConfig.HOSTILE_TEAM
		add_child(gb)
		gb.global_position = FAR + Vector3(3 * g + 3, 0, 0) if park_guards else b.room_center(h.guard_at(g, 0)) + Vector3(0, 0.2, 0)
		guards.append(gb)
	var r := HeistRules.new()
	r.police_after = 30.0
	r.spawn_police = func(n: int) -> void: _police.append(n)
	r.announced.connect(func(t: String, k: String) -> void: _texts.append([k, t]))
	r.match_ended.connect(func(res: Dictionary) -> void: _ended.append(res))
	r.start(h, b, crew, guards)
	return {"h": h, "b": b, "me": me, "guards": guards, "r": r}


func _done(s: Dictionary) -> void:
	(s.r as HeistRules).free()
	(s.b as Node).queue_free()
	(s.me as Node).queue_free()
	for g in s.guards:
		(g as Node).queue_free()


func _run(r: HeistRules, seconds: float) -> void:
	for i in int(round(seconds * 30.0)):
		r.tick(1.0 / 30.0)


func _put(p: PlayerBody, at: Vector3) -> void:
	p.global_position = at + Vector3(0, 0.2, 0)


func test_keycards_and_the_security_office() -> void:
	var s := _setup()
	var r: HeistRules = s.r
	_put(s.me, (s.b as HeistBuilding).room_center(5) + Vector3(3, 0, 0))
	r.tick(1.0 / 30.0)
	assert_true(r.keys.vault, "the vault card lies in room 5")
	assert_true(r.cams_off, "room 5 is the security office: cameras looped")
	assert_false(r.keys.staff)
	_done(s)


func test_a_guard_spots_you_after_spot_time() -> void:
	var s := _setup()
	var r: HeistRules = s.r
	var b: HeistBuilding = s.b
	_put(s.me, b.room_center(4) + Vector3(2, 0, 2))
	_run(r, HeistConfig.SPOT_S - 0.2)
	assert_false(r.alarm, "a quick pass can slip by")
	_run(r, 0.4)
	assert_true(r.alarm, "seen too long: the alarm goes")
	assert_eq(r.path(), "loud")
	assert_near(r.police_at, r.time - 0.2 + 30.0, 0.1)
	assert_true(_texts.any(func(t: Array) -> bool: return t[0] == "alarm"))
	_done(s)


func test_uniform_hides_you_and_guards_only_watch_their_room() -> void:
	var s := _setup()
	var r: HeistRules = s.r
	var b: HeistBuilding = s.b
	r.disguised[s.me] = true
	_put(s.me, b.room_center(4) + Vector3(2, 0, 2))
	_run(r, 3.0)
	assert_false(r.alarm, "in uniform outside restricted rooms, the guard walks past")
	# A guard standing somewhere his patrol doesn't have him (walking out of a room) isn't watching it.
	r.disguised.clear()
	var g0: PlayerBody = s.guards[0]
	_put(g0, b.room_center(0))
	_put(s.me, b.room_center(0) + Vector3(2, 0, 2))
	_run(r, 2.0)
	assert_false(r.alarm)
	_done(s)


func test_cameras_spot_you_unless_looped() -> void:
	var s := _setup(1, true)
	var r: HeistRules = s.r
	var b: HeistBuilding = s.b
	assert_true((s.h as HeistLayout).camera_on(0, 0))
	r.cams_off = true
	_put(s.me, b.room_center(2) + Vector3(2, 0, 0))
	_run(r, 2.0)
	assert_false(r.alarm, "the feed is looped")
	r.cams_off = false
	r.time = 0.0
	_run(r, HeistConfig.SPOT_S + 0.2)
	assert_true(r.alarm)
	assert_eq(r.alarm_why, "A camera caught you!")
	_done(s)


func test_doors_open_quietly_with_the_card_and_loudly_without() -> void:
	var s := _setup(1, true)
	var r: HeistRules = s.r
	var b: HeistBuilding = s.b
	var h: HeistLayout = s.h
	r.cams_off = true
	var lock := b.lock_pos("vault")
	var outside := lock + (lock - b.room_center(h.vault_room)).normalized() * 1.0
	_put(s.me, outside)
	(s.me as PlayerBody).interact_held = true
	r.keys.vault = true
	_run(r, HeistConfig.SWIPE_S + 0.1)
	assert_true(b.is_open("vault"), "swiped open")
	assert_false(r.alarm, "a keycard is quiet")
	_done(s)
	s = _setup(1, true)
	r = s.r
	b = s.b
	r.cams_off = true
	_put(s.me, outside)
	(s.me as PlayerBody).interact_held = true
	r.tick(1.0 / 30.0)
	assert_true(r.alarm, "cracking the vault door is loud")
	assert_false(b.is_open("vault"))
	_run(r, HeistConfig.crack_s(s.h) + 0.2)
	assert_true(b.is_open("vault"))
	_done(s)


func test_twists_are_announced_only_when_discovered() -> void:
	var s := _setup(1, true)
	var r: HeistRules = s.r
	var b: HeistBuilding = s.b
	r.cams_off = true
	assert_true((s.h as HeistLayout).twists.has("inside_person"))
	_run(r, 1.0)
	assert_eq(r.twists_seen, [], "nothing announced before anyone runs into it")
	assert_false(_texts.any(func(t: Array) -> bool: return t[0] == "twist"))
	_put(s.me, b.lock_pos("staff") + Vector3(0.0, 0, 0.0) + (b.room_center(6) - b.lock_pos("staff")).normalized())
	r.tick(1.0 / 30.0)
	assert_true(r.twists_seen.has("inside_person"))
	assert_true(b.is_open("staff"), "the inside person opened it")
	assert_false(r.alarm)
	_done(s)


func test_bags_are_heavy_and_count_at_the_car() -> void:
	var s := _setup(1, true)
	var r: HeistRules = s.r
	var b: HeistBuilding = s.b
	var me: PlayerBody = s.me
	r.cams_off = true
	b.open_door("vault")
	_put(me, b.safe_pos() + Vector3(1.5, 0, 0))
	me.interact_held = true
	_run(r, HeistConfig.BAG_TAKE_S + 0.1)
	assert_true(r.carrying.has(me))
	assert_near(me.carry_slow, HeistConfig.BAG_SLOW, 0.001, "the bag slows its carrier (apply_command)")
	assert_eq(r.bags_left, 3)
	me.interact_held = false
	_put(me, b.getaway_pos())
	r.tick(1.0 / 30.0)
	assert_eq(r.secured, 1)
	assert_eq(me.carry_slow, 0.0)
	assert_eq(_ended.size(), 1, "the whole crew is at the car: the job ends")
	assert_true(_ended[0].ok)
	assert_eq(_ended[0].path, "quiet")
	_done(s)


func test_the_uniform_makes_it_smart_and_police_come_after_the_alarm() -> void:
	var s := _setup(1, true)
	var r: HeistRules = s.r
	var b: HeistBuilding = s.b
	var me: PlayerBody = s.me
	r.cams_off = true
	b.open_door("vault")
	r.disguised[me] = true
	_put(me, b.safe_pos() + Vector3(1.5, 0, 0))
	me.interact_held = true
	_run(r, HeistConfig.BAG_TAKE_S + 0.1)
	assert_eq(r.path(), "smart")
	r.raise_alarm("test")
	_run(r, 29.0)
	assert_eq(_police, [])
	_run(r, 1.2)
	assert_eq(_police, [4], "a crew heist brings four officers")
	assert_true(r.police_came)
	assert_eq(r.path(), "loud")
	_done(s)


func test_plans_match_the_city_checker() -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/heist_layouts_many.json"))
	for d in raw:
		var h := HeistLayout.from_dict(d)
		assert_eq(h.sneak_path(false).size(), int(d.proof.quiet), "%s/%d quiet" % [h.template, h.seed_value])
		assert_eq(h.sneak_path(true).size(), int(d.proof.smart), "%s/%d smart" % [h.template, h.seed_value])
		var loud := h.loud_path()
		assert_false(loud.is_empty())
		assert_eq(loud[loud.size() - 1], h.vault_room)
		assert_true(h.entries.has(loud[0]))


func test_police_timer_follows_the_data() -> void:
	assert_eq(HeistConfig.police_s(true, 0), 180.0)
	assert_eq(HeistConfig.police_s(false, 0), 300.0)
	assert_eq(HeistConfig.police_s(true, 1), 120.0, "a bigger police budget answers faster")
	assert_eq(HeistConfig.police_s(false, -1), 360.0)


func test_evidence_is_left_by_actions() -> void:
	var s := _setup(1, true)
	var r: HeistRules = s.r
	var b: HeistBuilding = s.b
	var me: PlayerBody = s.me
	# A live camera records whoever walks under it (a uniform doesn't change the tape), once per room.
	r.disguised[me] = true
	_put(me, b.room_center(2) + Vector3(2, 0, 0))
	_run(r, 0.5)
	var kinds := r.evidence.map(func(e: Dictionary) -> String: return e.type)
	assert_eq(kinds, ["camera"])
	assert_eq(r.evidence[0].by, me)
	assert_eq(r.evidence[0].room, 2)
	# Forcing the vault door leaves prints; a shot leaves a casing; going down leaves gear behind.
	r.disguised.clear()
	r.cams_off = true
	var lock := b.lock_pos("vault")
	_put(me, lock + (lock - b.room_center((s.h as HeistLayout).vault_room)).normalized())
	me.interact_held = true
	r.tick(1.0 / 30.0)
	me.interact_held = false
	me.fired.emit(Vector3.ZERO, Vector3.FORWARD, "kestrel_ar")
	me.fired.emit(Vector3.ZERO, Vector3.FORWARD, "kestrel_ar")
	me.died.emit(null)
	kinds = r.evidence.map(func(e: Dictionary) -> String: return e.type)
	assert_eq(kinds, ["camera", "print", "casing", "dropped_item"], "one casing per person per room")
	_done(s)


func test_a_clean_job_and_scouting_leave_nothing() -> void:
	var s := _setup(1, true)
	var r: HeistRules = s.r
	var b: HeistBuilding = s.b
	r.cams_off = true
	_put(s.me, b.room_center(2) + Vector3(2, 0, 0))
	_run(r, 1.0)
	assert_eq(r.evidence, [], "the security office looped the cameras")
	r.scouting = true
	r.add_evidence("casing", s.me)
	assert_eq(r.evidence, [])
	_done(s)
	var lines := preload("res://game/modes/heist/heist_scene.gd").result_lines({"reason": "escaped", "ok": true, "path": "quiet", "evidence": 0}, false)
	assert_true(lines.has("Smooth: no evidence left behind."))
	lines = preload("res://game/modes/heist/heist_scene.gd").result_lines({"reason": "escaped", "ok": true, "path": "loud", "evidence": 3}, false)
	assert_true(lines.has("Evidence left for the police: 3"))
