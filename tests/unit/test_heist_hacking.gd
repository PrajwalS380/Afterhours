extends "res://tests/test_case.gd"
## Hacking door panels in a heist (DR-057 part 3, D-1102): a locked door without its card can be hacked quietly; a hit
## pauses the deck, going down loses the current layer but the panel keeps the rest for the next hacker; a failed code
## sets off the alarm; moves only count from the hacker at the panel; the server cleans moves; the phone sees no secret.

const Rules := preload("res://tests/unit/test_heist_rules.gd")
const Solver := preload("res://tests/unit/test_hacking.gd")
const PlayerScene := preload("res://game/actors/player.tscn")
const HeistSceneScript := preload("res://game/modes/heist/heist_scene.gd")

var _h: Node


func _setup() -> Dictionary:
	_h = Rules.new()
	add_child(_h)
	var s: Dictionary = _h._setup(1, true)
	(s.r as HeistRules).cams_off = true
	var b: HeistBuilding = s.b
	var lock := b.lock_pos("vault")
	var outside := lock + (lock - b.room_center((s.h as HeistLayout).vault_room)).normalized() * 1.0
	s["outside"] = outside
	(s.me as PlayerBody).global_position = outside + Vector3(0, 0.2, 0)
	return s


func _done(s: Dictionary) -> void:
	_h._done(s)
	_h.queue_free()


func _solve_layer(r: HeistRules, me: PlayerBody) -> void:
	var s: HackSession = r.hacks[r.hacking(me)]
	var p := s.puzzle
	match p.kind:
		"code":
			r.hack_move(me, {"guess": (p as CodeCrackPuzzle).secret_for_tests()})
		"circuit":
			for m in (p as CircuitPuzzle).solution_moves():
				r.hack_move(me, m)
		"signal":
			var sp := p as SignalMatchPuzzle
			for i in sp.dials.size():
				while sp.dials[i] != sp.targets[i]:
					r.hack_move(me, {"dial": i, "dir": 1})
		"frequency":
			var f := p as FrequencyPuzzle
			while r.hacking(me) != "" and (r.hacks[r.hacking(me)] as HackSession).puzzle == p:
				r.hack_move(me, {"pos": f.frequency_for_tests()})
				r.tick(1.0 / 30.0)


func test_a_vault_panel_hacks_open_quietly() -> void:
	var s := _setup()
	var r: HeistRules = s.r
	var me: PlayerBody = s.me
	assert_eq(r.hack_target(me).get("panel"), "vault")
	assert_true(HeistSceneScript.hint_line(r, me).contains("HACK"))
	assert_eq(r.start_hack(me), "vault")
	var v := r.hack_view(me)
	assert_eq(v.door, "vault")
	assert_false(JSON.stringify(v).contains((r.hacks.vault as HackSession).puzzle.call("secret_for_tests")), "no code on the phone")
	while r.hacking(me) != "":
		_solve_layer(r, me)
	assert_true((s.b as HeistBuilding).is_open("vault"), "hacked open")
	assert_false(r.alarm, "hacking is quiet")
	assert_eq(r.hacks_done.size(), 1)
	assert_eq(r.hacks_done[0].panel, "vault")
	assert_true(r.evidence.is_empty(), "no prints on a hacked door")
	assert_eq(r.hack_target(me), {}, "nothing left to hack")
	_done(s)


func test_hits_pause_going_down_costs_a_layer_and_a_mate_takes_over() -> void:
	var s := _setup()
	var r: HeistRules = s.r
	var me: PlayerBody = s.me
	r.layout.security = 5   # three layers
	r.start_hack(me)
	var sess: HackSession = r.hacks.vault
	assert_eq(sess.kinds.size(), 3)
	_solve_layer(r, me)
	assert_eq(sess.layer, 1)
	me.damaged.emit(10.0, null)
	assert_true(r.hack_view(me).paused, "a hit pauses the deck")
	var t := sess.time_left
	r.tick(0.5)
	assert_eq(sess.time_left, t)
	me.downed.emit(null)
	assert_eq(r.hacking(me), "", "the downed hacker is off the panel")
	assert_eq(sess.layer, 1, "the broken layer stays broken")
	var mate: PlayerBody = PlayerScene.instantiate()
	add_child(mate)
	mate.global_position = s.outside + Vector3(0, 0.2, 0)
	r.crew.append(mate)
	assert_eq(r.start_hack(mate), "vault")
	assert_eq(r.hacks.vault, sess, "the same panel, the same progress")
	assert_false(r.hack_move(me, {"guess": "1234"}), "only the hacker at the panel moves it")
	mate.queue_free()
	_done(s)


