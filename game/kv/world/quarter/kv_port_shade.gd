class_name KvPortShade
extends Node3D
## The shadows of the port's houses, halls and boxes (chapter 70), and of the lane's houses (K-64): from their plain blocks, some hundred triangles for each
## neighbourhood. The drawn ones with their rails, shutters and beams were drawn once more for the moon and for each lamp.
##   var s := KvPortShade.new(); s.setup(plan, [whose own shadows go], lane.houses); add_child(s)

const CELL := 16.0                       ## m
const LEAST := 0.35                      ## m: what is smaller throws none
const THROW_THEIR_OWN: Array[String] = ["furniture", "tarpaulin", "bamboo", "mat"]      ## in the lane's houses: drawn by themselves
const SIDES := [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6], [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]      ## corners, bit 1 x, bit 2 y, bit 4 z


## `lane`: id → KvHouse. Their walls and roofs stop throwing shadows; what stands in their rooms goes on.
func setup(plan: KvLanePlan, of: Array[Node], lane := {}) -> void:
	name = "PortShade"
	var by := {}
	for b in plan.blocks:
		if not (KvQuarterLook.covers(b) or lane.has(b.group) and b.name not in THROW_THEIR_OWN or plan.wide and KvBackRows.ours(b)) or KvShipLook.covers(b):
			continue
		if b.name.ends_with("step"):                       # its shadow is the riser under it
			continue
		var big := b.hi - b.lo
		if maxf(maxf(big.x, big.z), big.y) < LEAST:
			continue
		var k := Vector2i(floori((b.lo.x + b.hi.x) * 0.5 / CELL), floori((b.lo.z + b.hi.z) * 0.5 / CELL))
		(by.get_or_add(k, []) as Array).append(b)
	for k: Vector2i in by:
		var v := PackedVector3Array()
		var idx := PackedInt32Array()
		for b: KvLanePlan.Block in by[k]:
			var n := v.size()
			for i in 8:
				var x := b.hi.x if i & 1 else b.lo.x
				var z := b.hi.z if i & 4 else b.lo.z
				v.append(Vector3(x, b.top(x, z) if i & 2 else b.bottom(x, z), z))
			for s: Array in SIDES:
				idx.append_array([n + s[0], n + s[2], n + s[1], n + s[0], n + s[3], n + s[2]])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, _plain())
		var g := MeshInstance3D.new()
		g.name = "%d %d" % [k.x, k.y]
		g.mesh = m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(g)
	for h: KvHouse in lane.values():
		h.throw_no_shadow()
	for from in of:
		for n: Node in [from] + from.find_children("*", "Node3D", true, false):
			if n is KvHouse:                                 # or its versions would throw them again when they come
				(n as KvHouse).throw_no_shadow()
		for g: GeometryInstance3D in from.find_children("*", "GeometryInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _plain() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
