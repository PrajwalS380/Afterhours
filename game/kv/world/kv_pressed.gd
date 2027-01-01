class_name KvPressed
extends Resource
## One surface of a shape as it lies in the phone file (K-61). The engine packs a saved mesh in slices of 4 KB, each for itself;
## here each kind of number lies together and the triangles count from one corner to the next, so the same shape takes about
## half the space.
##   KvPressed.press(arrays, KvPressed.HOUSE)              # while building, on a computer
##   q.add_to(mesh)                                        # and in the game back again
## A whole mesh in a file that everybody may load as before: KvPressedMesh.

## Steps to a metre of a place, of a direction, and of a place on a picture: the second when the picture repeats
const HOUSE := [1024.0, 128.0, 8192.0, 128.0]
const SMALL := [8192.0, 512.0, 8192.0, 1024.0]      ## what one holds in a hand
const STREET := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT

@export var columns: PackedInt32Array      ## which of the mesh's arrays, its type, its bytes, one after the other
@export var flags := 0
@export var called := ""                   ## the surface's name
@export var material: Material
@export var lods: PackedFloat32Array       ## of each coarser version: its edge, how many indices
@export var sides: PackedInt32Array        ## corners and indices of what is seen from anywhere, only from the front, only from the back (K-64). Empty: not cut
@export var size := 0                      ## bytes, unpacked
@export var bytes: PackedByteArray


## arrays as for ArrayMesh.add_surface_from_arrays. coarser: edge → indices, as there.
static func press(arrays: Array, steps: Array, as_ := STREET, coarser := {}) -> KvPressed:
	var q := KvPressed.new()
	q.flags = as_
	if as_ & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES and arrays[Mesh.ARRAY_TANGENT]:
		arrays = _steady(arrays, steps, as_)
	var all := PackedByteArray()
	for k in Mesh.ARRAY_INDEX:
		if arrays[k] == null:
			continue
		var raw: PackedByteArray = arrays[k] if arrays[k] is PackedByteArray else arrays[k].to_byte_array()
		if k <= Mesh.ARRAY_TEX_UV2 and not (k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT] and as_ & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES and arrays[Mesh.ARRAY_TANGENT]):
			var f := raw.to_float32_array()
			var fine: float = steps[0] if k == Mesh.ARRAY_VERTEX else steps[1]
			if k == Mesh.ARRAY_COLOR:
				fine = 255.0
			elif k >= Mesh.ARRAY_TEX_UV:
				var most := 0.0
				for v in f:
					most = maxf(most, absf(v))
				fine = steps[2] if most <= 1.01 else steps[3]
			for i in f.size():
				f[i] = roundf(f[i] * fine) / fine
			raw = f.to_byte_array()
		q.columns.append_array([k, typeof(arrays[k]), raw.size()])
		all.append_array(raw)
	var lists := [arrays[Mesh.ARRAY_INDEX]]
	for edge: float in coarser:
		q.lods.append_array([edge, coarser[edge].size()])
		lists.append(coarser[edge])
	for list: PackedInt32Array in lists:
		var hops := PackedInt32Array()
		hops.resize(list.size())
		var was := 0
		for i in list.size():
			hops[i] = list[i] - was
			was = list[i]
		all.append_array(hops.to_byte_array())
	q.size = all.size()
	q.bytes = all.compress(FileAccess.COMPRESSION_ZSTD)
	return q


