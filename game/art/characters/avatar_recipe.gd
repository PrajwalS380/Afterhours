class_name AvatarRecipe
extends RefCounted
## A player's look as a short code that fits the profile's avatar id (≤ 32 chars, a–z 0–9 - _), e.g.
## "v1-s3-h2-c5-f0-t4-p1-b0" (AVA-002 quick avatar, AVA-010 recipe sync). Unknown or broken parts fall back
## to defaults, so old or tampered codes still give a valid person. Purely visual: hitboxes never change
## (fairness, AVA-006).

const VERSION := "v1"

const SKIN := [Color("f1d3bc"), Color("e0b48f"), Color("c99a72"), Color("a8785a"), Color("8d5d3e"), Color("6e452c"),
	Color("553420"), Color("3d2416"), Color("f6dfcc"), Color("b98b69"), Color("7b4c33"), Color("2b170d")]
## AVA-004: the creator shows the tones light to dark (the four added later are appended so old codes keep theirs).
const SKIN_ORDER := [8, 0, 1, 2, 9, 3, 4, 10, 5, 6, 7, 11]
const UNDERTONES := ["neutral", "warm", "cool"]
## AVA-004 skin detail toggles, one bit each.
const SKIN_DETAILS := ["freckles", "moles", "scar", "age"]
## AVA-005: styles added later are appended so older codes keep theirs.
const HAIR_STYLES := ["short", "buzz", "long", "bun", "curly", "bald", "side_part", "pixie", "undercut", "mohawk",
	"afro", "bob", "wavy", "ponytail", "braid"]
const HAIR_COLORS := [Color("16110e"), Color("3a2516"), Color("6a4325"), Color("a27445"), Color("c9a46a"),
	Color("7a7a7a"), Color("a4243b"), Color("2e4b8f")]
const FACIAL := ["none", "stubble", "beard", "moustache", "goatee", "full_beard", "chin_strap"]
const TOP_COLORS := [Color("1d2230"), Color("3a2a1f"), Color("2a1730"), Color("111a24"), Color("5a1d22"),
	Color("1f3a2b"), Color("4a4a50"), Color("d9d4c7")]
const BOTTOM_COLORS := [Color("23252b"), Color("1c2a44"), Color("3b3226"), Color("111111"), Color("4d4f55"),
	Color("5c4a35")]
const BUILDS := ["slim", "regular", "broad"]
## AVA-013: the mask others see before Reveal Level 1 (not connected yet). Picked in the avatar creator.
const MASKS := ["fox", "cat", "plain", "neon"]
const FIGURE_NAMES := ["Body 1", "Body 2"]   ## shown in the creator for BodySculpt.FIGURES
## AVA-003 face: natural eye colours and the face sliders (FACE_STEPS levels each; the middle is the default,
## except asymmetry, which starts at 0 = symmetric, AC3). Ranges keep every combination human.
const EYE_COLORS := [Color("2b1a10"), Color("4a2c18"), Color("6b4a2a"), Color("8a6a2e"), Color("4f6a3a"),
	Color("6b7480"), Color("3f6a96"), Color("1c120c")]
const FACE_SLIDERS := ["face_width", "jaw", "cheeks", "chin", "nose_length", "nose_width", "eye_size", "eye_tilt",
	"brows", "lips", "ears", "asymmetry"]
const FACE_STEPS := 7
## AVA-006 height: visual only, 7 steps of 3 % round the default 1.78 m (about 1.62 – 1.94 m).
const HEIGHT_STEPS := 7
const HEIGHT_STEP := 0.03
## AVA-007: the cut of the top (the colour is `top`). "jacket" is the look every older code had.
const TOP_STYLES := ["jacket", "tee", "hoodie", "kurta"]
## AVA-007 wardrobe slots (index 0 is what every older code wears). Fictional, unbranded items only.
const BOTTOM_STYLES := ["jeans", "trousers", "cargo", "shorts"]
const SHOE_STYLES := ["sneaker", "boot", "loafer"]
const OUTERS := ["none", "open", "bomber"]           ## a jacket worn over the top
const OUTER_COLORS := [Color("2b2f3a"), Color("4a3524"), Color("1c2a22"), Color("5b2a2a"), Color("c8b79a"),
	Color("101012"), Color("3c4a63"), Color("6b6f75")]
