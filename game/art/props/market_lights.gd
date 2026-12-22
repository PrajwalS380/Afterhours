class_name MarketLights
extends RefCounted
## Festoon strings over the market square (realism pass, D-1292): from the fountain's column out to every stall's
## roof, a rope sagging under its own weight carries warm bulbs in black sockets, and every other string a run of
## cloth pennants in saffron, green, pink, blue and yellow. The bulbs glow (emission only: no real lights, no cost
## per light). Looks only, high overhead (the lowest point is well over a head's height), screens only.

const SAG := 0.55                  ## metres the rope hangs below the straight line at its middle
const BULB_EVERY := 1.3
const FLAG_EVERY := 0.55
const FLAGS := [Color(0.95, 0.55, 0.1), Color(0.1, 0.55, 0.25), Color(0.9, 0.2, 0.5), Color(0.15, 0.35, 0.75),
	Color(0.95, 0.82, 0.15)]

static var _bulb_mat: StandardMaterial3D


## `top`: where the strings meet on the column; `ends`: their far ends (each stall's roof). Returns the node added.
static func add(root: Node3D, top: Vector3, ends: Array) -> Node3D:
	var node := Node3D.new()
	node.name = "MarketLights"
	root.add_child(node)
	var k := PartKit.new(true)
	if _bulb_mat == null:
		_bulb_mat = StandardMaterial3D.new()
		_bulb_mat.albedo_color = Color(1.0, 0.86, 0.6)
		_bulb_mat.emission_enabled = true
		_bulb_mat.emission = Color(1.0, 0.7, 0.35)
		_bulb_mat.emission_energy_multiplier = 3.0
	k.custom_mats["bulb"] = _bulb_mat
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	for i in ends.size():
		var a: Vector3 = top
		var b: Vector3 = ends[i]
		var dir := b - a
		dir.y = 0.0
		var start := a + dir.normalized() * 0.5            # tied round the column
		var rope := PackedVector3Array()
		var n := 24
		for j in n + 1:
			rope.append(point(start, b, float(j) / n))
		k.tube("fabric", Color(0.12, 0.11, 0.1), rope, 0.004, 4, false)
		var length := start.distance_to(b)
		if i % 2 == 0:   # bulbs
			var d := BULB_EVERY * 0.5
			while d < length - 0.3:
				var p := point(start, b, d / length)
				k.cyl("polymer", Color(0.05, 0.05, 0.05), p, p + Vector3(0, -0.05, 0), 0.012, 0.014, 6)
				k.lathe("bulb", Color.WHITE, p + Vector3(0, -0.05, 0), Vector3.DOWN,
					PackedVector2Array([Vector2(0.012, 0.0), Vector2(0.026, 0.025), Vector2(0.024, 0.045), Vector2(0.0, 0.055)]), 8)
				d += BULB_EVERY
		else:            # pennants: little cloth triangles hanging point down, turned a little by the wind
			var d := FLAG_EVERY * 0.5
			var f := rng.randi_range(0, FLAGS.size() - 1)
			while d < length - 0.3:
				var p := point(start, b, d / length)
				var along := (point(start, b, minf(d + 0.1, length) / length) - p).normalized()
				var turn := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3))
				var across := turn * along
				var tip := p + Vector3(0, -0.24, 0) + turn * Vector3(0.02, 0, 0.02)
				k.plate("fabric", FLAGS[f % FLAGS.size()], p, across, Vector3.UP, PackedVector2Array([
					Vector2(-0.1, 0.0), Vector2(0.1, 0.0), Vector2((tip - p).dot(across), (tip - p).y)]), 0.002)
				f += 1
				d += FLAG_EVERY
	k.commit(node, "Strings", 110.0)
	for m in node.get_children():
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A point `t` (0–1) along a rope from `a` to `b` hanging `SAG` at its middle (a parabola is close enough to a
## catenary this taut).
static func point(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3(0, -SAG * 4.0 * t * (1.0 - t), 0)
