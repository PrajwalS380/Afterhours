extends Node
## World streaming (SYS-W3 AC4): bakes one low-poly stand-in mesh per Harbour cell from its big props (cars,
## barriers, tanks, lamp poles), drawn by CellLoader for cells beyond the reduced ring. Headless, no editor:
##   godot --headless --path . res://tests/tools/bake_impostors.tscn
## Writes game/world/cells/harbour/c_<x>_<z>.tres (one dark box per big prop) and prints IMPOSTORS <n> cells.
## (Lives in tests/tools because tools/ is hidden from Godot.) Re-run after changing a dressing.

const OUT := "res://game/world/cells/harbour/"
## A lamp post is a thin pole with a head, not one fat box.
const LAMP := [AABB(Vector3(-0.09, 0, -0.09), Vector3(0.18, 8.5, 0.18)), AABB(Vector3(-0.15, 8.47, 0.1), Vector3(0.3, 0.17, 0.6))]
const SHADE := Color(0.07, 0.075, 0.085)   ## night silhouettes: lit only by the fog and the sky


func _ready() -> void:
	Greybox.force_realism = true
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	Greybox.force_realism = false
	var loader := map.streamer
	if loader == null:
		print("IMPOSTORS FAIL: no streamed props")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var written := 0
	var aabbs := {}
	for k in loader.cells:
		var c: CellLoader.Cell = loader.cells[k]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var boxes := 0
		for p: Dictionary in c.props:
			if not p.big:
				continue
			if not aabbs.has(p.path):
				aabbs[p.path] = _aabb_of(p.path)
			for a: AABB in (LAMP if "street_lamp" in str(p.path) else [aabbs[p.path]]):
				_box(st, p.xform * a)
				boxes += 1
		if boxes == 0:
			continue
		st.generate_normals()
		var mesh := st.commit()
		mesh.surface_set_material(0, mat)
		ResourceSaver.save(mesh, OUT + "c_%s.tres" % k)
		written += 1
	print("IMPOSTORS %d cells" % written)
	get_tree().quit(0)


## The model's bounds in its own space.
static func _aabb_of(path: String) -> AABB:
	var n := CellLoader.make(path, null if path.begins_with("ours:") else load(path) as PackedScene)
	var out := AABB()
	var first := true
	for g in n.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var walk: Node = mi
		while walk != n:
			t = (walk as Node3D).transform * t
			walk = walk.get_parent()
		var a := t * mi.mesh.get_aabb()
		out = a if first else out.merge(a)
		first = false
	n.free()
	return out


## A box (6 faces, 12 triangles) for the bounds.
static func _box(st: SurfaceTool, a: AABB) -> void:
	var p := a.position
	var s := a.size
	var v := []
	for i in 8:
		v.append(p + Vector3(s.x if i & 1 else 0.0, s.y if i & 2 else 0.0, s.z if i & 4 else 0.0))
	for f in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		for tri in [[f[0], f[1], f[2]], [f[0], f[2], f[3]]]:
			for i in tri:
				st.set_color(SHADE)
				st.add_vertex(v[i])
