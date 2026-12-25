class_name KvToothLook
extends Node3D
## What one sees of the rock of level 25 (K-42): stone on KvTooth's lumps, planks on its wreck, and the things that hands hold:
## pins, ladders, ropes, ribs, a torn rail. It only looks: no body, no rule. KvToothLook.dress(tooth)

const RUNG := 0.30                       ## m between the rungs of a ladder
const PIN := 0.55                        ## m between two pins, left and right in turn

var stone: ShaderMaterial
var planks: ShaderMaterial
var _tooth: KvTooth


static func dress(t: KvTooth) -> KvToothLook:
	var l := KvToothLook.new()
	l.name = "ToothLook"
	l._tooth = t
	t.add_child(l)
	l._skin()
	l._irons()
	l._on_board()
	return l


func _skin() -> void:
	stone = KvRockLook.stone()
	stone.set_shader_parameter("cave", 0.45)            # people have to find their way in there
	planks = ShaderMaterial.new()
	planks.shader = preload("res://game/kv/world/rock/tooth/kv_wreck.gdshader")
	planks.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	KvFog.join(planks)
	for i in KvTooth.LUMPS:
		(_tooth.get_node("tooth_%d" % i) as MeshInstance3D).material_override = stone
	(_tooth.pieces.piece_ledge.get_node("look") as MeshInstance3D).material_override = stone
	(_tooth.pieces.piece_wreck.get_node("look") as MeshInstance3D).material_override = planks
	(_tooth.pieces.piece_mast.get_node("look") as MeshInstance3D).material_override = KvThings.material()


func _show(k: KvBuild, on: Node3D, n: String) -> void:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = k.mesh(null)
	m.material_override = KvThings.material()
	m.visibility_range_end = 70.0
	on.add_child(m)


## Iron pins in the stone, wherever one climbs it.
func _irons() -> void:
	var k := KvBuild.new()
	k.uv2 = Vector2(KvBuild.RUST, 0)
	var iron := Color(0.16, 0.085, 0.05, 0.75)
	for c: Dictionary in KvTooth.plan().climbs:
		if c.name not in ["chimney", "pins"]:
			continue
		var out := Vector3(c.out[0], 0, c.out[1])
		var side := out.cross(Vector3.UP)
		var wall := Vector3(c.foot[0], 0, c.foot[2]) - out * 0.45
		var y: float = c.foot[1] + 0.35
		var i := 0
		while y < c.head[1] + 0.2:
			var p := Vector3(wall.x, y, wall.z) + side * (0.19 if i % 2 else -0.19)
			var bent := 0.03 * sin(i * 2.4)
			k.rod([p - out * 0.25, p + out * 0.20 + Vector3(0, bent, 0), p + out * 0.215 + Vector3(0, 0.05 + bent, 0)], 0.014, iron, 5)
			y += PIN
			i += 1
	_show(k, _tooth, "pins")


## Everything on the wreck, in its own metres.
func _on_board() -> void:
	var h: Dictionary = KvTooth.plan().wreck
	var shape := KvWreckShape.new()
	shape._h = h
	shape._half = h.beam * 0.5
	var k := KvBuild.new()
	k.uv2 = Vector2(KvBuild.WOOD, 0)
	var oak := Color(0.115, 0.088, 0.064, 0.7)
	var dark := Color(0.098, 0.080, 0.062, 0.7)
	# ribs inside, a beam from each to the other side
	var z := -18.6
	while z < 15.0:
		for s: float in [-1.0, 1.0]:
			var line := []
			for y: float in [0.8, 1.6, 2.4, 3.1, 4.0, 4.9, 5.4]:
				line.append(Vector3(s * (shape.wide(y, z) - KvWreckShape.T - 0.05), y, z))
			k.rod(line, 0.085, dark, 4)
		for y: float in [h.tween, h.deck]:
			if y == h.tween and z < -13.0:
				continue
			var w := shape.wide(y, z) - 0.12
			k.rod([Vector3(-w, y - 0.19, z), Vector3(w, y - 0.19, z)], 0.10, dark, 4)
		z += 1.55
	# outside: keel, and two thick strips along the hull
	k.rod([Vector3(0, 0.0, -20.1), Vector3(0, 0.0, 12.0), Vector3(0, 0.7, 17.0), Vector3(0, 2.4, 19.6), Vector3(0, 6.6, 20.5)], 0.17, dark, 4)
	for y: float in [3.3, 5.2]:
		for s: float in [-1.0, 1.0]:
			var line := []
			for i in 21:
				var at_z := -20.0 + i * 2.0
				line.append(Vector3(s * (shape.wide(y, at_z) + 0.03), y, at_z))
			k.rod(line, 0.075, oak, 4)
	# the rail: posts, and what is left of the board on them
	for s: float in [-1.0, 1.0]:
		var last := Vector3.INF
		for i in 25:
			var at_z := -19.4 + i * 1.5
			var p := Vector3(s * (shape.wide(6.4, at_z) - 0.05), 6.35, at_z)
			var gone := sin(i * 5.3 + s) > 0.55
			var high := 0.18 if gone else 0.62
			k.rod([p, p + Vector3(0, high, 0.05 * sin(i * 3.1))], 0.045, oak, 4)
			var top := p + Vector3(0, high, 0)
			if last != Vector3.INF and not gone:
				k.rod([last, top], 0.05, oak, 4)
			last = Vector3.INF if gone else top
	_ladders(k, h)
	_rigging(k, h, shape)
	_show(k, _tooth.pieces.piece_wreck, "things")


