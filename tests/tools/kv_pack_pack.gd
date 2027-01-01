extends SceneTree
## Takes what tools/kv/pack/pack.py made into the game:  godot --headless --path . --script res://tests/tools/kv_pack_pack.gd -- --in DIR

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(a[a.find("--in") + 1] + "/pack.glb", state) != OK:
		quit(1)
		return
	for m: GLTFMesh in state.get_meshes():
		var from := m.mesh
		var out := ImporterMesh.new()
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, from.get_surface_arrays(0))
		out.generate_lods(35.0, 60.0, [])
		var mesh := out.get_mesh()
		var n := String(from.resource_name if from.resource_name != "" else m.resource_name).get_slice("_", 0)
		for k in ["pack", "mug", "end"]:
			if k in String(from.resource_name) + String(m.original_name):
				n = k
		mesh.resource_name = n
		var to := "res://game/kv/things/pack/%s.res" % n
		ResourceSaver.save(mesh, to, ResourceSaver.FLAG_COMPRESS)
		print(to, " ", from.get_surface_arrays(0)[Mesh.ARRAY_INDEX].size() / 3, " triangles, ", out.get_surface_lod_count(0), " coarser ones, ", mesh.get_aabb())
	quit()
