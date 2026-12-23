extends "res://tests/test_case.gd"
## K-21: the flood of the first lane.

const BOAT := 1.75                           ## width of a boat that has to pass
const DRAUGHT := 0.25


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _flood(plan: KvLanePlan) -> KvFlood:
	var wet := KvWet.new()
	wet.setup(plan, [])
	_tree().root.add_child(wet)
	var f := KvFlood.new()
	f.setup(plan, wet)
	wet.add_child(f)
	f.set_process(false)
	return f


func test_no_living_floor_is_under_water() -> void:
	var p := KvLanePlan.make()
	for h: Dictionary in p.data.plots:
		if h.id == "S1":                         # the slipway is meant to flood
			assert_true(h.floor < KvFlood.HIGHEST)
			continue
		assert_true(h.floor >= KvFlood.HIGHEST, "%s lies at %.2f" % [h.id, h.floor])


## How far up the lane a boat gets before it touches the ground or a wall.
func _boat_gets_to(p: KvLanePlan, level: float) -> float:
	var x := -3.0
	while x < 60.0:
		var free := []                                 # what's in the way between keel and 80 cm above the water
		for b in p.blocks:
			if b.lo.x < x + 0.1 and b.hi.x > x - 0.1 and b.lo.z < KvLanePlan.HALF and b.hi.z > -KvLanePlan.HALF and b.bottom(x, 0.0) < level + 0.8 and b.top(x, 0.0) > level - DRAUGHT + 0.001:
				free.append(Vector2(b.lo.z, b.hi.z))
		free.append_array([Vector2(-99, -KvLanePlan.HALF), Vector2(KvLanePlan.HALF, 99)])
		free.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var widest := 0.0
		var end: float = free[0].y
		for q: Vector2 in free:
			widest = maxf(widest, q.x - end)
			end = maxf(end, q.y)
		if widest < BOAT:
			return x
		x += 0.1
	return x


func test_a_boat_passes_as_far_as_the_plan_says() -> void:
	var p := KvLanePlan.make()
	var high := _boat_gets_to(p, KvFlood.HIGHEST)
	var after := _boat_gets_to(p, KvFlood.AFTER)
	for q: Array in KvFlood.FLOATS:                    # the moored ones lie beside the way
		if q[7] == 1 and q[0].begins_with("boat"):
			assert_true(absf(q[2]) - 0.78 > 1.4, "%s lies in the way" % q[0])
			for b in p.blocks:
				assert_true(b.lo.x > q[1] + 2.0 or b.hi.x < q[1] - 2.0 or b.lo.z > q[2] + 0.7 or b.hi.z < q[2] - 0.7 or b.lo.y > 3.6 or b.top(q[1], q[2]) < KvFlood.AFTER - 0.17, "%s lies in %s %s" % [q[0], b.group, b.name])
	print("   a boat gets to %.1f m at 3.2 m, to %.1f m at 2.9 m" % [high, after])
	assert_true(high >= 20.0, "at 3.2 m a boat stops at %.1f" % high)
	assert_true(after >= 9.9, "at 2.9 m a boat stops at %.1f" % after)


func test_two_drawings_on_low() -> void:
	await _tree().process_frame
	var f := _flood(KvLanePlan.make())
	f.stand_at(3.2)
	var draws := 0
	for m: MeshInstance3D in [f] + f.find_children("*", "MeshInstance3D", true, false):
		draws += m.mesh.get_surface_count()
	assert_eq(draws, 2)
	assert_true(f.mesh.surface_get_array_index_len(0) / 3 < 3000, "water")
	assert_true(f.mesh.surface_get_array_index_len(1) / 3 < 11000, "things")
	Graphics.tier_changed.emit(Graphics.tier)
	assert_eq(f.get_surface_override_material_count(), 2)
	f.get_parent().free()


func test_it_rises_slowly_and_leaves_its_line() -> void:
	await _tree().process_frame
	var p := KvLanePlan.make()
	var f := _flood(p)
	assert_true(not f.visible, "dry nights have no water")
	assert_eq(f.deep(Vector3(5, p.street(5), 0)), 0.0)
	f.weather({"flood": 3.2, "wind": 14.0})
	var last := 0.0
	for i in 30 * 200:
		f._wet.step(1.0 / 30)
		f.step(1.0 / 30)
		assert_true(f.level - last <= KvFlood.RISE / 30 + 0.0001, "no jump") if f.level - last > KvFlood.RISE / 30 + 0.0001 else null
		last = f.level
	assert_near(f.level, 3.2, 0.001)
	assert_near(f.deep(Vector3(0.1, p.street(0.1), 0)), 0.8, 0.07, "80 cm at the foot")
	assert_eq(f.deep(Vector3(33, p.street(33), 0)), 0.0, "dry from 32 m on")
	f.weather({"flood": 0.0})
	for i in 30 * 200:
		f.step(1.0 / 30)
	assert_near(f.level, 0.0, 0.001)
	assert_near(f.was, 3.2, 0.001, "the line on the walls stays")
	assert_true(f.visible, "and what it carried lies in the street")
	f.leave()
	assert_near(f.level, 2.9, 0.001)
	f.weather({"flood": 0.0})
	f.step(1.0)
	assert_near(f.level, 2.9, 0.001, "this water stays for good")
	f.get_parent().free()


func test_waves_stay_under_six_centimetres() -> void:
	await _tree().process_frame
	var f := _flood(KvLanePlan.make())
	f.state.wind = 40.0
	var most := 0.0
	for t in 400:
		f._wet.clock = t * 0.37
		most = maxf(most, absf(f.wave(t % 23 * 0.9, sin(t) * 1.5, 1.0)))
	assert_true(most <= 0.06 and most > 0.03, "%.3f m" % most)
	assert_eq(f.wave(3, 0, 0.0), 0.0, "none where it ends")
	f.get_parent().free()


## Twenty kinds of things, and none of them swims into a wall. Boats leave room for a boat.
func test_things_float_where_there_is_room() -> void:
	await _tree().process_frame
	var p := KvLanePlan.make()
	var f := _flood(p)
	var kinds := {}
	for q: Array in KvFlood.FLOATS:
		if q[7] != 1:
			kinds[q[0]] = true
	assert_true(kinds.size() >= 20, "%d kinds: %s" % [kinds.size(), kinds.keys()])
	f.stand_at(3.2)
	for i in KvFlood.FLOATS.size():
		var q: Array = KvFlood.FLOATS[i]
		if q[7] == 1:
			continue
		for t in 60:
			f._wet.clock = t * 13.0
			var at := f.float_at(i)
			for b in p.blocks:
				var hits: bool = b.group != "ground" and at.x > b.lo.x - 0.1 and at.x < b.hi.x + 0.1 and at.z > b.lo.z - 0.1 and at.z < b.hi.z + 0.1 and at.y + 0.1 > b.bottom(at.x, at.z) and at.y + 0.1 < b.top(at.x, at.z)
				if hits:
					assert_true(false, "%s (%d) swims into %s %s at %s" % [q[0], i, b.group, b.name, at])
					t = 60
					break
	f.get_parent().free()


func test_the_plank_way_carries_people() -> void:
	await _tree().process_frame
	var p := KvLanePlan.make()
	var f := _flood(p)
	f.leave()
	await _tree().physics_frame
	await _tree().physics_frame
	for x: float in [10.4, 12.0, 14.0, 16.0, 18.5]:
		var hit := f.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 5, -1.2), Vector3(x, 1, -1.2)))
		assert_true(not hit.is_empty() and hit.position.y > KvFlood.AFTER - 0.01, "%.1f: a dry step above the water" % x)
	f.get_parent().free()