const HEADWEAR := ["none", "cap", "beanie"]
const GLASSES := ["none", "round", "square", "shades"]
const ACCESSORIES := ["none", "watch", "chain", "earrings"]
## v2 codes: "v2-<look>-<shape>", two base-36 numbers — the look's choices (V2_RADIX order) and the face sliders
## with the height. They fit the 32-character profile field. Order and sizes are fixed for v2: a list that
## grows needs a v3.
const V2_RADIX := [12, 16, 8, 8, 8, 6, 3, 4, 2, 8, 4, 3, 16, 8, 4, 4, 8, 4, 4, 8]
const B36 := "0123456789abcdefghijklmnopqrstuvwxyz"

var skin := 3
var hair_style := 0
var hair_color := 0
var facial := 0
var top := 0
var bottom := 0
var build := 1
var mask := 0
var figure := 0                     ## BodySculpt.FIGURES (SYS-W15); old codes without "-g" are figure 0
var eye_color := 0                  ## AVA-003: EYE_COLORS
var height := HEIGHT_STEPS / 2      ## AVA-006: 0 … HEIGHT_STEPS-1, middle = 1.78 m
var top_style := 0                  ## AVA-007: TOP_STYLES
var undertone := 0                  ## AVA-004: UNDERTONES
var skin_detail := 0                ## AVA-004: bits of SKIN_DETAILS
var bottom_style := 0               ## AVA-007 slots: BOTTOM_STYLES, SHOE_STYLES, OUTERS (+ OUTER_COLORS),
var shoe_style := 0                 ## HEADWEAR, GLASSES, ACCESSORIES
var outer := 0
var outer_color := 0
var headwear := 0
var glasses := 0
var accessory := 0
var face := default_face()          ## AVA-003: one level (0 … FACE_STEPS-1) per FACE_SLIDERS


static func default_face() -> PackedInt32Array:
	var f := PackedInt32Array()
	for name in FACE_SLIDERS:
		f.append(0 if name == "asymmetry" else FACE_STEPS / 2)
	return f


## A slider as a number for the sculpt: −1 … 1 around the default (asymmetry 0 … 1).
func face_value(name: String) -> float:
	var i := FACE_SLIDERS.find(name)
	if i < 0:
		return 0.0
	if name == "asymmetry":
		return float(face[i]) / (FACE_STEPS - 1)
	return float(face[i] - FACE_STEPS / 2) / float(FACE_STEPS / 2)


func face_is_default() -> bool:
	return eye_color == 0 and face == default_face() and height == HEIGHT_STEPS / 2


## AVA-006: how much the person is scaled (looks only: hitboxes and the camera never change).
func height_scale() -> float:
	return 1.0 + (height - HEIGHT_STEPS / 2) * HEIGHT_STEP


## AVA-004: a tone with a warm (golden) or cool (pink-olive) undertone; neutral is the tone itself.
static func skin_with_undertone(c: Color, under: String) -> Color:
	match under:
		"warm": return c.lerp(Color(c.r * 1.04, c.g * 0.985, c.b * 0.9), 0.6)
		"cool": return c.lerp(Color(c.r * 0.97, c.g * 0.985, c.b * 1.05), 0.6)
	return c


func has_detail(id: String) -> bool:
	return skin_detail & (1 << SKIN_DETAILS.find(id)) != 0


func set_detail(id: String, on: bool) -> void:
	var bit := 1 << SKIN_DETAILS.find(id)
	skin_detail = (skin_detail | bit) if on else (skin_detail & ~bit)


func set_height(level: int) -> void:
	height = clampi(level, 0, HEIGHT_STEPS - 1)


func set_face(name: String, level: int) -> void:
	var i := FACE_SLIDERS.find(name)
	if i >= 0:
		face[i] = clampi(level, 0, FACE_STEPS - 1)


static func from_code(code: String) -> AvatarRecipe:
	var r := AvatarRecipe.new()
	var parts := code.split("-")
	if parts.size() == 3 and parts[0] == "v2":
		return _from_v2(parts[1], parts[2])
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
			"o": r.top_style = _pick(n, TOP_STYLES.size(), r.top_style)
			"u": r.undertone = _pick(n, UNDERTONES.size(), r.undertone)
			"k": r.skin_detail = _pick(n, 1 << SKIN_DETAILS.size(), r.skin_detail)
			"q": r.bottom_style = _pick(n, BOTTOM_STYLES.size(), r.bottom_style)
			"z": r.shoe_style = _pick(n, SHOE_STYLES.size(), r.shoe_style)
			"j": r.outer = _pick(n, OUTERS.size(), r.outer)
			"x": r.outer_color = _pick(n, OUTER_COLORS.size(), r.outer_color)
			"w": r.headwear = _pick(n, HEADWEAR.size(), r.headwear)
			"y": r.glasses = _pick(n, GLASSES.size(), r.glasses)
			"a": r.accessory = _pick(n, ACCESSORIES.size(), r.accessory)
	return r


