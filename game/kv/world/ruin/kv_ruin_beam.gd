class_name KvRuinBeam
extends KvRuin
## A ceiling that comes down because its beams break. Signs: one beam splits, pale wood shows; the floor above it sags and sand
## runs through the boards; two more go. Then boards, beam ends and what stood upstairs fall. The stubs hang on.

const PITCH := 0.38                       ## m from beam to beam, as the house maker lays them
const LOW := 2.80
const HIGH := 2.975
const UNDER := 2.875
const PALE := Color(0.62, 0.47, 0.29, 0.9)

var first := 0.645                        ## x of the first beam that goes
var beams := 7
var back := -3.05                         ## the hole's farthest and nearest edge, z
var front := -0.75
var room_back := -3.45

var _halves := []                         ## [node, hinge, share of the way down at once, falls off after s]
var _boards := []                         ## [number of the piece, where it lies, its beam, how near the middle]
var _loose := []
var _sand: Array[CPUParticles3D] = []
var _dust: CPUParticles3D
var _down: MeshInstance3D
var _wet: MeshInstance3D
var _split: Array[MeshInstance3D] = []


func build() -> void:
	var wide := beams * PITCH
	house.cut(AABB(Vector3(first - PITCH * 0.5, LOW - 0.03, back), Vector3(wide, 0.26, front - back)), Vector3.RIGHT, Vector3.BACK, wide, [[back, front]])
	var x0 := first - PITCH * 0.5
	for k in beams:
		var x := first + k * PITCH
		var cut_ := lerpf(back, front, rng.randf_range(0.38, 0.62))
		for s: int in [0, 1]:
			var wall := room_back if s == 0 else -0.23
			var long := absf(cut_ - wall)
			var list := [[Transform3D(Basis.IDENTITY, Vector3(0, -(HIGH - LOW) * 0.5, (wall + cut_) * 0.5 - wall)), Vector3(0.05, HIGH - LOW, long)]]
			for j in 6:                                    # a torn end, not a sawn one
				var tooth := pow(rng.randf(), 1.6) * 0.34 + 0.03
				list.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, rng.randf_range(-0.07, 0.07)), Vector3(rng.randf_range(-0.014, 0.014), -0.016 - j * 0.0285, (cut_ - wall) + signf(cut_ - wall) * tooth * 0.45)), Vector3(0.022, 0.030, tooth)])
			var n := Node3D.new()
			n.position = Vector3(x, HIGH, wall)
			seen(solid(list, "beam_adze"), n)
			n.visible = false
			add_child(n)
			_halves.append([n, k, s, rng.randf_range(0.35, 1.0), rng.randf() < 0.3])
		if k % 3 == 1:                                     # the pale wood inside, where it split first
			var b := KvBuild.new()
			b.uv2 = Vector2(KvBuild.WOOD, 0)
			for j in 7:
				b.box(Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)), Vector3(x + rng.randf_range(-0.026, 0.026), LOW + rng.randf_range(-0.012, 0.07), cut_ + rng.randf_range(-0.14, 0.14))), Vector3(0.006, 0.010, rng.randf_range(0.08, 0.24)), PALE)
			var m := seen(b.mesh(KvThings.material()), self, false)
			m.visible = false
			_split.append(m)
	var n_boards := int((front - back) / 0.155)
	var shapes := []
	for q: float in [0.5, 0.62, 0.38]:
		shapes.append(solid([[Transform3D.IDENTITY, Vector3(wide * q - 0.004, 0.025, 0.15)]], "boards"))
	for k in n_boards:
		var z := back + 0.0775 + k * 0.155
		var split: int = [0, 1, 2][k % 3]
		var left: float = [0.5, 0.62, 0.38][split]
		for s: int in [0, 1]:
			var long := wide * (left if s == 0 else 1.0 - left)
			var x := x0 + (long * 0.5 if s == 0 else wide - long * 0.5)
			var t := Transform3D(Basis.IDENTITY, Vector3(x, HIGH + 0.0125, z))
			_boards.append([pieces.lay(shapes[split if s == 0 else [0, 2, 1][split]], Vector3(long, 0.025, 0.15), t), t])
	var lumps := []
	for j in 3:
		var l := rng.randf_range(0.35, 0.9)
		var m := solid([[Transform3D.IDENTITY, Vector3(l, 0.17, 0.05)], [Transform3D(Basis(Vector3.UP, 0.1), Vector3(l * 0.5, 0.03, 0)), Vector3(0.2, 0.03, 0.016)], [Transform3D(Basis(Vector3.UP, -0.12), Vector3(-l * 0.5, -0.04, 0)), Vector3(0.16, 0.03, 0.02)]], "beam_adze")
		for i in 2:
			_loose.append([pieces.lay(m, Vector3(l, 0.17, 0.05), Transform3D.IDENTITY), Vector3(x0 + rng.randf_range(0.3, wide - 0.3), UNDER - 0.12, lerpf(back, front, rng.randf_range(0.25, 0.75)))])
	for what: String in ["stool", "trunk"]:                # what stood upstairs
		var m := KvThings.shape(what)
		var box := m.get_aabb()
		var c := ArrayMesh.new()
		for i in m.get_surface_count():
			if m.surface_get_name(i) != "glass":
				c.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _around(m.surface_get_arrays(i), box.get_center()))
				c.surface_set_material(c.get_surface_count() - 1, KvThings.material())
		_loose.append([pieces.lay(c, box.size, Transform3D.IDENTITY), Vector3(x0 + wide * (0.3 if what == "stool" else 0.68), UNDER - 0.06 - box.size.y * 0.5, lerpf(back, front, 0.5))])
	for i in 3:
		var s := puffs(26, 0.75, Color(0.45, 0.38, 0.28, 0.75), 0.05)
		s.direction = Vector3.DOWN
		s.spread = 4.0
		s.gravity = Vector3(0, -7.0, 0)
		s.damping_min = 0.0
		s.damping_max = 0.0
		s.emission_box_extents = Vector3(0.02, 0.01, 0.25)
		s.position = Vector3(first + PITCH * (0.5 + 2.0 * i), LOW, lerpf(back, front, 0.35 + 0.15 * i))
		add_child(s)
		_sand.append(s)
	_dust = puffs(46, 3.4, Color(0.50, 0.44, 0.36, 0.52), 1.1)
	_dust.one_shot = true
	_dust.explosiveness = 0.86
	_dust.initial_velocity_min = 0.6
	_dust.initial_velocity_max = 2.4
	_dust.emission_box_extents = Vector3(wide * 0.45, 0.7, 0.9)
	_dust.position = Vector3(x0 + wide * 0.5, 1.2, (back + front) * 0.5)
	add_child(_dust)
	_down = water([Vector3(0, 3.0, 0), Vector3(0.02, 2.0, 0), Vector3(0.03, 1.0, 0.01), Vector3(0.04, 0.02, 0.01)], Vector2(0.10, 0.34))
	_down.position = Vector3(x0 + wide * 0.36, 0, lerpf(back, front, 0.2))
	add_child(_down)
	_wet = pool(Vector2(5.0, 3.0), Vector2(_down.position.x - x0 - wide * 0.5, 0.0))
	_wet.position = Vector3(clampf(x0 + wide * 0.5, 2.75, house.told.size.wide - 2.75), 0.006, -1.73)
	add_child(_wet)


