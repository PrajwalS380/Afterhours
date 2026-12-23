extends "res://tests/test_case.gd"
## Our own surfaces (C-13): every downloaded surface has one of ours, no picture is loaded, and the options arrive.

const DOWNLOADS := ["asphalt_02", "cracked_concrete", "container_side", "green_metal_rust", "concrete_wall_008",
	"dirty_concrete", "coast_sand_01", "weathered_planks", "metal_plate"]


func test_every_downloaded_surface_has_ours() -> void:
	for id: String in DOWNLOADS:
		var m := OwnSurfaces.make(id, {"wetness": 0.3, "tint": Color.RED})
		assert_true(m != null, "%s has our own surface" % id)
		if m == null:
			continue
		assert_near(float(m.get_shader_parameter("wetness")), 0.3, 0.001, "%s takes its wetness" % id)
		assert_near(float(m.get_shader_parameter("tint_amount")), 0.8, 0.001, "%s takes a colour" % id)
		var known := {}
		for u: Dictionary in m.shader.get_shader_uniform_list():
			known[u.name] = true
			var v: Variant = m.get_shader_parameter(u.name)
			if v is Texture2D:
				assert_false((v as Texture2D).resource_path.contains("third_party"), "%s: %s is made in code" % [id, u.name])
		for u in ["noise_tex", "slope_tex", "crack_tex", "stone_tex"]:
			assert_true(m.get_shader_parameter(u) is Texture2D, "%s has its %s" % [id, u])
		for k: String in OwnSurfaces.KINDS[id][1]:
			assert_true(known.has(k) or known.is_empty(), "%s: the shader knows %s" % [id, k])
	assert_true(OwnSurfaces.make("no_such_thing") == null, "an unknown name gives nothing, never an error")


func test_nothing_in_the_game_loads_a_downloaded_surface() -> void:
	var bad := []
	_scan("res://game", bad)
	assert_eq(bad, [], "only the hero_docks test scene may use the downloads")


func _scan(dir: String, bad: Array) -> void:
	for sub in DirAccess.get_directories_at(dir):
		if sub != "third_party" and sub != "hero_docks":
			_scan(dir.path_join(sub), bad)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".tres"):
			if FileAccess.get_file_as_string(dir.path_join(f)).contains("third_party/polyhaven"):
				bad.append(dir.path_join(f))
