extends Node
## The six players at rest, for whoever sculpts something they wear (K-54): bones, shirt and skin as points.
##   godot --headless --path . res://tests/tools/kv_body_sizes.tscn -- DIR


func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	for who: String in KvBody.PLAYERS:
		var b := KvBody.new()
		b.who = who
		add_child(b)
		await get_tree().process_frame
		var out := {"bones": {}, "eye": 0.0}
		for bone: String in ["neck01", "head", "spine01", "spine02", "spine03", "upperarm01_L", "lowerarm01_L", "wrist_L", "upperleg01_L", "lowerleg01_L", "foot_L", "eye_L", "clavicle_L"]:
			var at: Vector3 = b.bone_rest(bone) if b._id.has(bone) else Vector3.ZERO
			out.bones[bone] = [at.x, at.y, at.z]
		var h := KvHead.new(b.mesh_of("body"), b.bone_rest("eye_L"), b.bone_rest("neck01"))
		out["head"] = {"top": h.top, "front": h.front, "back": h.back, "eyes": h.eyes, "mid": h.mid, "wide": h.reach(h.eyes + 0.05, PI / 2)}
		for m: String in ["cloth", "body", "shoes"]:
			var pts := []
			for v: Vector3 in b.mesh_of(m).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				pts.append_array([snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)])
			out[m] = pts
			out[m + "_ix"] = Array(b.mesh_of(m).surface_get_arrays(0)[Mesh.ARRAY_INDEX])
		var f := FileAccess.open(dir + "/" + who + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		f.close()
		b.queue_free()
	print("SIZES DONE")
	get_tree().quit()
