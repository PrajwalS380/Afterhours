extends "res://tests/test_case.gd"
## Clue Hunt rules (SYS-M4) on the real Harbour map: seeded clue spots, drop on down, steals, holder reveal timing,
## securing by extraction and the extra result rows.

const PlayerScene := preload("res://game/actors/player.tscn")

var _map: HarbourMap
var _bodies: Array[PlayerBody] = []
var _rules: ClueHuntRules


func _setup(seed_value := 5) -> void:
	if _map == null:
		_map = HarbourMap.new()
		add_child(_map)
		_map.build(2026)
	for b in _bodies:
		b.free()
	_bodies.clear()
	for n in get_tree().root.find_children("*", "Courier", true, false):
		n.free()
	for n in get_tree().get_nodes_in_group("loot"):
		n.free()
	if _rules:
		_rules.free()
	for team in 2:
		for i in 2:
			var b: PlayerBody = PlayerScene.instantiate()
			b.team = team
			b.display_name = "T%d-%d" % [team, i]
			b.shooter_id = _bodies.size() + 1
			_map.add_child(b)
			b.global_position = HarbourMap.INSERTIONS[team] + Vector3(i * 2, 0, 0)
			_bodies.append(b)
	_rules = ClueHuntRules.new()
	add_child(_rules)
	_rules.set_physics_process(false)   # the test drives time itself
	_rules.start(seed_value, _bodies, _map)
	await get_tree().physics_frame


func _clue_items() -> Array:
	return get_tree().get_nodes_in_group("loot").filter(func(n): return n is LootItem and n.item_id == "clue")


func _advance(seconds: float) -> void:
	for i in int(seconds * 10.0):
		_rules.step(0.1)


## Puts a clue straight into a body's hands (as if picked up at the spawn spot).
func _give(b: PlayerBody, id: String, kind := "phone") -> void:
	b.carried_clues.append({"id": id, "kind": kind, "from_team": -1})


func test_five_seeded_clues_with_search_circles() -> void:
	await _setup(5)
	var items := _clue_items()
	assert_eq(items.size(), ClueHuntConfig.CLUE_COUNT, "4 rule clues + 1 herring")
	var first: Array = items.map(func(l): return l.global_position)
	for i in first.size():
		for j in range(i + 1, first.size()):
			assert_true(first[i].distance_to(first[j]) >= ClueHuntConfig.MIN_SPACING * 0.5, "clues are spread out")
	assert_eq(_rules.search_areas.size(), ClueHuntConfig.CLUE_COUNT)
	for a in _rules.search_areas:
		var l: LootItem = items.filter(func(x): return x.clue_id == a.clue_id)[0]
		assert_true(l.global_position.distance_to(a.pos) <= ClueHuntConfig.SEARCH_JITTER + 0.01, "the clue is inside its circle")
		assert_true(a.radius > ClueHuntConfig.SEARCH_JITTER, "circle bigger than the jitter")
	await _setup(5)
	assert_eq(_clue_items().map(func(l): return l.global_position), first, "same seed → same spots (server and phones agree)")


func test_case_drops_are_used_when_given() -> void:
	if _rules:
		_rules.free()
		_rules = null
	for n in get_tree().get_nodes_in_group("loot"):
		n.free()
	_rules = ClueHuntRules.new()
	_rules.drops = [{"clueId": "x9", "kind": "footage", "spawnTag": "camera_box"}]
	add_child(_rules)
	_rules.set_physics_process(false)
	if _map == null:
		_map = HarbourMap.new()
		add_child(_map)
		_map.build(2026)
	_rules.start(3, _bodies, _map)
	var items := _clue_items()
	assert_eq(items.size(), 1)
	assert_eq(items[0].clue_id, "x9")
	assert_eq(items[0].clue_kind, "footage")


