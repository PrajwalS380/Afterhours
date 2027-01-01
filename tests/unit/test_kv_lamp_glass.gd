extends "res://tests/test_case.gd"
## K-36: a lamp that a bullet meets bursts, its light goes, and it stays out for the night.

var _lane: KvLane
var _told: Array = []


func _open() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	KvHouse.level = "middle"
	_lane = KvLane.new()
	_lane.dressed = true
	(Engine.get_main_loop() as SceneTree).root.add_child(_lane)
	_lane.lights.set_process(false)
	_told = []
	_lane.lights.shot_out.connect(func(id: String, at: Vector3) -> void: _told.append([id, at]))


func _run(eye: Vector3, seconds := 2.0) -> void:
	for i in int(seconds * 30.0):
		_lane.lights.step(1.0 / 30.0, eye)


func _lamp(n: int) -> Dictionary:
	return _lane.lights.lamps[n - 1]


func _from_street(at: Vector3) -> Vector3:
	return Vector3(at.x + 3.0, _lane.plan.street(at.x + 3.0) + 1.5, 0.0)


func test_each_lamp_can_be_hit_and_a_miss_is_a_miss() -> void:
	await _open()
	var plan := _lane.plan
	for n: int in KvLampGlass.TARGETS:
		var at := KvLampGlass.middle(plan, n)
		var from := _from_street(at)
		var way := from.direction_to(at)
		assert_true(n in KvLampGlass.hit(plan, from, at + way * 0.5), "lamp %d can be hit" % n)
		assert_false(n in KvLampGlass.hit(plan, from, from.lerp(at, 0.8)), "the bullet stops before lamp %d" % n)
		var beside := way.cross(Vector3.RIGHT).normalized() * (float(KvLampGlass.TARGETS[n][0]) + 0.05)
		assert_false(n in KvLampGlass.hit(plan, from + beside, at + way + beside), "5 cm past lamp %d" % n)
	assert_true(KvLampGlass.hit(KvLanePlan.make(), _from_street(KvLampGlass.middle(plan, 10)), KvLampGlass.middle(plan, 10)) == [10], "the plan alone says the same: a server has no lamps")
	_lane.free()


func test_its_light_goes_and_no_meter_brings_it_back() -> void:
	await _open()
	var lights := _lane.lights
	var l := _lamp(10)
	var under := Vector3(l.at.x, _lane.plan.street(l.at.x) + 1.6, 0.0)
	_run(under)
	assert_true(l.node.visible and l.shown > 0.5, "it burns")
	var from := _from_street(l.at)
	assert_eq(lights.shot(from, l.at + from.direction_to(l.at)), PackedStringArray(["lane/lamp/10"]))
	assert_eq(_told.size(), 1)
	assert_true(_told[0][0] == "lane/lamp/10" and _told[0][1].distance_to(l.at) < 0.1, "told once, with its place")
	lights.step(0.01, under)
	assert_true(l.shown > 1.0, "an arc for a blink")
	_run(under, 0.3)
	assert_true(l.level == 0.0 and not l.node.visible, "dark")
	assert_near(l.light.get_luminance(), 0.0, 0.001, "rain and fog below it too")
	lights.dim("line/city", 1.0)
	lights.dim("lane/lamp/10", 1.0)
	lights.flicker("lane/lamp/10", "restless", 3.0)
	_run(under, 1.0)
	assert_true(l.level == 0.0 and not l.node.visible, "and it stays dark")
	assert_eq(lights.shot(from, l.at + from.direction_to(l.at)).size(), 0, "it bursts only once")
	assert_eq(lights.gone(), PackedStringArray(["lane/lamp/10"]))
	assert_true(_lamp(9).level == 1.0, "its neighbour burns on")
	lights.mend()
	_run(under, 1.0)
	assert_true(l.level == 1.0 and lights.gone().is_empty() and lights.glass.shards.multimesh.visible_instance_count == 0, "a new night is whole")
	_lane.free()


func test_a_phone_that_follows_a_server_waits_for_its_word() -> void:
	await _open()
	var lights := _lane.lights
	lights.decides = false
	var l := _lamp(4)
	assert_eq(lights.shot(_from_street(l.at), l.at).size(), 0, "a shot breaks nothing here")
	assert_true(lights.put_out(l.id) and not lights.put_out(l.id), "the server's word does, once")
	assert_true(lights.put_out("lane/lamp/3", Vector3.ZERO, true), "and quietly for who comes late")
	assert_eq(_told.size(), 1, "nothing is told of what was long ago")
	assert_false(lights.put_out("lane/lamp/14"), "a fire isn't a lamp")
	assert_false(lights.put_out("nobody"), "nor is nobody")
	_run(l.at, 0.5)
	assert_true(l.level == 0.0 and _lamp(3).level == 0.0)
	_lane.free()


