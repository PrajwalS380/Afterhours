class_name KvClocks
extends Node3D
## The sixty clocks of Baba Kale (K-20, chapters 44 and 47): all go, each ticks by itself, one stands at 3:16.
##   lane.clocks.stop(12); lane.clocks.go(12)         # this one alone
##   lane.clocks.nearest(eye)                         # its number
##   lane.clocks.set_to(12, 4, 40)
## They follow the night's clock (`lane.line.minute`): in the minute of 3:17 all of them stand by themselves. Two draws.

const HOUSE := "N6"
const COUNT := 60
const START := 2 * 3600 + 50 * 60        ## the night's minute 0 is ten to three, so minute 27 is 3:17
const WRONG_AT := 3 * 3600 + 16 * 60
const KINDS := ["long_clock", "wall_clock", "alarm_clock", "pocket_watch"]
const WOODS := [Color(0.105, 0.052, 0.026, 0.42), Color(0.20, 0.10, 0.045, 0.45), Color(0.26, 0.15, 0.07, 0.5), Color(0.05, 0.035, 0.03, 0.4)]
const PAINTS := [Color(0.36, 0.05, 0.035, 0.35), Color(0.05, 0.20, 0.17, 0.35), Color(0.62, 0.58, 0.46, 0.4), Color(0.05, 0.13, 0.28, 0.35), Color(0.30, 0.31, 0.30, 0.35)]
const FACES := [Color(0.74, 0.69, 0.56), Color(0.80, 0.78, 0.70), Color(0.66, 0.58, 0.42), Color(0.70, 0.72, 0.68)]
const BRASS := Color(0.60, 0.42, 0.17, 0.30)
const STEEL := Color(0.55, 0.56, 0.56, 0.28)
const DARK := Color(0.02, 0.017, 0.015, 0.25)
## More than the house maker hung up, in the free places of the shop: [x, y, z, the way it looks, round, r]
const MORE := [
	[0.62, 2.20, -2.848, 0.0, true, 0.105], [1.12, 2.24, -2.848, 0.0, true, 0.13], [1.64, 2.17, -2.848, 0.0, false, 0.085], [2.10, 2.25, -2.848, 0.0, true, 0.09], [2.52, 2.18, -2.848, 0.0, true, 0.12],
	[3.02, 2.26, -2.848, 0.0, true, 0.15], [3.50, 2.17, -2.848, 0.0, true, 0.085], [3.92, 2.24, -2.848, 0.0, false, 0.095], [4.40, 2.18, -2.848, 0.0, true, 0.11], [4.88, 2.25, -2.848, 0.0, true, 0.14], [5.34, 2.17, -2.848, 0.0, true, 0.09], [5.84, 2.24, -2.848, 0.0, true, 0.12],
	[1.19, 1.66, -2.848, 0.0, true, 0.105], [2.05, 1.63, -2.848, 0.0, true, 0.075], [3.58, 1.70, -2.848, 0.0, true, 0.12], [5.24, 1.70, -2.848, 0.0, true, 0.085],
	[0.232, 1.68, -2.20, PI / 2, true, 0.11], [0.232, 1.62, -2.58, PI / 2, false, 0.08], [0.232, 2.18, -2.24, PI / 2, true, 0.085], [0.232, 2.22, -2.60, PI / 2, true, 0.13],
	[7.768, 2.20, -1.10, -PI / 2, true, 0.10], [7.768, 2.24, -1.55, -PI / 2, false, 0.09], [7.768, 2.18, -2.02, -PI / 2, true, 0.13], [7.768, 2.26, -2.50, -PI / 2, true, 0.09], [7.768, 2.30, -0.61, -PI / 2, true, 0.12],
	[5.18, 0.86, -0.98, 0.25, true, 0.0]]

var list: Array[Dictionary] = []         ## {at: Transform3D in the house, what, r, z}: the middle of the dial, z looks at you
var wrong := -1                          ## the one that stands at 3:16: second board of the shop's shelf, left, on his lunch tin
var cases := MeshInstance3D.new()
var dials := MeshInstance3D.new()
var triangles := 0
var _state := PackedVector4Array()
var _swing := PackedFloat32Array()       ## where each pendulum is going to: 1 swings, 0 hangs
var _lane: KvLane
var _far := 16.0


