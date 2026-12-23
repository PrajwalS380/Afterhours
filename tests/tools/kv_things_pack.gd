extends Node
## Packs the shapes of tools/kv/things/make.py for the game, with thinner versions for further away:
##   python3 tools/kv/things/make.py --out /tmp/things
##   godot --headless --path . res://tests/tools/kv_things_pack.tscn -- --in /tmp/things

const ROW := 18


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var from: String = args[args.find("--in") + 1]
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/things.json"))
	DirAccess.make_dir_recursive_absolute(KvThings.DIR + "shapes")
	var sum := 0
	var largest := 0
	for n: String in told:
		var path := KvThings.DIR + "shapes/" + n + ".res"
		if ResourceSaver.save(_shape(from + "/" + n, n), path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("not saved: " + path)
		var kb := FileAccess.get_file_as_bytes(path).size() / 1024
		sum += kb
		largest = maxi(largest, kb)
	var out := FileAccess.open(KvThings.DIR + "things.json", FileAccess.WRITE)
	out.store_string("{\n" + ",\n".join(told.keys().map(func(n: String) -> String: return "%s: %s" % [JSON.stringify(n), JSON.stringify(told[n], "", false)])) + "\n}\n")
	out.close()
	print("THINGS PACKED %d, %d KB, largest %d KB" % [told.size(), sum, largest])
	get_tree().quit()


## Two pieces at most: the solid one, and its glass.
func _shape(path: String, n: String) -> ArrayMesh:
	var rows := FileAccess.get_file_as_bytes(path + ".corners").to_float32_array()
	var ix := FileAccess.get_file_as_bytes(path + ".triangles").to_int32_array()
	var im := ImporterMesh.new()
	for glass: bool in [false, true]:
		var new := {}
		var p := PackedVector3Array()
		var nn := PackedVector3Array()
		var t := PackedFloat32Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var c := PackedColorArray()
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
				tri.append(new[q])
		if tri.is_empty():
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_TANGENT] = t
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = tri
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "glass" if glass else "solid", Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	im.generate_lods(25.0, 60.0, [])
	var m := im.get_mesh()
	m.resource_name = n
	return m
