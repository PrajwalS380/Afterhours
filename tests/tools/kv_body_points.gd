extends Node3D
## Bodies of the game as bare triangles, posed, for pictures made outside of it (tools/kv/house/fight/clay.py):
##   godot --headless --path . res://tests/tools/kv_body_points.tscn -- --out DIR
## One file for each: name.tri, float32 x y z for three corners of each triangle.
const POSES := {
	"stand": ["arjun", {}], "aim": ["p_dev", {"aim": 1.0}], "aim_low": ["meera", {"aim": 1.0, "crouch": 1.0}], "low": ["p_tara", {"crouch": 1.0}],
	"run": ["p_ishan", {}], "back": ["p_zoya", {}],
}


func _ready() -> void:
	var out: String = preload("res://game/core/cmdline.gd").current().out
	DirAccess.make_dir_recursive_absolute(out)
	for n: String in POSES:
		var b := KvBody.new()
		b.who = POSES[n][0]
		b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		b.aim_way = Vector3(0, 0, 1)
		b.hold("rifle")
		var v := 4.5 if n == "run" else 0.0
		var z := 0.0
		for k in 60:
			for p: String in POSES[n][1]:
				b.set(p, POSES[n][1][p])
			z += v / 30.0
			b.move(1.0 / 30, Vector3(0, 0, z), 0.0, Vector3(0, 0, v))
			await get_tree().process_frame
		var pts := PackedFloat32Array()
		for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree() or m.name == "coat":      # its shape is made by its shader
				continue
			for f: Vector3 in _faces(m):
				var p := m.global_transform * f - Vector3(0, 0, z)
				pts.append_array([p.x, p.y, p.z])
		FileAccess.open(out.path_join(n + ".tri"), FileAccess.WRITE).store_buffer(pts.to_byte_array())
		print("BODY %s %d" % [n, pts.size() / 9])
		b.queue_free()
	get_tree().quit()


func _faces(m: MeshInstance3D) -> PackedVector3Array:
	var bones := m.get_node_or_null(m.skeleton) as Skeleton3D
	if m.skin == null or bones == null:
		return m.mesh.get_faces()
	var to: Array[Transform3D] = []
	for i in m.skin.get_bind_count():
		var b := m.skin.get_bind_bone(i)
		if b < 0:
			b = bones.find_bone(m.skin.get_bind_name(i))
		to.append(bones.get_bone_global_pose(b) * m.skin.get_bind_pose(i))
	var out := PackedVector3Array()
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS] if a[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		if not w.is_empty():
			var n := w.size() / v.size()
			for i in v.size():
				var p := Vector3.ZERO
				for k in n:
					if w[i * n + k] > 0.0:
						p += to[a[Mesh.ARRAY_BONES][i * n + k]] * v[i] * w[i * n + k]
				v[i] = p
		for i: int in a[Mesh.ARRAY_INDEX]:
			out.append(v[i])
	return out
