extends SceneTree
## What sticks out of the houses into the lane, as boxes only the camera feels (KvEye.LAYER): shutters, awnings, signs,
## and the leaves of open doors just behind the front.
##   godot --headless --path . --script res://tests/tools/kv_eye_blocks.gd        writes game/kv/world/lane/eye_blocks.json

const CELL := 0.12
const FILE := "res://game/kv/world/lane/eye_blocks.json"


func _init() -> void:
	var all := {}
	for id in DirAccess.get_directories_at("res://game/kv/world/lane/houses"):
		var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/kv/world/lane/houses/%s/house.json" % id))
		var cells := {}
		for f in ResourceLoader.list_directory("res://game/kv/world/lane/houses/" + id):
			if not f.ends_with(".res") or f.contains("_back") or f.contains("~") or f == "far.res" or f.begins_with("small") or f.begins_with("furniture"):
				continue
			var m := load("res://game/kv/world/lane/houses/%s/%s" % [id, f]) as Mesh
			if m == null:
				continue
			for s in m.get_surface_count():
				_surface(m.surface_get_arrays(s), float(told.size.wide), cells)
		for b: Array in told.blocks:              # bodies feel these already, and so does the camera
			for c: Vector3i in cells.keys():
				var at := (Vector3(c) + Vector3.ONE * 0.5) * CELL
				if at.x > b[1] - 0.07 and at.x < b[2] + 0.07 and at.y > b[3] - 0.07 and at.y < b[4] + 0.07 and at.z > b[5] - 0.07 and at.z < b[6] + 0.07:
					cells.erase(c)
		all[id] = _boxes(cells)
		print(id, " ", cells.size(), " cells, ", all[id].size(), " boxes")
	var out := FileAccess.open(FILE, FileAccess.WRITE)
	out.store_string(JSON.stringify(all).replace("]],", "]],\n") + "\n")
	quit()


func _surface(a: Array, wide: float, cells: Dictionary) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	for t in range(0, ix.size() - 2, 3):
		var p := v[ix[t]]
		var q := v[ix[t + 1]]
		var r := v[ix[t + 2]]
		if maxf(p.z, maxf(q.z, r.z)) < -1.1 or minf(p.y, minf(q.y, r.y)) > 3.4 or maxf(p.y, maxf(q.y, r.y)) < 0.5:
			continue
		var n := ceili(maxf(p.distance_to(q), maxf(q.distance_to(r), r.distance_to(p))) / (CELL * 0.7))
		for i in n + 1:
			for j in n + 1 - i:
				var at := p + (q - p) * (float(i) / n) + (r - p) * (float(j) / n)
				if at.z > -1.1 and at.y > 0.5 and at.y < 3.4 and at.x > 0.0 and at.x < wide:
					cells[Vector3i((at / CELL).floor())] = true


## Few big boxes instead of many cells: grown along each axis while everything is full. Pipes, wires and hooks fall out.
func _boxes(cells: Dictionary) -> Array:
	var left := cells.duplicate()
	var out := []
	var keys := cells.keys()
	keys.sort()
	for k: Vector3i in keys:
		if not left.has(k):
			continue
		var hi := k
		for axis: int in [1, 0, 2]:
			while true:
				var next := hi
				next[axis] += 1
				var full := true
				for x in range(k.x if axis != 0 else next.x, next.x + 1):
					for y in range(k.y if axis != 1 else next.y, next.y + 1):
						for z in range(k.z if axis != 2 else next.z, next.z + 1):
							full = full and cells.has(Vector3i(x, y, z))
				if not full:
					break
				hi = next
		for x in range(k.x, hi.x + 1):
			for y in range(k.y, hi.y + 1):
				for z in range(k.z, hi.z + 1):
					left.erase(Vector3i(x, y, z))
		var size := hi - k + Vector3i.ONE
		var sorted := [size.x, size.y, size.z]
		sorted.sort()
		if sorted[1] < 3:                     # thinner than 0.36 m in two ways
			continue
		out.append([k.x, k.y, k.z, hi.x + 1, hi.y + 1, hi.z + 1].map(func(c: int) -> float: return snappedf(c * CELL, 0.01)))
	return out