static func _pick(n: int, size: int, fallback: int) -> int:
	return n if n >= 0 and n < size else fallback


## The look's values in V2_RADIX order.
func _v2_values() -> Array:
	return [skin, hair_style, hair_color, facial, top, bottom, build, mask, figure, eye_color, top_style, undertone,
		skin_detail, bottom_style, shoe_style, outer, outer_color, headwear, glasses, accessory]


static func _b36_decode(text: String) -> int:
	if text.length() == 0 or text.length() > 12:   # 36^12 still fits a 64-bit number
		return -1
	var n := 0
	for ch in text:
		var d := B36.find(ch)
		if d < 0:
			return -1
		n = n * 36 + d
	return n


static func _b36(n: int) -> String:
	var out := ""
	while n > 0:
		out = B36[n % 36] + out
		n /= 36
	return out if out != "" else "0"


static func _from_v2(look_text: String, shape_text: String) -> AvatarRecipe:
	var r := AvatarRecipe.new()
	var look := _b36_decode(look_text)
	var shape := _b36_decode(shape_text)
	if look < 0 or shape < 0:
		return r
	var vals := []
	for i in range(V2_RADIX.size() - 1, -1, -1):
		vals.push_front(look % V2_RADIX[i])
		look /= V2_RADIX[i]
	for i in range(FACE_SLIDERS.size() - 1, -1, -1):
		r.face[i] = shape % FACE_STEPS
		shape /= FACE_STEPS
	var h := shape % HEIGHT_STEPS
	shape /= HEIGHT_STEPS
	if look != 0 or shape != 0:
		return AvatarRecipe.new()   # too big: not a code we made
	r.skin = vals[0]
	r.hair_style = vals[1]
	r.hair_color = vals[2]
	r.facial = vals[3]
	r.top = vals[4]
	r.bottom = vals[5]
	r.build = vals[6]
	r.mask = vals[7]
	r.figure = vals[8]
	r.eye_color = vals[9]
	r.top_style = vals[10]
	r.undertone = vals[11]
	r.skin_detail = vals[12]
	r.bottom_style = _pick(vals[13], BOTTOM_STYLES.size(), 0)
	r.shoe_style = _pick(vals[14], SHOE_STYLES.size(), 0)
	r.outer = _pick(vals[15], OUTERS.size(), 0)
	r.outer_color = _pick(vals[16], OUTER_COLORS.size(), 0)
	r.headwear = _pick(vals[17], HEADWEAR.size(), 0)
	r.glasses = _pick(vals[18], GLASSES.size(), 0)
	r.accessory = _pick(vals[19], ACCESSORIES.size(), 0)
	r.height = h
	return r


func _to_v2() -> String:
	var look := 0
	var vals := _v2_values()
	for i in V2_RADIX.size():
		look = look * V2_RADIX[i] + clampi(vals[i], 0, V2_RADIX[i] - 1)
	var shape := height
	for v in face:
		shape = shape * FACE_STEPS + v
	return "v2-%s-%s" % [_b36(look), _b36(shape)]


func to_code() -> String:
	if not face_is_default():
		return _to_v2()   # AVA-003: a shaped face needs the compact form; plain looks keep their v1 code
	var code := "%s-s%d-h%d-c%d-f%d-t%d-p%d-b%d" % [VERSION, skin, hair_style, hair_color, facial, top, bottom, build]
	if mask != 0:
		code += "-m%d" % mask   # old codes stay the same
	if figure != 0:
		code += "-g%d" % figure
	if top_style != 0:
		code += "-o%d" % top_style
	if undertone != 0:
		code += "-u%d" % undertone
	if skin_detail != 0:
		code += "-k%d" % skin_detail
	for slot in [["q", bottom_style], ["z", shoe_style], ["j", outer], ["x", outer_color], ["w", headwear],
			["y", glasses], ["a", accessory]]:
		if slot[1] != 0:
			code += "-%s%d" % slot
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
	# Varied but moderate faces, also without extra draws.
	r.eye_color = [0, 1, 0, 2, 1, 0, 3, 7][(r.skin + r.hair_color) % 8]
	for i in FACE_SLIDERS.size() - 1:
		r.face[i] = 2 + (r.skin * 7 + r.top * 3 + r.hair_color * 5 + r.bottom + i * 11) % 5
	# AVA-007: a varied wardrobe, again derived (no extra draws); hats, glasses and jackets on some people only.
	r.top_style = (r.skin * 3 + r.top) % TOP_STYLES.size()
	r.bottom_style = [0, 0, 1, 2, 3, 1][(r.top + r.bottom * 5) % 6]
	r.shoe_style = (r.hair_style + r.bottom) % SHOE_STYLES.size()
	r.outer = [0, 0, 1, 2][(r.skin + r.build * 3 + r.top) % 4]
	r.outer_color = (r.bottom + r.hair_color * 3) % OUTER_COLORS.size()
	r.headwear = [0, 0, 0, 1, 2][(r.top * 7 + r.skin) % 5]
	r.glasses = [0, 0, 0, 1, 2, 3][(r.hair_style * 5 + r.bottom) % 6]
	r.accessory = (r.skin + r.hair_style * 3) % ACCESSORIES.size()
	return r


