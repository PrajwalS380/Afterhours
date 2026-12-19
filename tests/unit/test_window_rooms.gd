extends "res://tests/test_case.gd"
## D-1265: the glass of a blind window shows a room behind it (interior mapping), sized like a real room of the
## storey, and the glass is old and dusty.

func test_blind_windows_show_a_room_behind_the_glass() -> void:
	var mesh: Mesh = BuildingParts.unit_mesh("win_blind")
	var pane: ShaderMaterial = null
	for s in mesh.get_surface_count():
		var m := mesh.surface_get_material(s)
		if m is ShaderMaterial and (m as ShaderMaterial).shader.resource_path.ends_with("window_pane.gdshader"):
			pane = m
	assert_true(pane != null, "the blind window's glass uses the room shader")
	if pane == null:
		return
	var names := []
	for u: Dictionary in pane.shader.get_shader_uniform_list():
		names.append(u.name)
	for n: String in ["face_z", "room_depth", "floor_y", "ceil_y", "transom"]:
		assert_true(n in names, "the shader has '%s'" % n)
	var face: float = pane.get_shader_parameter("face_z")
	assert_true(absf(face - (BuildingParts.FACE + 0.014)) < 0.001, "the room starts at the glass")
	var fy := _param(pane, "floor_y")
	var cy := _param(pane, "ceil_y")
	assert_true(cy - fy > 2.5 and cy - fy < 3.0, "the room is a storey high, under its slab")
	assert_true(fy < 0.0 and cy > BuildingParts.WIN_H, "the window sits between the floor and the ceiling")
	var code := pane.shader.code
	for word: String in ["almirah", "fan", "calendar", "doorway", "television", "Dust"]:
		assert_true(word in code, "the room has its %s" % word)


## A parameter as set on the material, else the shader's default.
func _param(m: ShaderMaterial, n: String) -> float:
	var v: Variant = m.get_shader_parameter(n)
	if v == null:
		v = RenderingServer.shader_get_parameter_default(m.shader.get_rid(), n)
	return float(v) if v != null else NAN
