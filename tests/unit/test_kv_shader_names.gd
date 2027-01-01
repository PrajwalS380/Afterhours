extends "res://tests/test_case.gd"
## A function in a shader must not name one of its own numbers like a uniform of the same shader: the engine silently takes
## the uniform. That made every coat twice as thick and buried what is sewn on it (K-54).


func _whole(path: String, had := {}) -> String:
	if had.has(path) or not FileAccess.file_exists(path):
		return ""
	had[path] = true
	var out := ""
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.strip_edges().begins_with("#include"):
			var to := line.get_slice("\"", 1)
			out += _whole(to if to.begins_with("res://") else path.get_base_dir().path_join(to), had)
		else:
			out += line.get_slice("//", 0) + "\n"
	return out


## [function, parameter] for each one that hides behind a uniform.
func _hidden(code: String) -> Array:
	var names := {}
	var r := RegEx.create_from_string("(?m)^\\s*(?:global |instance |group_uniforms )?\\s*uniform\\s+(?:(?:lowp|mediump|highp|flat)\\s+)*\\w+(?:\\s*\\[[^\\]]*\\])?\\s+(\\w+)")
	for m in r.search_all(code):
		names[m.get_string(1)] = true
	var out := []
	var f := RegEx.create_from_string("(?m)^(?:\\w+\\s+)+(\\w+)\\s*\\(([^()]*)\\)\\s*\\{")
	for m in f.search_all(code):
		for p in m.get_string(2).split(",", false):
			var words := p.get_slice("[", 0).strip_edges().split(" ", false)
			if words.size() > 1 and names.has(words[-1]):
				out.append([m.get_string(1), words[-1]])
	return out


func _shaders(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gdshader"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_shaders(dir.path_join(d)))
	return out


func test_no_number_hides_behind_a_uniform() -> void:
	assert_eq(_hidden("uniform float grow = 0.0;\nfloat meets(vec3 rest, float grow) {\n\treturn grow;\n}\n"), [["meets", "grow"]], "the trap is seen")
	var all := _shaders("res://game")
	assert_true(all.size() > 60, "%d shaders are read" % all.size())
	for path: String in all:
		var bad := _hidden(_whole(path))
		assert_true(bad.is_empty(), "%s: %s has the name of a uniform" % [path.get_file(), bad])