func setup(lane: KvLane) -> void:
	_lane = lane
	name = "Clocks"
	var plot := lane.plan.plot(HOUSE)
	position = KvLanePlan.in_lane(plot, 0, 0, 0)
	_find(lane.plan.told[HOUSE].things)
	var b := KvBuild.new()
	var faces := KvBuild.new()
	for i in list.size():
		_case(b, i)
		_face(faces, i)
	triangles = b.count + faces.count
	cases.name = "cases"
	cases.mesh = b.mesh()
	cases.material_override = KvThings.material()
	cases.set_instance_shader_parameter("dust", 0.2)
	dials.name = "dials"
	dials.mesh = faces.mesh()
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/court/kv_dials.gdshader")
	KvFog.join(m)
	dials.material_override = m
	for n: MeshInstance3D in [cases, dials]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	for i in list.size():                                     # they were set by one hand, but no two tick together
		_state.append(Vector4(fposmod(i * 0.618, 1.0) + i % 3, -1.0, 1.0, 0.0))
		_swing.append(1.0)
	stop(wrong)
	_state[wrong].y = WRONG_AT
	_state[wrong].z = 0.0
	_write()
	step(0.0)


## The shop's and the store's clocks of the house maker, then those of MORE.
func _find(things: Array) -> void:
	var left := INF
	for t: Dictionary in things:
		if t.what not in KINDS or t.room.begins_with("0.1"):
			continue
		var turn := Transform3D(Basis(Vector3.UP, t.turn), Vector3(t.at[0], t.at[1], t.at[2]))
		var q := {"what": t.what, "id": t.id, "round": t.size[1] < t.size[0] * 1.3, "foot": turn}
		match t.what:
			"long_clock":
				q.merge({"r": 0.17, "at": turn * KvBuild.at(Vector3(0, 1.68, 0.268))})
			"wall_clock":
				q.r = (t.size[0] - (0.05 if q.round else 0.12)) * 0.5
				q.at = turn * KvBuild.at(Vector3(0, 0, 0.034 if q.round else 0.094))
			"alarm_clock":
				q.merge({"r": 0.047, "at": turn * KvBuild.at(Vector3(0, 0.065, 0.053))})
				if t.get("on", "") == HOUSE + "/shelf/1" and t.at[2] < left:
					left = t.at[2]
					wrong = list.size()
			"pocket_watch":
				q.merge({"r": 0.020, "at": turn * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.0135, 0))})
		list.append(q)
	for t: Dictionary in things:                              # the wrong one stands on his lunch tin before the others, where everybody sees it
		if t.what == "lunch_tin" and t.get("on", "") == HOUSE + "/shelf/1":
			var foot := Transform3D(Basis(Vector3.UP, -PI / 2 + 0.12), Vector3(t.at[0] - 0.035, t.at[1] + t.size[1], t.at[2]))
			list[wrong].foot = foot
			list[wrong].at = foot * KvBuild.at(Vector3(0, 0.065, 0.053))
	for m: Array in MORE:
		var turn := Transform3D(Basis(Vector3.UP, m[3]), Vector3(m[0], m[1], m[2]))
		if m[5] == 0.0:
			list.append({"what": "alarm_clock", "id": "", "round": true, "foot": turn, "r": 0.047, "at": turn * KvBuild.at(Vector3(0, 0.065, 0.053))})
		else:
			list.append({"what": "wall_clock", "id": "", "round": m[4], "foot": turn, "r": m[5], "at": turn * KvBuild.at(Vector3(0, 0, 0.034 if m[4] else 0.094))})


static func _seconds_of_swing(q: Dictionary) -> float:
	return 2.0 if q.what == "long_clock" else 2.0 * sqrt(q.r * 2.1)


