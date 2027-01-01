extends Node
## Packs a sculpted set of clothes (K-54) for the game: python tools/kv/sculpt/bake.py rainkeeper --cell 1.25 --out DIR,
## python tools/kv/sculpt/rainkeeper.py --tell DIR/rainkeeper_fit.json, then
##   godot --headless --path . res://tests/tools/kv_set_pack.tscn -- --in DIR --who rainkeeper [--q 0.5]
## One file for each distance; every part of the sculpture is a surface with its name. The pictures lie beside them, as with the guns.

const ROW := 16


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var from: String = args[args.find("--in") + 1]
	var who: String = args[args.find("--who") + 1]
	var q := float(args[args.find("--q") + 1]) if "--q" in args else 0.5
	var fit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s_fit.json" % [from, who]))
	var sum := 0
	for level: String in KvSet.LEVELS:
		var m := ArrayMesh.new()
		for file in DirAccess.get_files_at(from):
			if file.begins_with(who + "_") and file.ends_with("_%s.corners" % level):
				_add(m, from + "/" + file.get_basename(), 20.0 if fit.has("seats") else 80.0)
				m.surface_set_name(m.get_surface_count() - 1, file.trim_prefix(who + "_").trim_suffix("_%s.corners" % level))
		m.set_meta("fit", fit)
		var to := KvSet.DIR + "%s/%s_%s.res" % [who, who, level]
		if ResourceSaver.save(m, to, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("not saved: " + to)
		var picture := Image.load_from_file("%s/%s_%s.png" % [from, who, level])
		var wide := picture.get_width()
		var flat := Image.create(wide * 2, wide * 2, false, Image.FORMAT_L8)
		var rgba := picture.get_data()
		for c in 4:
			var one := PackedByteArray()
			one.resize(wide * wide)
			for k in wide * wide:
				one[k] = rgba[k * 4 + c]
			flat.blit_rect(Image.create_from_data(wide, wide, false, Image.FORMAT_L8, one), Rect2i(0, 0, wide, wide), Vector2i(c % 2, c / 2) * wide)
		var webp := KvSet.DIR + "%s/%s_%s_shape.webp" % [who, who, level]
		flat.save_webp(webp, true, q)
		FileAccess.open(webp + ".import", FileAccess.WRITE).store_string("[remap]\n\nimporter=\"keep\"\n")
		var kb := [FileAccess.get_file_as_bytes(to).size() / 1024, FileAccess.get_file_as_bytes(webp).size() / 1024]
		sum += kb[0] + kb[1]
		print("%s: shape %d KB, picture %d KB" % [level, kb[0], kb[1]])
	print("SET PACKED %s, %d KB" % [who, sum])
	get_tree().quit()


## The sculptor's places are the body's own at rest, so nothing is turned.
func _add(m: ArrayMesh, path: String, kinds: float) -> void:
	var rows := FileAccess.get_file_as_bytes(path + ".corners").to_float32_array()
	var ix := FileAccess.get_file_as_bytes(path + ".triangles").to_int32_array()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var more := PackedByteArray()
	for o in range(0, rows.size(), ROW):
		p.append(Vector3(rows[o], rows[o + 1], rows[o + 2]))
		n.append(Vector3(rows[o + 3], rows[o + 4], rows[o + 5]).normalized())
		t.append_array([rows[o + 6], rows[o + 7], rows[o + 8], rows[o + 9]])
		uv.append(Vector2(rows[o + 10], rows[o + 11]))
		more.append_array([int(rows[o + 12] * kinds), 0, 0, int(clampf(rows[o + 15] / 0.0765 * 255.0, 0.0, 255.0))])
	var out := PackedInt32Array()
	for k in range(0, ix.size(), 3):
		var i := ix[k]
		var j := ix[k + 1]
		var l := ix[k + 2]
		if (p[j] - p[i]).cross(p[l] - p[i]).dot(n[i] + n[j] + n[l]) > 0.0:                      # seen from outside they run clockwise
			out.append_array([i, l, j])
		else:
			out.append_array([i, j, l])
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = t
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_CUSTOM0] = more
	a[Mesh.ARRAY_INDEX] = out
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
