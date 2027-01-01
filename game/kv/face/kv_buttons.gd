class_name KvButtons
extends RefCounted
## Where every sign is, how big, how much it shines through and whether it's there at all, as the player likes it (D-1837,
## D-1876). Four layouts, each with its own start. Only what was changed is kept, so a new sign in a later version simply
## turns up at its own place.

const SMALL := 0.5
const BIG := 2.0
const FAINT := 0.15
const SETS := 4
const MOST_BACK := 10
## id → where (of the safe screen), radius (× screen height), sign
const OF := {
	"big": [Vector2(0.875, 0.70), 0.105, "fire"], "hand": [Vector2(0.735, 0.60), 0.105, "take"], "aim": [Vector2(0.945, 0.42), 0.072, "aim"],
	"toss": [Vector2(0.868, 0.500), 0.050, "boom_"], "load": [Vector2(0.765, 0.90), 0.062, "reload"], "eye": [Vector2(0.945, 0.235), 0.062, "search"], "low": [Vector2(0.955, 0.90), 0.062, "low"],
	"jump": [Vector2(0.862, 0.905), 0.062, "hop"], "lie": [Vector2(0.968, 0.755), 0.046, "flat"], "view": [Vector2(0.868, 0.215), 0.050, "view"],
	"wheel": [Vector2(0.965, 0.075), 0.046, "wheel"], "fire2": [Vector2(0.105, 0.372), 0.088, "fire"], "run": [Vector2(0.055, 0.50), 0.050, "run"],
	"lean": [Vector2(0.205, 0.530), 0.050, "lean"],
	"stick": [Vector2(0.150, 0.745), 0.110, "stick_"],
	"map": [Vector2(0.084, 0.140), 0.126, "map_"],
	"feed": [Vector2(0.235, 0.105), 0.075, "feed_"], "fell": [Vector2(0.5, 0.765), 0.085, "fell_"],
	"bag": [Vector2(0.355, 0.935), 0.048, "bag"], "guns": [Vector2(0.530, 0.935), 0.048, "arm_kestrel"], "care": [Vector2(0.285, 0.935), 0.044, "bandage"],
	"mic": [Vector2(0.800, 0.075), 0.040, "mic"], "ear": [Vector2(0.882, 0.075), 0.040, "ear"]}
const ALWAYS := ["wheel"]                ## can't be hidden
## What the other layouts begin with: three fingers, four fingers, the fourth is a second one of the first
const BEGINS := [{},
	{"map": [Vector2(0.300, 0.140), 1.0], "feed": [Vector2(0.445, 0.105), 1.0], "fire2": [Vector2(0.115, 0.20), 1.25], "aim": [Vector2(0.855, 0.33), 1.0], "view": [Vector2(0.79, 0.12), 1.0], "mic": [Vector2(0.700, 0.360), 1.0], "ear": [Vector2(0.700, 0.255), 1.0]},
	{"map": [Vector2(0.385, 0.140), 1.0], "feed": [Vector2(0.530, 0.105), 1.0], "fire2": [Vector2(0.115, 0.17), 1.35], "aim": [Vector2(0.86, 0.17), 1.25], "view": [Vector2(0.75, 0.08), 1.0], "mic": [Vector2(0.955, 0.240), 1.0], "ear": [Vector2(0.870, 0.330), 1.0], "eye": [Vector2(0.95, 0.40), 1.0], "low": [Vector2(0.235, 0.12), 1.2], "lie": [Vector2(0.955, 0.90), 1.1]},
	{}]

var set_ := 0
var at := {}                             ## id → Vector2, only the changed ones
var size := {}                           ## id → ×
var shine := {}                          ## id → 0.15 … 1
var off := {}                            ## id → true: not there
var _back: Array[Dictionary] = []


static func saved() -> KvButtons:
	var p := KvButtons.new()
	p.set_ = clampi(int(Settings.get_value("hud", "kv_set")), 0, SETS - 1)
	p._load()
	return p


static func _key(i: int) -> String:
	return "kv_places" if i == 0 else "kv_places_%d" % i


