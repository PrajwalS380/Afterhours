class_name OwnSurfaces
extends RefCounted
## Our own surfaces in place of the nine downloaded ones (C-13, D-3017), asked for by the ids the downloads had, so the
## places that used them need no change. No pictures: each is a shader working in metres (own_surface.gdshaderinc).
## Options, as before: wetness, porosity, puddles, metal, brightness, tint + tint_amount, weathering (walls).

const PLANKS := preload("res://game/art/shaders/planks.gdshader")
const SAND := preload("res://game/art/shaders/sand.gdshader")
const CHEQUER := preload("res://game/art/shaders/chequer_plate.gdshader")
const STEEL := preload("res://game/art/shaders/painted_steel.gdshader")
const CONCRETE := preload("res://game/art/shaders/old_concrete.gdshader")
const ASPHALT := preload("res://game/art/shaders/old_asphalt.gdshader")
const DEFAULTS := {"wetness": 0.8, "porosity": 0.5, "puddles": 0.0, "metal": 0.0, "brightness": 1.0, "tint_amount": 0.0}
## id → [shader, its own settings]
const KINDS := {
	"asphalt_02": [ASPHALT, {}],
	"cracked_concrete": [CONCRETE, {"cracked": 1.0, "slab": 3.0}],
	"dirty_concrete": [CONCRETE, {"cracked": 0.4, "cement": Color("bdb8ae")}],
	"concrete_wall_008": [CONCRETE, {"cracked": 0.2}],
	"container_side": [STEEL, {"rib": 0.28, "rusted": 0.35, "paint": Color("6d7a80")}],
	"green_metal_rust": [STEEL, {"rusted": 0.62, "paint": Color("56705f")}],
	"coast_sand_01": [SAND, {}],
	"weathered_planks": [PLANKS, {}],
	"metal_plate": [CHEQUER, {}],
}

static var _clouds: Texture2D
static var _cracks: Texture2D
static var _stones: Texture2D


## The material for `id`, or null when there is none by that name.
static func make(id: String, opts: Dictionary = {}) -> ShaderMaterial:
	if not KINDS.has(id):
		return null
	var m := ShaderMaterial.new()
	m.shader = KINDS[id][0]
	if _clouds == null:
		_clouds = NightKit.noise(0.02, 256)
		_cracks = _cells(FastNoiseLite.RETURN_DISTANCE2_SUB)
		_stones = _cells(FastNoiseLite.RETURN_CELL_VALUE)
	m.set_shader_parameter("noise_tex", _clouds)
	m.set_shader_parameter("crack_tex", _cracks)
	m.set_shader_parameter("stone_tex", _stones)
	m.set_shader_parameter("slope_tex", PartKit.grain_texture())
	var set_: Dictionary = DEFAULTS.duplicate()
	if opts.has("tint"):
		set_.tint_amount = 0.8
	set_.merge(KINDS[id][1], true)
	set_.merge(opts, true)
	if m.shader == CONCRETE:
		set_["weathering"] = float(opts.get("weathering", 0.0))
	else:
		set_.erase("weathering")
	for k: String in set_:
		m.set_shader_parameter(k, set_[k])
	return m


## Cells with bent edges: as cracks and stones (value = how far from the nearest edge), or each cell its own grey.
static func _cells(value: int) -> Texture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_return_type = value as FastNoiseLite.CellularReturnType
	n.cellular_jitter = 1.0
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	n.frequency = 0.018
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 14.0
	n.domain_warp_frequency = 0.03
	n.domain_warp_fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.seamless_blend_skirt = 0.05
	t.generate_mipmaps = true
	t.noise = n
	return t
