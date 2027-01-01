class_name KvCoat
extends MeshInstance3D
## A raincoat that hangs, swings and folds (piece 9, chapter 25). Any person can wear it: it's cut from their own shirt.
##   Above the belt: the shirt's mesh once more, a little outside itself (kv_coat_top.gdshader).
##   Below the belt: cloth. 13 strands of 6 points with weight, wind and legs that push them. The graphics chip lays the
##   surface over them, and folds it where the cloth is wider than its place.
## The front is open below the belt. Everything is counted in the body's own space, kept in the world's.

const STRANDS := 13
const POINTS := 6                                ## the first hangs on the belt
const LAPS := 1.05                               ## the front edges lie over each other
const FLARE := 0.13                              ## m wider at the hem than at the hips
const OFF := 0.022                               ## m between the body and the cloth at the widest place of the hips
const LOW := 9                                   ## how many heights of the hips are measured, LOW_STEP apart, from the belt down
const LOW_STEP := 0.03
const RESTS := [0.0, 0.60, 0.50, 0.42, 0.36, 0.30]     ## the same for somebody who stands in still air
const HOLDS := [0.0, 0.50, 0.20, 0.05, 0.020, 0.008]      ## how firmly each point keeps to the cut: over the hips it is sewn to shape
const NEAR := 6.0                                ## m from the eye: from here on the cloth is counted every third tick
## How thick a leg is at hip, knee and ankle, as a share of `thigh`: 0.92, 0.76, 0.62 (measured on eleven people). Also in kv_coat.gdshader.
const ACROSS := 26                               ## each of the two halves: they meet in the middle of the back
const DOWN := 14
const TopShader := preload("res://game/kv/people/kv_coat_top.gdshader")
const SkirtShader := preload("res://game/kv/people/kv_coat.gdshader")

static var _rings := {}                          ## who → distances of the shirt at the belt, for each strand
static var _mesh: ArrayMesh

var wind := Vector3.ZERO                         ## m/s, in the world
var wet := 0.0
var thigh := 0.100
var points := PackedVector3Array()               ## in the body's space, strand by strand
var top := ShaderMaterial.new()
var _skirt := ShaderMaterial.new()
var _was := PackedVector3Array()                 ## in the world: where they are and where they were
var _old := PackedVector3Array()
var _way := PackedVector3Array()                 ## outward, for each strand
var _ring := PackedFloat32Array()
var _cut := PackedVector2Array()                 ## for each point: m outward and down from its place on the belt, as it was cut
var _stood := Vector3.ZERO
var _vent := 0.0                                 ## how far the slit at the back stands open, 0…1
var _wide := PackedFloat32Array()                ## cloth between two strands, for each row
var _drop := 0.12                                ## m between two points of a strand
var _flare := FLARE
var _shut := 4                                   ## points of the front edges that are buttoned
var _belt := 0.0                                 ## m over the hip joints
var _neck := Vector3.ZERO
var _t := 0.0
var _saved := 0.0                                ## s not counted yet
var _skip := randi() % 3                         ## so that not all coats are counted in the same tick


## `shirt`: the mesh of the person's clothes. `hip`: middle of the hip joints, `leg`: hip joint and knee of the left leg,
## `neck`: place of the neck, all at rest.
func setup(who: String, shirt: Mesh, hip: Vector3, leg: Array, neck: Vector3, dye: Color, kind := "") -> void:
	var piece := KvWardrobe.of(kind)
	name = "coat"
	_belt = 0.115 * hip.y / 0.93
	_neck = neck
	_flare = piece.get("flare", FLARE)
	_drop = (hip.y + _belt) * piece.get("long", 0.60) / (POINTS - 1)
	if not _rings.has(who):
		_rings[who] = [_measure(shirt, hip + Vector3(0, _belt, 0)), _measure_thigh(shirt, leg[0], leg[1]), _measure_low(shirt, hip, _belt)]
	_ring = _rings[who][0].duplicate()
	thigh = _rings[who][1]
	for i in STRANDS:
		var a := _angle(i)
		_way.append(Vector3(sin(a), 0, cos(a)))
	var reach := cut(_ring, _with_legs(_rings[who][2], leg[0] - hip, thigh), _drop, _flare)
	_ring = reach[0]
	for i in STRANDS:
		for j in POINTS:
			_cut.append(reach[1][i * POINTS + j])
	for j in POINTS:
		var mean := 0.0
		for i in STRANDS:
			mean += (_ring[i] + _cut[i * POINTS + j].x) / STRANDS
		_wide.append(TAU * LAPS * mean / (STRANDS - 1) * 1.04)
	_draws(dye, _drop * (POINTS - 1), kind)
	top.shader = TopShader
	top.set_shader_parameter("dye", dye)
	top.set_shader_parameter("neck", neck)
	_skirt.set_shader_parameter("from_neck", neck.y - hip.y - _belt)
	_skirt.set_shader_parameter("split", 1.0 if _drop * (POINTS - 1) > 0.40 else 0.0)
	_skirt.set_shader_parameter("folds", clampf((_drop * (POINTS - 1) - 0.15) / 0.35, 0.0, 1.0))
	meets(top, hip, neck)


