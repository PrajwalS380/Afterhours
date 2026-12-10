class_name AvatarRecipe
extends RefCounted
## A player's look as a short code that fits the profile's avatar id (≤ 32 chars, a–z 0–9 - _), e.g.
## "v1-s3-h2-c5-f0-t4-p1-b0" (AVA-002 quick avatar, AVA-010 recipe sync). Unknown or broken parts fall back
## to defaults, so old or tampered codes still give a valid person. Purely visual: hitboxes never change
## (fairness, AVA-006).

const VERSION := "v1"

const SKIN := [Color("f1d3bc"), Color("e0b48f"), Color("c99a72"), Color("a8785a"), Color("8d5d3e"), Color("6e452c"),
	Color("553420"), Color("3d2416")]
const HAIR_STYLES := ["short", "buzz", "long", "bun", "curly", "bald"]
const HAIR_COLORS := [Color("16110e"), Color("3a2516"), Color("6a4325"), Color("a27445"), Color("c9a46a"),
	Color("7a7a7a"), Color("a4243b"), Color("2e4b8f")]
const FACIAL := ["none", "stubble", "beard", "moustache"]
const TOP_COLORS := [Color("1d2230"), Color("3a2a1f"), Color("2a1730"), Color("111a24"), Color("5a1d22"),
	Color("1f3a2b"), Color("4a4a50"), Color("d9d4c7")]
const BOTTOM_COLORS := [Color("23252b"), Color("1c2a44"), Color("3b3226"), Color("111111"), Color("4d4f55"),
	Color("5c4a35")]
const BUILDS := ["slim", "regular", "broad"]
## AVA-013: the mask others see before Reveal Level 1 (not connected yet). Picked in the avatar creator.
const MASKS := ["fox", "cat", "plain", "neon"]
const FIGURE_NAMES := ["Body 1", "Body 2"]   ## shown in the creator for BodySculpt.FIGURES

var skin := 3
var hair_style := 0
var hair_color := 0
var facial := 0
var top := 0
var bottom := 0
var build := 1
var mask := 0
var figure := 0                     ## BodySculpt.FIGURES (SYS-W15); old codes without "-g" are figure 0


static func from_code(code: String) -> AvatarRecipe:
	var r := AvatarRecipe.new()
	var parts := code.split("-")
	if parts.is_empty() or parts[0] != VERSION:
		return r
	for p in parts.slice(1):
		if p.length() < 2 or not p.substr(1).is_valid_int():
			continue
		var n := int(p.substr(1))
		match p[0]:
			"s": r.skin = _pick(n, SKIN.size(), r.skin)
			"h": r.hair_style = _pick(n, HAIR_STYLES.size(), r.hair_style)
			"c": r.hair_color = _pick(n, HAIR_COLORS.size(), r.hair_color)
			"f": r.facial = _pick(n, FACIAL.size(), r.facial)
			"t": r.top = _pick(n, TOP_COLORS.size(), r.top)
			"p": r.bottom = _pick(n, BOTTOM_COLORS.size(), r.bottom)
			"b": r.build = _pick(n, BUILDS.size(), r.build)
			"m": r.mask = _pick(n, MASKS.size(), r.mask)
			"g": r.figure = _pick(n, BodySculpt.FIGURES.size(), r.figure)
	return r


static func _pick(n: int, size: int, fallback: int) -> int:
	return n if n >= 0 and n < size else fallback


func to_code() -> String:
	var code := "%s-s%d-h%d-c%d-f%d-t%d-p%d-b%d" % [VERSION, skin, hair_style, hair_color, facial, top, bottom, build]
	if mask != 0:
		code += "-m%d" % mask   # old codes stay the same
	if figure != 0:
		code += "-g%d" % figure
	return code


## AVA-013: should a viewer at this Reveal Level see me masked? Level 1 (mutual connection) shows the avatar.
static func masked_at(reveal_level: int) -> bool:
	return reveal_level < 1


## The look as someone below Reveal Level 1 sees it: the same person with my chosen mask on.
func apply_masked(h: StandInHuman) -> void:
	apply_to(h)
	h.mask_style = MASKS[mask]


## A random but sensible look (Randomize button, and bots so they don't all look the same).
static func random(rng: RandomNumberGenerator) -> AvatarRecipe:
	var r := AvatarRecipe.new()
	r.skin = rng.randi() % SKIN.size()
	r.hair_style = rng.randi() % HAIR_STYLES.size()
	r.hair_color = rng.randi() % 5 if rng.randf() < 0.85 else rng.randi() % HAIR_COLORS.size()   # mostly natural colours
	r.facial = 0 if rng.randf() < 0.55 else rng.randi() % FACIAL.size()
	r.top = rng.randi() % TOP_COLORS.size()
	r.bottom = rng.randi() % BOTTOM_COLORS.size()
	r.build = rng.randi() % BUILDS.size()
	r.mask = rng.randi() % MASKS.size()
	r.figure = (r.skin + r.top + r.hair_style) % BodySculpt.FIGURES.size()   # no extra draw: sims stay the same
	return r


## 12 ready-made looks (AVA-002): different skin tones, hair and builds.
static func presets() -> Array[AvatarRecipe]:
	var codes := ["v1-s0-h0-c3-f0-t0-p1-b1", "v1-s1-h2-c4-f0-t4-p0-b0-g1", "v1-s2-h4-c0-f2-t1-p2-b2",
		"v1-s3-h3-c0-f0-t2-p3-b0-g1", "v1-s4-h1-c0-f1-t3-p0-b1", "v1-s5-h2-c1-f0-t5-p4-b1-g1",
		"v1-s6-h5-c0-f2-t6-p3-b2", "v1-s7-h4-c0-f0-t7-p1-b0-g1", "v1-s2-h0-c2-f3-t0-p5-b1",
		"v1-s4-h3-c6-f0-t4-p0-b0-g1", "v1-s5-h1-c0-f1-t1-p2-b2", "v1-s1-h2-c7-f0-t2-p4-b1-g1"]
	var out: Array[AvatarRecipe] = []
	for c in codes:
		out.append(from_code(c))
	return out


## Applies this look to a stand-in person before it is built (StandInHuman reads these in _ready).
func apply_to(h: StandInHuman) -> void:
	h.skin = SKIN[skin]
	h.hair = HAIR_COLORS[hair_color]
	h.jacket = TOP_COLORS[top]
	h.trousers = BOTTOM_COLORS[bottom]
	h.hair_style = HAIR_STYLES[hair_style]
	h.facial_hair = FACIAL[facial]
	h.build = BUILDS[build]
	h.figure = BodySculpt.FIGURES[figure]
	h.mask_style = ""
