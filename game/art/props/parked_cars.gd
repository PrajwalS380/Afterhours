class_name ParkedCars
extends RefCounted
## Parked cars in the Harbour (realism pass, D-1235): the same part-built cars you can drive (CarLook, D-1213),
## baked once per model and paint into a single mesh (body, glass, lamps off, four wheels and calipers; the close-up
## layer of bolts is left out) and stamped down instanced, so a parking lot of eight costs a few draw calls. The
## map's two car boxes stay as collision only, so cover, bots and the sims are unchanged. Unit ids are
## "car_<model>_<paint>", e.g. "car_pikoo_red".

const PAINTS := {
	"red": Color(0.54, 0.11, 0.13), "white": Color(0.84, 0.84, 0.82), "blue": Color(0.11, 0.16, 0.23),
	"silver": Color(0.55, 0.56, 0.57), "cream": Color(0.85, 0.83, 0.78), "grey": Color(0.25, 0.26, 0.27),
}
## What gets parked where: delivery vans at the fish market, a mix elsewhere.
const MIX := ["car_pikoo_red", "car_saranga_silver", "car_pikoo_white", "car_saranga_blue", "car_dabba_cream",
	"car_saranga_grey"]
const VANS := ["car_dabba_cream", "car_dabba_white"]

static var _meshes := {}


static func is_car(id: String) -> bool:
	return id.begins_with("car_")


## Which car to park at the `i`th spot of `sector`.
static func pick(sector: String, i: int) -> String:
	if sector == "fish_market":
		return VANS[i % VANS.size()]
	return MIX[(i * 5 + sector.length()) % MIX.size()]


static func mesh(id: String) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	var parts := id.split("_")
	var d := (load("res://game/data/vehicles/%s.tres" % parts[1]) as VehicleData).duplicate() as VehicleData
	d.paint = PAINTS.get(parts[2], d.paint)
	var look := VehicleLook.build(d)
	var acc := {}                                   # bucket → [verts, normals, colours, uv, uv2]
	for mi: MeshInstance3D in look.find_children("*", "MeshInstance3D", true, false):
		if mi.name.ends_with("Fine") or mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != look:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var nb := Transform3D(xf.basis.orthonormalized(), Vector3.ZERO)
		for s in mi.mesh.get_surface_count():
			var surf := (mi.mesh as ArrayMesh).surface_get_name(s)
			var bucket := "carglass" if surf in ["carglass", "glass"] else "solid"
			var a: Array = BuildingParts._flat(mi.mesh.surface_get_arrays(s))
			var vn: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if not acc.has(bucket):
				acc[bucket] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(),
					PackedVector2Array()]
			var dst: Array = acc[bucket]
			dst[0].append_array(xf * vn)
			dst[1].append_array(nb * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			for slot: int in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				var src = a[slot]
				var at: int = {Mesh.ARRAY_COLOR: 2, Mesh.ARRAY_TEX_UV: 3, Mesh.ARRAY_TEX_UV2: 4}[slot]
				if src == null or src.size() != vn.size():
					src = _fill(slot, vn.size(), surf)
				elif slot == Mesh.ARRAY_COLOR and surf in ["head", "tail", "amber"]:   # lamps off: a darker lens
					var lens := (src as PackedColorArray).duplicate()
					for i in lens.size():
						lens[i] = Color(lens[i].r * 0.4, lens[i].g * 0.4, lens[i].b * 0.4, lens[i].a)
					src = lens
				dst[at].append_array(src)
	look.free()
	var im := ImporterMesh.new()
	for bucket: String in ["solid", "carglass"]:
		if not acc.has(bucket):
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for i in 5:
			arrays[[Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2][i]] = acc[bucket][i]
		var st := SurfaceTool.new()
		st.create_from_arrays(arrays)
		st.index()
		var mat: Material = CarLook._car_glass() if bucket == "carglass" else PartKit.shared("solid")
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, mat, bucket)
	im.generate_lods(25.0, 0.0, [])
	var out := im.get_mesh()
	_meshes[id] = out
	return out


## Stand-in channels for a surface that has none (lamp lenses built with their own material): a lens colour, glossy.
static func _fill(slot: int, n: int, surf: String) -> Variant:
	if slot == Mesh.ARRAY_COLOR:
		var c := PackedColorArray()
		c.resize(n)
		var col := {"tail": Color(0.35, 0.01, 0.01), "amber": Color(0.45, 0.18, 0.01)}.get(surf, Color(0.6, 0.62, 0.64)) as Color
		c.fill(col)
		return c
	var v := PackedVector2Array()
	v.resize(n)
	v.fill(Vector2(0.9, 0.0) if slot == Mesh.ARRAY_TEX_UV else Vector2(0.0, 0.15))
	return v
