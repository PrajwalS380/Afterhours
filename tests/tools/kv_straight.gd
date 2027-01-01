extends Node
## A plain walk straight on: which recordings it's made of, how far the knees bend. -- --v 1.3


func _ready() -> void:
	var names := FileAccess.get_file_as_string("user://names.txt").split("\n")
	for v: float in [0.4, 1.3, 1.7, 2.6, 3.4, 5.8]:
		var b := KvBody.new()
		b.who = "arjun"
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		var used := {}
		var line := ""
		for i in 300:
			b.move(1.0 / 60.0, Vector3(0, 0, v * i / 60.0), 0.0, Vector3(0, 0, v))
			var m := b.steps.motion
			if m == null or i < 60:
				continue
			var c := KvMotion._of[int(m.at)]
			var n := names[c / 2].get_slice(" ", 0) + ("m" if c % 2 else "")
			used[n] = int(used.get(n, 0)) + 1
			if i > 120 and i < 200 and i % 3 == 0:
				var k: Array[float] = []
				for e: String in ["_L", "_R"]:
					k.append(rad_to_deg((b.bone_at("lowerleg01" + e) - b.bone_at("upperleg01" + e)).angle_to(b.bone_at("foot" + e) - b.bone_at("lowerleg01" + e))))
				line += "%s%s hip %.3f/%.3f foot %+.2f %+.2f knee %d %d  %s %.1f\n" % ["L" if m.on[0] else "-", "R" if m.on[1] else "-", b.bone_at("root").y, m.hip().y, m.spot[0].y - v * i / 60.0, m.spot[1].y - v * i / 60.0, k[0], k[1], n, m.clip_speed]
		print("== %.1f m/s, %d jumps, leg %.3f: %s" % [v, b.steps.motion.jumps, b.steps.motion.leg, used])
		if str(v) in OS.get_cmdline_user_args():
			print(line)
		b.free()
	get_tree().quit()
