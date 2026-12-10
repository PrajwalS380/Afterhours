class_name CharacterRecord
extends RefCounted
## The character record (DR-006, version 1), the same fields the server checks in appearance.ts: face sliders,
## skin, hair, body, outfit, tattoos and piercings. Parameters only, never a photo. `apply_to` shows it on the
## stand-in person; `to_code` gives the short look code the rest of the game already uses (AvatarRecipe).
## Body values change only how the person looks: the hitbox is the same for everyone (DR-004 AC9).

const VERSION := 1
const FACE_SLIDERS := ["face_width", "jaw_width", "jaw_angle", "chin_length", "cheek_height", "cheek_width",
	"nose_width", "nose_length", "nose_bridge", "eye_size", "eye_spacing", "eye_tilt", "brow_height", "brow_thickness",
	"lip_fullness", "mouth_width", "ear_size", "forehead_height"]
const UNDERTONES := ["warm", "neutral", "cool"]
const SCARS := ["scar_cheek", "scar_brow", "scar_lip", "scar_chin", "scar_hand"]
const HAIR_STYLES := ["hair_short", "hair_long", "hair_buzz", "hair_bun", "hair_curly", "hair_side_part"]
const HAIR_COLORS := ["black", "dark_brown", "brown", "grey", "white", "henna", "blue_tint"]
const FACIAL := ["none", "stubble", "moustache", "short_beard", "full_beard"]
const OUTFITS := ["outfit_basic_tee", "outfit_basic_jacket", "outfit_basic_hoodie", "outfit_basic_kurta"]
const TATTOOS := ["tat_waves", "tat_anchor", "tat_script_night", "tat_rose", "tat_tiger", "tat_lines", "tat_compass"]
const PIERCINGS := ["pier_ear_stud", "pier_ear_ring", "pier_nose_stud", "pier_brow"]

const HAIR_RGB := {"black": Color("16110e"), "dark_brown": Color("3a2516"), "brown": Color("6a4325"),
	"grey": Color("7a7a7a"), "white": Color("d8d6d0"), "henna": Color("8a2e1c"), "blue_tint": Color("1f2a44")}
const OUTFIT_RGB := {"outfit_basic_tee": Color("4a4a50"), "outfit_basic_jacket": Color("1d2230"),
	"outfit_basic_hoodie": Color("2a1730"), "outfit_basic_kurta": Color("d9d4c7")}
const PRESET_NAMES := ["Street", "College", "Office", "Traditional", "Workwear", "Night shift", "Docks", "Market",
	"Studio", "Rider", "Elder", "Courier"]

var data := {}


func _init() -> void:
	data = defaults()


static func defaults() -> Dictionary:
	return {"version": VERSION, "face": {},
		"skin": {"tone": 0.5, "undertone": "neutral", "wrinkles": 0.0, "freckles": 0.0, "scars": []},
		"hair": {"style": "hair_short", "color": "black", "density": 0.7, "facial": "none"},
		"body": {"height": 0.5, "fat": 0.4, "muscle": 0.4, "shoulders": 0.5},
		"outfit": {"outfit": "outfit_basic_tee", "accessory": ""},
		"marks": {"tattoos": [], "piercings": []}, "source": "preset"}


static func from_dict(d: Dictionary) -> CharacterRecord:
	var r := CharacterRecord.new()
	for k in ["face", "skin", "hair", "body", "outfit", "marks"]:
		if d.get(k) is Dictionary:
			(r.data[k] as Dictionary).merge(d[k], true)
	return r


func to_dict() -> Dictionary:
	return data.duplicate(true)


## Sets one value by "layer/field" (e.g. "skin/tone", "face/jaw_width"), kept inside the server's ranges.
func set_value(path: String, v: Variant) -> void:
	var p := path.split("/")
	var layer: Dictionary = data[p[0]]
	var f := p[1]
	if p[0] == "face":
		layer[f] = clampf(float(v), -1.0, 1.0)
	elif v is float or v is int:
		layer[f] = clampf(float(v), 0.0, 1.0)
	else:
		layer[f] = v


func get_value(path: String) -> Variant:
	var p := path.split("/")
	return (data[p[0]] as Dictionary).get(p[1], 0.0 if p[0] == "face" else null)


## Tattoos and piercings are opt-in: none unless the player adds them (max 5 each).
func toggle_mark(kind: String, id: String) -> void:
	var list: Array = data.marks[kind]
	if id in list:
		list.erase(id)
	elif list.size() < 5:
		list.append(id)