## The engine keeps normal and tangent together as one turn, and close to half a turn a rounded one comes out quite another. Where
## that happens the tangent is turned a few degrees, until the normal is right. Only while building.
static func _steady(arrays: Array, steps: Array, as_: int) -> Array:
	var a := arrays.duplicate()
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL].duplicate()
	var t: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT].duplicate()
	var fine: float = steps[1]
	for i in n.size():
		n[i] = (n[i] * fine).round() / fine
	for i in t.size():
		t[i] = roundf(t[i] * fine) / fine
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = t
	for turn: float in [3.0, -3.0, 6.0, -6.0, 9.0, -9.0, 14.0, -14.0, 20.0, -20.0, 0.0]:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, as_)
		var got: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var wrong := 0
		for i in n.size():
			var right: Vector3 = arrays[Mesh.ARRAY_NORMAL][i].normalized()
			if got[i].dot(right) < 0.9993 and right != Vector3.ZERO:
				wrong += 1
				var w: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
				var v := Vector3(w[i * 4], w[i * 4 + 1], w[i * 4 + 2]).rotated(right, deg_to_rad(turn))
				for k in 3:
					t[i * 4 + k] = v[k]                        # these few stay unrounded
				n[i] = right
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TANGENT] = t
		if wrong == 0:
			break
	return a


## Everything unpacked: [arrays, coarser versions]. The long part, which any core may do; making the mesh is for the main one.
func arrays() -> Array:
	var all := bytes.decompress(size, FileAccess.COMPRESSION_ZSTD)
	var of := []
	of.resize(Mesh.ARRAY_MAX)
	var at := 0
	for i in range(0, columns.size(), 3):
		var part := all.slice(at, at + columns[i + 2])
		at += columns[i + 2]
		match columns[i + 1]:
			TYPE_PACKED_VECTOR3_ARRAY:
				of[columns[i]] = part.to_vector3_array()
			TYPE_PACKED_VECTOR2_ARRAY:
				of[columns[i]] = part.to_vector2_array()
			TYPE_PACKED_COLOR_ARRAY:
				of[columns[i]] = part.to_color_array()
			TYPE_PACKED_FLOAT32_ARRAY:
				of[columns[i]] = part.to_float32_array()
			TYPE_PACKED_INT32_ARRAY:
				of[columns[i]] = part.to_int32_array()
			_:
				of[columns[i]] = part
	var list := all.slice(at).to_int32_array()
	var ends := [list.size()]
	for i in range(lods.size() - 1, 0, -2):
		ends.push_front(ends[0] - int(lods[i]))
	var from := 0
	var coarser := {}
	for k in ends.size():
		var was := 0
		for i in range(from, ends[k]):
			was += list[i]
			list[i] = was
		if k == 0:
			of[Mesh.ARRAY_INDEX] = list if ends.size() == 1 else list.slice(0, ends[0])
		else:
			coarser[lods[k * 2 - 2]] = list.slice(from, ends[k])
		from = ends[k]
	if sides.is_empty():
		return [of, coarser]
	var cut := []
	var v := 0
	var k := 0
	for s in range(0, sides.size(), 2):
		var one := []
		one.resize(Mesh.ARRAY_MAX)
		for c in range(0, columns.size(), 3):
			var each: int = of[columns[c]].size() / _corners()
			one[columns[c]] = of[columns[c]].slice(v * each, (v + sides[s]) * each)
		one[Mesh.ARRAY_INDEX] = of[Mesh.ARRAY_INDEX].slice(k, k + sides[s + 1])
		v += sides[s]
		k += sides[s + 1]
		cut.append(one)
	return [cut[0], coarser, cut[1], cut[2]]


func _corners() -> int:
	return sides[0] + sides[2] + sides[4]


## Adds this surface to a mesh. got: what arrays() gave, when it's there already.
func add_to(m: ArrayMesh, got := []) -> void:
	if got.is_empty():
		got = arrays()
	for k in range(2, got.size()):                            # its front and its back are meshes of their own
		if not got[k][Mesh.ARRAY_INDEX].is_empty():
			_add((m as KvPressedMesh).side("front" if k == 2 else "back"), got[k], {})
	if not got[0][Mesh.ARRAY_INDEX].is_empty():
		_add(m, got[0], got[1])


func _add(m: ArrayMesh, a: Array, coarser: Dictionary) -> void:
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], coarser, flags)
	var i := m.get_surface_count() - 1
	if called != "":
		m.surface_set_name(i, called)
	if material:
		m.surface_set_material(i, material)
