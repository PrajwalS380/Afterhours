extends Node
## The ways of kv_route_shot, measured: how far a foot gets from under the hips, whether standing feet slide, and how
## suddenly bones turn (D-1977).  godot --headless --path . res://tests/tools/kv_route_numbers.tscn

func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	if a.has("soft"):
		KvMotion.SOFT = float(a.soft)
		KvMotion.STAY = float(a.stay)
		KvMotion.KEEP = float(a.keep)
		KvMotion.SEARCH = float(a.search)
	for route: String in preload("res://tests/tools/kv_route_shot.gd").LEGS:
		for whole: bool in [false, true] if not a.has("soft") else [true]:
			print(route.rpad(7), " now   " if whole else " before", " ", told(measure(self, route, whole)))
	get_tree().quit()


static func told(q: Dictionary) -> String:
	return "foot %.2f m, slides %.1f cm, thigh jerk %.0f / %.0f, shin %.0f / %.0f, hips turn %.0f / %.0f, hips up-down %.2f m/s, %d us, %.1f jumps/s" % [q.far, q.slide * 100.0, q.thigh[0], q.thigh[1], q.shin[0], q.shin[1], q.hips[0], q.hips[1], q.bob, q.us, q.jumps]


## jerk: how much the speed of turning changes from one picture to the next, rad/s², what 99 of 100 moments stay under and the most.
static func measure(on: Node, route: String, whole: bool, who := "arjun") -> Dictionary:
	var b := KvBody.new()
	b.who = who
	b.whole = whole
	on.add_child(b)
	b.place(Vector3.ZERO, 0.0)
	var at := Vector3.ZERO
	var v := Vector3.ZERO
	var yaw := 0.0
	var pace := KvPace.new()
	var far := 0.0
	var slide := 0.0
	var was: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var last := {}
	var speed := {}
	var all := {"thigh": [], "shin": [], "hips": []}
	var bob := 0.0
	var hip_y := NAN
	var us := 0
	var jumps := 0
	var had := 0
	var n := 0
	for part: Array in preload("res://tests/tools/kv_route_shot.gd").LEGS[route]:
		var way := deg_to_rad(float(part[1]))
		var looks := deg_to_rad(float(part[3])) if part.size() > 3 else way
		for i in roundi(float(part[0]) * 60.0):
			var wish := Vector3(sin(way), 0, cos(way))
			v = v.move_toward(wish * float(part[2]), pace.accel(v.length(), float(part[2]), v.normalized().dot(wish) if v.length() > 0.3 else 1.0) / 60.0)
			yaw = rotate_toward(yaw, looks, 9.0 / 60.0)
			at += v / 60.0
			var t := Time.get_ticks_usec()
			b.move(1.0 / 60.0, at, yaw, v)
			us += Time.get_ticks_usec() - t
			n += 1
			if b.steps.motion:
				jumps += maxi(b.steps.motion.jumps - had, 0)
				had = b.steps.motion.jumps
			else:
				had = 0
			for f in 2:
				var k := b.steps.feet[f]
				far = maxf(far, Vector2(k.spot.x - at.x, k.spot.z - at.z).length())
				if k.planted:
					if was[f].is_finite():
						slide = maxf(slide, Vector2(k.spot.x - was[f].x, k.spot.z - was[f].z).length())
					was[f] = k.spot
				else:
					was[f] = Vector3.INF
			var y := b.bone_at("pelvis_L").y
			if not is_nan(hip_y):
				bob = maxf(bob, absf(y - hip_y) * 60.0)
			hip_y = y
			for bone: String in ["upperleg01_L", "upperleg01_R", "lowerleg01_L", "lowerleg01_R", "spine05"]:
				var q := (b.global_basis * b._turn[b._id[bone]]).get_rotation_quaternion()
				if last.has(bone):
					var d: Quaternion = q * (last[bone] as Quaternion).inverse()
					if d.w < 0.0:
						d = -d
					var w := Vector3(d.x, d.y, d.z) * 2.0 * 60.0
					if speed.has(bone):
						all["hips" if bone == "spine05" else "thigh" if bone.begins_with("u") else "shin"].append((w - (speed[bone] as Vector3)).length() * 60.0)
					if speed.has(bone) and whole and OS.has_environment("WHY") and (w - (speed[bone] as Vector3)).length() * 60.0 > 1800.0:
						var m := b.steps.motion
						print("   %.2f s %s %.0f  feet %s lift %.2f %.2f roll %.2f %.2f hips %.3f way %.2f %.2f since %.2f jumps %d row %.1f" % [n / 60.0, bone, (w - (speed[bone] as Vector3)).length() * 60.0, str(m.on) if m else "-", b.steps.feet[0].lift, b.steps.feet[1].lift, b.steps.feet[0].roll, b.steps.feet[1].roll, y, Vector2(b.steps.feet[0].spot.x - at.x, b.steps.feet[0].spot.z - at.z).length(), Vector2(b.steps.feet[1].spot.x - at.x, b.steps.feet[1].spot.z - at.z).length(), m._since if m else 0.0, m.jumps if m else 0, m.at if m else 0.0])
					speed[bone] = w
				last[bone] = q
	b.queue_free()
	var out := {"far": far, "slide": slide, "bob": bob, "us": us / n, "jumps": jumps * 60.0 / n}
	for k: String in all:
		all[k].sort()
		out[k] = [all[k][int(all[k].size() * 0.99)], all[k][-1]]
	return out
