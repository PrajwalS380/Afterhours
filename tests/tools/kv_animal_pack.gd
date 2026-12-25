extends SceneTree
## Packs an animal that tools/kv/animals/*.py grew into a mesh with bones:
##   godot --headless --path . --script res://tests/tools/kv_animal_pack.gd -- <raw file> <res://….res>
## TANGENT: the way its fur lies. COLOR: r how long the fur is, g hollow, b old and yellow, a bare skin. CUSTOM0: where the point is at rest.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open(a[0], FileAccess.READ)
	var n := f.get_32()
	var t := f.get_32()
	var v := f.get_buffer(n * 12).to_float32_array()
	var nn := f.get_buffer(n * 12).to_float32_array()
	var cb := f.get_buffer(n * 12).to_float32_array()
	var col := f.get_buffer(n * 16).to_float32_array()
	var ids := f.get_buffer(n * 16).to_int32_array()
	var w := f.get_buffer(n * 16).to_float32_array()
	var idx := f.get_buffer(t * 12).to_int32_array()
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	var pt := PackedFloat32Array()
	var pc := PackedColorArray()
	for i in n:
		pv.append(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]))
		pn.append(Vector3(nn[i * 3], nn[i * 3 + 1], nn[i * 3 + 2]))
		pt.append_array([cb[i * 3], cb[i * 3 + 1], cb[i * 3 + 2], 1.0])
		pc.append(Color(col[i * 4], col[i * 4 + 1], col[i * 4 + 2], col[i * 4 + 3]))
	ar[Mesh.ARRAY_VERTEX] = pv
	ar[Mesh.ARRAY_NORMAL] = pn
	ar[Mesh.ARRAY_TANGENT] = pt
	ar[Mesh.ARRAY_COLOR] = pc
	ar[Mesh.ARRAY_CUSTOM0] = v
	ar[Mesh.ARRAY_BONES] = ids
	ar[Mesh.ARRAY_WEIGHTS] = w
	ar[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var err := ResourceSaver.save(m, a[1], ResourceSaver.FLAG_COMPRESS)
	print("%s %d points %d faces %d bytes %s" % [a[1], n, t, FileAccess.get_file_as_bytes(a[1]).size(), error_string(err)])
	quit()
