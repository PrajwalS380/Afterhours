extends Node
## Cuts the port's rows (one far mesh for all houses of a row, written by kv_quarter_pack.tscn) into a far.res for each house (K-64),
## so that each becomes simple by its own distance, and deletes the rows. Run it once after packing:
##   godot --headless --path . res://tests/tools/kv_quarter_far.tscn


func _ready() -> void:
	var plan := KvLanePlan.make(true)
	var parts := {}                        ## id → {surface's name: [arrays …]}
	var style := {}
	var gone := []
	var was := 0
	for f in DirAccess.get_files_at(KvQuarterLook.HOUSES):
		if not f.ends_with(".res"):
			continue
		var row := f.get_basename().get_slice("~", 0)
		var ids: Array = KvQuarterLook.ids().filter(func(id: String) -> bool: return KvQuarterLook.row_of(id) == row)
		var m: ArrayMesh = load(KvQuarterLook.HOUSES + f)
		gone.append(KvQuarterLook.HOUSES + f)
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			was += idx.size() / 3
			var lists := {}
			for t in range(0, idx.size(), 3):
				var x := (v[idx[t]].x + v[idx[t + 1]].x + v[idx[t + 2]].x) / 3.0
				var best := ""
				var least := INF
				for id: String in ids:
					var p := KvQuarterLook.plot(id)
					var off := absf(x - clampf(x, p.x0, p.x1))
					if off < least:
						least = off
						best = id
				if not lists.has(best):
					lists[best] = PackedInt32Array()
				lists[best].append_array(idx.slice(t, t + 3))
			for id: String in lists:
				var one := _only(a, lists[id])
				var back := KvQuarterLook.stands(plan, id).affine_inverse()
				one[Mesh.ARRAY_VERTEX] = back * (one[Mesh.ARRAY_VERTEX] as PackedVector3Array)
				one[Mesh.ARRAY_NORMAL] = Transform3D(back.basis, Vector3.ZERO) * (one[Mesh.ARRAY_NORMAL] as PackedVector3Array)
				if one[Mesh.ARRAY_TANGENT]:
					var along: PackedFloat32Array = one[Mesh.ARRAY_TANGENT]
					for k in range(0, along.size(), 4):
						var d := back.basis * Vector3(along[k], along[k + 1], along[k + 2])
						along[k] = d.x
						along[k + 1] = d.y
						along[k + 2] = d.z
					one[Mesh.ARRAY_TANGENT] = along
				if not parts.has(id):
					parts[id] = []
				parts[id].append(one)
				style[id] = [m.surface_get_name(i), m.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES, m.surface_get_material(i)]
	var now := 0
	for id: String in parts:
		var all: Array = parts[id][0]
		for more: Array in parts[id].slice(1):
			var at: int = all[Mesh.ARRAY_VERTEX].size()
			for k in Mesh.ARRAY_INDEX:
				if more[k] != null:
					all[k].append_array(more[k])
			for i: int in more[Mesh.ARRAY_INDEX]:
				all[Mesh.ARRAY_INDEX].append(at + i)
		now += all[Mesh.ARRAY_INDEX].size() / 3
		var q := KvPressed.press(all, KvPressed.HOUSE, style[id][1])
		q.called = style[id][0]
		q.material = style[id][2]
		var list: Array[KvPressed] = [q]
		KvPressedMesh.packing = true
		var p := KvPressedMesh.new()
		p.pressed = list
		p.resource_name = "far"
		ResourceSaver.save(p, KvQuarterLook.HOUSES + id + "/far.res")
		KvPressedMesh.packing = false
		print("FAR %s %d" % [id, all[Mesh.ARRAY_INDEX].size() / 3])
	print("FAR all: %d of %d triangles in %d houses" % [now, was, parts.size()])
	if now == was and parts.size() == KvQuarterLook.ids().size():
		for f: String in gone:
			DirAccess.remove_absolute(f)
	get_tree().quit()


static func _only(a: Array, list: PackedInt32Array) -> Array:
	return preload("res://tests/tools/kv_house_sides.gd")._only(a, list)
