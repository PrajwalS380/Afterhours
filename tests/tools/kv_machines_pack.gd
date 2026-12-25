extends Node
## Packs the machines of tools/kv/machines/make.py for the game (K-23):
##   python3 tools/kv/machines/make.py --out /tmp/machines
##   godot --headless --path . res://tests/tools/kv_machines_pack.tscn -- --in /tmp/machines
## One file for each version. Machines that are not in the folder stay as they are.

const ROW := 22
const DIR := "res://game/kv/machines/"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var from: String = args[args.find("--in") + 1]
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/machines.json"))
	DirAccess.make_dir_recursive_absolute(DIR + "shapes")
	var largest := 0
	var sum := 0
	for n: String in told:
		for level: String in told[n].triangles:
			var path := DIR + "shapes/%s_%s.res" % [n, level]
			if ResourceSaver.save(_shape("%s/%s_%s" % [from, n, level], told[n].kind in ["gun", "tale", "chest"]), path, ResourceSaver.FLAG_COMPRESS) != OK:
				push_error("not saved: " + path)
			var kb := FileAccess.get_file_as_bytes(path).size() / 1024
			sum += kb
			largest = maxi(largest, kb)
	var all := {}
	if FileAccess.file_exists(DIR + "machines.json"):
		all = JSON.parse_string(FileAccess.get_file_as_string(DIR + "machines.json"))
	all.merge(told, true)
	var out := FileAccess.open(DIR + "machines.json", FileAccess.WRITE)
	out.store_string("{\n" + ",\n".join(all.keys().map(func(n: String) -> String: return "%s: %s" % [JSON.stringify(n), JSON.stringify(all[n], "", false)])) + "\n}\n")
	out.close()
	print("MACHINES PACKED %d, %d KB, largest %d KB" % [told.size(), sum, largest])
	get_tree().quit()


func _shape(path: String, gun: bool) -> ArrayMesh:
	var rows := FileAccess.get_file_as_bytes(path + ".corners").to_float32_array()
	var ix := FileAccess.get_file_as_bytes(path + ".triangles").to_int32_array()
	var m := ArrayMesh.new()
	for glass: bool in [false, true]:
		var new := {}
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var p := PackedVector3Array()
		var nn := PackedVector3Array()
		var t := PackedFloat32Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var c := PackedColorArray()
		var more := PackedByteArray()                                       # guns: bevel, hand, how open the corner is
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		var tri := PackedInt32Array()
		for k in range(0, ix.size(), 3):
			if (int(rows[ix[k] * ROW + 15] + 0.5) == 12) != glass:
				continue
			for q: int in [ix[k], ix[k + 2], ix[k + 1]]:                       # the maker counts the other way round
				if not new.has(q):
					new[q] = p.size()
					var o := q * ROW
					p.append(Vector3(rows[o], rows[o + 1], rows[o + 2]))
					var normal := Vector3(rows[o + 3], rows[o + 4], rows[o + 5]).normalized()
					nn.append(normal)
					var along := Vector3(rows[o + 6], rows[o + 7], rows[o + 8])
					along = (along - normal * along.dot(normal)).normalized()
					t.append_array([along.x, along.y, along.z, 1.0])
					uv.append(Vector2(rows[o + 9], rows[o + 10]))
					c.append(Color(rows[o + 11], rows[o + 12], rows[o + 13], rows[o + 14]))
					uv2.append(Vector2(rows[o + 15], rows[o + 16]))
					more.append_array([int(rows[o + 19] * 255.0), int(rows[o + 20] * 255.0), int(clampf(rows[o + 21], 0.0, 1.0) * 255.0), 255])
					bones.append_array([int(rows[o + 18]), 0, 0, 0])
					weights.append_array([1.0, 0.0, 0.0, 0.0])
				tri.append(new[q])
		if tri.is_empty():
			continue
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_TANGENT] = t
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		a[Mesh.ARRAY_INDEX] = tri
		if gun:
			a[Mesh.ARRAY_CUSTOM0] = more
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if gun else 0)                # squeezed corners and bones do not go together
		m.surface_set_name(m.get_surface_count() - 1, "glass" if glass else "solid")
	m.resource_name = path.get_file()
	return m
