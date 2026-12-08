extends "res://tests/test_case.gd"
## LC-002 (D-1055): realism stays off on servers/tests/Low phones, and puddles mirror the nearest lamps that are on.

var _root: Node3D


func _setup() -> void:
	_root = Node3D.new()
	add_child(_root)


func _cleanup() -> void:
	remove_child(_root)
	_root.free()


func _lamp(at: Vector3, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_energy = energy
	_root.add_child(l)
	l.global_position = at
	return l


func test_headless_builds_keep_the_plain_look() -> void:
	_setup()
	assert_false(Greybox.use_realism(), "servers and tests never build the heavy materials")
	var g := Greybox.new(_root)
	assert_false(g.realistic)
	assert_true(g.material_for("road") is StandardMaterial3D, "plain material when not realistic")
	_cleanup()


func test_nearest_lamps_sorted_and_cut_lamps_skipped() -> void:
	_setup()
	var far := _lamp(Vector3(40, 3, 0), 3.0)
	var near := _lamp(Vector3(5, 3, 0), 3.0)
	var off := _lamp(Vector3(1, 3, 0), 0.0)
	var hidden := _lamp(Vector3(2, 3, 0), 3.0)
	hidden.visible = false
	var lights: Array[Light3D] = [far, near, off, hidden]
	var got := RoadLights.nearest(lights, Vector3.ZERO, 4)
	assert_eq(got.size(), 2, "lamps that are off or hidden don't light puddles")
	assert_eq(got[0].pos, near.global_position, "closest first")
	assert_eq(RoadLights.nearest(lights, Vector3.ZERO, 1).size(), 1, "capped at the count the shader takes")
	_cleanup()