## Tells what's worn above the belt how far out the skirt begins, so that both are one line.
func meets(m: ShaderMaterial, hip: Vector3, neck: Vector3) -> void:
	m.set_shader_parameter("ring", _ring)
	m.set_shader_parameter("ring_mid", hip + Vector3(0, _belt, 0) - neck)


## How a skirt is cut that falls from the widest place of the hips: [reach at the belt, m outward and down for each point].
## From the belt to the hips it's a straight line that nothing of the body stands through, below it widens evenly to the hem.
static func cut(ring: PackedFloat32Array, low: Array, drop: float, flare: float) -> Array:
	var belt := ring.duplicate()
	var out := PackedVector2Array()
	for i in STRANDS:
		var far := 0.0
		var at := LOW_STEP
		for q in range(1, LOW):
			if low[i][q] + OFF > far:
				far = low[i][q] + OFF
				at = LOW_STEP * q
		at = maxf(at, 0.09)
		far = maxf(far, belt[i])
		belt[i] = maxf(belt[i], far - 0.24 * at)                     # never a shelf: at most this steep
		for q in LOW:
			var d := LOW_STEP * q
			if d < at:                                                  # the belly or the seat stands through: begin farther out
				belt[i] = maxf(belt[i], (low[i][q] + 0.012 - far * d / at) / (1.0 - d / at))
		belt[i] = minf(belt[i], far + 0.02)
		var x := belt[i]
		var y := 0.0
		out.append(Vector2.ZERO)
		for j in range(1, POINTS):
			var want := x
			for turn in 3:
				var d := y + sqrt(maxf(drop * drop - (want - x) * (want - x), 0.0001))
				want = lerpf(belt[i], far, d / at) if d < at else far + flare * (d - at) / maxf(drop * (POINTS - 1) - at, 0.1)
			want = clampf(want, x - drop * 0.6, x + drop * 0.6)
			y += sqrt(drop * drop - (want - x) * (want - x))
			x = want
			out.append(Vector2(x - belt[i], y))
	return [belt, out]


## The drawing of the cloth that hangs, `tall` m long.
func _draws(dye: Color, tall: float, kind: String) -> void:
	points.resize(STRANDS * POINTS)
	_was.resize(STRANDS * POINTS)
	_old.resize(STRANDS * POINTS)
	if _mesh == null:
		_mesh = _grid()
	mesh = _mesh
	custom_aabb = AABB(Vector3(-0.9, -0.3, -0.9), Vector3(1.8, 2.2, 1.8))
	_skirt.shader = SkirtShader
	if kind != "":
		var piece := KvWardrobe.of(kind)
		KvWardrobe.dress(_skirt, kind)
		_skirt.set_shader_parameter("collar", piece.get("collar", 1.0))
		_skirt.set_shader_parameter("belt", float(piece.get("belt", true)))
		_skirt.set_shader_parameter("bare", 0.52 if piece.get("style") == KvWardrobe.APRON else 0.0)
	_skirt.set_shader_parameter("dye", dye)
	_skirt.set_shader_parameter("neck", _neck)
	_skirt.set_shader_parameter("wide", _wide)
	_skirt.set_shader_parameter("tall", tall)
	_skirt.set_shader_parameter("thigh", thigh)
	material_override = _skirt


## Under it are rubber boots or waders (K-32): it hangs a little farther out.
func over(more: float) -> void:
	_skirt.set_shader_parameter("boots", more)


## A cloth round the hips (K-32): no belt, no collar, and the front stays shut to the hem.
func closed() -> void:
	_shut = POINTS
	_skirt.set_shader_parameter("belt", 0.0)
	_skirt.set_shader_parameter("collar", 0.0)
	_skirt.set_shader_parameter("split", 0.0)
	_skirt.set_shader_parameter("trim", true)
	_belt -= 0.015


static func _angle(i: int) -> float:
	return PI * LAPS * (2.0 * i / (STRANDS - 1) - 1.0) + PI      # 0 and the last meet at the front, +z