func _ladders(k: KvBuild, h: Dictionary) -> void:
	var to := KvTooth.wreck_at(-1.0).affine_inverse()
	for c: Dictionary in KvTooth.plan().climbs:
		if c.name not in ["hold_ladder", "hatch_ladder", "main_mast"]:
			continue
		var a := to * Vector3(c.foot[0], c.foot[1], c.foot[2])
		var b := to * Vector3(c.head[0], c.head[1], c.head[2])
		var out := (to.basis * Vector3(c.out[0], 0, c.out[1])).normalized()
		var side := out.cross(Vector3.UP).normalized() * (0.17 if c.name == "main_mast" else 0.23)
		a -= out * 0.40
		b -= out * 0.40
		var wood := Color(0.15, 0.115, 0.08, 0.7)
		if c.name != "main_mast":                      # the mast has pegs, the ladders have sides
			for s: float in [-1.0, 1.0]:
				k.rod([a + side * s, b + side * s + Vector3(0, 0.55, 0)], 0.035, wood, 4)
		var n := int(a.distance_to(b) / RUNG)
		for i in n:
			var p := a.lerp(b, (i + 0.6) / n)
			k.rod([p - side, p + side], 0.021, wood, 5)


## Ropes that hold nothing any more: from the mast to the sides, one torn and hanging, a net of them on the side to the quay.
func _rigging(k: KvBuild, h: Dictionary, shape: KvWreckShape) -> void:
	var tar := Color(0.045, 0.040, 0.034, 0.9)
	k.uv2 = Vector2(KvBuild.MATT, 0)
	var up := Vector3(0, float(h.deck) + 8.7, -9.25)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var at_z := -11.6 + i * 1.35
			k.rod(KvBuild.hang(up, Vector3(s * shape.wide(6.4, at_z), 6.5, at_z), 0.25, 6), 0.018, tar, 4)
		for j in 11:                             # steps between them
			var t := 0.12 + j * 0.075
			var line := []
			for i in 4:
				var at_z := -11.6 + i * 1.35
				line.append(up.lerp(Vector3(s * shape.wide(6.4, at_z), 6.5, at_z), 1.0 - t) - Vector3(0, 0.25 * 4.0 * t * (1.0 - t), 0))
			k.rod(line, 0.010, tar, 3)
	k.rod(KvBuild.hang(up, Vector3(0, 6.9, 19.4), 1.6, 12), 0.018, tar, 4)
	k.rod([up, up + Vector3(0.5, -2.0, 1.1), up + Vector3(0.55, -4.6, 1.2), up + Vector3(0.45, -6.9, 1.15)], 0.018, tar, 4)
	for i in 3:                                  # over the side, down to the rocks
		var at_z := -4.0 + i * 5.2
		var p := Vector3(shape.wide(6.4, at_z) + 0.04, 6.4, at_z)
		k.rod([p, p + Vector3(0.06, -2.6, 0.1), p + Vector3(-0.05, -4.4 - i * 0.9, 0.25)], 0.020, tar, 4)
