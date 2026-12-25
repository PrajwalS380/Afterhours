class_name KvFur
extends RefCounted
## Fur for animals (K-45): one mesh that holds its skin and so many coats of hair over it, one draw. See kv_fur.gdshader.
##   mesh = KvFur.coat("res://….res", 10); material = KvFur.material()

static var _coats := {}
static var _hairs: ImageTexture


## The mesh again and again, each time one coat further out. Kept, so that five wolves share it.
static func coat(path: String, coats: int) -> ArrayMesh:
	var key := "%s %d" % [path, coats]
	if _coats.has(key):
		return _coats[key]
	var from: Array = (load(path) as ArrayMesh).surface_get_arrays(0)
	var n: int = from[Mesh.ARRAY_VERTEX].size()
	var tone: PackedColorArray = from[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	# bare skin, claws and eyes have no coats over them
	var hairy := PackedInt32Array()
	for q in range(0, idx.size(), 3):
		if maxf(maxf(tone[idx[q]].r, tone[idx[q + 1]].r), tone[idx[q + 2]].r) > 0.03:
			hairy.append_array(idx.slice(q, q + 3))
	var to := []
	to.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		to[k] = from[k].duplicate()
		for i in coats:
			to[k].append_array(from[k])
	var uv := PackedVector2Array()
	var all := idx.duplicate()
	for i in coats + 1:
		var one := PackedVector2Array()
		one.resize(n)
		one.fill(Vector2(float(i) / coats, 0))
		uv.append_array(one)
		if i > 0:
			var more := hairy.duplicate()
			for e in more.size():
				more[e] += n * i
			all.append_array(more)
	to[Mesh.ARRAY_TEX_UV] = uv
	to[Mesh.ARRAY_INDEX] = all
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, to, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_coats[key] = m
	return m


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/animals/kv_fur.gdshader")
	m.set_shader_parameter("hairs", hairs())
	return m


## 256 × 256: r how far each hair grows, g the locks they lie in. Made by numbers, the same each time.
static func hairs() -> ImageTexture:
	if _hairs:
		return _hairs
	var size := 256
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var one := PackedByteArray()
	one.resize(size * size)
	for i in size * size / 4:
		one.encode_u32(i * 4, rng.randi())
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	noise.fractal_octaves = 3
	var locks := noise.get_seamless_image(size, size)
	locks.convert(Image.FORMAT_L8)
	var two := locks.get_data()
	var both := PackedByteArray()
	both.resize(size * size * 2)
	for i in size * size:
		both[i * 2] = one[i]
		both[i * 2 + 1] = two[i]
	var img := Image.create_from_data(size, size, false, Image.FORMAT_RG8, both)
	img.generate_mipmaps()
	_hairs = ImageTexture.create_from_image(img)
	return _hairs
