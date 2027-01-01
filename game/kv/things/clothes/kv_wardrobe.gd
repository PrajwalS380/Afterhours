class_name KvWardrobe
extends RefCounted
## The 24 pieces of clothing of Kalapur (K-32, chapter 8). One row says what a piece is made of and how it's cut; the same
## row makes it on a body (KvWorn), on a hook or line and folded (KvPiece). The numbers are 0 to 10, as in chapter 8.

enum {WAXED, PLASTIC, WOOL, QUILT, TARP, COTTON, RUBBER, KNIT, STRAW, HARD, STORM}          ## what it's made of (kv_weave.gdshaderinc)
enum {FLY, DOUBLE, ZIP, SHIRT, BIB, STRAPS, SLING, PLAIN, APRON}                     ## how it closes and hangs (kv_piece.gdshader)

## slot: what part of you. shape: who makes it: coat = top and hanging cloth, cape = from the shoulders, or a shape of its own.
## long: share of the way from belt to ground. sleeve: m from the shoulder, 9 = all of it. five: warm, dry, wind, quiet, tough.
const PIECES := {
	"oilskin": {"word": "Oilskin", "slot": "body", "shape": "coat", "belt": false, "weave": WAXED, "dye": Color(0.66, 0.47, 0.05), "second": Color(0.30, 0.20, 0.05), "style": FLY, "long": 0.60, "flare": 0.13, "hood": true, "five": [3, 9, 7, 3, 6], "kg": 1.6},
	"cotton": {"word": "Town coat", "slot": "body", "shape": "coat", "weave": COTTON, "dye": Color(0.52, 0.40, 0.25), "second": Color(0.16, 0.10, 0.06), "style": DOUBLE, "long": 0.52, "flare": 0.10, "collar": 1.25, "five": [3, 2, 3, 6, 3], "kg": 1.2},
	"wool": {"word": "Greatcoat", "slot": "body", "shape": "coat", "weave": WOOL, "dye": Color(0.21, 0.27, 0.36), "second": Color(0.62, 0.44, 0.16), "style": DOUBLE, "long": 0.70, "flare": 0.15, "collar": 1.7, "grow": 0.022, "five": [8, 5, 6, 7, 6], "kg": 2.8},
	"ferry": {"word": "Ferry jacket", "slot": "body", "shape": "coat", "belt": false, "weave": PLASTIC, "dye": Color(0.07, 0.11, 0.24), "second": Color(0.86, 0.30, 0.05), "style": ZIP, "long": 0.17, "flare": 0.02, "yoke": 0.15, "band": 0.30, "grow": 0.020, "collar": 1.4, "five": [4, 7, 6, 4, 5], "kg": 1.1},
	"padded": {"word": "Padded jacket", "slot": "body", "shape": "coat", "belt": false, "weave": QUILT, "dye": Color(0.17, 0.29, 0.22), "second": Color(0.10, 0.18, 0.15), "style": ZIP, "long": 0.18, "flare": 0.03, "grow": 0.036, "collar": 1.3, "five": [7, 3, 6, 6, 4], "kg": 1.3},
	"vest": {"word": "Quilted vest", "slot": "body", "shape": "coat", "belt": false, "weave": QUILT, "dye": Color(0.55, 0.24, 0.10), "second": Color(0.62, 0.50, 0.30), "style": SHIRT, "long": 0.12, "flare": 0.02, "sleeve": 0.02, "grow": 0.026, "collar": 0.0, "five": [5, 2, 3, 8, 3], "kg": 0.7},
	"porter": {"word": "Porter's shirt", "slot": "body", "shape": "coat", "weave": COTTON, "dye": Color(0.52, 0.07, 0.05), "second": Color(0.70, 0.50, 0.18), "style": SHIRT, "long": 0.24, "flare": 0.05, "sleeve": 0.24, "grow": 0.012, "collar": 0.7, "belt": false, "badge": true, "five": [2, 1, 1, 8, 3], "kg": 0.4},
	"apron": {"word": "Mill apron", "slot": "body", "shape": "coat", "belt": false, "weave": COTTON, "dye": Color(0.70, 0.66, 0.56), "second": Color(0.42, 0.36, 0.26), "style": APRON, "long": 0.44, "flare": 0.05, "sleeve": 0.0, "grow": 0.014, "collar": 0.0, "five": [1, 2, 2, 7, 4], "kg": 0.6},
	"poncho": {"word": "Plastic poncho", "slot": "body", "shape": "cape", "weave": PLASTIC, "dye": Color(0.52, 0.66, 0.70), "second": Color(0.45, 0.62, 0.70), "style": PLAIN, "long": 0.62, "flare": 0.20, "hood": true, "five": [2, 9, 4, 1, 1], "kg": 0.3},
	"cape": {"word": "Rubber cape", "slot": "body", "shape": "cape", "weave": RUBBER, "dye": Color(0.045, 0.05, 0.055), "second": Color(0.10, 0.10, 0.10), "style": PLAIN, "long": 0.80, "flare": 0.16, "hood": true, "open": 0.10, "five": [3, 9, 7, 3, 7], "kg": 2.2},
	"tarp": {"word": "Tarpaulin wrap", "slot": "body", "shape": "cape", "weave": TARP, "dye": Color(0.06, 0.20, 0.44), "second": Color(0.62, 0.52, 0.34), "style": PLAIN, "long": 0.66, "flare": 0.24, "corners": 0.22, "open": 0.05, "five": [2, 8, 6, 1, 5], "kg": 1.5},
	"shawl": {"word": "Wool shawl", "slot": "body", "shape": "cape", "weave": WOOL, "dye": Color(0.42, 0.07, 0.12), "second": Color(0.72, 0.60, 0.40), "style": PLAIN, "long": 0.34, "flare": 0.08, "back": 0.30, "check": 0.115, "open": 0.03, "five": [7, 3, 3, 9, 2], "kg": 0.8},
	"cap": {"word": "Flat cap", "slot": "head", "shape": "cap", "weave": WOOL, "dye": Color(0.33, 0.25, 0.17), "second": Color(0.16, 0.12, 0.09), "check": 0.030, "five": [3, 3, 2, 10, 3], "kg": 0.2},
	"woolcap": {"word": "Wool cap", "slot": "head", "shape": "woolcap", "weave": KNIT, "dye": Color(0.62, 0.40, 0.08), "second": Color(0.15, 0.19, 0.24), "five": [6, 2, 4, 9, 2], "kg": 0.1},
	"headcloth": {"word": "Head cloth", "slot": "head", "shape": "headcloth", "weave": COTTON, "dye": Color(0.76, 0.70, 0.60), "second": Color(0.10, 0.34, 0.26), "check": 0.026, "five": [3, 2, 3, 9, 3], "kg": 0.2},
	"hardhat": {"word": "Hard hat", "slot": "head", "shape": "hardhat", "weave": HARD, "dye": Color(0.86, 0.58, 0.04), "second": Color(0.10, 0.10, 0.10), "five": [1, 6, 2, 3, 9], "kg": 0.4},
	"strawhat": {"word": "Straw hat", "slot": "head", "shape": "strawhat", "weave": STRAW, "dye": Color(0.68, 0.52, 0.28), "second": Color(0.20, 0.10, 0.06), "five": [1, 4, 0, 6, 2], "kg": 0.2},
	"scarf": {"word": "Scarf", "slot": "face", "shape": "scarf", "weave": KNIT, "dye": Color(0.10, 0.36, 0.40), "second": Color(0.70, 0.66, 0.54), "five": [4, 1, 4, 9, 2], "kg": 0.2},
	"gloves": {"word": "Rubber gloves", "slot": "hands", "shape": "gloves", "weave": RUBBER, "dye": Color(0.85, 0.29, 0.04), "second": Color(0.60, 0.18, 0.03), "five": [3, 9, 5, 5, 5], "kg": 0.2},
	"lungi": {"word": "Lungi", "slot": "legs", "shape": "lungi", "weave": COTTON, "dye": Color(0.08, 0.24, 0.42), "second": Color(0.70, 0.72, 0.66), "check": 0.085, "long": 0.86, "flare": 0.05, "five": [2, 1, 1, 9, 2], "kg": 0.3},
	"waders": {"word": "Waders", "slot": "legs", "shape": "waders", "weave": RUBBER, "dye": Color(0.17, 0.21, 0.11), "second": Color(0.30, 0.16, 0.06), "five": [4, 10, 5, 2, 7], "kg": 2.4},
	"boots": {"word": "Rubber boots", "slot": "feet", "shape": "boots", "weave": RUBBER, "dye": Color(0.76, 0.76, 0.70), "second": Color(0.34, 0.18, 0.08), "five": [3, 10, 4, 3, 6], "kg": 1.6},
	"rucksack": {"word": "Rucksack", "slot": "back", "shape": "rucksack", "weave": COTTON, "dye": Color(0.44, 0.35, 0.16), "second": Color(0.22, 0.12, 0.05), "five": [0, 3, 0, 5, 5], "kg": 0.9},
	"bundle": {"word": "Cloth bundle", "slot": "back", "shape": "bundle", "weave": COTTON, "dye": Color(0.66, 0.38, 0.10), "second": Color(0.40, 0.06, 0.16), "check": 0.060, "five": [0, 1, 0, 7, 2], "kg": 0.3},
}
const SLOTS := ["body", "head", "face", "hands", "legs", "feet", "back"]


static func of(kind: String) -> Dictionary:
	return PIECES[kind] if PIECES.has(kind) else KvSet.of(kind)      # a look of a set isn't found on the island


## What somebody wears on the island who found this: whoever has clothes has a pack too (D-1982).
static func laden(kind: String) -> Array:
	return [kind, "rucksack"] if kind != "" else []


static func in_slot(slot: String) -> Array:
	return PIECES.keys().filter(func(k: String) -> bool: return PIECES[k].slot == slot)


## What makes a piece look as it does, for any of its drawings.
static func dress(m: ShaderMaterial, kind: String) -> void:
	var p := of(kind)
	m.set_shader_parameter("weave", p.weave)
	m.set_shader_parameter("dye", p.dye)
	m.set_shader_parameter("second", p.second)
	m.set_shader_parameter("check", p.get("check", 0.0))
	m.set_shader_parameter("style", p.get("style", PLAIN))
	m.set_shader_parameter("yoke", p.get("yoke", 0.0))
	m.set_shader_parameter("band", p.get("band", 0.0))
	m.set_shader_parameter("badge", p.get("badge", false))
