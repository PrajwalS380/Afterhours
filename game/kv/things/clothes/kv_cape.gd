class_name KvCape
extends KvCoat
## What hangs from the shoulders (K-32): poncho, rubber cape, tarpaulin, shawl. The same 13 strands as a coat, but the first
## point lies at the neck, the second on the shoulder, and arms push the cloth instead of legs.

const SHOULDER := 0.075                          ## m below the neck joint: where it bends down
const CHEST := 0.30

static var _bodies := {}                         ## who → [ring on the shoulders, ring at the chest]

var _edge := PackedFloat32Array()                ## reach at the shoulder, for each strand
var _trunk := PackedFloat32Array()               ## and at the chest
var _steps := PackedFloat32Array()               ## m between two points, for each strand
var legs := PackedVector3Array()                 ## hip, knee, ankle, left then right: they push it too
var _thick := 0.12
var _open := 0.0                                 ## m between the front edges at the hem


func setup_cape(who: String, shirt: Mesh, neck: Vector3, leg: Array, kind: String) -> void:
	var piece := KvWardrobe.of(kind)
	name = "coat"
	_neck = neck
	_flare = piece.flare
	_open = piece.get("open", 0.0)
	if not _bodies.has(who):
		_bodies[who] = [_measure(shirt, neck - Vector3(0, SHOULDER, 0)), _wider(_measure(shirt, neck - Vector3(0, CHEST, 0)), _measure(shirt, neck - Vector3(0, 0.62, 0)))]
	_edge = _bodies[who][0]
	_trunk = _bodies[who][1]
	thigh = 0.082
	_thick = _measure_thigh(shirt, leg[0], leg[1]) * 0.96
	var tall: float = neck.y * piece.long
	for i in STRANDS:
		var a := _angle(i)
		_way.append(Vector3(sin(a), 0, cos(a)))
		var long: float = tall * (1.0 + piece.get("back", 0.0) * maxf(-cos(a), 0.0) + piece.get("corners", 0.0) * pow(absf(sin(2.0 * a)), 2.0))
		_steps.append((long - _edge[i] * 0.8) / (POINTS - 2))
	for j in POINTS:
		_wide.append(TAU * LAPS * (0.09 if j == 0 else 0.215 + _flare * (j - 1) / (POINTS - 2)) / (STRANDS - 1) * 1.05)
	_draws(piece.dye, tall, kind)
	_skirt.set_shader_parameter("collar", 0.0)
	_skirt.set_shader_parameter("belt", 0.0)
	_skirt.set_shader_parameter("from_neck", 0.0)
	_skirt.set_shader_parameter("most", 0.14)
	_skirt.set_shader_parameter("more_thick", _thick)
	_skirt.set_shader_parameter("trim", kind in ["tarp", "shawl"])


