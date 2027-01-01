class_name KvPressed
extends Resource
## A shape that lies small in the phone file (K-60). The engine packs a saved mesh in slices of 4 KB, each for itself; here each
## kind of number lies together and the triangles count from one corner to the next, so the same shape takes half the space.
##   ResourceSaver.save(KvPressed.press(arrays), path)     # while building, on a computer
##   (load(path) as KvPressed).mesh()                      # in the game: an ArrayMesh, as if it had been saved

const FLAGS := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
const FLOATS := [[Mesh.ARRAY_VERTEX, 3, 1024.0], [Mesh.ARRAY_NORMAL, 3, 128.0], [Mesh.ARRAY_TANGENT, 4, 128.0], [Mesh.ARRAY_TEX_UV, 2, 128.0], [Mesh.ARRAY_TEX_UV2, 2, 8192.0], [Mesh.ARRAY_COLOR, 4, 255.0]]      ## which, how many, steps to a metre (or to 1)

@export var corners := 0
@export var index := 0                     ## how many
@export var size := 0                      ## bytes, unpacked
@export var bytes: PackedByteArray


## arrays as for ArrayMesh.add_surface_from_arrays: vertex, normal, tangent, both uv, colour, custom 0 and 1 as bytes, index.
static func press(arrays: Array) -> KvPressed:
	var q := KvPressed.new()
	q.corners = arrays[Mesh.ARRAY_VERTEX].size()
	var all := PackedByteArray()
	for f: Array in FLOATS:
		var raw: PackedFloat32Array = arrays[f[0]].to_byte_array().to_float32_array()
		for i in raw.size():
			raw[i] = roundf(raw[i] * f[2]) / f[2]
		all.append_array(raw.to_byte_array())
	all.append_array(arrays[Mesh.ARRAY_CUSTOM0])
	all.append_array(arrays[Mesh.ARRAY_CUSTOM1])
	var list: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	q.index = list.size()
	var steps := PackedInt32Array()
	steps.resize(list.size())
	var was := 0
	for i in list.size():
		steps[i] = list[i] - was
		was = list[i]
	all.append_array(steps.to_byte_array())
	q.size = all.size()
	q.bytes = all.compress(FileAccess.COMPRESSION_ZSTD)
	return q


func mesh() -> ArrayMesh:
	return KvPressed.made(arrays())


static func made(of: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, of, [], {}, FLAGS)
	return out


## The long part, which any core may do. Making the mesh itself is for the main one.
func arrays() -> Array:
	var all := bytes.decompress(size, FileAccess.COMPRESSION_ZSTD)
	var of := []
	of.resize(Mesh.ARRAY_MAX)
	var at := 0
	for f: Array in FLOATS:
		var part := all.slice(at, at + corners * int(f[1]) * 4)
		at += part.size()
		match f[0]:
			Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL:
				of[f[0]] = part.to_vector3_array()
			Mesh.ARRAY_TANGENT:
				of[f[0]] = part.to_float32_array()
			Mesh.ARRAY_COLOR:
				of[f[0]] = part.to_color_array()
			_:
				of[f[0]] = part.to_vector2_array()
	of[Mesh.ARRAY_CUSTOM0] = all.slice(at, at + corners * 4)
	of[Mesh.ARRAY_CUSTOM1] = all.slice(at + corners * 4, at + corners * 8)
	var list := all.slice(at + corners * 8).to_int32_array()
	var was := 0
	for i in index:
		was += list[i]
		list[i] = was
	of[Mesh.ARRAY_INDEX] = list
	return of
