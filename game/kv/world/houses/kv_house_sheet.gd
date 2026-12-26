class_name KvHouseSheet
extends RefCounted
## One material for everything a house is built of (K-11): the pictures of its surfaces lie in two stacks on the graphics chip.
##   mesh.material_override = KvHouseSheet.material()
## The stacks are made from the pictures the game has already, one size smaller. Nothing is added to the app.

## The same order as SHEET in tools/kv/house/versions.py. A test compares them.
const LAYERS := ["lime_wash", "brick", "boards", "teak_door", "beam_adze", "tin", "rusted_tin", "painted_steel", "cast_iron", "brass", "bakelite", "enamel",
	"slab", "grindstone", "patched_concrete"]

static var side := 512                   ## dots of one picture. 256 is enough where only houses from 8 m on use it
static var _made := {}


## `kind`: "", "_baked" for places whose light is stored in their corners (KvBakedBuild).
static func material(fading := false, kind := "") -> ShaderMaterial:
	var key: Variant = fading if kind == "" else kind
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://game/kv/world/houses/kv_house_sheet%s.gdshader" % ("_fade" if fading else kind))
		m.set_shader_parameter("colour_stack", stack("_colour"))
		m.set_shader_parameter("form_stack", stack("_form"))
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		var form := PackedVector4Array()
		var feel := PackedVector4Array()
		for n: String in LAYERS:
			var s: Dictionary = KvSurfaces.LIST[n]
			form.append(Vector4(s.metres, s.bands, 1.0 if s.get("turned", false) else 0.0, s.get("metal", 0.0)))
			feel.append(Vector4(s.dry, s.wet, s.porous, s.tone))
		m.set_shader_parameter("form_of", form)
		m.set_shader_parameter("feel_of", feel)
		KvFog.join(m)
		_made[key] = m
	return _made[key]


static func rain(wet: float) -> void:
	for k: Variant in _made:
		if _made[k] is ShaderMaterial:
			_made[k].set_shader_parameter("wet", wet)


## All pictures of one kind above each other. They stay packed as they are: the smaller copies are already in the file.
static func stack(kind: String) -> Texture2DArray:
	if not _made.has(kind):
		var list: Array[Image] = []
		for n: String in LAYERS:
			list.append(_smaller((load(KvSurfaces.DIR + n + kind + ".webp") as Texture2D).get_image()))
		var form := list[0].get_format()
		if KvSurfaces.unpack or list.any(func(i: Image) -> bool: return i.get_format() != form):
			for i in list:                               # a picture tool without a graphics chip, or packed in different ways
				if i.is_compressed():
					i.decompress()
				i.convert(Image.FORMAT_RGB8)
				i.generate_mipmaps()
		var t := Texture2DArray.new()
		t.create_from_images(list)
		_made[kind] = t
	return _made[kind]


static func _smaller(i: Image) -> Image:
	var k := 0
	while i.get_width() >> k > side:
		k += 1
	if k == 0:
		return i
	return Image.create_from_data(i.get_width() >> k, i.get_height() >> k, true, i.get_format(), i.get_data().slice(i.get_mipmap_offset(k)))
