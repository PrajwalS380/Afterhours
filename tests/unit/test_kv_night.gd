extends "res://tests/test_case.gd"
## The real walker in the real lane: stairs, doors, rooms, and people who stand on the ground.


func _night() -> KvNight:
	await get_tree().process_frame
	var n := KvNight.new()
	get_tree().root.add_child(n)
	for i in 3:
		await get_tree().physics_frame
	return n


## Walks along the points. Returns the index of the first one it can't get to, or -1.
func _go(n: KvNight, way: Array, seconds := 40.0) -> int:
	for i in way.size():
		var to: Vector3 = way[i]
		var t := 0.0
		while true:
			var at := n.walker.body.global_position
			var gap := Vector3(to.x - at.x, 0, to.z - at.z)
			if gap.length() < 0.22:
				if absf(at.y - to.y) > 0.5:
					print("   height at point %d: %.2f instead of %.2f" % [i, at.y, to.y])
					return i
				break
			t += 1.0 / 30.0
			if t > seconds:
				print("   stuck on the way to point %d %s at %s" % [i, to, at])
				return i
			n.walker.eye.yaw = atan2(-gap.x, -gap.z)
			n.walker.screen.move = Vector2(0, 1.0 if gap.length() > 0.6 else 0.5)
			await get_tree().physics_frame
	n.walker.screen.move = Vector2.ZERO
	return -1


func test_every_stair_has_a_ramp_that_can_be_walked() -> void:
	var p := KvLanePlan.make()
	var ramps := KvRamps.of(p)
	var steps := p.blocks.filter(func(b: KvLanePlan.Block) -> bool: return b.name.ends_with("step")).size()
	assert_true(ramps.size() >= steps * 0.9, "%d ramps for %d steps" % [ramps.size(), steps])
	for r in ramps:
		var a := rad_to_deg(atan2(r[0].y - r[2].y, Vector2(r[0].x - r[2].x, r[0].z - r[2].z).length()))
		assert_true(a < 45.0, "not steeper than a body can walk: %.0f° at %s" % [a, r[0]])


func test_up_the_lane_to_the_tram() -> void:
	var n: KvNight = await _night()
	n.walker.place(Vector3(70, n.lane.plan.street(70) + 0.05, 0), -PI / 2)
	assert_eq(await _go(n, [Vector3(97.5, n.lane.plan.street(97.5), 0), Vector3(119, n.lane.plan.street(119), 0), Vector3(123, n.lane.plan.street(119.9), 0)]), -1, "24 steps up")
	n.free()


func test_home_to_flat_3a_and_down_again() -> void:
	var n: KvNight = await _night()
	var f: float = n.lane.plan.plot("N3").floor
	n.walker.place(Vector3(19.0, n.lane.plan.street(19.0) + 0.05, 0), PI / 2)
	var up := [Vector3(17.0, n.lane.plan.street(17.0), 0), Vector3(17.0, f, -2.15)]
	for k in 3:
		var y := f + 3.0 * k
		up.append_array([Vector3(15.95, y, -2.2), Vector3(15.95, y + 1.59, -4.8), Vector3(14.9, y + 1.59, -4.8), Vector3(14.9, y + 3.0, -2.2)])
	up.append_array([Vector3(16.9, f + 9.0, -2.2), Vector3(17.1, f + 9.0, -3.25), Vector3(19.0, f + 9.0, -3.25)])
	assert_eq(await _go(n, up), -1, "home")
	up.reverse()
	assert_eq(await _go(n, up), -1, "and down to the street again")
	n.free()


func test_people_use_doors_and_floors_all_night() -> void:
	var p := KvLanePlan.make()
	var w := KvLaneWalk.body(p, 1.5)
	var bad := {}
	var all := KvLanePeople.all()
	for id: String in all:
		var r: KvResident = all[id]
		for m in 1600:
			var at := KvFolk.world(r.where(m * 0.025).at)
			at.y = p.level(at.x, at.z)
			var ok := false
			for y in w.stands(KvLaneWalk.cell(at.x, at.z)):
				ok = ok or absf(y - at.y) < 0.95
			if not ok and bad.size() < 25:
				bad["%s %.0f,%.1f" % [id, at.x, -at.z]] = m * 0.025
	assert_true(bad.is_empty(), "inside walls: %s" % bad)


func test_people_near_you_stand_on_their_floor() -> void:
	var n: KvNight = await _night()
	var worst := [0.0, ""]
	var seen := {}
	for m in 14:
		var x: float = [24.0, 55.0, 95.0][m % 3]
		n.walker.place(Vector3(x, n.lane.plan.street(x) + 0.05, 0), PI / 2)
		n.minute = m * 2.9
		n.folk.max_near = 0                   # everybody new: the clock jumped
		for i in 10:
			await get_tree().physics_frame
		assert_true(n.folk.bodies.is_empty(), "all gone")
		n.folk.max_near = 8
		for i in 75:
			await get_tree().physics_frame
			for id: String in n.folk.bodies:
				var at: Vector3 = n.folk._at[id]
				seen[id] = true
				var off := absf(at.y - float(n.ground(at + Vector3.UP * 0.1).get("y", -99.0)))
				if off > worst[0]:
					worst = [off, "%s %s minute %.1f" % [id, at, n.minute]]
	assert_true(seen.size() >= 6, "met: %s" % [seen.keys()])
	assert_true(worst[0] < 0.35, "off the floor: %s" % [worst])
	n.free()


## Every night brings its own moon; one that is gone must not be called when the phone changes its quality (phone build 460).
func test_a_moon_leaves_nothing_behind() -> void:
	var before := Graphics.tier_changed.get_connections().size()
	for i in 3:
		var m := KvNight.night_moon()
		assert_near(m.directional_shadow_max_distance, 45.0 if Graphics.tier >= 2 else 30.0, 0.01)
		m.free()
	assert_eq(Graphics.tier_changed.get_connections().size(), before, "nobody listens any more")