static func _around(a: Array, c: Vector3) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] -= c
	a[Mesh.ARRAY_VERTEX] = v
	return a


func ready_hole() -> void:
	house.open_hole()
	for h: Array in _halves:
		h[0].visible = true
	for b: Array in _boards:
		pieces.hold(b[0], b[1])


func signs(n: int) -> void:
	say("crack", [-4.0, 0.0, 4.0][n - 1], [1.15, 1.0, 0.85][n - 1])
	_split[mini(n - 1, _split.size() - 1)].visible = true
	_sand[n - 1].emitting = true


func breaks() -> void:
	say("splinter", 6.0)
	for m in _split:
		m.visible = false
	for s in _sand:
		s.emitting = false
	_dust.restart()
	for b: Array in _boards:
		var t: Transform3D = pieces.where(b[0])
		t.origin.y = minf(t.origin.y, UNDER - 0.02)         # out of the floor that still carries people upstairs
		pieces.hold(b[0], t)
		pieces.let_go(b[0], Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-2.4, -0.4), rng.randf_range(-0.6, 0.9)), Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-1, 1), signf(first + beams * PITCH * 0.5 - t.origin.x) * -rng.randf_range(0.5, 2.5)))
	for l: Array in _loose:
		pieces.hold(l[0], Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1)), l[1]))
		pieces.let_go(l[0], Vector3(rng.randf_range(-0.6, 0.6), -1.0, rng.randf_range(-0.4, 0.8)), Vector3(rng.randf_range(-2, 2), rng.randf_range(-2, 2), rng.randf_range(-2, 2)))


## How far the middle of the hole hangs down, m.
func _sag() -> float:
	var shake := 0.004 * sin(since * 37.0) * exp(-1.5 * since)
	match stage:
		1: return 0.012 * smoothstep(0.0, 0.3, since) + shake
		2: return 0.012 + 0.05 * smoothstep(0.0, 0.25, since) + shake * 2.0
		3: return 0.062 + 0.08 * smoothstep(0.0, 0.2, since) + 0.007 * since + shake * 3.0
	return 0.0


func move(_dt: float) -> void:
	var sag := _sag()
	for h: Array in _halves:
		var n: Node3D = h[0]
		var mid := 1.0 - absf(h[1] - (beams - 1) * 0.5) / beams
		var way := -1.0 if h[2] == 0 else 1.0
		if stage < 4:
			n.rotation.x = -way * sag * mid / 1.6
		else:                                              # they drop, catch on the wall, swing and stay
			var s := maxf(since - 0.05 * h[1], 0.0)
			var down: float = 0.35 + 0.75 * h[3]
			n.rotation.x = -way * down * (1.0 - exp(-3.0 * s) * cos(8.0 * s))
			n.rotation.z = 0.12 * (h[3] - 0.6)
	if stage < 4:
		for b: Array in _boards:
			var t: Transform3D = b[1]
			var u: float = (t.origin.x - first) / (beams * PITCH) - 0.43
			var bend := clampf(1.0 - 4.0 * u * u, 0.0, 1.0) * clampf(1.0 - pow((t.origin.z - (back + front) * 0.5) / 1.3, 2.0) * 0.6, 0.0, 1.0)
			pieces.hold(b[0], Transform3D(Basis(Vector3.BACK, -signf(u) * -sag * 0.4), t.origin - Vector3(0, sag * bend, 0)))
	else:
		pour(_down, 0.75 * smoothstep(0.6, 2.0, since) * (1.0 - 0.45 * smoothstep(6.0, 14.0, since)))
		spread(_wet, 1.9 * (1.0 - exp(-maxf(since - 0.9, 0.0) / 5.0)))