## How far the shirt reaches at the belt, all around.
static func _measure(shirt: Mesh, mid: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(STRANDS)
	out.fill(0.10)
	for v: Vector3 in shirt.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(v.y - mid.y) > 0.025 or absf(v.x) > 0.27:
			continue
		var a := Vector2(v.z - mid.z, v.x - mid.x)
		for i in STRANDS:
			var apart := absf(angle_difference(a.angle(), _angle(i)))
			if apart < 0.35:
				out[i] = maxf(out[i], a.length() * cos(apart))
	for i in STRANDS:
		out[i] += 0.014 + (0.010 if i == STRANDS - 1 else 0.0)
	return out


## The same with what a leg pushes away: cut for the body alone, the cloth would stand off the hips like a shelf.
static func _with_legs(low: Array, leg: Vector3, thick: float) -> Array:
	var out := []
	for i in STRANDS:
		var l: PackedFloat32Array = low[i].duplicate()
		var way := Vector3(sin(_angle(i)), 0, cos(_angle(i)))
		for side: float in [-1.0, 1.0]:
			var c := Vector3(leg.x * side, 0, leg.z)
			var along := c.dot(way)
			var left := thick * thick * 0.85 - c.length_squared() + along * along
			if left > 0.0:
				for q in range(3, LOW):
					l[q] = maxf(l[q], along + sqrt(left) - 0.012)
		out.append(l)
	return out


## How far the body reaches at each height from the belt down over the hips: for each strand LOW numbers.
static func _measure_low(shirt: Mesh, hip: Vector3, belt: float) -> Array:
	var out := []
	for i in STRANDS:
		var l := PackedFloat32Array()
		l.resize(LOW)
		out.append(l)
	for v: Vector3 in shirt.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var q := (hip.y + belt - v.y) / LOW_STEP
		if q < -0.7 or q > LOW - 0.3 or absf(v.x) > 0.27:
			continue
		var a := Vector2(v.z - hip.z, v.x - hip.x)
		for i in STRANDS:
			var apart := absf(angle_difference(a.angle(), _angle(i)))
			if apart < 0.30:
				for k: int in [floori(q), ceili(q)]:
					if k >= 0 and k < LOW:
						out[i][k] = maxf(out[i][k], a.length() * cos(apart))
	return out


## The widest the trousers are around the thigh, a third of the way down.
static func _measure_thigh(clothes: Mesh, hip: Vector3, knee: Vector3) -> float:
	var out := 0.085
	var way := knee - hip
	for v: Vector3 in clothes.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var t := (v - hip).dot(way) / way.length_squared()
		if t > 0.25 and t < 0.45 and v.x * hip.x > 0.0:
			out = maxf(out, (v - hip - way * t).length())
	return minf(out, 0.15) + 0.008


## Hangs as it would after a while. Also when a person is put somewhere else.
func hang(body: Transform3D, hips: Transform3D) -> void:
	for i in STRANDS:
		for j in POINTS:
			var k := i * POINTS + j
			points[k] = _on_belt(hips, i) + _way[i] * _cut[k].x + Vector3.DOWN * _cut[k].y
			_was[k] = body * points[k]
			_old[k] = _was[k]


func _on_belt(hips: Transform3D, i: int) -> Vector3:
	return hips * (_way[i] * _ring[i] + Vector3(0, _belt, 0))


## One tick. `body`: the body's place in the world. `hips`: middle of the hip joints and how they are turned, `chest`: from
## the resting neck to now, `legs`: hip, knee, ankle of the left, then of the right leg. All three in the body's space.
func step(dt: float, body: Transform3D, hips: Transform3D, chest: Transform3D, legs: PackedVector3Array, floor_ := 0.0) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	_skip = (_skip + 1) % 3
	_saved += dt
	if cam and _skip != 0 and dt >= 0.001 and cam.global_position.distance_squared_to(body.origin) > NEAR * NEAR:
		return
	dt = _saved
	_saved = 0.0
	if _was[0].distance_squared_to(body * _on_belt(hips, 0)) > 1.0 or dt < 0.001:
		hang(body, hips)
	dt = minf(dt, 0.1)
	_t += dt
	var home := body.affine_inverse()
	var blow := home.basis * wind * (0.75 + 0.45 * sin(_t * 1.7) + 0.30 * sin(_t * 4.3 + 1.0))
	var goes := (body.origin - _stood) / dt                               # a skirt that is pulled through the air flutters
	var rush := minf(goes.length(), 7.0)
	var drag := lerpf(2.6, 1.3, wet)                                     # wet cloth is heavier: the air moves it less
	drag *= 0.4
	var fall := Vector3.DOWN * 9.81 * dt * dt
	var calm := 1.0 - clampf((body.origin.distance_to(_stood) / dt + wind.length()) * 0.8, 0.0, 1.0)
	_stood = body.origin
	for i in STRANDS:
		var way := _way[i]
		var gust := blow * (0.55 + 0.45 * way.dot(-blow.normalized()) if blow != Vector3.ZERO else 0.0)
		gust += way * rush * rush * 0.28 * (sin(_t * 23.0 + i * 1.9) * 0.6 + sin(_t * 37.0 + i * 4.3) * 0.4) * (1.0 - 0.5 * wet)
		var k := i * POINTS
		points[k] = _on_belt(hips, i)
		for j in range(1, POINTS):
			var p := home * _was[k + j]
			var v := (p - home * _old[k + j]).limit_length(0.35)
			points[k + j] = p + v * (1.0 - drag * dt) + gust * drag * dt * dt + fall
	for turn in 2:
		for j in range(1, POINTS):
			var most := _wide[j]
			for i in STRANDS - 1:                                        # neighbours: never further apart than the cloth is wide
				var a := i * POINTS + j
				var gap := points[a + POINTS] - points[a]
				var d := gap.length()
				if d > most:
					gap *= 0.5 * (1.0 - most / d)
				elif d < most * 0.35 and d > 0.001:                        # and it doesn't lie down to nothing
					gap *= 0.25 * (1.0 - most * 0.35 / d)
				else:
					continue
				points[a] += gap
				points[a + POINTS] -= gap
		for j in range(1, _shut):                                        # buttoned to the hip, so the edges stay near each other
			var a := j
			var b := (STRANDS - 1) * POINTS + j
			var gap := points[b] - points[a]
			var d := gap.length()
			var most := 0.05 * j * j - 0.02 if _shut == 4 else 0.03
			if d > most:
				gap *= 0.5 * (1.0 - most / d)
				points[a] += gap
				points[b] -= gap
		for i in STRANDS:
			var way := _way[i]
			var k := i * POINTS
			for j in range(1, POINTS):
				var p := points[k + j]
				if turn == 0:
					p = p.lerp(points[k] + way * _cut[k + j].x + Vector3.DOWN * _cut[k + j].y, lerpf(HOLDS[j], RESTS[j], calm))
				var out := 0.0
				for l: int in [0, 1, 3, 4]:
					var upper := l % 3 == 0
					out = maxf(out, _out_of(p, way, legs[l], legs[l + 1], thigh * (0.92 if upper else 0.76), thigh * (0.76 if upper else 0.74)))
				p += way * out
				var up := points[k + j - 1]
				p = up + (p - up).normalized() * _drop
				if p.y < floor_ + 0.012:
					p.y = floor_ + 0.012
				points[k + j] = p
	var apart := absf(legs[1].z - legs[4].z)                              # a wide step opens the slit
	_vent = lerpf(_vent, smoothstep(0.10, 0.42, apart), minf(dt * 9.0, 1.0))
	_skirt.set_shader_parameter("vent", _vent)
	for k in points.size():
		var now := body * points[k]
		_old[k] = _was[k]
		_was[k] = now
	_skirt.set_shader_parameter("points", points)
	_skirt.set_shader_parameter("legs", legs)
	_skirt.set_shader_parameter("wet", wet)
	_skirt.set_shader_parameter("chest", chest)
	top.set_shader_parameter("wet", wet)
	top.set_shader_parameter("chest_back", chest.affine_inverse())


## How far along `way` a point must go to be outside a leg that gets thinner from ra to rb (as in kv_cloth.gdshader).
static func _out_of(p: Vector3, way: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var d := p - (a + ab * t)
	var r := lerpf(ra, rb, t)
	var along := d.dot(way)
	var left := r * r - d.length_squared() + along * along
	return maxf(sqrt(left) - along, 0.0) if left > 0.0 else 0.0


## The surface: x = 0…1 around, y = 0…1 from belt to hem, z = −1 the half before the slit at the back, 1 the one after it, which lies below. COLOR.r: 1 = the belt, COLOR.g: 1 = the collar.
static func _grid() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for part in [[ACROSS, DOWN, Color(0, 0, 0), -1], [ACROSS, DOWN, Color(0, 0, 0), 1], [48, 1, Color(1, 0, 0), 0], [28, 3, Color(0, 1, 0), 0]]:
		var w: int = part[0]
		var h: int = part[1]
		for y in h + 1:
			for x in w + 1:
				st.set_color(part[2])
				var u := float(x) / w
				u = u if part[3] == 0 else u * 0.5 + (0.5 if part[3] > 0 else 0.0)
				st.set_uv(Vector2(u, float(y) / h))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(u, float(y) / h, part[3]))
		for y in h:
			for x in w:
				var k := n + y * (w + 1) + x
				for q: int in [k, k + 1, k + w + 2, k, k + w + 2, k + w + 1]:
					st.add_index(q)
		n += (w + 1) * (h + 1)
	return st.commit()
