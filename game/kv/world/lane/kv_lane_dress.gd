class_name KvLaneDress
extends RefCounted
## Puts the surfaces of K-05 on the grey lane's blocks, until the house maker's real houses stand there. Every house has
## its own walls. What lies below a roof stays dry, walls are dirtier at the foot.

## block name → [surface, tint]
const THINGS := {
	"street": ["slab", Color.WHITE], "Crab Alley": ["slab", Color(0.85, 0.85, 0.85)], "back court": ["slab", Color(0.9, 0.86, 0.8)], "pump court": ["slab", Color(0.85, 0.9, 0.9)],
	"drain": ["slab", Color(0.55, 0.56, 0.55)], "bicycle strip": ["kerb", Color.WHITE], "tram step": ["grindstone", Color(0.9, 0.9, 0.92)], "tram street": ["slab", Color(0.8, 0.8, 0.82)],
	"water step": ["grindstone", Color(0.62, 0.68, 0.62)], "door step": ["grindstone", Color.WHITE], "back step": ["grindstone", Color.WHITE], "court step": ["grindstone", Color.WHITE],
	"mud": ["grindstone", Color(0.36, 0.29, 0.22)], "slipway": ["slab", Color(0.6, 0.65, 0.6)], "base": ["slab", Color(1.0, 0.95, 0.88)], "wing base": ["slab", Color(1.0, 0.95, 0.88)],
	"floor": ["boards", Color.WHITE], "step": ["boards", Color(0.85, 0.8, 0.76)], "landing": ["boards", Color(0.85, 0.8, 0.76)], "gallery": ["boards", Color(0.8, 0.8, 0.78)],
	"gallery rail": ["boards", Color(0.45, 0.62, 0.52)], "rail": ["boards", Color(0.45, 0.62, 0.52)], "wing floor": ["boards", Color.WHITE], "wing step": ["boards", Color(0.8, 0.8, 0.8)],
	"plank": ["boards", Color(0.75, 0.72, 0.68)], "boat": ["boards", Color(0.55, 0.72, 0.80)], "bench": ["boards", Color(0.7, 0.7, 0.7)], "side board": ["boards", Color(0.6, 0.6, 0.6)],
	"hand cart": ["boards", Color(0.75, 0.55, 0.45)], "post": ["boards", Color(0.5, 0.45, 0.4)], "tree": ["boards", Color(0.42, 0.40, 0.36)], "closed": ["boards", Color(0.36, 0.50, 0.44)],
	"mat": ["boards", Color(0.95, 0.80, 0.50)], "tarpaulin": ["lime_wash", Color(0.20, 0.36, 0.52)], "bamboo": ["boards", Color(0.95, 0.80, 0.50)],
	"gate": ["boards", Color(0.4, 0.5, 0.45)], "gate post": ["boards", Color(0.4, 0.5, 0.45)],
	"roof": ["tin", Color(0.75, 0.75, 0.75)], "wing roof": ["rusted_tin", Color.WHITE], "tin cover": ["rusted_tin", Color.WHITE], "awning": ["rusted_tin", Color(0.8, 0.85, 0.9)], "ledge": ["grindstone", Color(0.8, 0.8, 0.8)],
	"iron step": ["grindstone", Color(0.45, 0.42, 0.42)], "iron landing": ["grindstone", Color(0.45, 0.42, 0.42)], "iron rail": ["grindstone", Color(0.35, 0.33, 0.33)],
	"gangway": ["boards", Color(0.6, 0.6, 0.6)], "gangway rail": ["grindstone", Color(0.35, 0.33, 0.33)], "water tank": ["tin", Color(0.8, 0.85, 0.85)],
	"burnt wall": ["brick", Color(0.34, 0.31, 0.30)], "burnt step": ["boards", Color(0.26, 0.24, 0.23)], "burnt landing": ["boards", Color(0.26, 0.24, 0.23)],
	"godown front": ["brick", Color(0.75, 0.72, 0.70)], "godown": ["brick", Color(0.75, 0.72, 0.70)], "godown floor": ["slab", Color(0.70, 0.70, 0.70)], "inner wall": ["lime_wash", Color(0.92, 0.88, 0.78)], "newer wall": ["lime_wash", Color(0.98, 0.97, 0.94)],
	"yard wall": ["brick", Color(0.85, 0.82, 0.8)], "court wall": ["lime_wash", Color(0.80, 0.80, 0.76)], "chalk wall": ["lime_wash", Color(0.62, 0.68, 0.66)], "harbour wall": ["slab", Color(0.6, 0.62, 0.6)],
	"sill": ["boards", Color.WHITE], "sill step": ["grindstone", Color.WHITE], "furniture": ["boards", Color(0.7, 0.55, 0.42)], "drum": ["tin", Color(0.35, 0.5, 0.75)],
	"crates": ["boards", Color(0.85, 0.75, 0.62)], "cable reel": ["boards", Color(0.95, 0.88, 0.78)], "sandbags": ["jute", Color.WHITE], "bales": ["jute", Color(1.0, 0.98, 0.95)], "engine": ["cast_iron", Color(0.9, 1.0, 0.95)],
	"barrier": ["patched_concrete", Color.WHITE], "boiler": ["rusted_tin", Color(0.8, 0.7, 0.65)], "anchor stones": ["slab", Color(1.1, 1.08, 1.0)],      # cover on the ways of the port (O-4)
	"quarter ground": ["slab", Color(0.82, 0.82, 0.80)], "quay": ["granite_sett", Color(0.86, 0.86, 0.84)], "tin wall": ["rusted_tin", Color.WHITE], "tin roof": ["rusted_tin", Color(0.8, 0.8, 0.8)],
	"iron post": ["tin", Color(0.35, 0.40, 0.36)], "hall floor": ["slab", Color(0.70, 0.74, 0.74)], "ceiling": ["boards", Color(0.55, 0.5, 0.46)], "hull": ["rusted_tin", Color(0.55, 0.40, 0.36)], "bow": ["rusted_tin", Color(0.55, 0.40, 0.36)],
	"stern": ["rusted_tin", Color(0.55, 0.40, 0.36)], "deck": ["boards", Color(0.6, 0.6, 0.58)], "hold floor": ["rusted_tin", Color(0.4, 0.36, 0.34)], "quarter wall": ["brick", Color(0.6, 0.58, 0.56)],
	"ghat": ["slab", Color(0.74, 0.73, 0.70)], "shed wall": ["brick", Color(0.70, 0.62, 0.56)], "shed roof": ["rusted_tin", Color(0.8, 0.8, 0.8)], "wet ghat": ["slab", Color(0.27, 0.36, 0.27)], "sea wall": ["slab", Color(0.62, 0.62, 0.60)], "sea bed": ["grindstone", Color(0.30, 0.28, 0.22)],
	"beached boat": ["boards", Color(0.6, 0.62, 0.6)], "net frame": ["boards", Color(0.25, 0.36, 0.35)], "tea cart": ["boards", Color(0.45, 0.6, 0.55)], "stone trough": ["slab", Color(0.8, 0.8, 0.76)], "fish crates": ["boards", Color(0.8, 0.75, 0.66)],
	"stone floor": ["slab", Color(0.8, 0.8, 0.78)], "stone roof": ["slab", Color(0.8, 0.8, 0.78)], "stone step": ["slab", Color(0.85, 0.85, 0.82)], "stone thing": ["slab", Color(0.8, 0.8, 0.78)], "iron thing": ["painted_steel", Color.WHITE], "cloth thing": ["jute", Color.WHITE],      # what the houses to fight in are made of (chapter 71)
	"harbour edge": ["grindstone", Color(0.7, 0.7, 0.7)], "rail north": ["kerb", Color.WHITE], "rail south": ["kerb", Color.WHITE],
}
const WALLS := {
	"N1": ["lime_wash", Color(0.80, 0.88, 0.90)], "N2": ["brick", Color(0.95, 0.90, 0.86)], "N3": ["blue_over_green", Color(1.0, 0.95, 0.86)], "N4": ["lime_wash", Color(0.98, 0.80, 0.58)],
	"N5": ["lime_wash", Color(0.96, 0.96, 0.93)], "N6": ["blue_over_green", Color(1.0, 0.98, 0.70)], "N7": ["lime_wash", Color(0.94, 0.66, 0.60)], "N8": ["brick", Color(0.80, 0.76, 0.74)],
	"S1": ["tin", Color(0.70, 0.78, 0.80)], "S2": ["lime_wash", Color(0.90, 0.84, 0.62)], "S3": ["lime_wash", Color(0.93, 0.72, 0.74)], "S4": ["brick", Color(0.82, 0.70, 0.66)],
	"S5": ["blue_over_green", Color(0.98, 0.92, 0.90)], "S6": ["lime_wash", Color(0.68, 0.84, 0.76)],
}
const OWN := ["wall", "parapet", "front", "side", "back", "outer wall", "wing side", "wing back"]