func test_it_can_be_hit_where_the_wind_has_it() -> void:
	await _open()
	var lights := _lane.lights
	var l := _lamp(10)
	lights.look.swing(3.0, 15.0, 1.0)
	var off: Vector3 = lights.look.moved()[10]
	assert_between(off.length(), 0.15, 0.6, "the storm moves it")
	for n: int in KvLampLook.HANGS:
		var cord: float = KvLampLook.HANGS[n]
		assert_near((Vector3(0, -cord, 0) + (lights.look.moved()[n] as Vector3)).length(), cord, 0.001, "the cord of lamp %d keeps its length" % n)
	assert_true(KvLampGlass.hit(_lane.plan, _from_street(l.at), l.at + off, {}, 0.6) == [10], "who doesn't know the wind is generous")
	assert_eq(lights.shot(_from_street(l.at), l.at + off), PackedStringArray([l.id]))
	assert_true(_told[0][1].distance_to(l.at + off) < 0.01, "it bursts where one sees it")
	_lane.free()


func test_the_pieces_land_on_the_ground_between_the_walls() -> void:
	await _open()
	for n: int in KvLampGlass.TARGETS:
		_lane.lights.put_out("lane/lamp/%d" % n, Vector3(0.6, 0.1, 0.79 * signf(sin(n))))
	var g := _lane.lights.glass
	var mm := g.shards.multimesh
	assert_true(mm.visible_instance_count == mm.instance_count and g.shards.get_child_count() == 0, "all in one draw")
	for n: int in g.falls:
		for f: Array in g.falls[n]:
			var end: Vector3 = f[0] + f[1] * f[2] - Vector3(0, 4.9 * f[2] * f[2], 0)
			assert_between(f[2], 0.05, 2.2)
			assert_near(end.y, _lane.plan.level(end.x, end.z) + 0.006, 0.05, "a piece of lamp %d lies on the stones" % n)
			if end.x < 41.0 or end.x > 52.0:
				assert_true(absf(end.z) < KvLanePlan.HALF, "lamp %d: between the walls" % n)
	_lane.free()


func test_a_bullet_of_the_guns_does_it() -> void:
	await _open()
	var guns := KvGuns.new()
	guns.lamps = _lane.lights
	_lane.add_child(guns)
	var at: Vector3 = _lamp(18).at
	var from := Vector3(at.x - 6.0, at.y - 1.5, 0.0)
	var way := from.direction_to(at)
	guns.fire("revolver", from, way, {"at": from + way * 12.0, "normal": -way, "wall": false, "who": "", "far": 12.0}, Vector3.INF)
	assert_eq(_lane.lights.gone(), PackedStringArray(["lane/lamp/18"]))
	_lane.free()


func test_the_street_lamps_of_the_port_quarter_break_too() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	KvLanePlan.make(true)
	_lane = KvLane.new()
	_lane.quarter = true
	_lane.dressed = true
	_lane.solid = false
	(Engine.get_main_loop() as SceneTree).root.add_child(_lane)
	var lights := _lane.lights
	lights.set_process(false)
	var plan := _lane.plan
	var bare := KvLanePlan.make(true)
	var all: Array = KvLampGlass.all(plan).filter(func(n: int) -> bool: return n < KvTownLamps.FROM)
	assert_eq(all.size(), KvLampGlass.TARGETS.size() + KvQuarterPlan.data().lamps.size())
	assert_true(all.size() <= KvLampGlass.MOST, "the shader has room for them")
	for n: int in all:
		if n < KvQuarterLamps.FROM:
			continue
		var id := "quarter/lamp/%d" % (n - KvQuarterLamps.FROM)
		var at := KvLampGlass.middle(plan, n)
		var from := Vector3(at.x + 4.0, at.y - 3.0, at.z + 1.0)
		var way := from.direction_to(at)
		assert_eq(KvLampGlass.hit(bare, from, at + way), [n], "a server with the plan alone knows " + id)
		assert_false(n in KvLampGlass.hit(plan, from + Vector3(0, 0, 0.6), at + way + Vector3(0, 0, 0.6)), "60 cm beside " + id)
		assert_eq(lights.shot(from, at + way), PackedStringArray([id]))
		assert_false(lights.put_out("lane/lamp/%d" % n), "the same lamp under its number")
		for f: Array in lights.glass.falls[n]:
			var end: Vector3 = f[0] + f[1] * f[2] - Vector3(0, 4.9 * f[2] * f[2], 0)
			assert_near(end.y, plan.level(end.x, end.z) + 0.006, 0.05, "a piece of %s lies on the stones" % id)
			assert_false(KvQuarterPlan.closed(end.x, end.z), "and not in a house")
	_run(Vector3(36, 5, 78), 0.5)
	lights.quarter._process(0.0)
	var glow: PackedFloat32Array = lights.quarter.things.material_override.get_shader_parameter("glow")
	assert_eq(glow[0], -1.0, "its glass isn't drawn any more")
	var paint: PackedVector4Array = lights.quarter.pools.material_override.get_shader_parameter("lamps")
	assert_true(paint[0].w == 0.0 and paint[5].w == 0.0, "and the light on the ground is gone")
	_lane.free()
