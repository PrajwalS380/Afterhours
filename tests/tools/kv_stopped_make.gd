extends "res://tests/tools/kv_passers_make.gd"
## Makes the light figures of the Stopped (K-34), as kv_passers_make does it for the strangers:
##   godot --headless --path . --fixed-fps 60 res://tests/tools/kv_stopped_make.tscn
## For each of the twenty: line 0 the pose, 1 to 17 walking (17 = 1). Two of them share the clothes of one figure.

const LINES := 18


func _ready() -> void:
	out_dir = "res://game/kv/world/stopped/pictures/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var many := KvStoppedLook.POSES.size()
	var poses := Image.create((BONES.size() + HELD) * 3, many * LINES, false, Image.FORMAT_RGBAH)
	var strides := []
	var table := {}
	for i in many:
		var p := KvStoppedLook.look_of(i)
		var b := KvBody.new()
		b.who = p.body
		b.steps.ground = func(_q: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		KvPasserLook.dress(b, p)
		b._blink_in = 1000.0
		var rows := _both(b, i, p)
		strides.append(snappedf(_stride, 0.0001))
		for j in LINES:
			for q in rows[j].size():
				var m: Transform3D = rows[j][q]
				for r in 3:
					poses.set_pixel(q * 3 + r, i * LINES + j, Color(m.basis.x[r], m.basis.y[r], m.basis.z[r], m.origin[r]))
		if not table.has(p.id):
			var from := _verts.size()
			_figure(b, p)
			table[p.id] = _table[-1]
			_salt(from)
			print("FIGURE %s %d triangles" % [p.id, _table[-1][1] / 3])
		b.free()
	_table = range(many).map(func(i: int) -> Array: return table[KvStoppedLook.look_of(i).id])
	_save(poses, strides, LINES, "stopped")
	get_tree().quit()


func _both(b: KvBody, i: int, p: Dictionary) -> Array:
	var dt := 1.0 / 240.0
	b.place(Vector3.ZERO, 0.0)
	for j in 480:
		KvStoppedLook.pose(b, i, 1.0)
		b.move(dt, Vector3.ZERO, 0.0, Vector3.ZERO)
	var out := [_now(b, p)]
	var at := Vector3.ZERO
	b.place(at, 0.0)
	var was := 0.0
	var want := -1
	for j in 240 * 16:
		at.z += float(p.pace) * dt
		KvStoppedLook.pose(b, i, 0.0)
		b.move(dt, at, 0.0, Vector3(0, 0, p.pace))
		if j > 960:
			if want < 0 and b.steps.phase < was:
				want = 0
			if want >= 0 and (b.steps.phase >= float(want) / STEPS or b.steps.phase < was and want > 0):
				out.append(_now(b, p))
				want += 1
				if want == STEPS:
					break
		was = b.steps.phase
	assert(out.size() == STEPS + 1)
	_stride = b.steps.stride
	out.append(out[1])
	return out


## As paled() in kv_pale.gdshaderinc: no colour left, salt on whatever looks up.
func _salt(from: int) -> void:
	for i in range(from, _verts.size()):
		var v: Dictionary = _verts[i]
		var c: Color = v.colour
		var l := c.r * 0.3 + c.g * 0.6 + c.b * 0.1
		var grey := c.lerp(Color(l * 0.92, l, l * 1.07), 0.72) * 0.85 + Color(0.030, 0.034, 0.037)
		var up := maxf((v.normal as Vector3).y, 0.0)
		var grain := fposmod(sin((v.at as Vector3).dot(Vector3(127.1, 311.7, 74.7))) * 43758.5, 1.0)
		v.colour = grey.lerp(Color(0.42, 0.46, 0.49), smoothstep(0.42, 0.85, 0.32 + 0.24 * grain + up * 0.52) * (0.15 if v.has("is") else 0.85))
