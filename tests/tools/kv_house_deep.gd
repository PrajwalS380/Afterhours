extends Node
## Cuts what stands in each storey of the lane's houses in two (K-65): what is near the front, where one sees it from the street
## through a window, and what stands deep in the house (…_deep.res). Otherwise a curtain in the window brings the whole kitchen along.
##   xvfb-run -a godot --path . res://tests/tools/kv_house_deep.tscn       then kv_press.tscn -- --all DIR …

const DEEP := 1.5                        ## m behind the front
const Pack := preload("res://tests/tools/kv_house_pack.gd")
const Sides := preload("res://tests/tools/kv_house_sides.gd")


func _ready() -> void:
	var sum := Vector2i.ZERO
	for id: String in DirAccess.get_directories_at(KvLanePlan.HOUSES):
		for f: String in DirAccess.get_files_at(KvLanePlan.HOUSES + id):
			var n := f.get_basename()
			if f.get_extension() != "res" or KvHouse.kind_of(n) not in ["furniture", "small"] or n.ends_with("_deep"):
				continue
			if ResourceLoader.exists("%s%s/%s_deep.res" % [KvLanePlan.HOUSES, id, n]):
				continue
			var path := "%s%s/%s.res" % [KvLanePlan.HOUSES, id, n]
			var m: ArrayMesh = load(path)
			var near := ImporterMesh.new()
			var deep := ImporterMesh.new()
			for i in m.get_surface_count():
				var a := m.surface_get_arrays(i)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				var lists := [PackedInt32Array(), PackedInt32Array()]
				for t in range(0, idx.size(), 3):
					var k := int((v[idx[t]].z + v[idx[t + 1]].z + v[idx[t + 2]].z) / 3.0 < -DEEP)
					lists[k].append_array(idx.slice(t, t + 3))
				sum += Vector2i(lists[0].size(), lists[1].size()) / 3
				for k in 2:
					if not lists[k].is_empty():
						([near, deep][k] as ImporterMesh).add_surface(Mesh.PRIMITIVE_TRIANGLES, Sides._only(a, lists[k]), [], {}, null, m.surface_get_name(i), m.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			if near.get_surface_count() == 0 or deep.get_surface_count() == 0:
				continue
			var uid := ResourceLoader.get_resource_uid(path)
			for q: Array in [[near, path], [deep, path.get_basename() + "_deep.res"]]:
				var out: ArrayMesh = Pack._thinner(q[0]).get_mesh()
				out.resource_name = m.resource_name
				ResourceSaver.save(out, q[1], ResourceSaver.FLAG_COMPRESS)
			if uid != ResourceUID.INVALID_ID:
				ResourceSaver.set_uid(path, uid)
	print("DEEP %d triangles near the front, %d deep" % [sum.x, sum.y])
	get_tree().quit()
