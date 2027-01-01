class_name KvGunTale
extends Node3D
## The small things a look of a trade brings (K-49): wheels that turn while you load, bells that hang, a needle that finds north. Shown to
## 15 m. A painted look brings one thing that hangs beside the barrel (tools/kv/machines/hung.py). It only listens to its gun: it changes nothing, and it's never louder than HEARD_M, so it tells nobody more than the gun does.
##   KvGunTale.give(gun, "clockmaker", KvGunLook.TRADES.clockmaker)

const HEARD_M := 9.0
const HANGS_HZ := 1.7                                    ## how fast a short string swings
const RATE := 22050

static var _sounds := {}

var of: KvGunShape
var it: KvMachine
var told := {}
var wound := 0.0                                         ## turns: goes on while the gun is open
var shots := 0.0                                         ## how many, softly
var _fired := 0
var _wait := 0.0
var _open := 0.0
var _kick := 0.0
var _left := 1.0
var _age := 0.0
var _hangs := {}                                         ## bone: [way it hangs, how fast that changes, where it was, how fast it went]
var _north := Vector2(0, 0)
var _on := ""                                           ## the part of the gun it is tied to
var _home := Vector3.ZERO
var _voice: AudioStreamPlayer3D


static func give(gun: KvGunShape, id: String, told_: Dictionary) -> KvGunTale:
	var t := KvGunTale.new()
	t.name = "Tale"
	t.of = gun
	t.told = told_
	t.it = KvMachine.make(id, "middle")
	t.add_child(t.it)
	gun.shape.add_child(t)
	if t.it.parts.has("ring"):
		t._tie(KvGunLook.TIES[gun.kind])
	for p: String in t.it.parts:
		if p.begins_with("hang_"):
			t._hangs[p] = [Vector3.DOWN, Vector3.ZERO, Vector3.INF, Vector3.ZERO]
	t.level(gun.shape.level_now)
	return t


func level(l: String) -> void:
	visible = l != "far"
	set_process(visible)
	if visible:
		it.set_level_once(l)


## What hangs is tied to the barrel: its cord goes round it, and the thing hangs on the left, where your own eye sees it.
func _tie(at: Array) -> void:
	var s := it.skeleton
	it.scale = Vector3.ONE * float(at[4])
	it.position = Vector3(0, at[1], -at[0])
	s.set_bone_pose_scale(it.parts.ring, Vector3(at[2] / at[4], at[3] / at[4], 0.010) * 100.0 if at[2] > 0.0 else Vector3.ONE * 0.0001)
	for p: String in it.parts:
		var b: int = it.parts[p]
		if p.begins_with("hang_") and s.get_bone_parent(b) == it.parts.body:
			var to := s.get_bone_rest(b).origin + Vector3(-(at[2] + float(told.get("off", 0.0085))) / at[4], 0, 0)
			s.set_bone_rest(b, Transform3D(Basis(), to))
			s.set_bone_pose_position(b, to)
	_own()
	if at.size() > 5:                                     # barrels that tip open take it with them
		_on = at[5]
		_home = it.position - KvMachine._v(of.shape.told.parts[of.shape.parts[_on]].at)


## The sculpted part that only this look has: round the fore end, under the stock, or along both its sides.
func _own() -> void:
	var fit: Dictionary = KvGunLook.OWN.get("rifle" if of.kind == "longeye" else of.kind, {})
	for p: String in it.parts:
		if not p.begins_with("own_"):
			continue
		var f: Array = fit.get(p.get_slice("_", 1), [])
		if f.is_empty() or f[-1] == 0:                    # no room for it on this gun
			it.skeleton.set_bone_pose_scale(it.parts[p], Vector3.ONE * 0.0001)
			continue
		var b := Basis.IDENTITY
		var to := Vector3.ZERO
		match p:
			"own_rope":
				to = Vector3(0, f[1], -f[0])
				b = Basis.from_scale(Vector3(f[2] / 0.0175, f[3] / 0.0185, f[4] / 0.050))
			"own_board":
				var long := Vector2(f[2] - f[0], f[3] - f[1])
				to = Vector3(0, f[1], -f[0])
				b = Basis(Vector3.RIGHT, long.angle()).scaled_local(Vector3.ONE * (long.length() / 0.180))
			_:
				to = Vector3(f[2] * (-1.0 if p.ends_with("l") else 1.0), f[1], -f[0])
				b = Basis.from_scale(Vector3.ONE * (f[3] / 0.120))
		var me := it.transform.affine_inverse() * Transform3D(b, to)
		var bone: int = it.parts[p]
		it.skeleton.set_bone_rest(bone, Transform3D(Basis.IDENTITY, me.origin))
		it.skeleton.set_bone_pose(bone, me)


