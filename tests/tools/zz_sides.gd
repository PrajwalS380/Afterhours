extends Node
func _ready() -> void:
	for mode in ["sides", "stop"]:
		var b := KvBody.new()
		b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		var pace := KvPace.new()
		var v := Vector3.ZERO
		var at := Vector3.ZERO
		var hist := [[], []]
		var dirs := [Vector3.ZERO, Vector3.ZERO]
		var prev := [Vector3.ZERO, Vector3.ZERO]
		for i in 60 * 6:
			var t := i / 60.0
			if mode == "sides":
				if t > 4.0: break
				var s := 1.0 if int(t / 0.5) % 2 == 0 else -1.0
				v = v.move_toward(Vector3(s * 3.4, 0, 0), pace.accel(v.length(), 3.4, v.normalized().dot(Vector3(s, 0, 0))) / 60.0)
			else:
				var w := Vector3(0, 0, 4.5) if fmod(t, 1.5) < 1.0 else Vector3.ZERO
				v = v.move_toward(w, pace.accel(v.length(), w.length(), 1.0) / 60.0)
			at += v / 60.0
			b.move(1 / 60.0, at, 0.0, v)
			for k in 2:
				var e: String = ["_L", "_R"][k]
				var f := b.steps.feet[k]
				var d: Vector3 = (b.bone_at("foot" + e) - b.bone_at("lowerleg01" + e)).normalized()
				var w: Vector3 = (d - dirs[k]) * 60.0
				var j := rad_to_deg((w - prev[k]).length())
				var gap := b.bone_at("foot" + e).distance_to(b._ankle(f))
				hist[k].append("%s %.3f %s v %.2f on %s lift %.3f roll %.2f yaw %.2f spot %.2v gap %.3f jerk %4.0f hip %.3f clip %s at %.0f" % [mode, t, e, v.x + v.z, f.planted, f.lift, f.roll, f.yaw, f.spot - at, gap, j, b.bone_at("upperleg01_L").y, b.steps.motion._of[int(maxf(b.steps.motion.at, 0))], b.steps.motion.at])
				if i > 3 and (gap > 0.02 and f.planted or j > 1700):
					print("\n".join(hist[k].slice(-4)), "\n")
				dirs[k] = d; prev[k] = w
		b.free()
	get_tree().quit()
