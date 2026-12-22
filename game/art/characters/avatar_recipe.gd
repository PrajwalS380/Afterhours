class_name AvatarRecipe
extends RefCounted
## A player's look as a short code that fits the profile's avatar id (≤ 32 chars, a–z 0–9 - _), e.g.
## "v1-s3-h2-c5-f0-t4-p1-b0" (AVA-002 quick avatar, AVA-010 recipe sync). Unknown or broken parts fall back
## to defaults, so old or tampered codes still give a valid person. Purely visual: hitboxes never change
## (fairness, AVA-006).

const VERSION := "v1"

const SKIN := [Color("f1d3bc"), Color("e0b48f"), Color("c99a72"), Color("a8785a"), Color("8d5d3e"), Color("6e452c"),
	Color("553420"), Color("3d2416")]
## New styles are only ever added at the end, so old codes keep their hair (SYS-W15 part 3 added the last five).
const HAIR_STYLES := ["short", "buzz", "long", "bun", "curly", "bald", "side_part", "wavy", "ponytail", "undercut", "braid"]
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
## AVA-007 wardrobe slots (D-1200). Index 0 is the default; while all four are 0 the code stays "v1", so old codes don't change.
const HEADWEAR := ["", "cap", "beanie", "headband"]
const EYEWEAR := ["", "glasses", "shades"]
const SHOES := ["trainer", "boot", "loafer"]
const ACCESSORIES := ["", "watch", "chain", "earrings"]
## The cross-body bag's strap outside matches (D-1486; in a match it carries the team colour): everyday strap
## colours, picked from the rest of the look so a crowd isn't all one neon pink.
const STRAPS := [Color("15151a"), Color("3b3a24"), Color("6b4a2b"), Color("3d2618"), Color("1c2638"), Color("2e2f33"),
	Color("4a1c22"), Color("6b6146")]

var skin := 3
var hair_style := 0
var hair_color := 0
var facial := 0
var top := 0
var bottom := 0
var build := 1
var mask := 0
var cut := 0          ## BodyLoft.CUTS index (AVA-007, D-1194); "k" in the code, left out when 0 so old codes stay the same
var headwear := 0     ## HEADWEAR index (any slot set → the compact "v2" code)
var eyewear := 0      ## EYEWEAR index
var shoes := 0        ## SHOES index
var accessory := 0    ## ACCESSORIES index
var body := 0                        ## BODIES index


## The compact form (D-1200): "v2-" and one base-36 character per field, in FIELDS order (16 characters). Used
## when a look has wardrobe slots, which would push the "v1" form past the profile's 32 characters.
## Which body (L-517): "auto" = nobody has chosen yet (every look saved before the choice existed); see body_name().
const BODIES := ["auto", "male", "female"]

const VERSION2 := "v2"
const FIELDS := ["skin", "hair_style", "hair_color", "facial", "top", "bottom", "build", "mask", "cut", "headwear", "eyewear",
	"shoes", "accessory", "body"]
const DIGITS := "0123456789abcdefghijklmnopqrstuvwxyz"


static func _sizes() -> Array:
	return [SKIN.size(), HAIR_STYLES.size(), HAIR_COLORS.size(), FACIAL.size(), TOP_COLORS.size(), BOTTOM_COLORS.size(),
		BUILDS.size(), MASKS.size(), BodyLoft.CUTS.size(), HEADWEAR.size(), EYEWEAR.size(), SHOES.size(), ACCESSORIES.size(), BODIES.size()]


static func from_code(code: String) -> AvatarRecipe:
	var r := AvatarRecipe.new()
	if code.begins_with(VERSION2 + "-"):
		var digits := code.substr(3)
		var sizes := _sizes()
		for i in mini(digits.length(), FIELDS.size()):
			r.set(FIELDS[i], _pick(DIGITS.find(digits[i]), sizes[i], int(r.get(FIELDS[i]))))
		return r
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
			"k": r.cut = _pick(n, BodyLoft.CUTS.size(), r.cut)
	return r


static func _pick(n: int, size: int, fallback: int) -> int:
	return n if n >= 0 and n < size else fallback


func to_code() -> String:
	if headwear != 0 or eyewear != 0 or shoes != 0 or accessory != 0 or body != 0:
		var out := VERSION2 + "-"
		for f in FIELDS:
			out += DIGITS[clampi(int(get(f)), 0, 35)]
		return out
	var code := "%s-s%d-h%d-c%d-f%d-t%d-p%d-b%d" % [VERSION, skin, hair_style, hair_color, facial, top, bottom, build]
	if mask != 0:
		code += "-m%d" % mask   # old codes stay the same
	if cut != 0:
		code += "-k%d" % cut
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
	r.cut = rng.randi() % BodyLoft.CUTS.size()
	r.headwear = 0 if rng.randf() < 0.7 else rng.randi() % HEADWEAR.size()   # most people go bare-headed
	r.eyewear = 0 if rng.randf() < 0.75 else rng.randi() % EYEWEAR.size()
	r.shoes = rng.randi() % SHOES.size()
	r.accessory = 0 if rng.randf() < 0.6 else rng.randi() % ACCESSORIES.size()
	r.body = 1 + rng.randi() % 2
	return r


## The chosen body, or for looks saved before there was a choice a starting guess from the hair (one tap in Look
## changes it).
func body_name() -> String:
	if body != 0:
		return BODIES[body]
	return "female" if HAIR_STYLES[hair_style] in ["long", "bun", "ponytail", "braid"] else "male"


## 12 ready-made looks (AVA-002): different skin tones, hair and builds.
static func presets() -> Array[AvatarRecipe]:
	var codes := ["v1-s0-h0-c3-f0-t0-p1-b1", "v1-s1-h2-c4-f0-t4-p0-b0", "v1-s2-h4-c0-f2-t1-p2-b2",
		"v1-s3-h3-c0-f0-t2-p3-b0", "v1-s4-h1-c0-f1-t3-p0-b1", "v1-s5-h2-c1-f0-t5-p4-b1",
		"v1-s6-h5-c0-f2-t6-p3-b2", "v1-s7-h4-c0-f0-t7-p1-b0", "v1-s2-h0-c2-f3-t0-p5-b1",
		"v1-s4-h3-c6-f0-t4-p0-b0", "v1-s5-h1-c0-f1-t1-p2-b2", "v1-s1-h2-c7-f0-t2-p4-b1"]
	var out: Array[AvatarRecipe] = []
	for c in codes:
		out.append(from_code(c))
	return out


func strap_color() -> Color:
	return STRAPS[(top * 3 + bottom * 5 + skin * 7 + hair_style) % STRAPS.size()]


## Applies this look to a stand-in person before it is built (StandInHuman reads these in _ready).
func apply_to(h: StandInHuman) -> void:
	h.accent = strap_color()
	h.body = body_name()
	h.skin = SKIN[skin]
	h.hair = HAIR_COLORS[hair_color]
	h.jacket = TOP_COLORS[top]
	h.trousers = BOTTOM_COLORS[bottom]
	h.hair_style = HAIR_STYLES[hair_style]
	h.facial_hair = FACIAL[facial]
	h.build = BUILDS[build]
	h.top_cut = BodyLoft.CUTS[cut]
	h.headwear = HEADWEAR[headwear]
	h.eyewear = EYEWEAR[eyewear]
	h.shoes = SHOES[shoes]
	h.accessory = ACCESSORIES[accessory]
	h.mask_style = ""