var lane: KvLane
var _mats := {}


func _init(l: KvLane) -> void:
	lane = l


## [surface, tint] of a block.
func of(b: KvLanePlan.Block) -> Array:
	if b.name in OWN:
		return WALLS.get(b.group, ["brick", Color.WHITE])
	if THINGS.has(b.name):
		return THINGS[b.name]
	if b.name == "steel box":
		return ["tin", [Color(0.55, 0.26, 0.20), Color(0.20, 0.36, 0.42), Color(0.60, 0.48, 0.22), Color(0.34, 0.40, 0.34), Color(0.52, 0.52, 0.50)][absi(hash(b.lo)) % 5]]
	if b.name in ["neighbour", "house", "house wall"]:                         # far houses: darker, each a little different
		var n := absi(hash(b.lo if b.name == "neighbour" else b.group))
		return [["brick", "lime_wash", "lime_wash"][n % 3], [Color(0.62, 0.60, 0.58), Color(0.56, 0.60, 0.60), Color(0.62, 0.55, 0.48)][n / 7 % 3]]
	return ["slab", Color(0.8, 0.8, 0.8)]


func material(s: Array) -> ShaderMaterial:
	var key := "%s %s" % [s[0], (s[1] as Color).to_html(false)]
	if not _mats.has(key):
		var m := KvSurfaces.material(s[0], true, true)
		m.set_shader_parameter("tint", s[1])
		m.set_shader_parameter("painted", true)
		_mats[key] = m
	return _mats[key]