func _case(b: KvBuild, i: int) -> void:
	var q := list[i]
	var f: Transform3D = q.foot
	var r: float = q.r
	var lying := Basis(Vector3.RIGHT, PI / 2)                  # what is turned round y looks along z
	var wood: Color = WOODS[(i * 7) % WOODS.size()]
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	match q.what:
		"long_clock":
			for p: Array in [[0.20, 0.40, 0.48, 0.26], [0.91, 1.02, 0.36, 0.20], [1.675, 0.51, 0.48, 0.26], [1.955, 0.05, 0.54, 0.28], [0.42, 0.04, 0.44, 0.24], [1.41, 0.04, 0.44, 0.24], [0.03, 0.06, 0.52, 0.28]]:
				b.box(f * KvBuild.at(Vector3(0, p[0], p[3] * 0.5)), Vector3(p[2], p[1], p[3]), wood)
			b.turned(f * KvBuild.at(Vector3(0, 1.98, 0.14)), [[0.004, 0.09], [0.022, 0.06], [0.012, 0.03], [0.04, 0.0]], BRASS, 8)
			b.uv2 = Vector2(KvBuild.PAINT, 0)
			b.box(f * KvBuild.at(Vector3(0, 0.92, 0.201)), Vector3(0.24, 0.84, 0.003), DARK)
		"wall_clock":
			if q.round:
				b.turned(f * Transform3D(lying, Vector3.ZERO), [[r + 0.002, 0.045], [r + 0.012, 0.046], [r + 0.028, 0.030], [r + 0.030, 0.0]], wood if i % 3 else PAINTS[i % PAINTS.size()], 20)
			else:
				b.box(f * KvBuild.at(Vector3(0, -r * 1.0 + 0.0, 0.045)), Vector3(r * 2 + 0.08, r * 4 + 0.05, 0.09), wood)
				b.box(f * KvBuild.at(Vector3(0, r + 0.055, 0.052)), Vector3(r * 2 + 0.13, 0.03, 0.105), wood)
				b.box(f * KvBuild.at(Vector3(0, r + 0.080, 0.048)), Vector3(r * 1.2, 0.026, 0.07), wood)
				b.box(f * KvBuild.at(Vector3(0, -r * 3.0 - 0.03, 0.052)), Vector3(r * 2 + 0.11, 0.022, 0.10), wood)
				b.uv2 = Vector2(KvBuild.PAINT, 0)
				b.box(f * KvBuild.at(Vector3(0, -r * 2.05, 0.0905)), Vector3(r * 1.5, r * 1.6, 0.002), DARK)
		"alarm_clock":
			b.uv2 = Vector2(KvBuild.PAINT, 0)
			var paint: Color = PAINTS[(i * 3) % PAINTS.size()]
			b.turned(f * Transform3D(lying, Vector3(0, 0.065, 0)), [[0.049, 0.058], [0.054, 0.056], [0.056, 0.046], [0.056, 0.008], [0.050, 0.0], [0.002, 0.0]], paint, 16)
			b.uv2 = Vector2(KvBuild.METAL, 0)
			var bright := BRASS if i % 2 else STEEL
			for s: float in [-1.0, 1.0]:
				var tilt := Transform3D(Basis(Vector3.BACK, -s * 0.45), Vector3(s * 0.030, 0.118, 0.026))
				b.turned(f * tilt, [[0.002, 0.020], [0.014, 0.017], [0.022, 0.008], [0.023, 0.0]], bright, 8)
				b.rod([f * Vector3(s * 0.034, 0.0, 0.030), f * Vector3(s * 0.026, 0.024, 0.028)], 0.004, bright, 4)
			b.rod([f * Vector3(-0.026, 0.136, 0.026), f * Vector3(-0.012, 0.150, 0.026), f * Vector3(0.012, 0.150, 0.026), f * Vector3(0.026, 0.136, 0.026)], 0.0025, bright, 4)
			b.rod([f * Vector3(0, 0.120, 0.026), f * Vector3(0, 0.138, 0.026)], 0.003, bright, 4)
		"pocket_watch":
			b.uv2 = Vector2(KvBuild.METAL, 1)
			var bright := BRASS if i % 3 else STEEL
			b.turned(f, [[0.0205, 0.0135], [0.0235, 0.012], [0.025, 0.006], [0.021, 0.001]], bright, 14)
			b.rod([f * Vector3(0, 0.007, -0.024), f * Vector3(0, 0.007, -0.031)], 0.0032, bright, 5)
			var ring := []
			for k in 9:
				ring.append(f * Vector3(sin(TAU * k / 8.0) * 0.008, 0.007, -0.038 - cos(TAU * k / 8.0) * 0.008))
			b.rod(ring, 0.0012, bright, 3)