# ---------------------------------------------------------------- looks

static func skin_color(tone: float, undertone: String) -> Color:
	var order := AvatarRecipe.SKIN_ORDER   # light to dark (AVA-004 appended tones sit in their place)
	var k := clampf(tone, 0.0, 1.0) * (order.size() - 1)
	var i := int(floor(k))
	var c: Color = (AvatarRecipe.SKIN[order[i]] as Color).lerp(AvatarRecipe.SKIN[order[mini(i + 1, order.size() - 1)]], k - i)
	match undertone:
		"warm": c = c.lerp(Color(c.r * 1.04, c.g * 0.98, c.b * 0.9), 0.6)
		"cool": c = c.lerp(Color(c.r * 0.97, c.g * 0.98, c.b * 1.05), 0.6)
	return c


func build() -> String:
	var b: Dictionary = data.body
	var score := float(b.shoulders) * 0.5 + float(b.muscle) * 0.3 + float(b.fat) * 0.2
	return "slim" if score < 0.38 else ("broad" if score > 0.62 else "regular")


## Shows this look on a stand-in person (before it is added to the tree: StandInHuman builds in _ready).
func apply_to(h: StandInHuman) -> void:
	h.skin = skin_color(float(data.skin.tone), str(data.skin.undertone))
	h.hair = HAIR_RGB.get(str(data.hair.color), Color("16110e"))
	h.hair_style = {"hair_short": "short", "hair_long": "long", "hair_buzz": "buzz", "hair_bun": "bun",
		"hair_curly": "curly", "hair_side_part": "side_part"}.get(str(data.hair.style), "short")
	h.facial_hair = {"none": "none", "stubble": "stubble", "moustache": "moustache", "short_beard": "beard",
		"full_beard": "full_beard"}.get(str(data.hair.facial), "none")
	h.jacket = OUTFIT_RGB.get(str(data.outfit.outfit), Color("1d2230"))
	h.build = build()
	h.face = sculpt_face()   # SYS-W15: the record's face sliders now shape the sculpted head
	h.skin_detail = skin_detail_bits()
	h.top_style = top_style()


## The record's 18 face sliders as the sculpted head's controls (AvatarRecipe.FACE_SLIDERS, −1 … 1). Where the
## record has two sliders for one control (cheek height and width), they are averaged.
const SCULPT_FROM := {"face_width": ["face_width"], "jaw": ["jaw_width", "jaw_angle"], "cheeks": ["cheek_width", "cheek_height"],
	"chin": ["chin_length"], "nose_length": ["nose_length", "nose_bridge"], "nose_width": ["nose_width"],
	"eye_size": ["eye_size"], "eye_tilt": ["eye_tilt"], "brows": ["brow_height", "brow_thickness"],
	"lips": ["lip_fullness", "mouth_width"], "ears": ["ear_size"]}


## AVA-004: the record's freckles, scars and wrinkles as the skin shader's detail toggles.
func skin_detail_bits() -> int:
	var r := AvatarRecipe.new()
	r.set_detail("freckles", float(data.skin.freckles) > 0.2)
	r.set_detail("scar", not (data.skin.scars as Array).is_empty())
	r.set_detail("age", float(data.skin.wrinkles) > 0.3)
	return r.skin_detail


## AVA-007: the record's outfit as the cut of the top.
func top_style() -> String:
	return {"outfit_basic_tee": "tee", "outfit_basic_jacket": "jacket", "outfit_basic_hoodie": "hoodie",
		"outfit_basic_kurta": "kurta"}.get(str(data.outfit.outfit), "jacket")


func sculpt_face() -> Dictionary:
	var out := {}
	for k in SCULPT_FROM:
		var sum := 0.0
		for src in SCULPT_FROM[k]:
			sum += clampf(float((data.face as Dictionary).get(src, 0.0)), -1.0, 1.0)
		out[k] = sum / (SCULPT_FROM[k] as Array).size()
	out["asymmetry"] = 0.0
	return out


## Visual height in the mirror only: 0.94–1.06 × (the game body is the same size for everyone).
func height_scale() -> float:
	return lerpf(0.94, 1.06, float(data.body.height))