func test_walking_off_unplugs_and_a_failed_code_sets_off_the_alarm() -> void:
	var s := _setup()
	var r: HeistRules = s.r
	var me: PlayerBody = s.me
	r.start_hack(me)
	me.global_position = Rules.FAR
	r.tick(1.0 / 30.0)
	assert_eq(r.hacking(me), "", "walked away: unplugged")
	assert_true(r.hacks.has("vault"), "the panel waits")
	me.global_position = s.outside + Vector3(0, 0.2, 0)
	r.start_hack(me)
	var k := (r.hacks.vault as HackSession).puzzle as CodeCrackPuzzle
	var wrong := ""
	for d in "0123456789":
		if not k.secret_for_tests().contains(d) and wrong.length() < k.length:
			wrong += d
	while not r.alarm:
		r.hack_move(me, {"guess": wrong})
	assert_true(r.alarm_why.contains("panel"))
	assert_false(r.hacks.has("vault"))
	_done(s)


func test_the_server_cleans_hack_moves() -> void:
	assert_eq(ServerMatch.clean_hack_move({"dial": 1.0, "dir": -1, "evil": "x"}), {"dial": 1, "dir": -1})
	assert_eq(ServerMatch.clean_hack_move({"guess": "12345678"}), {})
	assert_eq(ServerMatch.clean_hack_move({"pos": 4.0}), {"pos": 1.0})
	assert_eq(ServerMatch.clean_hack_move("nope"), {})
	assert_eq(ServerMatch.clean_hack_move({"cell": 1e9}), {})


func test_the_result_card_counts_panels() -> void:
	var lines := HeistSceneScript.result_lines({"reason": "escaped", "ok": true, "bags": 2, "bags_total": 4, "path": "quiet", "hacks": 2}, true)
	assert_true(lines.any(func(l: String) -> bool: return l.contains("Panels hacked: 2")))


func test_the_phone_client_passes_views_and_hints_to_the_deck() -> void:
	var c := HeistClientMatch.new()
	var got := []
	c.hack_view_changed.connect(func(v: Dictionary) -> void: got.append(["view", v]))
	c.hack_hint.connect(func(h: Dictionary) -> void: got.append(["hint", h]))
	c._on_event(1, {"type": "hack_view", "view": {"layer": 1}})
	c._on_event(1, {"type": "hack_view", "view": "junk"})
	c._on_event(1, {"type": "hack_hint", "hint": {"dial": 0, "dir": 1}})
	assert_eq(got, [["view", {"layer": 1}], ["view", {}], ["hint", {"dial": 0, "dir": 1}]])
	if c.throwables and c.throwables.get_parent() == null:
		c.throwables.free()   # only added on join
	c.free()


func test_rank_gate_on_city_heists_and_gear_from_rank() -> void:
	assert_eq(HeistRules.rank_needed(0), 1)
	assert_eq(HeistRules.rank_needed(3), 3)
	assert_eq(HeistRules.gear_for_rank(1), {"deck": false, "decoder": false})
	assert_eq(HeistRules.gear_for_rank(3), {"deck": true, "decoder": true})
	var s := _setup()
	var r: HeistRules = s.r
	var me: PlayerBody = s.me
	r.layout.security = 5   # puzzle level 3
	ServerMatch.apply_hacker_ranks(r, {me: "user-1.sig"}, {"user-1": 2})
	assert_eq(r.hack_rank[me], 2)
	assert_eq(r.hack_target(me).get("need_rank"), 3)
	assert_eq(r.start_hack(me), "", "a Regular can't hack a level-3 vault")
	assert_true(HeistSceneScript.hint_line(r, me).contains("rank 3"))
	ServerMatch.apply_hacker_ranks(r, {me: "user-1.sig"}, {"user-1": 3})
	assert_eq(r.start_hack(me), "vault")
	assert_eq((r.hacks.vault as HackSession).hints_left, 1, "a Pro's decoder")
	ServerMatch.apply_hacker_ranks(r, {me: "user-1.sig"}, "junk")
	assert_eq(r.hack_rank[me], 1, "nothing from the city: rank 1")
	_done(s)