## A disc with its glass and hands, and what swings below.
func _face(b: KvBuild, i: int) -> void:
	var q := list[i]
	var at: Transform3D = q.at
	var r: float = q.r
	var style := 3.0 if q.what == "pocket_watch" else 2.0 if q.what == "alarm_clock" else 1.0 if q.what == "long_clock" or not q.round or i % 3 == 0 else 0.0
	b.uv2 = Vector2(i, style)
	var c: Color = FACES[(i * 5) % FACES.size()]
	if q.what == "alarm_clock" and i % 3 == 0:
		c = Color(0.05, 0.05, 0.05)
	var n := 24 if r > 0.08 else 14
	b.st.set_tangent(Plane(at.basis.x, 1.0))
	for k in n:
		for s: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * k / n), Vector2.from_angle(-TAU * (k + 1) / n)]:
			b.corner(at * Vector3(s.x * r, s.y * r, 0), at.basis.z, c, s)
	b.count += n
	if q.what in ["long_clock", "wall_clock"] and not q.round or q.what == "long_clock":
		var long := 0.92 if q.what == "long_clock" else r * 2.25      # it hangs from behind the dial
		var bob := 0.052 if q.what == "long_clock" else r * 0.30
		var z := -0.058 if q.what == "long_clock" else 0.0
		b.uv2 = Vector2(i, 10.0 + _seconds_of_swing(q))
		var top := -0.76 if q.what == "long_clock" else -r * 1.30
		top = -0.35 if q.what == "long_clock" else top
		for p: Array in [[Vector2(-0.0022, top), Vector2(0.0022, top), Vector2(0.0022, -long), Vector2(-0.0022, -long)]]:
			for j: int in [0, 1, 2, 0, 2, 3]:
				b.corner(at * Vector3(p[j].x, p[j].y, z + 0.004), at.basis.z, BRASS, p[j])
		for k in 12:
			for s: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * k / 12), Vector2.from_angle(-TAU * (k + 1) / 12)]:
				var p := s * bob + Vector2(0, -long)
				b.corner(at * Vector3(p.x, p.y, z + (0.010 if s == Vector2.ZERO else 0.005)), at.basis.z, BRASS, p)
		b.count += 14


# ---------------------------------------------------------------- what others may ask for

## This clock stands, alone. Its pendulum comes to rest in three seconds.
func stop(i: int) -> void:
	if _state[i].y < 0.0:
		_state[i].y = _time() + _state[i].x
	_swing[i] = 0.0
	_write()


func go(i: int) -> void:
	_state[i].y = -1.0
	_swing[i] = 1.0
	_write()


func stop_all(but := -1) -> void:
	for i in COUNT:
		if i != but:
			stop(i)


func is_going(i: int) -> bool:
	return _state[i].y < 0.0


func set_to(i: int, hour: int, minute: int) -> void:
	var t := float((hour % 12) * 3600 + minute * 60)
	if is_going(i):
		_state[i].x = t - _time()
	else:
		_state[i].y = t
	_write()


## [hour, minute] as this one shows it.
func shows(i: int) -> Array:
	var t := fposmod(_state[i].y if _state[i].y >= 0.0 else _time() + _state[i].x, 43200.0)
	return [int(t / 3600.0), int(fmod(t, 3600.0) / 60.0)]


func nearest(p: Vector3) -> int:
	var best := 0
	for i in COUNT:
		if (place(i) - p).length() < (place(best) - p).length():
			best = i
	return best


## The middle of its dial, in the lane.
func place(i: int) -> Vector3:
	return position + (list[i].at as Transform3D).origin


# ---------------------------------------------------------------- each picture

func _time() -> float:
	return fposmod(START + (_lane.line.minute if _lane.line else 0.0) * 60.0, 43200.0)


func look_from(eye: Vector3) -> void:
	var p := eye - position
	var out := Vector2(maxf(maxf(-p.x, p.x - 8.0), 0.0), maxf(maxf(p.z, -7.0 - p.z), 0.0)).length()
	_far = {"weak": 7.0, "middle": 16.0, "strong": 30.0}[KvHouse.level]
	var above := p.y > 3.2 and out < 2.0                       # from his bed you don't see them
	var seen := KvSeen.from(eye, KvSeen.level) if out > 0.0 else -1      # from the street only where one sees into the room
	visible = out < _far and not above and p.y < 6.0 and (KvSeen.has(seen, "in N6 0") or KvSeen.has(seen, "deep N6 0"))
	if visible:
		var share := clampf((_far - out) / 1.5, 0.0, 1.0)
		var fades := share < 1.0
		if cases.get_meta("fades", false) != fades:
			cases.set_meta("fades", fades)
			cases.material_override = KvThings.material(false, fades)
		if fades:
			cases.set_instance_shader_parameter("share", share)
		(dials.material_override as ShaderMaterial).set_shader_parameter("share", share)


func _process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	var moved := false
	for i in COUNT:
		var z := move_toward(_state[i].z, _swing[i], dt / 3.0)
		if z != _state[i].z:
			_state[i].z = z
			moved = true
	if moved:
		_write()
	if visible:
		(dials.material_override as ShaderMaterial).set_shader_parameter("now", _time())


func _write() -> void:
	(dials.material_override as ShaderMaterial).set_shader_parameter("clocks", _state)
