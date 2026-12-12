extends "res://tests/test_case.gd"
## A bullet's impact follows what it hits (D-1270): sparks only off metal, dust in the surface's colour, chips and
## splinters, all thrown out of the surface. The map's collision shapes carry their material for this.


func test_map_shapes_know_their_material() -> void:
	var root := Node3D.new()
	add_child(root)
	var batch := GreyboxBatch.new(root, Greybox.new(root))
	batch.box("containers", Vector3.ZERO, Vector3(6, 2.6, 2.4), "container_red")
	batch.box("containers", Vector3(10, 0, 0), Vector3(1, 1, 1), "crate")
	batch.finish()
	var body := root.get_node("collision_containers") as StaticBody3D
	assert_eq(str(body.get_child(0).get_meta("mat", "")), "container_red", "the container's shape knows it is a container")
	assert_eq(ShotFx.surface_of({"collider": body, "shape": 0}), "metal", "a container is metal")
	assert_eq(ShotFx.surface_of({"collider": body, "shape": 1}), "wood", "a crate is wood")
	assert_eq(ShotFx.surface_of({"collider": null}), "concrete", "unknown: concrete")
	root.free()


func test_each_surface_has_its_own_impact() -> void:
	var fx := ShotFx.new()
	add_child(fx)
	var root := Node3D.new()
	add_child(root)
	var body: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	root.add_child(body)
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.set_meta("mat", "iron")
	wall.add_child(cs)
	root.add_child(wall)
	fx.watch([body])
	body.shot_fired.emit({"hit": true, "position": Vector3(0, 1, -5), "damage": 0.0, "collider": wall, "shape": 0,
		"normal": Vector3.BACK})
	assert_true(fx._sparks[0].emitting, "metal sparks")
	assert_false(fx._chips[0].emitting, "metal throws no chips")
	assert_true(fx._dust[0].direction.is_equal_approx(Vector3.BACK), "thrown out of the surface")
	cs.set_meta("mat", "crate")
	body.shot_fired.emit({"hit": true, "position": Vector3(0, 1, -5), "damage": 0.0, "collider": wall, "shape": 0,
		"normal": Vector3.UP})
	assert_false(fx._sparks[1].emitting, "wood doesn't spark")
	assert_true(fx._chips[1].emitting and fx._chips[1].color == ShotFx.IMPACTS.wood[2], "wood splinters")
	assert_true(fx._dust[1].color == ShotFx.IMPACTS.wood[0], "brown dust off wood")
	fx.free()
	root.free()
