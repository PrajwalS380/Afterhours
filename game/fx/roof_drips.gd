class_name RoofDrips
extends RefCounted
## Drips off the roofs in the rain (realism pass, D-1253): a thin strip hanging just outside each roof edge every
## ~0.9 m, from the roof down to the ground, drawn by roof_drip.gdshader (beads falling, about half the strips dripping,
## nothing when it isn't raining). One MultiMesh per sector, so a sector's drips are a single draw and cull with it.

const SPACING := 0.9
const OUT := 0.12          ## how far out from the wall the water falls (it leaves the roof's edge)
const WIDTH := 0.018

static var _mat: ShaderMaterial


## The drip strips for these buildings ({sector, c, w, d, height}): one MultiMeshInstance3D per sector under `root`.
static func build(root: Node3D, buildings: Array) -> Array:
	var per := transforms(buildings)
	var out := []
	for sector: String in per:
		var xfs: Array = per[sector]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _strip()
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Drips_" + sector
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 40.0
		root.add_child(mi)
		out.append(mi)
	return out


## Where the strips hang: sector → [Transform3D] (each a unit strip scaled to the roof's height, centred halfway).
static func transforms(buildings: Array) -> Dictionary:
	var per := {}
	for bd: Dictionary in buildings:
		var c: Vector3 = bd.c
		var hw := float(bd.w) * 0.5 + OUT
		var hd := float(bd.d) * 0.5 + OUT
		var h := float(bd.height)
		if h < 2.0:
			continue
		var list: Array = per.get(bd.sector, [])
		for side in 4:
			var along_x := side < 2
			var length := float(bd.w) if along_x else float(bd.d)
			var n := int(floor(length / SPACING))
			for i in n:
				var t := -length * 0.5 + (i + 0.5) * (length / n)
				var p := c + (Vector3(t, 0, hd if side == 0 else -hd) if along_x else Vector3(hw if side == 2 else -hw, 0, t))
				list.append(Transform3D(Basis().scaled(Vector3(1, h, 1)), p + Vector3(0, h * 0.5, 0)))
		per[bd.sector] = list
	return per


## A unit-tall quad (scaled to each building's height), its UV.y 0 at the top.
static func _strip() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(WIDTH, 1.0)
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://game/art/shaders/roof_drip.gdshader")
	q.material = _mat
	return q