## What KvGunShape.move_parts was told.
func gun_moved(open: float, wait: float, kick: float) -> void:
	if wait > _wait + 0.3:
		_fired += 1
		_say("shot")
	if open > 0.02 and _open <= 0.02:
		_say("open")
	elif open < 0.98 and _open >= 0.98:
		_say("shut")
	_wait = wait
	_open = open
	_kick = kick


func left(share: float) -> void:
	_left = share


func _process(dt: float) -> void:
	step(minf(dt, 0.1))


func step(dt: float) -> void:
	_age += dt
	wound += dt * 1.15 * smoothstep(0.0, 0.4, _open)
	shots = lerpf(shots, float(_fired), 1.0 - exp(-14.0 * dt))
	for p: String in told.get("moves", {}):
		var by: Array = told.moves[p]
		var v: float = {"wound": wound, "shots": shots, "kick": _kick, "left": _left, "age": _age}.get(by[0], 0.0)
		if str(by[0]).begins_with("part "):
			v = of.shape.share.get(str(by[0]).trim_prefix("part "), 0.0)
		it.move(p, fposmod(v * by[1], 1.0) if by[0] in ["wound", "shots", "age"] else v * by[1])
	if _on != "":
		var on := of.shape.skeleton.get_bone_pose(of.shape.parts[_on])
		it.transform = Transform3D(on.basis.orthonormalized().scaled(it.scale), on * _home)
	if told.has("north"):
		_find_north(dt)
	for p: String in _hangs:
		_hang(p, dt)


## A string hangs where the earth pulls, a little late, and swings when the hand stops.
func _hang(p: String, dt: float) -> void:
	var h: Array = _hangs[p]
	var b: int = it.parts[p]
	var frame := it.global_basis if is_inside_tree() else Basis.IDENTITY
	var up := _pose(it.skeleton.get_bone_parent(b))       # the second thing on a string hangs from the first
	var at: Vector3 = (it.global_transform if is_inside_tree() else Transform3D.IDENTITY) * (up * it.skeleton.get_bone_rest(b).origin)
	if not (h[2] as Vector3).is_finite() or at.distance_to(h[2]) > 1.0:
		h[2] = at
	var goes: Vector3 = (at - h[2]) / maxf(dt, 0.001)
	var pushed: Vector3 = ((goes - h[3]) / maxf(dt, 0.001)).limit_length(14.0) / 9.8
	h[2] = at
	h[3] = (h[3] as Vector3).lerp(goes, 1.0 - exp(-20.0 * dt))
	var w := TAU * HANGS_HZ
	h[1] += ((Vector3.DOWN - pushed * 0.55 - h[0]) * w * w - h[1] * 2.0 * 0.16 * w) * dt
	h[0] = ((h[0] as Vector3) + h[1] * dt).normalized()
	var way: Vector3 = frame.orthonormalized().inverse() * h[0]
	way.x = minf(way.x, 0.10)                             # its gun is in the way on the right
	way = way.normalized()
	if way.y > 0.95:
		return
	it.skeleton.set_bone_pose_rotation(b, up.basis.get_rotation_quaternion().inverse() * Quaternion(Vector3.DOWN, way))