static func _wider(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	for i in a.size():
		a[i] = maxf(a[i], b[i]) + 0.018
	return a


func _rest_of(chest: Transform3D, i: int, j: int) -> Vector3:
	var way := _way[i]
	if j == 0:
		return chest * (_neck + way * 0.072 + Vector3(0, 0.012 - 0.022 * way.z, 0))
	return chest * (_neck + way * (_edge[i] * (1.0 - 0.26 * way.x * way.x) + 0.018) - Vector3(0, SHOULDER - 0.040 * way.x * way.x, 0))


func hang_cape(body: Transform3D, chest: Transform3D) -> void:
	for i in STRANDS:
		for j in POINTS:
			var k := i * POINTS + j
			points[k] = _rest_of(chest, i, mini(j, 1)) + (_way[i] * _flare * 0.25 + Vector3.DOWN) * _steps[i] * maxi(j - 1, 0)
			_was[k] = body * points[k]
			_old[k] = _was[k]


## `arms`: shoulder, elbow and the middle of the hand, left then right, in the body's space.
func step(dt: float, body: Transform3D, _hips: Transform3D, chest: Transform3D, arms: PackedVector3Array, floor_ := 0.0) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	_skip = (_skip + 1) % 3
	_saved += dt
	if cam and _skip != 0 and dt >= 0.001 and cam.global_position.distance_squared_to(body.origin) > NEAR * NEAR:
		return
	dt = _saved
	_saved = 0.0
	if _was[0].distance_squared_to(body * _rest_of(chest, 0, 0)) > 1.0 or dt < 0.001:
		hang_cape(body, chest)
	dt = minf(dt, 0.1)
	_t += dt
	var home := body.affine_inverse()
	var blow := home.basis * wind * (0.75 + 0.45 * sin(_t * 1.7) + 0.30 * sin(_t * 4.3 + 1.0))
	var drag := lerpf(1.3, 0.7, wet)
	var fall := Vector3.DOWN * 9.81 * dt * dt
	var axis := chest * (_neck + Vector3(0, -0.2, -0.01))
	var lean := (chest.basis.y / chest.basis.y.y) if chest.basis.y.y > 0.3 else Vector3.UP
	for i in STRANDS:
		var way := _way[i]
		var gust := blow * (0.55 + 0.45 * way.dot(-blow.normalized()) if blow != Vector3.ZERO else 0.0)
		var k := i * POINTS
		points[k] = _rest_of(chest, i, 0)
		points[k + 1] = _rest_of(chest, i, 1)
		for j in range(2, POINTS):
			var p := home * _was[k + j]
			var v := (p - home * _old[k + j]).limit_length(0.35)
			points[k + j] = p + v * (1.0 - drag * dt) + gust * drag * dt * dt + fall
	for turn in 2:
		for j in range(2, POINTS):
			var most := _wide[j]
			for i in STRANDS - 1:
				var a := i * POINTS + j
				var gap := points[a + POINTS] - points[a]
				var d := gap.length()
				if d > most:
					gap *= 0.5 * (1.0 - most / d)
				elif d < most * 0.35 and d > 0.001:
					gap *= 0.25 * (1.0 - most * 0.35 / d)
				else:
					continue
				points[a] += gap
				points[a + POINTS] -= gap
			var b := (STRANDS - 1) * POINTS + j                         # the front: closed, or open towards the hem
			var gap := points[b] - points[j]
			var d := gap.length()
			var most_ := 0.02 + _open * (j - 1)
			if d > most_:
				gap *= 0.5 * (1.0 - most_ / d)
				points[j] += gap
				points[b] -= gap
		for i in STRANDS:
			var way := _way[i]
			var k := i * POINTS
			for j in range(2, POINTS):
				var p := points[k + j]
				var out := 0.0
				for l: int in [0, 1, 3, 4]:
					var upper := l % 3 == 0
					out = maxf(out, _out_of(p, way, arms[l], arms[l + 1], thigh * (0.92 if upper else 0.76), thigh * (0.76 if upper else 0.74)))
				out = minf(out, 0.14)
				if j > 2:
					for l: int in [0, 1, 3, 4]:
						var upper := l % 3 == 0
						out = maxf(out, _out_of(p, way, legs[l], legs[l + 1], _thick * (1.0 if upper else 0.82), _thick * (0.82 if upper else 0.68)))
				p += way * out
				var mid := axis + lean * (p.y - axis.y)                     # never inside the chest or the hips
				p += way * maxf(_trunk[i] + 0.012 - (p - mid).dot(way), 0.0)
				var up := points[k + j - 1]
				p = up + (p - up).normalized() * _steps[i]
				p.y = maxf(p.y, floor_ + 0.012)
				points[k + j] = p
	for k in points.size():
		var now := body * points[k]
		_old[k] = _was[k]
		_was[k] = now
	_skirt.set_shader_parameter("points", points)
	_skirt.set_shader_parameter("legs", arms)
	_skirt.set_shader_parameter("more", legs)
	_skirt.set_shader_parameter("wet", wet)
	_skirt.set_shader_parameter("chest", chest)
