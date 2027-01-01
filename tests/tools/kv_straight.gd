extends Node
## A plain walk straight on: which recordings it's made of, and the pictures round the worst jerk of a knee. -- --who meera


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var who: String = a[a.find("--who") + 1] if "--who" in a else "arjun"
	var names := FileAccess.get_file_as_string("user://names.txt").split("\n")
	var t := KvBody.new()
	t.who = who
	add_child(t)
	t.place(Vector3.ZERO, 0.0)
	print("leg %.3f ankle %.3f ball %.3f heel %.3f hip_out %.3f hip_height %.3f joint %s" % [t._leg(), t._rest[t._id["foot_L"]].y, t.steps.ball, t.steps.heel, t.steps.hip_out, t.hip_height, t._rest[t._id["upperleg01_L"]]])
	for v: float in [-1.1, 1.3, 1.7, 3.4, 5.8]:
		var b := KvBody.new()
		b.who = who
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		var used := {}
		var lines: Array[String] = []
		var was: Array[float] = [0.0, 0.0]
		var worst := 0.0
		var at := 0
		for i in 300:
			b.move(1.0 / 60.0, Vector3(0, 0, v * i / 60.0), 0.0, Vector3(0, 0, v))
			var m := b.steps.motion
			if m == null or i < 60:
				continue
			var c := KvMotion._of[int(m.at)]
			var n := (names[c / 2].get_slice(" ", 0) if c / 2 < names.size() else "?") + ("m" if c % 2 else "")
			used[n] = int(used.get(n, 0)) + 1
			var k: Array[float] = []
			for e: String in ["_L", "_R"]:
				k.append(rad_to_deg((b.bone_at("lowerleg01" + e) - b.bone_at("upperleg01" + e)).angle_to(b.bone_at("foot" + e) - b.bone_at("lowerleg01" + e))))
			if "--gap" in a:
				var j := b.bone_at("upperleg01_L")
				var q := b._ankle(b.steps.feet[0])
				var f := b.steps.feet[0]
				if q.distance_to(b.bone_at("foot_L")) > 0.03:
					print("joint %.3v ankle %.3v far %.3f  foot %.3v lift %.3f roll %.2f yaw %.2f spot %.3v" % [j - Vector3(0, 0, v * i / 60.0), q - Vector3(0, 0, v * i / 60.0), j.distance_to(q), b.bone_at("foot_L") - Vector3(0, 0, v * i / 60.0), f.lift, f.roll, f.yaw, f.spot - Vector3(0, 0, v * i / 60.0)])
			for s in 2:
				if i > 62 and absf(k[s] - was[s]) > worst:
					worst = absf(k[s] - was[s])
					at = lines.size()
			was = k
			lines.append("%s%s hip %.3f/%.3f (%.3f %+.3f) foot %+.3f %+.3f lift %.3f %.3f roll %+.2f %+.2f tip %.2f %.2f knee %3.0f %3.0f gap %.3f %.3f %s %.1f" % ["L" if m.on[0] else "-", "R" if m.on[1] else "-", b.bone_at("root").y, m.hip().y, b.bone_at("upperleg01_L").y / m.leg, (b.bone_at("upperleg01_L").z - v * i / 60.0) / m.leg, m.spot[0].y - v * i / 60.0, m.spot[1].y - v * i / 60.0,
				m.lift(0), m.lift(1), m.roll(0), m.roll(1), m._tip[0], m._tip[1], k[0], k[1], b.bone_at("foot_L").distance_to(b._ankle(b.steps.feet[0])), b.bone_at("foot_R").distance_to(b._ankle(b.steps.feet[1])), n, m.clip_speed])
		print("== %.1f m/s, %d jumps, leg %.3f, worst jerk %.0f a second: %s" % [v, b.steps.motion.jumps, b.steps.motion.leg, worst * 60.0, used])
		print("\n".join(lines.slice(maxi(at - 5, 0), at + 4)))
		b.free()
	get_tree().quit()
