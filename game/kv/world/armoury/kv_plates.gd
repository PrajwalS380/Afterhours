class_name KvPlates
extends MultiMeshInstance3D
## Round iron plates on chains (K-50), all in one drawing. A ball sets them swinging, and they answer: iron, not a bell (D-1869).

const P := preload("res://game/kv/world/armoury/kv_armoury_plan.gd")
const HANG := 0.42                       ## m from the bar to the middle, for a plate of 25 cm

var _turn: Array[float] = []
var _pace: Array[float] = []
var _voice: Array[AudioStreamPlayer3D] = []
var _next := 0
static var _clank: AudioStreamWAV


func _ready() -> void:
	name = "Plates"
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _shape()
	multimesh.instance_count = P.PLATES.size()
	_turn.resize(P.PLATES.size())
	_turn.fill(0.0)
	_pace.resize(P.PLATES.size())
	_pace.fill(0.0)
	custom_aabb = AABB(Vector3(-P.RANGE, 0, -P.FAR), Vector3(2 * P.RANGE, 4, P.FAR))
	for i in P.PLATES.size():
		_put(i)
	for i in 3:
		var v := AudioStreamPlayer3D.new()
		v.bus = KvSound.WORLD
		v.stream = clank()
		v.unit_size = 14.0
		v.max_distance = 130.0
		add_child(v)
		_voice.append(v)


static func at(i: int) -> Vector3:
	return Vector3(P.PLATES[i][0], P.PLATES[i][2], -P.PLATES[i][1])


func between(from: Vector3, to: Vector3) -> int:
	var d := to - from
	for i in P.PLATES.size():
		var p := at(i)
		if absf(d.z) > 0.001:
			var k := (p.z - from.z) / d.z
			if k >= 0.0 and k <= 1.0 and (from + d * k).distance_to(p) < P.PLATES[i][3]:
				return i
	return -1


func hit(i: int, _where: Vector3, way: Vector3) -> void:
	_pace[i] = clampf(_pace[i] + signf(-way.z) * 5.0, -9.0, 9.0)
	var v := _voice[_next]
	_next = (_next + 1) % _voice.size()
	v.position = at(i)
	v.pitch_scale = 0.27 / P.PLATES[i][3] * randf_range(0.97, 1.03)
	v.play()


func _process(dt: float) -> void:
	for i in _turn.size():
		if absf(_turn[i]) < 0.0005 and absf(_pace[i]) < 0.0005:
			continue
		_pace[i] += (-_turn[i] * 20.0 - _pace[i] * 0.8) * dt
		_turn[i] = clampf(_turn[i] + _pace[i] * dt, -1.2, 1.2)
		_put(i)


func _put(i: int) -> void:
	var r: float = P.PLATES[i][3]
	var bar := at(i) + Vector3(0, 0.55, 0)
	var b := Basis(Vector3.RIGHT, _turn[i])
	multimesh.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(r / 0.25, r / 0.25, 1.0)), bar - b.y * 0.55))


static func _shape() -> ArrayMesh:
	var b := KvBuild.new()
	var face := Basis(Vector3.RIGHT, PI / 2)
	var white := Color(0.60, 0.56, 0.46, 0.6)
	var red := Color(0.36, 0.09, 0.06, 0.55)
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	var rings := [[0.0, 0.055, red], [0.055, 0.115, white], [0.115, 0.175, red], [0.175, 0.235, white]]
	for q: Array in rings:
		b.turned(Transform3D(face, Vector3.ZERO), [[q[0], 0.008], [q[1], 0.008]], q[2], 24)
	b.uv2 = Vector2(KvBuild.RUST, 0)
	b.turned(Transform3D(face, Vector3.ZERO), [[0.235, 0.008], [0.25, 0.004], [0.25, -0.006], [0.0, -0.008]], Color(0.15, 0.10, 0.08, 0.7), 24)
	for s: float in [-1.0, 1.0]:
		b.rod([Vector3(s * 0.17, 0.17, 0), Vector3(s * 0.17, 0.55, 0)], 0.006, Color(0.12, 0.10, 0.09, 0.6), 4)
	return b.mesh(KvThings.material())


## A ball on a thick plate that hangs: a hard knock, then a clatter that dies at once. No clean tone in it (D-1869).
static func clank() -> AudioStreamWAV:
	if _clank == null:
		const RATE := 22050
		var rng := RandomNumberGenerator.new()
		rng.seed = 50
		var n := int(RATE * 0.6)
		var raw := PackedFloat32Array()
		raw.resize(n)
		var hiss := PackedFloat32Array()
		hiss.resize(n)
		for i in n:
			hiss[i] = rng.randf_range(-1.0, 1.0)
			raw[i] = hiss[i] * exp(-i * 170.0 / RATE) * 0.8
		for b: Array in [[620.0, 90.0, 0.9, 13.0], [1130.0, 130.0, 1.0, 12.0], [1810.0, 190.0, 1.0, 15.0], [2650.0, 260.0, 0.9, 19.0], [3900.0, 380.0, 0.8, 25.0]]:
			var a := exp(-PI * b[1] / RATE)                      # noise through a band as wide as a plate that hangs badly: it never sings
			var c := 2.0 * a * cos(TAU * b[0] / RATE)
			var much: float = b[2] * 1.95 * sqrt(100.0 / b[1]) * (1.0 - a)
			var y1 := 0.0
			var y2 := 0.0
			for i in n:
				var y := hiss[i] * much + c * y1 - a * a * y2
				y2 = y1
				y1 = y
				raw[i] += y * exp(-i * b[3] / RATE)
		var d := PackedByteArray()
		d.resize(n * 2)
		for i in n:
			d.encode_s16(i * 2, int(clampf(raw[i] * 0.84, -1.0, 1.0) * 32000.0))
		_clank = AudioStreamWAV.new()
		_clank.format = AudioStreamWAV.FORMAT_16_BITS
		_clank.mix_rate = RATE
		_clank.data = d
	return _clank