func rain(wet: float) -> void:
	KvHouse.rain(wet)
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("wet", wet)


## A mesh with one part for each surface, so a house costs a handful of draws.
func mesh(list: Array) -> ArrayMesh:
	var parts := {}
	for b: KvLanePlan.Block in list:
		var m := material(of(b))
		if not parts.has(m):
			parts[m] = []
		parts[m].append(b)
	var out: ArrayMesh = null
	for m: ShaderMaterial in parts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for b: KvLanePlan.Block in parts[m]:
			_add(st, b)
		st.generate_normals()
		st.index()
		st.set_material(m)
		out = st.commit(out)
	return out


func _add(st: SurfaceTool, b: KvLanePlan.Block) -> void:
	var c := b.corners()
	for f: Array in KvLane.FACES:
		var mid := (c[f[0]] + c[f[1]] + c[f[2]] + c[f[3]]) * 0.25
		var n := (c[f[1]] - c[f[0]]).cross(c[f[2]] - c[f[0]]).normalized()
		n = n if n.dot(mid - (b.lo + b.hi) * 0.5) > 0.0 else -n
		var dry := 1.0 if n.y < -0.5 or lane.under_roof(mid + n * 0.12) else 0.0
		for i: int in [0, 1, 2, 0, 2, 3]:
			var p := c[f[i]]
			var dirt := 0.0 if absf(n.y) > 0.5 else (0.30 if dry == 1.0 else 0.55) * smoothstep(2.6, 0.0, p.y - b.lo.y) * (1.0 if b.hi.y - b.lo.y > 0.8 else 0.4)
			st.set_color(Color(dry, dirt, 0.0))
			st.add_vertex(p)