## The short look code used by the rest of the game (lobby, match, profile).
func to_code() -> String:
	var r := AvatarRecipe.new()
	r.skin = AvatarRecipe.SKIN_ORDER[clampi(roundi(float(data.skin.tone) * (AvatarRecipe.SKIN_ORDER.size() - 1)), 0,
		AvatarRecipe.SKIN_ORDER.size() - 1)]
	r.hair_style = AvatarRecipe.HAIR_STYLES.find({"hair_short": "short", "hair_long": "long", "hair_buzz": "buzz",
		"hair_bun": "bun", "hair_curly": "curly", "hair_side_part": "side_part"}.get(str(data.hair.style), "short"))
	r.hair_color = {"black": 0, "dark_brown": 1, "brown": 2, "grey": 5, "white": 4, "henna": 6, "blue_tint": 7}.get(str(data.hair.color), 0)
	r.facial = AvatarRecipe.FACIAL.find({"none": "none", "stubble": "stubble", "moustache": "moustache",
		"short_beard": "beard", "full_beard": "full_beard"}.get(str(data.hair.facial), "none"))
	r.top = {"outfit_basic_tee": 6, "outfit_basic_jacket": 0, "outfit_basic_hoodie": 2, "outfit_basic_kurta": 7}.get(str(data.outfit.outfit), 0)
	r.build = AvatarRecipe.BUILDS.find(build())
	r.top_style = AvatarRecipe.TOP_STYLES.find(top_style())
	r.undertone = AvatarRecipe.UNDERTONES.find(str(data.skin.undertone)) if AvatarRecipe.UNDERTONES.has(str(data.skin.undertone)) else 0
	r.skin_detail = skin_detail_bits()
	# SYS-W15: the face and height travel in the short code too (rounded to the recipe's steps).
	var f := sculpt_face()
	for k in f:
		var level := roundi((float(f[k]) + 1.0) * 0.5 * (AvatarRecipe.FACE_STEPS - 1)) if k != "asymmetry" else 0
		r.set_face(k, level)
	r.set_height(roundi((height_scale() - 1.0) / AvatarRecipe.HEIGHT_STEP) + AvatarRecipe.HEIGHT_STEPS / 2)
	return r.to_code()


## 12 strangers to start from (DR-004 step 3): every skin tone, several builds and styles.
static func presets() -> Array[CharacterRecord]:
	var out: Array[CharacterRecord] = []
	var tones := [0.05, 0.18, 0.3, 0.42, 0.55, 0.68, 0.8, 0.95, 0.36, 0.6, 0.72, 0.24]
	var unders := ["cool", "neutral", "warm", "warm", "neutral", "warm", "neutral", "cool", "neutral", "warm", "neutral", "cool"]
	var styles := ["hair_short", "hair_long", "hair_side_part", "hair_bun", "hair_buzz", "hair_curly", "hair_short",
		"hair_long", "hair_side_part", "hair_buzz", "hair_short", "hair_curly"]
	var colors := ["black", "dark_brown", "black", "black", "black", "henna", "dark_brown", "black", "brown", "black", "grey", "blue_tint"]
	var facial := ["stubble", "none", "short_beard", "none", "moustache", "none", "full_beard", "none", "none", "stubble", "moustache", "none"]
	var outfits := ["outfit_basic_jacket", "outfit_basic_hoodie", "outfit_basic_tee", "outfit_basic_kurta", "outfit_basic_jacket",
		"outfit_basic_tee", "outfit_basic_jacket", "outfit_basic_kurta", "outfit_basic_hoodie", "outfit_basic_jacket",
		"outfit_basic_kurta", "outfit_basic_hoodie"]
	var rng := RandomNumberGenerator.new()
	for i in 12:
		rng.seed = 317 + i
		var r := CharacterRecord.new()
		r.data.skin.tone = tones[i]
		r.data.skin.undertone = unders[i]
		r.data.skin.freckles = 0.3 if i == 1 else 0.0
		r.data.skin.wrinkles = 0.55 if i == 10 else 0.05
		r.data.hair.style = styles[i]
		r.data.hair.color = colors[i]
		r.data.hair.facial = facial[i]
		r.data.outfit.outfit = outfits[i]
		r.data.body = {"height": rng.randf_range(0.2, 0.8), "fat": rng.randf_range(0.2, 0.7),
			"muscle": rng.randf_range(0.2, 0.8), "shoulders": rng.randf_range(0.25, 0.8)}
		for s in FACE_SLIDERS:
			r.data.face[s] = snappedf(rng.randf_range(-0.6, 0.6), 0.01)
		out.append(r)
	return out
