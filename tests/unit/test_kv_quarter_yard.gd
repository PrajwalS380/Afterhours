extends "res://tests/test_case.gd"
## K-38: every steel box of the yard can be climbed, and one gets down again.

var _lane: KvLane
var _b: PlayerBody
var _tick := 0


func _step(way: Vector3, stick := 1.0, jump := false) -> void:
	var c := InputCommand.new()
	_tick += 1
	c.tick = _tick
	c.yaw = atan2(-way.x, -way.z)
	c.move = Vector2(0, stick)
	if jump:
		c.buttons |= InputCommand.Flag.JUMP
	_b.apply_command(c, 1.0 / 30.0)


func test_every_stack_can_be_climbed_up_and_down() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	_lane = KvLane.new()
	_lane.quarter = true
	_lane.lamps = false
	(Engine.get_main_loop() as SceneTree).root.add_child(_lane)
	_b = preload("res://game/actors/player.tscn").instantiate()
	_b.pace = KvPace.new()
	_b.ways = KvWays.of(_lane.plan)
	(Engine.get_main_loop() as SceneTree).root.add_child(_b)
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	var stacks := {}
	for b: Array in KvQuarterPlan.data().boxes:
		stacks[Vector2(b[0], b[1])] = maxi(stacks.get(Vector2(b[0], b[1]), 0), int(b[2]) + 1)
	var ladders: Array = _lane.plan.climbs.filter(func(l: Array) -> bool: return l[0].x > 0.0)
	assert_eq(_lane.plan.climbs.size() - ladders.size(), 2, "the ship's own two, which test_kv_ship climbs")
	assert_eq(ladders.size(), stacks.size(), "a ladder at every stack")
	for l: Array in ladders:
		var foot: Vector3 = l[0]
		var out: Vector3 = l[2]
		var top: float = l[1].y
		_b.stop_climbing()
		_b.velocity = Vector3.ZERO
		_b.global_position = foot + out * 1.5 + Vector3(0, 0.1, 0)
		var up := false
		for i in 400:
			_step(-out, 0.6)
			if _b.global_position.y > top - 0.1 and not _b.is_mantling() and not _b.is_climbing():
				up = true
				break
		assert_true(up, "up the ladder at %s: stands at %s, top %.2f" % [foot, _b.global_position, top])
		for i in 20:
			_step(-out, 0.6)
		assert_near(_b.global_position.y, top, 0.12, "stands on the steel at %s" % foot)
		for i in 90:                                              # back to the edge
			if ((_b.global_position - foot) * out.abs()).length() < 0.6:
				break
			_step(out, 0.5)
		_step(out, 0.0, true)
		var down := false
		for i in 400:
			_step(-out if _b.is_climbing() else out, -1.0 if _b.is_climbing() else 0.0)
			if _b.global_position.y < foot.y + 0.25 and not _b.is_climbing() and not _b.is_mantling():
				down = true
				break
		assert_true(down, "down again at %s: %s" % [foot, _b.global_position])
	_b.free()
	_lane.free()


func test_the_ladder_grows_with_a_fallen_box() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var plan := KvLanePlan.make(true)
	var crane := KvYardCrane.new()
	crane.plan = plan
	var site: Dictionary = KvYardCrane.drops(plan, 480.0, 5)[0]
	var before := plan.climbs.map(func(l: Array) -> float: return l[1].y)
	crane._climb_on(site, 2.6)
	var grown := 0
	for i in before.size():
		if plan.climbs[i][1].y > before[i] + 0.1:
			grown += 1
			assert_near(plan.climbs[i][1].y, site.y + 2.6, 0.12, "it ends on the new box")
	assert_eq(grown, 1, "one ladder, the one of this stack")
	for n: Node in [crane._jib, crane._load, crane._wires, crane._voice, crane._groan, crane._lamp, crane]:
		n.free()


## Whatever stops a body in the halls and in the yard has a shape: nobody runs against air.
func test_everything_that_stops_a_body_can_be_seen() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var lane := KvLane.new()
	lane.quarter = true
	lane.dressed = true
	lane.solid = false
	(Engine.get_main_loop() as SceneTree).root.add_child(lane)
	var look := lane.quarter_look
	var all := {}
	for q: Array in [[look.yard, "near"], [look.halls, "near"], [look.halls, "things"]]:
		for p: Dictionary in q[0].pieces:
			for m: MeshInstance3D in p[q[1]] if p[q[1]] is Array else [p[q[1]]]:
				for v: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					all[Vector3i(v.floor())] = true
	for b in lane.plan.blocks:
		if (KvBoxYard.covers(b) or KvPortHalls.covers(b)) and b.group not in ["corners"] and b.hi.y > 2.0:
			var seen := false
			for x in range(floori(b.lo.x - 0.1), floori(b.hi.x + 0.1) + 1):
				for y in range(floori(b.lo.y), floori(b.hi.y + 0.1) + 1):
					for z in range(floori(b.lo.z - 0.1), floori(b.hi.z + 0.1) + 1):
						seen = seen or all.has(Vector3i(x, y, z))
			assert_true(seen, "%s at %s is drawn" % [b.name, b.lo])
	for p: Dictionary in look.halls.pieces + look.yard.pieces:
		var box: AABB = p.box
		for x: float in [0.0, 30.0, 70.0]:
			for tier in 3:
				look.halls.look_from(box.end + Vector3(x, 0, 0), tier)
				if p.plain and p.has("things"):
					var in_sight := KvSeen.has(KvSeen.from(box.end + Vector3(x, 0, 0), lane.plan.level), "hall %d" % look.halls.pieces.find(p))
					assert_eq(int(p.plain.visible) + int(p.near[0].visible), int(in_sight), "one version of it, never two, and none only when houses hide it")
		if p.plain and p.has("things"):                      # from the street before it, on all sides where one can stand
			for at: Vector3 in [Vector3(box.get_center().x, 0, box.position.z - 1.5), Vector3(box.get_center().x, 0, box.end.z + 1.5), Vector3(box.position.x - 1.5, 0, box.get_center().z), Vector3(box.end.x + 1.5, 0, box.get_center().z)]:
				at.y = lane.plan.level(at.x, at.z) + 1.7
				look.halls.look_from(at, 1)
				assert_true(p.plain.visible != p.near[0].visible, "beside it it is there: %s" % at)
	lane.free()


## Level 16: the tin corners and one net shed have a roof of their own that can be moved (K-41). On all other nights they cost nothing more.
func test_roofs_can_fly_on_level_16() -> void:
	var was := KvSurviveNight.level
	var corners := 0
	for l: int in [15, 16]:
		KvSurviveNight.level = l
		var lane := KvLane.new()
		lane.plan = KvLanePlan.make(true, "boat", "lies")
		var h := KvPortHalls.new()
		h.setup(lane)
		corners = KvQuarterPlan.data().corners.size()
		assert_eq(h.roofs.size(), corners + 1 if l == 16 else 0)
		for id: String in h.roofs:
			var r: Node3D = h.roofs[id]
			var box := AABB()
			for m: MeshInstance3D in r.get_children():
				var b := m.position
				var a := AABB(m.mesh.get_aabb().position + b, m.mesh.get_aabb().size)
				box = a if box.size == Vector3.ZERO else box.merge(a)
			assert_true(absf(box.get_center().x) < 0.35 and absf(box.get_center().z) < 0.35, "%s turns round its middle: %s" % [id, box])
			assert_true(box.position.y > -0.3 and box.size.y < 1.6, "only the roof: %s" % box)
		h.free()
		lane.free()
	KvSurviveNight.level = was