func test_down_drops_clues_and_a_rival_steals_them() -> void:
	await _setup()
	var carrier := _bodies[0]
	var rival := _bodies[2]
	_give(carrier, "c1")
	_give(carrier, "c2", "key")
	var at := carrier.global_position
	carrier.take_hit(150.0, "torso", null)   # downed (teammate is standing)
	assert_true(carrier.is_downed())
	assert_true(carrier.carried_clues.is_empty(), "a down drops everything")
	var dropped := _clue_items().filter(func(l): return l.global_position.distance_to(at) < 2.0)
	assert_eq(dropped.size(), 2)
	var stolen := []
	_rules.clue_picked.connect(func(_b, c, s): if s: stolen.append(c.id))
	rival.global_position = at
	rival._auto_pickup(0)
	assert_eq(rival.carried_clues.size(), 2)
	assert_eq(_rules.steals, 2, "both count as taken from a rival")
	assert_eq(stolen.size(), 2)


func test_holder_reveal_timing() -> void:
	await _setup()
	_give(_bodies[0], "c1")
	_advance(5.0)
	assert_false(_rules.revealed(0), "one clue: not shown")
	_give(_bodies[1], "c2")
	_advance(1.0)
	assert_true(_rules.revealed(0), "two clues across the duo: shown")
	_advance(ClueHuntConfig.REVEAL_FIRST - 2.0)
	assert_true(_rules.revealed(0), "for the first 60 s")
	_advance(3.0)
	assert_false(_rules.revealed(0), "then hidden")
	_advance(ClueHuntConfig.REVEAL_EVERY - 5.0)
	assert_false(_rules.revealed(0), "hidden for the 90 s gap")
	_advance(5.0)
	assert_true(_rules.revealed(0), "shown again 90 s after the first reveal ended")
	_advance(ClueHuntConfig.REVEAL_SHOW + 1.0)
	assert_false(_rules.revealed(0), "only for 10 s")
	var a: Dictionary = _rules.alerts.filter(func(x): return x.kind == "clue").back() if not _rules.alerts.is_empty() else {}
	assert_true(a.is_empty(), "no stale clue alerts")


func test_reveal_follows_the_holder() -> void:
	await _setup()
	_give(_bodies[0], "c1")
	_give(_bodies[0], "c2")
	_advance(1.0)
	_bodies[0].global_position += Vector3(5, 0, 0)
	_advance(0.2)
	var a: Dictionary = _rules.alerts.filter(func(x): return x.kind == "clue")[0]
	assert_true(a.pos.distance_to(_bodies[0].global_position) < 0.01, "the alarm marks the person, not the place")


func test_extraction_secures_and_results_count_clues() -> void:
	await _setup()
	_give(_bodies[2], "c3")
	_give(_bodies[2], "c4")
	_rules.player_extracted.emit(_bodies[2], "boat_1")
	assert_true(_bodies[2].carried_clues.is_empty())
	assert_eq(_rules.secured, {"c3": 1, "c4": 1})
	_rules._end()
	var r := _rules.results
	assert_eq(r.mode, "clue_hunt")
	assert_eq(r.clues_secured, 2)
	assert_eq(r.clue_events[0].type, "clue_secured")
	for row in r.teams:
		assert_eq(row.clues, 2 if row.team == 1 else 0)


func test_clean_drops_keeps_only_safe_entries() -> void:
	var raw := [{"clueId": "c1", "kind": "phone", "spawnTag": "street_bench"}, {"clueId": "bad id!", "kind": "phone"},
		{"clueId": "c2", "kind": "bazooka"}, "junk", {"clueId": "c3", "kind": "key"}]
	var out := ClueHuntRules.clean_drops(raw)
	assert_eq(out.size(), 2)
	assert_eq(out[1], {"clueId": "c3", "kind": "key", "spawnTag": ""})
	assert_eq(ClueHuntRules.clean_drops("nope"), [])


func test_hud_text() -> void:
	assert_eq(ClueHuntRules.hud_text(0, 0, false), "")
	assert_eq(ClueHuntRules.hud_text(1, 0, false), "Clues: you 1 · partner 0")
	assert_eq(ClueHuntRules.hud_text(1, 1, false), "Clues: you 1 · partner 1 · get out to secure them")
	assert_eq(ClueHuntRules.hud_text(2, 1, true), "Clues: you 2 · partner 1 · you're on everyone's map")
