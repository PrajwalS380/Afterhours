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
	if not _chunks.has(draw_chunk):
		_chunks[draw_chunk] = {}
	var tools: Dictionary = _chunks[draw_chunk]
	if not tools.has(material):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[material] = st
	(tools[material] as SurfaceTool).append_from(mesh, 0, xform)
	if solid:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		cs.transform = xform
		_body(chunk).add_child(cs)


## A material used only in one chunk (so it can be switched off there, e.g. neon in a blacked-out sector).
func chunk_material(chunk: String, material: String) -> Material:
	var key := chunk + "/" + material
	if not _material_overrides.has(key):
		_material_overrides[key] = _greybox.material_for(material).duplicate()
	return _material_overrides[key]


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


func _body(chunk: String) -> StaticBody3D:
	if not _bodies.has(chunk):
		var sb := StaticBody3D.new()
		sb.name = "collision_" + chunk
		sb.collision_layer = 1
		sb.collision_mask = 0
		_parent.add_child(sb)
		_bodies[chunk] = sb
	return _bodies[chunk]
