extends SceneTree
## Packs what tools/kv/mountain/rock.py carved into meshes the game reads, in lumps under 200 KB each:
##   godot --headless --path . --script res://tests/tools/kv_mountain_pack.gd -- <raw file> <res://…/name> [lumps]
## Colours: r walked on, b hollow (0 sees the sky, 1 deep), as kv_rock.gdshader reads them.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open(a[0], FileAccess.READ)
	var n := f.get_32()
	var t := f.get_32()
	var v := f.get_buffer(n * 12).to_float32_array()
	var nn := f.get_buffer(n * 12).to_float32_array()
	var c := f.get_buffer(n * 8).to_float32_array()
	var idx := f.get_buffer(t * 12).to_int32_array()
	var lumps := int(a[2]) if a.size() > 2 else 1
	# cut across its longest side again and again, so each lump lies together and can be left out of the picture
	var all := PackedInt32Array(range(t))
	var parts: Array[PackedInt32Array] = [all]
	while parts.size() < lumps:
		var next: Array[PackedInt32Array] = []
		for p in parts:
			next.append_array(_halves(p, v, idx))
		parts = next
	for k in parts.size():
		var to := {}
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var pc := PackedColorArray()
		var pi := PackedInt32Array()
		for q in parts[k]:
			for e in 3:
				var i := idx[q * 3 + e]
				if not to.has(i):
					to[i] = pv.size()
					pv.append(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]))
					pn.append(Vector3(nn[i * 3], nn[i * 3 + 1], nn[i * 3 + 2]))
					pc.append(Color(c[i * 2], 0, c[i * 2 + 1], 1))
				pi.append(to[i])
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = pv
		ar[Mesh.ARRAY_NORMAL] = pn
		ar[Mesh.ARRAY_COLOR] = pc
		ar[Mesh.ARRAY_INDEX] = pi
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		var to_file := "%s_%d.res" % [a[1], k]
		var err := ResourceSaver.save(m, to_file, ResourceSaver.FLAG_COMPRESS)
		print("%s %d faces %d bytes %s" % [to_file, pi.size() / 3, FileAccess.get_file_as_bytes(to_file).size(), error_string(err)])
	quit()


func _halves(p: PackedInt32Array, v: PackedFloat32Array, idx: PackedInt32Array) -> Array[PackedInt32Array]:
	var box := AABB(Vector3(v[idx[p[0] * 3] * 3], v[idx[p[0] * 3] * 3 + 1], v[idx[p[0] * 3] * 3 + 2]), Vector3.ZERO)
	for q in p:
		var i := idx[q * 3] * 3
		box = box.expand(Vector3(v[i], v[i + 1], v[i + 2]))
	var ax := box.get_longest_axis_index()
	var rows: Array = []
	for q in p:
		rows.append([v[idx[q * 3] * 3 + ax], q])
	rows.sort()
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	for i in rows.size():
		if i < rows.size() / 2:
			a.append(rows[i][1])
		else:
			b.append(rows[i][1])
	return [a, b]
