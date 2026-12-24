extends "res://tests/test_case.gd"
## Cover that breaks (K-33).

static var _lane: KvLane


func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _cover() -> KvCover:
	await (Engine.get_main_loop() as SceneTree).process_frame
	if _lane == null:
		_lane = KvLane.new()
		_lane.dressed = true
	if not _lane.is_inside_tree():
		_root().add_child(_lane)
	var c := KvCover.new()
	c.setup(_lane)
	_root().add_child(c)
	return c


func _away(c: KvCover) -> void:
	_root().remove_child(_lane)
	c.free()


func _shoot(c: KvCover, from: Vector3, to: Vector3, weight := 1.0) -> Array:
	await (Engine.get_main_loop() as SceneTree).physics_frame
	var way := from.direction_to(to)
	return c.shot(from, way, KvGuns.trace(_root().get_world_3d().direct_space_state, from, way, [], "me"), weight)


func test_a_wall_answers_as_what_it_is() -> void:
	var c := await _cover()
	c.skins.all_of("N8")
	c.skins.all_of("N4")
	var y := _lane.plan.level(94.0, 0.0) + 1.5
	var met := await _shoot(c, Vector3(94, y, -0.4), Vector3(94, y, -2))
	assert_eq(met.map(func(m: Dictionary) -> String: return m.kind), ["plaster"], "the painted wall of N8")
	assert_near((met[0].normal as Vector3).z, 1.0, 0.05, "it looks out to the street")
	assert_true((met[0].colour as Color).get_luminance() > 0.1, "it has the wall's own paint")
	var pane := c.panes.all.filter(func(p: KvPanes.Pane) -> bool: return p.house == "N4")[0] as KvPanes.Pane
	met = await _shoot(c, pane.where.origin + Vector3(0.06, 0.03, 1.2), pane.where.origin + Vector3(0.06, 0.03, 0))
	assert_eq(met[0].kind, "glass", "a window with a pane")
	_away(c)


func test_holes_become_a_broken_place() -> void:
	var c := await _cover()
	c.skins.all_of("N8")
	var y := _lane.plan.level(94.0, 0.0) + 1.5
	var broken := []
	c.broke.connect(func(kind: String, _at: Vector3) -> void: broken.append(kind))
	await _shoot(c, Vector3(94, y, -0.4), Vector3(94, y, -2))
	assert_eq(broken.size(), 0, "one bullet leaves a hole")
	assert_eq(c.holes, 1)
	await _shoot(c, Vector3(94.05, y, -0.4), Vector3(94.05, y, -2))
	assert_eq(broken, ["plaster"], "the second brings the plaster down")
	assert_eq(c.pieces.all.filter(func(p: KvPieces.Piece) -> bool: return p.free).size(), 4, "in four pieces")
	for i in 90:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	var floor_ := _lane.plan.level(94.0, -1.2)
	for p in c.pieces.all:
		if p.free:
			assert_true(p.lies, "it lies still")
			assert_between(p.at.origin.y, floor_ - 0.05, floor_ + 0.5, "on the ground")
	_away(c)


func test_the_same_shots_leave_the_same_holes() -> void:
	var seen := []
	for turn in 2:
		var c := await _cover()
		c.skins.all_of("N8")
		var y := _lane.plan.level(94.0, 0.0) + 1.3
		for i in 12:
			await _shoot(c, Vector3(94, y, -0.2), Vector3(93.6 + 0.07 * i, y + 0.03 * (i % 4), -2))
		seen.append(c._places.duplicate())
		_away(c)
	assert_true(seen[0] == seen[1], "same places, same sizes")


func test_a_pane_cracks_then_falls() -> void:
	var c := await _cover()
	var p := c.panes.all[0]
	var from := p.where * Vector3(0.1, 0.1, 1.0)
	c.panes.shot(from, -p.where.basis.z, 2.0)
	assert_eq(p.shots.size(), 1)
	assert_false(p.gone, "one hole and a star")
	c.panes.shot(from + Vector3(0.1, 0, 0), -p.where.basis.z, 2.0)
	assert_true(p.gone, "the second brings it down")
	assert_eq(c.panes.shot(from, -p.where.basis.z, 2.0).size(), 0, "nothing left to hit")
	assert_eq(c.pieces.all.filter(func(q: KvPieces.Piece) -> bool: return q.free).size(), 12, "splinters")
	_away(c)