func _pose(b: int) -> Transform3D:
	var t := Transform3D.IDENTITY
	while b >= 0:
		t = it.skeleton.get_bone_pose(b) * t
		b = it.skeleton.get_bone_parent(b)
	return t


func _find_north(dt: float) -> void:
	var n := (it.global_basis if is_inside_tree() else Basis.IDENTITY).orthonormalized().inverse() * Vector3.FORWARD
	var to := atan2(n.z, n.y)
	_north.y += (angle_difference(_north.x, to) * 60.0 - _north.y * 3.2) * dt
	_north.x += _north.y * dt
	it.skeleton.set_bone_pose_rotation(it.parts[told.north], Quaternion(Vector3.RIGHT, _north.x))


func _say(what: String) -> void:
	if not told.get("says", {}).has(what) or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.bus = KvSound.GUNS
		_voice.unit_size = 1.6
		_voice.max_distance = HEARD_M
		_voice.volume_db = -9.0
		add_child(_voice)
	_voice.stream = sound(told.says[what])
	_voice.pitch_scale = randf_range(0.97, 1.03)
	_voice.play()


## Made in code. `s`: seconds long, "tick:n,hz,every", "ring:hz,fall", "rub:hz,every", "drop:hz", "creak:hz,s", "pour:s".
static func sound(recipe: String) -> AudioStreamWAV:
	if _sounds.has(recipe):
		return _sounds[recipe]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(recipe)
	var hits := []                                          # [when, hz, how fast it dies, how loud, how much noise]
	var long := 0.2
	for part in recipe.split(" ", false):
		var q := part.get_slice(":", 1).split_floats(",")
		match part.get_slice(":", 0):
			"tick":
				for i in int(q[0]):
					hits.append([i * q[2] * rng.randf_range(0.9, 1.1), q[1] * rng.randf_range(0.94, 1.06), 260.0, 0.42, 0.6])
			"ring":
				for o: Array in [[1.0, 0.36, 1.0], [2.02, 0.17, 1.5], [2.74, 0.15, 1.9], [4.11, 0.08, 2.8], [5.4, 0.05, 4.0]]:
					hits.append([0.0 if q.size() < 3 else q[2], q[0] * o[0], q[1] * o[2], o[1], 0.0])
			"rub":
				for i in 24:
					hits.append([i * q[1] * rng.randf_range(0.8, 1.2), q[0] * rng.randf_range(0.8, 1.25), 90.0, 0.10, 1.0])
			"creak":                                           # wood on an old pin: short knocks that get closer
				var when := 0.0
				while when < q[1]:
					hits.append([when, q[0] * rng.randf_range(2.6, 3.4) * (1.0 + 0.6 * when / q[1]), 120.0, 0.16, 0.25])
					when += rng.randf_range(0.8, 1.2) / lerpf(38.0, 95.0, sin(PI * when / q[1]))
			"pour":
				for i in int(q[0] * 90.0):
					var u := rng.randf()
					hits.append([u * u * q[0], rng.randf_range(500, 2600), 45.0, 0.10, 0.8])
			"drop":
				hits.append([0.0, q[0], 38.0, 0.5, 0.35])
	for h: Array in hits:
		long = maxf(long, h[0] + 5.0 / h[2])
	var n := int(minf(long, 2.2) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for h: Array in hits:
		var from := int(h[0] * RATE)
		var last := 0.0
		for i in range(from, mini(n, from + int(6.0 / h[2] * RATE))):
			var s := float(i - from) / RATE
			last += (rng.randf_range(-1, 1) - last) * clampf(h[1] / 6000.0, 0.15, 0.9)
			out[i] += h[3] * exp(-h[2] * s) * minf(s * 2500.0, 1.0) * lerpf(sin(TAU * h[1] * s), last * 1.6, h[4])
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n:
		d.encode_s16(i * 2, int(clampf(out[i] * minf((n - i) / 400.0, 1.0), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = d
	_sounds[recipe] = w
	return w
