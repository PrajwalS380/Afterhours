extends "res://tests/test_case.gd"
## SYS-W3: the cell grid and the cell loader (rings, background loads, grace period, jumps, memory budget).

const PROP := "user://stream_test_prop.tscn"
const BIG := "user://stream_test_big.tscn"


func _prop_scene(path: String, size: float) -> void:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * size
	mi.mesh = bm
	mi.visibility_range_end = 55.0
	mi.visibility_range_end_margin = 5.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, path)
	root.free()


## A dressing root with a small and a big prop in each of 7 cells along +x (x = 50, 150 … 650).
func _dressing() -> Node3D:
	_prop_scene(PROP, 0.5)
	_prop_scene(BIG, 3.0)
	var root := Node3D.new()
	for i in 7:
		for path in [PROP, BIG]:
			var n: Node3D = (load(path) as PackedScene).instantiate()
			n.position = Vector3(50 + i * 100, 0, 50 + (0.0 if path == PROP else 10.0))
			root.add_child(n)
	var landmark := MeshInstance3D.new()      # not a model instance: never streamed
	landmark.mesh = BoxMesh.new()
	root.add_child(landmark)
	return root


func _loader(at: Vector3) -> Array:
	var root := _dressing()
	var focus := Node3D.new()
	focus.position = at
	add_child(focus)
	var l := CellLoader.new()
	l.tier = 1                                 # full ring 1, reduced ring 2
	l.focus = focus
	add_child(l)
	l.set_process(false)
	var taken := l.adopt(root)
	root.free()
	return [l, focus, taken]


func _settle(l: CellLoader, frames := 60) -> void:
	for i in frames:
		l.step(1.0 / 30.0)
		await get_tree().process_frame


func test_cell_math() -> void:
	assert_eq(CellGrid.cell_of(Vector3(50, 0, 50)), Vector2i(0, 0))
	assert_eq(CellGrid.cell_of(Vector3(-1, 0, 199)), Vector2i(-1, 1))
	assert_eq(CellGrid.cell_centre(Vector2i(1, 2)), Vector3(150, 0, 250))
	assert_eq(CellGrid.level_for(Vector2i(1, 1), Vector3(50, 0, 50), Vector3.ZERO, 1, 2), CellGrid.FULL)
	assert_eq(CellGrid.level_for(Vector2i(2, 0), Vector3(50, 0, 50), Vector3.ZERO, 1, 2), CellGrid.REDUCED)
	assert_eq(CellGrid.level_for(Vector2i(3, 0), Vector3(50, 0, 50), Vector3.ZERO, 1, 2), CellGrid.IMPOSTOR)


func test_fast_travel_loads_ahead() -> void:
	# A car at 25 m/s heading +x reaches x = 125 (cell 1) in 3 s: cell 2 is full ahead of time; on foot it is not.
	assert_eq(CellGrid.level_for(Vector2i(2, 0), Vector3(50, 0, 50), Vector3(25, 0, 0), 1, 2), CellGrid.FULL)
	assert_eq(CellGrid.level_for(Vector2i(2, 0), Vector3(50, 0, 50), Vector3(6, 0, 0), 1, 2), CellGrid.REDUCED)


func test_budget_phones_get_smaller_rings() -> void:
	assert_true(CellGrid.rings_for(0)[1] < CellGrid.rings_for(2)[1], "Low streams less than High")
	assert_eq(CellGrid.rings_for(9), CellGrid.rings_for(2), "out-of-range tiers clamp")


func test_adopt_takes_only_model_instances() -> void:
	var r := await _loader(Vector3(50, 0, 50))
	var l: CellLoader = r[0]
	assert_eq(r[2], 14, "7 cells × 2 props")
	assert_eq(l.cells.size(), 7)
	l.queue_free()
	(r[1] as Node).queue_free()


func test_rings_around_the_player() -> void:
	var r := await _loader(Vector3(50, 0, 50))
	var l: CellLoader = r[0]
	await _settle(l)
	var c0: CellLoader.Cell = l.cells["0_0"]
	assert_eq(c0.level, CellGrid.FULL)
	assert_eq((l.cells["1_0"] as CellLoader.Cell).level, CellGrid.FULL)
	assert_eq((l.cells["2_0"] as CellLoader.Cell).level, CellGrid.REDUCED)
	assert_eq((l.cells["4_0"] as CellLoader.Cell).level, CellGrid.IMPOSTOR)
	assert_eq(l.shown_props(), 2 + 2 + 1, "two full cells, the big prop of one reduced cell")
	var shown: MeshInstance3D = c0.node.get_child(0).get_child(0)
	assert_eq(shown.visibility_range_end, 55.0, "the dressing's draw distance is kept")
	l.queue_free()
	(r[1] as Node).queue_free()


func test_walking_streams_in_and_leaving_waits() -> void:
	var r := await _loader(Vector3(50, 0, 50))
	var l: CellLoader = r[0]
	var focus: Node3D = r[1]
	await _settle(l)
	focus.position = Vector3(450, 0, 50)        # walk on to cell 4 (in steps: not a jump)
	for x in range(60, 460, 10):
		focus.position.x = x
		l.step(0.1)
	await _settle(l, 30)
	assert_eq((l.cells["4_0"] as CellLoader.Cell).level, CellGrid.FULL, "the new cell streamed in")
	assert_eq((l.cells["0_0"] as CellLoader.Cell).level, CellGrid.FULL, "the old one waits out the grace period")
	for i in 120:
		l.step(0.1)
	assert_eq((l.cells["0_0"] as CellLoader.Cell).level, CellGrid.IMPOSTOR, "then it is let go")
	assert_true(l.last_frame_ms < 50.0, "no hitch")
	l.queue_free()
	focus.queue_free()


func test_a_jump_builds_the_target_cell_first() -> void:
	var r := await _loader(Vector3(50, 0, 50))
	var l: CellLoader = r[0]
	var focus: Node3D = r[1]
	await _settle(l, 5)
	focus.position = Vector3(650, 0, 50)        # respawn across the map
	l.step(1.0 / 30.0)
	assert_eq((l.cells["6_0"] as CellLoader.Cell).level, CellGrid.FULL, "built in the same frame")
	l.queue_free()
	focus.queue_free()


func test_without_a_screen_models_load_one_at_a_time() -> void:
	# D-3007: the headless renderer breaks when two threads load pictures at once.
	assert_true(CellLoader.one_at_a_time, "tests have no screen")
	var r := await _loader(Vector3(50, 0, 50))
	var l: CellLoader = r[0]
	var focus: Node3D = r[1]
	l.step(1.0 / 30.0)                          # the start loads its rings at once
	l._scenes.clear()                           # …and now everything has to come from the background again
	var most := 0
	for x in range(60, 660, 20):
		focus.position.x = x
		l.step(0.1)
		most = maxi(most, l._requested.size())
	await _settle(l, 60)
	assert_eq(most, 1, "never two at once")
	assert_eq((l.cells["6_0"] as CellLoader.Cell).level, CellGrid.FULL, "and everything still arrives")
	assert_eq(l._requested.size(), 0)
	l.queue_free()
	focus.queue_free()
