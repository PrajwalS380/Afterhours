extends SceneTree
## Packs what tools/kv/mountain/mountain.py made (K-43) into the tiles the game reads, each with its three steps of faces:
##   godot --headless --path . --script res://tests/tools/kv_mountain_tiles.gd -- <raw file> <name>
## Colours: r walked on, g snow, b hollow, a 0 where it is ice.

const AT := [0.0, 0.075, 0.20]            ## about as wrong as each step is, in metres: the engine takes it where that is less than a dot


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var dir := "res://game/kv/world/mountain/stone/"
	for old in DirAccess.get_files_at(dir):
		if old.begins_with(a[1] + "_"):
			DirAccess.remove_absolute(dir + old)
	var f := FileAccess.open(a[0], FileAccess.READ)
	var all := 0
	var worst := 0
	for i in f.get_32():
		var tile := f.get_32()
		var n := f.get_32()
		var steps := f.get_32()
		var v := f.get_buffer(n * 12).to_float32_array()
		var nn := f.get_buffer(n * 12).to_float32_array()
		var c := f.get_buffer(n * 16).to_float32_array()
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var pc := PackedColorArray()
		for k in n:
			pv.append(Vector3(v[k * 3], v[k * 3 + 1], v[k * 3 + 2]))
			pn.append(Vector3(nn[k * 3], nn[k * 3 + 1], nn[k * 3 + 2]))
			pc.append(Color(c[k * 4], c[k * 4 + 1], c[k * 4 + 2], c[k * 4 + 3]))
		ar[Mesh.ARRAY_VERTEX] = pv
		ar[Mesh.ARRAY_NORMAL] = pn
		ar[Mesh.ARRAY_COLOR] = pc
		var less := {}
		for k in steps:
			var idx := f.get_buffer(f.get_32() * 12).to_int32_array()
			if k == 0:
				ar[Mesh.ARRAY_INDEX] = idx
			else:
				less[AT[k]] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], less)
		var to := "%s%s_%d.res" % [dir, a[1], tile]
		var err := ResourceSaver.save(m, to, ResourceSaver.FLAG_COMPRESS)
		var big := FileAccess.get_file_as_bytes(to).size()
		if err != OK or big > 204800:
			print("BAD %s %s %d bytes" % [to, error_string(err), big])
		all += big
		worst = maxi(worst, big)
	print("%s: %.2f MB in all, the biggest tile %d KB" % [a[1], all / 1048576.0, worst / 1024])
	quit()
