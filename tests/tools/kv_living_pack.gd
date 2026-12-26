extends Node
## Packs a sculpted gun (K-51) for the game: python3 tools/kv/sculpt/bake.py cloudburst --out DIR, then
##   godot --headless --path . res://tests/tools/kv_living_pack.tscn -- --in DIR --who cloudburst [--q 0.66, how good the pictures are stored]
## One file for each distance: surface 0 is the body, surface 1 what hangs on the magazine. The pictures are copied beside them.

const ROW := 16
const DIR := "res://game/kv/machines/living/"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var from: String = args[args.find("--in") + 1]
	var who: String = args[args.find("--who") + 1]
	var sum := 0
	for level: String in ["near", "middle", "far"]:
		if not FileAccess.file_exists("%s/%s_%s.png" % [from, who, level]):
			continue
		var m := ArrayMesh.new()
		for what: String in ["body", "mag"]:
			var path := "%s/%s_%s_%s" % [from, who, what, level]
			if FileAccess.file_exists(path + ".corners"):
				_add(m, path)
				m.surface_set_name(m.get_surface_count() - 1, what)
		var to := DIR + "%s_%s.res" % [who, level]
		if ResourceSaver.save(m, to, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("not saved: " + to)
		# four greys side by side: a colour picture would be stored with half its sharpness, and the graphics chip's own packing puts teeth
		# into polished grooves (measured). "keep": the app carries exactly this file, KvLiving.picture() unfolds it.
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
		flat.save_webp(DIR + "%s_%s_shape.webp" % [who, level], true, 0.75 if not "--q" in args else float(args[args.find("--q") + 1]))
		FileAccess.open(DIR + "%s_%s_shape.webp.import" % [who, level], FileAccess.WRITE).store_string("[remap]\n\nimporter=\"keep\"\n")
		var kb := [FileAccess.get_file_as_bytes(to).size() / 1024, FileAccess.get_file_as_bytes(DIR + "%s_%s_shape.webp" % [who, level]).size() / 1024]
		sum += kb[0] + kb[1]
		print("%s: shape %d KB, picture %d KB" % [level, kb[0], kb[1]])
	print("LIVING PACKED %s, %d KB" % [who, sum])
	get_tree().quit()


## The sculptor's places are (right, up, to the muzzle), the hand's are (right, to the muzzle, up): a mirror, so the triangles turn round too.
func _add(m: ArrayMesh, path: String) -> void:
	var rows := FileAccess.get_file_as_bytes(path + ".corners").to_float32_array()
	var ix := FileAccess.get_file_as_bytes(path + ".triangles").to_int32_array()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var more := PackedByteArray()                                # what it is made of, how much it moves, which way, how thick
	for o in range(0, rows.size(), ROW):
		p.append(Vector3(rows[o], rows[o + 2], rows[o + 1]))
		n.append(Vector3(rows[o + 3], rows[o + 5], rows[o + 4]).normalized())
		t.append_array([rows[o + 6], rows[o + 8], rows[o + 7], -rows[o + 9]])
		uv.append(Vector2(rows[o + 10], rows[o + 11]))
		more.append_array([int(rows[o + 12] * 80.0), int(clampf(rows[o + 13], 0.0, 1.0) * 255.0), int(rows[o + 14] * 60.0), int(clampf(rows[o + 15] * 5000.0, 0.0, 255.0))])
	var out := PackedInt32Array()
	for k in range(0, ix.size(), 3):
		var i := ix[k]
		var j := ix[k + 1]
		var l := ix[k + 2]
		var face := (p[j] - p[i]).cross(p[l] - p[i])
		if face.dot(n[i] + n[j] + n[l]) > 0.0:                      # seen from outside they run clockwise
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
