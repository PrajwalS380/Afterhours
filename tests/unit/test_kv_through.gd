extends "res://tests/test_case.gd"
## Bullets behind thin cover (D-1840).

const PEOPLE := [["p0", Vector3(6, 0, 0), Vector3(6, 1.6, 0)]]
var _box: StaticBody3D


class Made extends KvSkins:
	var kind := "wood"
	func _init() -> void:
		pass
	func of_body(_b: Object, _s: int) -> Dictionary:
		return {"kind": kind}


func _wall(thick: float) -> PhysicsDirectSpaceState3D:
	_box = StaticBody3D.new()
	_box.collision_layer = 1
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(thick, 4, 4)
	c.shape = b
	_box.add_child(c)
	add_child(_box)
	_box.global_position = Vector3(3, 500, 0)
	await _tree().physics_frame
	await _tree().physics_frame
	return _box.get_world_3d().direct_space_state


func _through(space: PhysicsDirectSpaceState3D, kind: String, weight: float) -> float:
	var m := Made.new()
	m.kind = kind
	var up := Vector3.UP * 500.0
	var legs := KvThrough.trace(space, Vector3(0, 1.2, 0) + up, Vector3.RIGHT, [["p0", PEOPLE[0][1] + up, PEOPLE[0][2] + up]], "me", 50.0, weight, m)
	assert_true(legs[0].wall, "the first is always where the whole bullet arrives")
	var last: Dictionary = legs[-1]
	if last.who != "":
		assert_near(last.far, 5.8, 0.15, "counted from the gun")
	return last.left if last.who == "p0" else 0.0


func test_a_door_hides_but_does_not_save() -> void:
	var space := await _wall(0.04)
	assert_near(_through(space, "wood", 1.0), 0.56, 0.03, "a revolver")
	assert_near(_through(space, "wood", 2.0), 0.78, 0.03, "a rifle")
	assert_eq(_through(space, "wood", 0.35), 0.0, "balls stay in it")
	assert_near(_through(space, "cloth", 1.0), 1.0, 0.01)
	_box.queue_free()


func test_a_wall_stops_everything() -> void:
	var space := await _wall(0.24)
	assert_eq(_through(space, "brick", 2.0), 0.0)
	_box.queue_free()
	space = await _wall(1.5)
	assert_eq(_through(space, "cloth", 2.0), 0.0, "whatever it is: too deep")
	_box.queue_free()


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree
