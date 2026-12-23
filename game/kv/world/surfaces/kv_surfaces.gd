class_name KvSurfaces
extends RefCounted
## The surfaces of chapter 48. Numbers from its table; pictures from tools/kv/surfaces/make.py.
##   mesh.material_override = KvSurfaces.material("brick")
##   KvSurfaces.rain(0.75)      ## all of them: 0 dry, 0.35 damp, 0.75 wet, 1 water stands

const DIR := "res://game/kv/world/surfaces/pictures/"
const SHADER := "res://game/kv/world/surfaces/kv_surface.gdshader"
const SHADER_GLASS := "res://game/kv/world/surfaces/kv_surface_glass.gdshader"
const SHADER_LIT := "res://game/kv/world/surfaces/kv_surface_lit.gdshader"

## metres: width of the picture. bands: rows the shader may shift (0 = a wall without rows). sound: one of the 18 names.
const LIST := {
	"slab": {"words": "Old Port slab", "metres": 4.0, "bands": 8, "porous": 0.35, "dry": 0.75, "wet": 0.2, "sound": "stone", "grain": "stone", "deep": 1.8, "tone": 0.35},
	"kerb": {"words": "Basalt kerb", "metres": 4.0, "bands": 20, "porous": 0.15, "dry": 0.6, "wet": 0.18, "sound": "stone", "grain": "stone", "deep": 1.8, "tone": 0.3},
	"grindstone": {"words": "Grindstone step", "metres": 4.0, "bands": 12, "porous": 0.3, "dry": 0.55, "wet": 0.2, "sound": "stone", "grain": "stone", "deep": 1.8, "tone": 0.25},
	"brick": {"words": "Hand-made red", "metres": 4.08, "bands": 48, "porous": 0.6, "dry": 0.9, "wet": 0.35, "sound": "stone", "grain": "stone", "deep": 1.8, "tone": 0.4},
	"lime_wash": {"words": "Lime wash white", "metres": 4.0, "bands": 0, "porous": 0.7, "dry": 0.95, "wet": 0.45, "sound": "stone", "grain": "plaster", "deep": 1.5, "tone": 0.14},
	"blue_over_green": {"words": "Blue over green", "metres": 4.0, "bands": 0, "porous": 0.4, "dry": 0.7, "wet": 0.3, "sound": "stone", "grain": "plaster", "deep": 1.5, "tone": 0.18},
	"boards": {"words": "Worn floor board", "metres": 3.84, "bands": 16, "porous": 0.5, "dry": 0.6, "wet": 0.25, "sound": "wood", "grain": "wood", "tone": 0.5},
	"tin": {"words": "Wavy tin sheet", "metres": 3.8, "bands": 5, "turned": true, "porous": 0.0, "dry": 0.45, "wet": 0.12, "sound": "metal_sheet", "grain": "metal", "tone": 0.12, "metal": 0.55},
	"rusted_tin": {"words": "Rusted tin", "metres": 3.8, "bands": 5, "turned": true, "porous": 0.25, "dry": 0.85, "wet": 0.3, "sound": "metal_sheet", "grain": "rust", "tone": 0.5, "metal": 0.1},
	"granite_sett": {"words": "Granite sett", "metres": 4.0, "bands": 32, "porous": 0.12, "dry": 0.5, "wet": 0.15, "sound": "stone", "grain": "stone", "deep": 1.4, "tone": 0.35},
	"painted_brick": {"words": "Painted brick", "metres": 4.08, "bands": 48, "porous": 0.3, "dry": 0.6, "wet": 0.25, "sound": "stone", "grain": "plaster", "tone": 0.15},
	"broken_edge": {"words": "Broken edge", "metres": 2.0, "bands": 0, "porous": 0.6, "dry": 0.95, "wet": 0.4, "sound": "stone", "grain": "stone", "deep": 2.0, "tone": 0.4},
	"damp_stained": {"words": "Damp-stained", "metres": 4.0, "bands": 0, "porous": 0.8, "dry": 0.9, "wet": 0.35, "sound": "stone", "grain": "plaster", "deep": 1.5, "tone": 0.18},
	"patched_cement": {"words": "Patched cement", "metres": 4.0, "bands": 0, "porous": 0.6, "dry": 0.85, "wet": 0.35, "sound": "stone", "grain": "plaster", "deep": 1.4, "tone": 0.25},
	"teak_door": {"words": "Teak door", "metres": 2.56, "bands": 16, "porous": 0.3, "dry": 0.5, "wet": 0.2, "sound": "wood", "grain": "wood", "tone": 0.4},
	"beam_adze": {"words": "Beam with adze marks", "metres": 2.56, "bands": 8, "porous": 0.5, "dry": 0.8, "wet": 0.4, "sound": "wood", "grain": "wood", "deep": 1.3, "tone": 0.45},
	"burnt_timber": {"words": "Burnt timber", "metres": 2.0, "bands": 0, "porous": 0.7, "dry": 0.95, "wet": 0.5, "sound": "wood", "grain": "stone", "deep": 1.2, "tone": 0.35},
	"painted_steel": {"words": "Painted steel", "metres": 2.0, "bands": 0, "porous": 0.05, "dry": 0.5, "wet": 0.15, "sound": "metal_sheet", "grain": "plaster", "deep": 0.4, "tone": 0.12},
	"cast_iron": {"words": "Cast iron", "metres": 1.0, "bands": 0, "porous": 0.05, "dry": 0.7, "wet": 0.25, "sound": "metal_sheet", "grain": "rust", "deep": 0.7, "tone": 0.2, "metal": 0.15},
	"brass": {"words": "Brass worn by hands", "metres": 0.6, "bands": 0, "porous": 0.0, "dry": 0.35, "wet": 0.1, "sound": "metal_sheet", "grain": "metal", "tone": 0.15, "metal": 0.85},
	"shutter_slats": {"words": "Shutter slats", "metres": 3.84, "bands": 48, "porous": 0.0, "dry": 0.5, "wet": 0.15, "sound": "metal_sheet", "grain": "metal", "tone": 0.15, "metal": 0.3},
	"gun_steel": {"words": "Gun steel", "metres": 0.4, "bands": 0, "porous": 0.0, "dry": 0.45, "wet": 0.15, "sound": "metal_sheet", "grain": "metal", "tone": 0.15, "metal": 0.7},
	"wire_bundle": {"words": "Wire bundle", "metres": 0.512, "bands": 64, "porous": 0.0, "dry": 0.6, "wet": 0.2, "sound": "cloth", "grain": "smooth", "tone": 0.2},
	"enamel": {"words": "Enamel cup", "metres": 0.6, "bands": 0, "porous": 0.0, "dry": 0.2, "wet": 0.08, "sound": "metal_sheet", "grain": "smooth", "tone": 0.05},
	"tarpaulin": {"words": "Wet tarpaulin", "metres": 2.0, "bands": 1, "porous": 0.05, "dry": 0.5, "wet": 0.12, "sound": "cloth", "grain": "cloth", "deep": 0.5, "tone": 0.15},
	"cotton": {"words": "Cotton shirt", "metres": 1.0, "bands": 0, "porous": 0.8, "dry": 0.95, "wet": 0.6, "sound": "cloth", "grain": "cloth", "tone": 0.25},
	"jute": {"words": "Jute sack", "metres": 0.32, "bands": 0, "porous": 0.9, "dry": 0.95, "wet": 0.7, "sound": "cloth", "grain": "paper", "tone": 0.3},
	"leather": {"words": "Leather old", "metres": 0.4, "bands": 0, "porous": 0.4, "dry": 0.6, "wet": 0.25, "sound": "cloth", "grain": "stone", "deep": 0.5, "tone": 0.15},
	"mud": {"words": "Lane mud", "metres": 4.0, "bands": 0, "porous": 0.9, "dry": 0.95, "wet": 0.25, "sound": "mud", "grain": "earth", "deep": 1.6, "tone": 0.45},
	"patched_concrete": {"words": "Patched concrete", "metres": 4.0, "bands": 2, "porous": 0.5, "dry": 0.85, "wet": 0.25, "sound": "stone", "grain": "stone", "deep": 1.4, "tone": 0.3},
	"moss": {"words": "Wall moss", "metres": 2.0, "bands": 0, "porous": 0.95, "dry": 0.95, "wet": 0.6, "sound": "grass", "grain": "earth", "deep": 1.6, "tone": 0.5},
	"window_old": {"words": "Window old", "metres": 2.0, "bands": 0, "porous": 0.0, "dry": 0.08, "wet": 0.03, "sound": "glass", "grain": "smooth", "tone": 0.2, "glass": 0.14},
	"bottle": {"words": "Bottle", "metres": 0.4, "bands": 0, "porous": 0.0, "dry": 0.06, "wet": 0.03, "sound": "glass", "grain": "smooth", "tone": 0.2, "glass": 0.72},
	"newspaper": {"words": "Newspaper", "metres": 1.2, "bands": 2, "porous": 0.7, "dry": 0.9, "wet": 0.5, "sound": "cloth", "grain": "paper", "tone": 0.15},
	"poster_layers": {"words": "Poster in layers", "metres": 4.0, "bands": 1, "porous": 0.8, "dry": 0.7, "wet": 0.4, "sound": "cloth", "grain": "paper", "tone": 0.2},
	"tyre": {"words": "Tyre", "metres": 0.64, "bands": 4, "porous": 0.05, "dry": 0.85, "wet": 0.3, "sound": "wood", "grain": "stone", "deep": 0.6, "tone": 0.25},
	"bakelite": {"words": "Bakelite", "metres": 0.4, "bands": 0, "porous": 0.0, "dry": 0.25, "wet": 0.08, "sound": "wood", "grain": "smooth", "tone": 0.2},
}

## Drawn, but no place in the app uses them yet, so the phone build leaves them out (46 MB, D-1729). Before you use one:
## take its name away here and its pictures out of exclude_filter in export_presets.cfg. A test checks both.
const WAITING := ["granite_sett", "painted_brick", "broken_edge", "damp_stained", "patched_cement", "teak_door", "beam_adze", "burnt_timber", "painted_steel", "cast_iron", "brass", "shutter_slats", "gun_steel", "wire_bundle", "enamel", "tarpaulin", "cotton", "jute", "leather", "mud", "patched_concrete", "moss", "window_old", "bottle", "newspaper", "poster_layers", "tyre", "bakelite"]
static var _made := {}
static var unpack := false               ## for picture tools without a graphics chip: same pictures, unpacked once (a chip does it by itself)


## The shared material of a surface. With `own`: a new one, to be changed for one thing only.
## `by_place`: for blocks without UV; metres are then taken from where the block stands.
## Glass is see-through and reads no stored light: real lamps only.
## `lit`: it reads our stored light (KvStoredLight.give_to). Each place has its own light, so these are always new.
static func material(name_: String, by_place := false, own := false, lit := false) -> ShaderMaterial:
	var key := name_ + ("@" if by_place else "")
	own = own or lit
	if _made.has(key) and not own:
		return _made[key]
	assert(LIST.has(name_), "no surface is called " + name_)
	var s: Dictionary = LIST[name_]
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_GLASS if s.has("glass") else SHADER_LIT if lit else SHADER)
	if s.has("glass"):
		m.set_shader_parameter("glass", s.glass)
	m.set_shader_parameter("colour_tex", _picture(DIR + name_ + "_colour.webp"))
	m.set_shader_parameter("form_tex", _picture(DIR + name_ + "_form.webp"))
	m.set_shader_parameter("grain_tex", _picture(DIR + "grain_%s.webp" % s.grain))
	m.set_shader_parameter("metres", s.metres)
	KvFog.join(m)
	m.set_shader_parameter("bands", float(s.bands))
	m.set_shader_parameter("turned", s.get("turned", false))
	m.set_shader_parameter("porous", s.porous)
	m.set_shader_parameter("rough_dry", s.dry)
	m.set_shader_parameter("rough_wet", s.wet)
	m.set_shader_parameter("metal", s.get("metal", 0.0))
	m.set_shader_parameter("grain_tone", s.tone)
	m.set_shader_parameter("grain_depth", s.get("deep", 1.0))
	m.set_shader_parameter("from_place", by_place)
	if not own:
		_made[key] = m
	return m


static func _picture(path: String) -> Texture2D:
	var t: Texture2D = load(path)
	if not unpack or not t.get_image().is_compressed():
		return t
	if not _made.has(path):
		var i := t.get_image()
		i.decompress()
		_made[path] = ImageTexture.create_from_image(i)
	return _made[path]


static func rain(wet: float) -> void:
	for m: Variant in _made.values():
		if m is ShaderMaterial:
			m.set_shader_parameter("wet", wet)


## What feet, hands and bullets meet: contract 2.
static func sound(name_: String) -> String:
	return LIST[name_].sound


## Memory of one surface's own pictures on the phone, in MB: ASTC 4 × 4 or ETC2 with alpha are 1 byte a dot, a third more for
## the smaller copies.
static func memory_mb(name_: String) -> float:
	var sum := 0.0
	for p: String in ["_colour", "_form"]:
		var t: Texture2D = load(DIR + name_ + p + ".webp")
		sum += t.get_width() * t.get_height() * 4.0 / 3.0 / 1048576.0
	return sum
