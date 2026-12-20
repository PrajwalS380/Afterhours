class_name GreyboxBatch
extends RefCounted
## Builds big greybox levels cheaply (LC-001, GFX-003): boxes are merged into ONE mesh per material per
## chunk (e.g. per map sector), so a 1,500-box map costs ~50 draw calls instead of 1,500 — important on
## mid-range phones. Every box still gets its own collision shape (one StaticBody per chunk), which the
## bot navigation mesh is baked from.

var _greybox: Greybox             ## reuses the shared material palette
var _chunks := {}                 ## chunk → {material → SurfaceTool}
var _bodies := {}                 ## chunk → StaticBody3D
var _parent: Node3D
var _material_overrides := {}     ## "chunk/material" → StandardMaterial3D (e.g. per-sector neon)
## > 0: split every chunk into a grid of this many metres, so the camera only draws nearby pieces and far
## pieces fade out (GFX-005). Collision and materials still follow the chunk name.
var cell_size := 0.0
var no_fade_chunks := ["ground"]
## Chunks drawn in cells even though they never fade (LC-002): the phone renderer lights each mesh with at most 8
## lamps, so the ground has to be in pieces for street lamps along a road to light it (cells don't fade, D-1055).
var split_chunks := ["ground"]
## GFX-005 AC2: big solid boxes (walls, floors, containers) also become occluders, so the phone skips drawing what
## they hide. One occluder mesh per drawn piece. Windows and doors stay open because walls are built from pieces.
var occluders := true
var footprints: Array = []        ## {chunk, rect: Rect2 (x, z)} of every solid box, so later builders can keep clear (D-1280)
const OCCLUDER_MIN := Vector2(3.0, 2.0)          ## largest and second-largest side, in metres
const SEE_THROUGH := ["glass", "water", "awning", "rail", INVISIBLE]
## Collision only: nothing drawn (a detailed model stands in its place, e.g. market stalls, D-1233).
const INVISIBLE := "invisible"
## "hidden:<material>": collides and sounds like <material> when shot, but is not drawn (a modelled look stands in
## its place, D-1379).
const HIDDEN := "hidden:"
var _occ := {}                    ## draw chunk → [PackedVector3Array, PackedInt32Array]


func _init(parent: Node3D, palette: Greybox) -> void:
	_parent = parent
	_greybox = palette


## Adds a solid box. `chunk` groups boxes that are drawn together (use the sector id).
func box(chunk: String, pos: Vector3, size: Vector3, material: String, rot_deg := Vector3.ZERO, solid := true) -> void:
	var xform := Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)), pos)
	var mesh := BoxMesh.new()
	mesh.size = size
	var draw_chunk := chunk
	if cell_size > 0.0 and (not no_fade_chunks.has(chunk) or split_chunks.has(chunk)):
		draw_chunk = "%s@%d,%d" % [chunk, floori(pos.x / cell_size), floori(pos.z / cell_size)]
	var hit_mat := material
	if material.begins_with(HIDDEN):
		hit_mat = material.substr(HIDDEN.length())
		material = INVISIBLE
	if material != INVISIBLE:
		if not _chunks.has(draw_chunk):
			_chunks[draw_chunk] = {}
		var tools: Dictionary = _chunks[draw_chunk]
		if not tools.has(material):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material] = st
		(tools[material] as SurfaceTool).append_from(mesh, 0, xform)
	if solid and occluders and occludes(material, size):
		_add_occluder(draw_chunk, xform, size)
	if solid:
		var ab := xform * AABB(-size * 0.5, size)
		footprints.append({"chunk": chunk, "rect": Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z), "top": ab.end.y})
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		cs.transform = xform
		cs.set_meta("mat", hit_mat)   # what a bullet strikes here (dust, chips or sparks, D-1270)
		_body(chunk).add_child(cs)


## True when a solid box of this material and size is worth hiding things behind.
static func occludes(material: String, size: Vector3) -> bool:
	if SEE_THROUGH.has(material) or material.begins_with("neon"):
		return false
	var sides := [size.x, size.y, size.z]
	sides.sort()
	return sides[2] >= OCCLUDER_MIN.x and sides[1] >= OCCLUDER_MIN.y


func _add_occluder(chunk: String, xform: Transform3D, size: Vector3) -> void:
	if not _occ.has(chunk):
		_occ[chunk] = [PackedVector3Array(), PackedInt32Array()]
	var verts: PackedVector3Array = _occ[chunk][0]
	var idx: PackedInt32Array = _occ[chunk][1]
	var base := verts.size()
	var h := size * 0.5
	for i in 8:
		verts.append(xform * Vector3(h.x * (1 if i & 1 else -1), h.y * (1 if i & 2 else -1), h.z * (1 if i & 4 else -1)))
	for t in BOX_TRIS:
		idx.append(base + t)
	_occ[chunk] = [verts, idx]


## 12 triangles over the 8 corners above (bit 0 = +x, bit 1 = +y, bit 2 = +z).
const BOX_TRIS := [0, 2, 1, 1, 2, 3,  4, 5, 6, 5, 7, 6,  0, 1, 4, 1, 5, 4,  2, 6, 3, 3, 6, 7,  0, 4, 2, 2, 4, 6,  1, 3, 5, 3, 7, 5]


## A material used only in one chunk (so it can be switched off there, e.g. neon in a blacked-out sector).
func chunk_material(chunk: String, material: String) -> Material:
	var key := chunk + "/" + material
	if not _material_overrides.has(key):
		_material_overrides[key] = _greybox.material_for(material).duplicate()
	return _material_overrides[key]


## Replaces one chunk's material (e.g. the Docks' photoscanned walls, realism pass). Looks only: collision is unchanged.
func set_chunk_material(chunk: String, material: String, m: Material) -> void:
	_material_overrides[chunk + "/" + material] = m


## Creates the merged meshes. Call once after adding every box.
func finish() -> void:
	for chunk in _chunks:
		var tools: Dictionary = _chunks[chunk]
		for material in tools:
			var st: SurfaceTool = tools[material]
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [chunk, material]
			mi.mesh = st.commit()
			var base_chunk: String = chunk.get_slice("@", 0)
			var key: String = base_chunk + "/" + material
			mi.material_override = _material_overrides[key] if _material_overrides.has(key) else _greybox.material_for(material)
			if not no_fade_chunks.has(base_chunk) and cell_size > 0.0:
				mi.set_meta("far_fade", true)   # Graphics sets the fade distance per tier
			_parent.add_child(mi)
	_chunks.clear()
	for chunk in _occ:
		var occ := ArrayOccluder3D.new()
		occ.set_arrays(_occ[chunk][0], _occ[chunk][1])
		var oi := OccluderInstance3D.new()
		oi.name = "occluder_" + chunk
		oi.occluder = occ
		_parent.add_child(oi)
	_occ.clear()


func _body(chunk: String) -> StaticBody3D:
	if not _bodies.has(chunk):
		var sb := StaticBody3D.new()
		sb.name = "collision_" + chunk
		sb.collision_layer = 1
		sb.collision_mask = 0
		_parent.add_child(sb)
		_bodies[chunk] = sb
	return _bodies[chunk]