func _load() -> void:
	fresh()
	var v: Variant = Settings.get_value("hud", _key(set_))
	if v is Dictionary:
		for id: Variant in v:
			var e: Variant = v[id]
			if id is String and OF.has(id) and e is Array and e.size() in [3, 5] and e.all(func(x: Variant) -> bool: return (x is float or x is int) and is_finite(x)):
				at[id] = Vector2(clampf(e[0], 0.0, 1.0), clampf(e[1], 0.0, 1.0))
				size[id] = clampf(e[2], SMALL, BIG)
				if e.size() == 5:
					shine[id] = clampf(e[3], FAINT, 1.0)
					hide(id, e[4] > 0.5)


func save() -> void:
	var v := {}
	for id: String in OF:
		if at.has(id) or size.has(id) or shine.has(id) or off.has(id):
			var p := where(id)
			v[id] = [p.x, p.y, big(id), clear(id), 1.0 if off.has(id) else 0.0]
	Settings.set_value("hud", _key(set_), v)
	Settings.set_value("hud", "kv_set", set_)


func use(i: int) -> void:
	save()
	set_ = posmod(i, SETS)
	_load()
	_back = []


func where(id: String) -> Vector2:
	return at.get(id, BEGINS[set_][id][0] if BEGINS[set_].has(id) else OF[id][0])


func big(id: String) -> float:
	return size.get(id, BEGINS[set_][id][1] if BEGINS[set_].has(id) else 1.0)


## 1 as drawn, less: you see through it.
func clear(id: String) -> float:
	return shine.get(id, 1.0)


func there(id: String) -> bool:
	return not off.has(id)


func hide(id: String, on: bool) -> void:
	if on and id not in ALWAYS:
		off[id] = true
	else:
		off.erase(id)


func radius(id: String) -> float:
	return OF[id][1] * big(id)


## Back to how it came.
func fresh() -> void:
	at = {}
	size = {}
	shine = {}
	off = {}


## Before something changes.
func note() -> void:
	_back.append({"at": at.duplicate(), "size": size.duplicate(), "shine": shine.duplicate(), "off": off.duplicate()})
	if _back.size() > MOST_BACK:
		_back.pop_front()


func undo() -> bool:
	if _back.is_empty():
		return false
	var b: Dictionary = _back.pop_back()
	at = b.at
	size = b.size
	shine = b.shine
	off = b.off
	return true


## Which sign would lie on this one? `wide` = width : height of the safe screen. "" = none.
## The two cards are long, all others round: how far they reach to each side, in their own height. Shorter on a tablet.
static func reach(wide: float) -> float:
	return 4.45 * clampf(wide / 2.0, 0.60, 1.0)


func under(id: String, wide: float) -> String:
	if off.has(id):
		return ""
	for o: String in OF:
		if o != id and not off.has(o):
			var d := (where(o) - where(id)) * Vector2(wide, 1.0)
			if "guns" in [o, id]:
				d.x = maxf(absf(d.x) - (reach(wide) - 1.0) * radius("guns"), 0.0)
			if d.length() < (radius(o) + radius(id)) * 0.97:
				return o
	return ""


static func word(id: String) -> String:
	match id:
		"big", "fire2": return KvSigns.tr_s("Fire")
		"hand": return KvSigns.tr_s("Interact")
		"aim": return KvSigns.tr_s("Scope")
		"load": return KvSigns.tr_s("Reload")
		"toss": return KvSigns.tr_s("Throw")
		"care": return KvSigns.tr_s("Heal")
		"eye": return KvSigns.tr_s("Free look")
		"low": return KvSigns.tr_s("Crouch")
		"jump": return KvSigns.tr_s("Jump")
		"lie": return KvSigns.tr_s("Prone")
		"view": return KvSigns.tr_s("TPP / FPP")
		"mic": return KvSigns.tr_s("Mic")
		"ear": return KvSigns.tr_s("Speaker")
		"wheel": return KvSigns.tr_s("Settings")
		"run": return KvSigns.tr_s("Sprint")
		"stick": return KvSigns.tr_s("Joystick")
		"map": return KvSigns.tr_s("Map")
		"feed": return KvSigns.tr_s("Kill feed")
		"fell": return KvSigns.tr_s("Kill message")
		"bag": return KvSigns.tr_s("Bag")
		"guns": return KvSigns.tr_s("Weapons")
	return ""
