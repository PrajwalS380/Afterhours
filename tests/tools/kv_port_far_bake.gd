extends Node3D
## Makes the port's far picture (KvPortFar): everything that stands there, joined, with corners closer than a cell put together.
##   xvfb-run -a godot --path . res://tests/tools/kv_port_far_bake.tscn [-- --rows]
## Afterwards press what it wrote (K-61): xvfb-run -a godot --path . res://tests/tools/kv_press.tscn -- --all DIR …

const CELL := {"things": 0.24, "sheet": 0.42}
const ROWS := {"things": 1.1, "sheet": 1.5}       ## seen from 120 m and more
const COARSE := {"things": 0.55, "sheet": 0.95}


func _ready() -> void:
	Graphics.force_tier(0)
	var lane := KvLane.new()
	lane.quarter = true
	lane.dressed = true
	lane.lamps = false
	lane.ship = "none"
	lane.last = "boat"
	add_child(lane)
	for i in 3:
		await get_tree().physics_frame
	lane.look_from(Vector3(300, 12, 120))
	var parts := {}
	for from: Node in [lane.quarter_look, lane.street_things]:
		for g: GeometryInstance3D in from.find_children("*", "GeometryInstance3D", true, false):
			if not g.is_visible_in_tree():
				continue
			if g is MultiMeshInstance3D:
				for i in g.multimesh.instance_count if g.multimesh.visible_instance_count < 0 else g.multimesh.visible_instance_count:
					_take(parts, g, g.multimesh.mesh, g.global_transform * g.multimesh.get_instance_transform(i))
			elif g is MeshInstance3D:
				_take(parts, g, g.mesh, g.global_transform)
	var rows := [lane.back_rows.get_node("ends"), lane.back_rows.get_node("feet")]      # the lane's neighbours, all in one (W-5)
	for r: Dictionary in lane.back_rows.rows:
		for n: String in r.house.parts:
			if KvHouse.kind_of(n) == "far":
				rows.append(r.house.parts[n])
	for p: Dictionary in lane.back_rows.pieces:
		rows.append(p.plain)
	for g: MeshInstance3D in rows.filter(func(n: Node) -> bool: return n is MeshInstance3D and n.mesh):
		_take(parts, g, g.mesh, g.global_transform, KvPortFar.ROWS)
	if "--rows" in OS.get_cmdline_user_args():           # only those
		for k: String in parts.keys():
			if not k.ends_with(str(KvPortFar.ROWS)):
				parts.erase(k)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(KvPortFar.DIR))
	for what: String in parts:                   # "things3"
		var kind := what.rstrip("0123456789")
		if what.ends_with(str(KvPortFar.ROWS)):
			ResourceSaver.save(_join(parts[what], ROWS[kind]), KvPortFar.DIR + "coarse_" + what + ".res", ResourceSaver.FLAG_COMPRESS)
			continue
		ResourceSaver.save(_join(parts[what], CELL[kind]), KvPortFar.DIR + what + ".res", ResourceSaver.FLAG_COMPRESS)
		ResourceSaver.save(_join(parts[what], COARSE[kind]), KvPortFar.DIR + "coarse_" + what + ".res", ResourceSaver.FLAG_COMPRESS)
	get_tree().quit()


func _take(parts: Dictionary, g: GeometryInstance3D, mesh: Mesh, at: Transform3D, part := -1) -> void:
	for s in mesh.get_surface_count():
		var m: Material = g.material_override
		if m == null and g is MeshInstance3D:
			m = g.get_surface_override_material(s)
		if m == null:
			m = mesh.surface_get_material(s)
		var file := (m as ShaderMaterial).shader.resource_path.get_file() if m is ShaderMaterial and m.shader else ""
		var what := "things" if file.begins_with("kv_things") or m is ShaderMaterial and m.shader and m.shader.code.contains("KV_FLOAT") else "sheet" if file.begins_with("kv_house_sheet") else ""
		if what == "":
			print("left out: %s %s %s" % [g.name, m, file])
			continue
		var i := part if part >= 0 else KvPortFar.part_of(g.global_transform * g.get_aabb().get_center())
		if i >= 0:
			parts.get_or_add(what + str(i), []).append([mesh.surface_get_arrays(s), at])


func _join(list: Array, cell: float, size := Vector3.ONE * cell) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var extra := {}                       # custom channels as floats
	var idx := PackedInt32Array()
	var seen := {}
	var faces := {}
	var before := 0
	for q: Array in list:
		var a: Array = q[0]
		var at: Transform3D = q[1]
		var turn := at.basis.inverse().transposed()
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var u1 = a[Mesh.ARRAY_TEX_UV]
		var u2 = a[Mesh.ARRAY_TEX_UV2]
		var cs = a[Mesh.ARRAY_COLOR]
		var x0 = a[Mesh.ARRAY_CUSTOM0]
		var to := PackedInt32Array()
		for i in vs.size():
			var p := at * vs[i]
			var nn := (turn * ns[i]).normalized()
			var kind := u2[i] as Vector2 if u2 else Vector2.ZERO
			var key := [Vector3i((p / size).round()), Vector3i((nn * 1.3).round()), roundi(kind.x), roundi(kind.y), (cs[i] as Color).to_rgba32() >> 12 & 0xCCCCC if cs else 0]
			if not seen.has(key):
				seen[key] = v.size()
				v.append(p - nn * (0.16 if kind.y >= 16.0 or roundi(kind.x) == KvSheetBuild.WINDOW else 0.0))      # lit rooms stay behind their walls
				n.append(nn)
				uv.append(u1[i] if u1 else Vector2.ZERO)
				uv2.append(kind)
				c.append(cs[i] if cs else Color.WHITE)
				if x0:
					var w: int = x0.size() / vs.size()
					if not extra.has(0):
						extra[0] = [w, x0 is PackedFloat32Array, PackedFloat32Array() if x0 is PackedFloat32Array else PackedByteArray()]
					var e = extra[0][2]
					while e.size() < (v.size() - 1) * w:
						e.append(0)
					e.append_array(x0.slice(i * w, i * w + w))
					extra[0][2] = e
			to.append(seen[key])
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(vs.size()))
		before += ix.size() / 3
		for i in range(0, ix.size(), 3):
			var f := [to[ix[i]], to[ix[i + 1]], to[ix[i + 2]]]
			if f[0] == f[1] or f[1] == f[2] or f[0] == f[2]:
				continue
			var s := f.duplicate()
			s.sort()
			if faces.has(s):
				continue
			if uv2[f[0]].y >= 16.0 or roundi(uv2[f[0]].x) == KvSheetBuild.WINDOW:      # a slit of lit room beside a ledge that went
				var ys := [v[f[0]].y, v[f[1]].y, v[f[2]].y]
				if ys.max() - ys.min() < 0.6:
					continue
			faces[s] = true
			idx.append_array(f)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	var flags := 0
	if extra.has(0):
		var e = extra[0][2]
		while e.size() < v.size() * int(extra[0][0]):
			e.append(0)
		a[Mesh.ARRAY_CUSTOM0] = e
		flags = (Mesh.ARRAY_CUSTOM_RGBA8_UNORM if not extra[0][1] else [0, Mesh.ARRAY_CUSTOM_R_FLOAT, Mesh.ARRAY_CUSTOM_RG_FLOAT, Mesh.ARRAY_CUSTOM_RGB_FLOAT, Mesh.ARRAY_CUSTOM_RGBA_FLOAT][extra[0][0]]) << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	print("BAKED %d pieces, %d triangles to %d, custom %s" % [list.size(), before, idx.size() / 3, extra.get(0, ["none"])[0]])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	return m