func test_never_more_holes_than_places() -> void:
	var c := await _cover()
	var many := c._who.size()
	for i in many + 60:
		c.mark("stone", Vector3(10 + i * 0.3, 3, 0), Vector3.UP, Vector3.RIGHT, Color.GRAY, 1.0, Vector3.DOWN)
	assert_eq(c._who.filter(func(w: Variant) -> bool: return w != null).size(), many)
	assert_true(c._places[59].origin.x > 25.0, "the oldest made room")
	_away(c)


func test_spots_of_old_holes_are_forgotten() -> void:
	var c := await _cover()
	for i in c._who.size() * 3:
		c.mark("plaster", Vector3(i * 1.0, 3, 0), Vector3.BACK, Vector3.RIGHT, Color.GRAY, 1.0, Vector3.FORWARD)
	assert_true(c._spots.size() <= c._who.size(), "%d spots" % c._spots.size())
	_away(c)


func test_nothing_of_it_has_a_body() -> void:
	var c := await _cover()
	assert_eq(c.find_children("*", "CollisionObject3D", true, false).size(), 0, "it decides nothing")
	_away(c)


func test_what_stops_a_bullet() -> void:
	assert_near(KvCover.stops("cloth", 0.01), 1.0, 0.001, "cloth hides, it never stops")
	assert_true(KvCover.stops("wood", 0.03) > 0.5, "a shutter lets most of it through")
	assert_near(KvCover.stops("brick", 0.25), 0.0, 0.001, "a brick wall lets nothing through")


func test_a_gun_held_ahead_of_the_eye_leaves_one_hole() -> void:
	var c := await _cover()
	c.skins.all_of("N8")
	var y := _lane.plan.level(94.0, 0.0) + 1.5
	var at := Vector3(94, y, -1.6)
	var met := c.shot(at + Vector3(0, 0, 0.4), Vector3.FORWARD, {"at": at, "normal": Vector3.BACK, "wall": true, "who": "", "far": 1.1})
	assert_eq(met.size(), 1, "not one for the wall and one for its plain block")
	assert_eq(c.holes, 1)
	_away(c)


func test_nothing_that_flies_is_red_as_blood() -> void:
	var c := await _cover()
	for id in ["S3", "S4", "N4"]:
		c.skins.all_of(id)
	var y := _lane.plan.level(28.0, 0.0)
	for i in 60:
		var from := Vector3(26.0 + i * 0.1, y + 1.4, 0)
		for m: Dictionary in c.skins.along(from, Vector3(0, 0.03 * (i % 9) - 0.1, 1 if i % 2 else -1).normalized(), 3.0):
			var q: Color = m.colour
			assert_true(q.r < 0.12 + 2.6 * maxf(q.g, q.b), "%s at x %.1f is %s" % [m.kind, from.x, q])
	_away(c)


func test_ready_beside_the_game() -> void:
	var c := await _cover()
	c.skins.load_shapes()
	for i in 200:
		c.skins.look_from(Vector3(94, 4.7, 0))
		OS.delay_msec(2)
	c.skins.finish()
	assert_true(c.skins.ready_.size() <= KvSkins.KEPT and c.skins.ready_.has("N8"))
	assert_eq(c.skins.ready_["N8"].size(), KvSkins.parts_of(_lane.houses["N8"]).size(), "all of its parts")
	for i in 200:
		c.skins.look_from(Vector3(8, 2.6, 0))
		OS.delay_msec(2)
	c.skins.finish()
	assert_true(c.skins.ready_.size() <= KvSkins.KEPT + 1, "far houses are forgotten")
	_away(c)
	_lane.free()
	_lane = null
