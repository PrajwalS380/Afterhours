extends Node
## Makes the flood's mesh again: its water with the ground below each corner, and all floating things as one piece.
##   python3 tools/kv/water/floats.py /tmp/boats.json
##   godot --headless --path . res://tests/tools/kv_flood_make.tscn -- --boats /tmp/boats.json

const LARGEST := 260                         ## triangles of one floating thing: nobody holds them before their eyes
var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _t := PackedFloat32Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _c := PackedColorArray()
var _a := PackedFloat32Array()
var _b := PackedFloat32Array()
var _ix := PackedInt32Array()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var boats: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--boats") + 1]))
	var plan := KvLanePlan.make()
	var m := ArrayMesh.new()
	var water := _water(plan)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, water)
	m.surface_set_name(0, "water")
	for i in KvFlood.FLOATS.size():
		var f: Array = KvFlood.FLOATS[i]
		var g := KvFlood.ground(plan, f[1], f[2])
		if f[0] == "way":
			for x: float in [-1.0, 1.0]:
				_add(_boat(boats.crate), Transform3D(Basis.IDENTITY, Vector3(x - 0.185, 0, 0)), f, g, i, true)
			for z: float in [-0.115, 0.115]:
				_add(_shape("plank"), Transform3D(Basis(Vector3.UP, 0.01 * i - 0.27), Vector3(0, 0.30, z)), f, g, i, true)
		else:
			var turn := Basis(Vector3.UP, deg_to_rad(f[3]))
			_add(_boat(boats[f[0]]) if boats.has(f[0]) else _shape(f[0]), Transform3D(turn * [Basis.IDENTITY, Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.BACK, PI / 2)][f[4]], Vector3.ZERO), f, g, i)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _p
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TANGENT] = _t
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_CUSTOM0] = _half(_a)
	a[Mesh.ARRAY_CUSTOM1] = _half(_b)
	a[Mesh.ARRAY_INDEX] = _ix
	var four := Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, four | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	m.surface_set_name(1, "floats")
	ResourceSaver.save(m, KvFlood.MESH, ResourceSaver.FLAG_COMPRESS)
	print("FLOOD: water %d triangles, %d things %d triangles, %d KB" % [water[Mesh.ARRAY_INDEX].size() / 3, KvFlood.FLOATS.size(), _ix.size() / 3, FileAccess.get_file_as_bytes(KvFlood.MESH).size() / 1024])
	get_tree().quit()


func _half(from: PackedFloat32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(from.size() * 2)
	for i in from.size():
		out.encode_half(i * 2, from[i])
	return out


## Fine in the lane, where waves show, and coarse in the courts and over the harbour.
func _water(plan: KvLanePlan) -> Array:
	var p := PackedVector3Array()
	var two := PackedVector2Array()
	var ix := PackedInt32Array()
	var known := {}
	for part: Array in [[-4.0, 36.0, -1.6, 1.6, 80, 6], [-20.0, -4.0, -17.6, 17.6, 12, 20], [-4.0, 13.0, -17.6, -1.6, 12, 10], [-4.0, 14.0, 1.6, 17.6, 14, 12], [13.0, 14.2, -10.6, -1.6, 1, 12], [13.0, 43.0, -17.6, -10.6, 24, 6], [14.2, 40.0, -10.6, -1.6, 14, 6]]:
		for i in int(part[4]):
			for j in int(part[5]):
				var q: Array[Vector3] = []
				for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var x := lerpf(part[0], part[1], float(i + k.x) / part[4])
					var z := lerpf(part[2], part[3], float(j + k.y) / part[5])
					# a hair inside this part: at a wall both sides have a ground of their own
					q.append(Vector3(x, KvFlood.ground(plan, clampf(x, part[0] + 0.01, part[1] - 0.01), clampf(z, part[2] + 0.01, part[3] - 0.01)), z))
				if q.all(func(v: Vector3) -> bool: return v.y > KvFlood.HIGHEST + 0.06):
					continue
				var at := PackedInt32Array()
				for v in q:
					if not known.has(v):
						known[v] = p.size()
						p.append(Vector3(v.x, 0, v.z))
						two.append(Vector2(v.y, 0))
					at.append(known[v])
				ix.append_array([at[0], at[1], at[2], at[0], at[2], at[3]])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV2] = two
	a[Mesh.ARRAY_INDEX] = ix
	return a


## A thing of K-10, as thin as its own simpler versions allow.
func _shape(n: String) -> Array:
	var m := KvThings.shape(n)
	var a := m.surface_get_arrays(0)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	for l in im.get_surface_lod_count(0):
		if a[Mesh.ARRAY_INDEX].size() / 3 <= LARGEST:
			break
		var ix := im.get_surface_lod_indices(0, l)
		if ix.size() / 3 < 60:
			break
		a[Mesh.ARRAY_INDEX] = ix
	print("   %s: %d triangles" % [n, a[Mesh.ARRAY_INDEX].size() / 3])
	return a


func _boat(b: Dictionary) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v3 := func(l: Array) -> PackedVector3Array: return PackedVector3Array(l.map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2])))
	var v2 := func(l: Array) -> PackedVector2Array: return PackedVector2Array(l.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1])))
	a[Mesh.ARRAY_VERTEX] = v3.call(b.v)
	a[Mesh.ARRAY_NORMAL] = v3.call(b.n)
	var t := PackedFloat32Array()
	for q: Array in b.t:
		t.append_array([q[0], q[1], q[2], 1.0])
	a[Mesh.ARRAY_TANGENT] = t
	a[Mesh.ARRAY_TEX_UV] = v2.call(b.uv)
	a[Mesh.ARRAY_TEX_UV2] = v2.call(b.uv2)
	a[Mesh.ARRAY_COLOR] = PackedColorArray(b.c.map(func(q: Array) -> Color: return Color(q[0], q[1], q[2], q[3])))
	var ix := PackedInt32Array()
	for k in range(0, b.ix.size(), 3):
		ix.append_array([int(b.ix[k]), int(b.ix[k + 2]), int(b.ix[k + 1])])
	a[Mesh.ARRAY_INDEX] = ix
	return a


func _add(a: Array, by: Transform3D, f: Array, g: float, number: int, as_is := false) -> void:
	var used := {}
	var box := AABB()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for k in a[Mesh.ARRAY_INDEX].size():
		var q: Vector3 = by * v[a[Mesh.ARRAY_INDEX][k]]
		box = AABB(q, Vector3.ZERO) if k == 0 else box.expand(q)
	var down := Vector3.ZERO if as_is else Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for i: int in a[Mesh.ARRAY_INDEX]:
		if not used.has(i):
			used[i] = _p.size()
			_p.append(by * v[i] - down)
			_n.append((by.basis * a[Mesh.ARRAY_NORMAL][i]).normalized())
			var t := (by.basis * Vector3(a[Mesh.ARRAY_TANGENT][i * 4], a[Mesh.ARRAY_TANGENT][i * 4 + 1], a[Mesh.ARRAY_TANGENT][i * 4 + 2])).normalized()
			_t.append_array([t.x, t.y, t.z, a[Mesh.ARRAY_TANGENT][i * 4 + 3]])
			_uv.append(a[Mesh.ARRAY_TEX_UV][i])
			_uv2.append(a[Mesh.ARRAY_TEX_UV2][i])
			_c.append(a[Mesh.ARRAY_COLOR][i])
			_a.append_array([f[1], f[2], f[5], KvFlood.number(number)])
			_b.append_array([g, f[6], f[7], 0.0])
		_ix.append(used[i])