## 12 ready-made looks (AVA-002): different skin tones, hair and builds.
# ---------------------------------------------------------------- saved outfits (AVA-008)

## The clothes in a look, in a fixed order (an outfit never holds body, face, skin or hair).
const OUTFIT_FIELDS := ["top", "top_style", "bottom", "bottom_style", "shoe_style", "outer", "outer_color", "headwear",
	"glasses", "accessory"]
const OUTFIT_PREFIX := "o1-"


## How many choices each outfit field has (a value past the end is no longer offered).
static func outfit_choices(field: String) -> int:
	match field:
		"top": return TOP_COLORS.size()
		"top_style": return TOP_STYLES.size()
		"bottom": return BOTTOM_COLORS.size()
		"bottom_style": return BOTTOM_STYLES.size()
		"shoe_style": return SHOE_STYLES.size()
		"outer": return OUTERS.size()
		"outer_color": return OUTER_COLORS.size()
		"headwear": return HEADWEAR.size()
		"glasses": return GLASSES.size()
		"accessory": return ACCESSORIES.size()
	return 1


## "o1-" and one base-36 letter per clothing choice, e.g. "o1-3010020100".
func outfit_code() -> String:
	var out := OUTFIT_PREFIX
	for f: String in OUTFIT_FIELDS:
		out += B36[clampi(int(get(f)), 0, 35)]
	return out


static func is_outfit_code(code: String) -> bool:
	if not code.begins_with(OUTFIT_PREFIX) or code.length() != OUTFIT_PREFIX.length() + OUTFIT_FIELDS.size():
		return false
	for ch in code.substr(OUTFIT_PREFIX.length()):
		if B36.find(ch) < 0:
			return false
	return true


## Puts the outfit's clothes on this look; body, face, skin and hair stay. A choice that is no longer offered
## (e.g. an item that left the wardrobe) shows the starter item instead. Returns false for a broken code.
func wear_outfit(code: String) -> bool:
	if not is_outfit_code(code):
		return false
	var letters := code.substr(OUTFIT_PREFIX.length())
	for i in OUTFIT_FIELDS.size():
		var f: String = OUTFIT_FIELDS[i]
		var v := B36.find(letters[i])
		set(f, v if v < outfit_choices(f) else 0)
	return true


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
	h.skin = skin_with_undertone(SKIN[skin], UNDERTONES[undertone])
	h.skin_detail = skin_detail
	h.hair = HAIR_COLORS[hair_color]
	h.jacket = TOP_COLORS[top]
	h.trousers = BOTTOM_COLORS[bottom]
	h.hair_style = HAIR_STYLES[hair_style]
	h.facial_hair = FACIAL[facial]
	h.build = BUILDS[build]
	h.figure = BodySculpt.FIGURES[figure]
	h.eye_color = EYE_COLORS[eye_color]
	h.height_scale = height_scale()
	h.top_style = TOP_STYLES[top_style]
	h.bottom_style = BOTTOM_STYLES[bottom_style]
	h.shoe_style = SHOE_STYLES[shoe_style]
	h.outer = OUTERS[outer]
	h.outer_color = OUTER_COLORS[outer_color]
	h.headwear = "" if headwear == 0 else HEADWEAR[headwear]
	h.glasses = "" if glasses == 0 else GLASSES[glasses]
	h.accessory = "" if accessory == 0 else ACCESSORIES[accessory]
	var f := {}
	for name in FACE_SLIDERS:
		f[name] = face_value(name)
	h.face = f
	h.mask_style = ""
