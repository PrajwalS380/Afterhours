class_name KvButtons
extends RefCounted
## Where every button is and how big, as the player likes it (D-1837). Only what was changed is kept, so a new button in a
## later version simply turns up at its own place.

const SMALL := 0.7
const BIG := 1.6
## id → where (of the safe screen), radius (× screen height), sign
const OF := {
	"big": [Vector2(0.875, 0.70), 0.105, "gun"], "hand": [Vector2(0.735, 0.60), 0.105, "take"], "aim": [Vector2(0.945, 0.42), 0.072, "aim"],
	"load": [Vector2(0.765, 0.90), 0.062, "reload"], "eye": [Vector2(0.945, 0.235), 0.062, "search"], "low": [Vector2(0.955, 0.90), 0.062, "low"],
	"jump": [Vector2(0.862, 0.905), 0.062, "hop"]}

var at := {}                             ## id → Vector2, only the changed ones
var size := {}                           ## id → ×


static func saved() -> KvButtons:
	var p := KvButtons.new()
	var v: Variant = Settings.get_value("hud", "kv_places")
	if v is Dictionary:
		for id: Variant in v:
			var e: Variant = v[id]
			if id is String and OF.has(id) and e is Array and e.size() == 3 and e.all(func(x: Variant) -> bool: return (x is float or x is int) and is_finite(x)):
				p.at[id] = Vector2(clampf(e[0], 0.0, 1.0), clampf(e[1], 0.0, 1.0))
				p.size[id] = clampf(e[2], SMALL, BIG)
	return p


func save() -> void:
	var v := {}
	for id: String in OF:
		if at.has(id) or size.has(id):
			var p := where(id)
			v[id] = [p.x, p.y, big(id)]
	Settings.set_value("hud", "kv_places", v)


func where(id: String) -> Vector2:
	return at.get(id, OF[id][0])


func big(id: String) -> float:
	return size.get(id, 1.0)


func radius(id: String) -> float:
	return OF[id][1] * big(id)


## Back to how it came.
func fresh() -> void:
	at = {}
	size = {}


## Which button would lie on this one? `wide` = width : height of the safe screen. "" = none.
func under(id: String, wide: float) -> String:
	for o: String in OF:
		if o != id:
			var d := (where(o) - where(id)) * Vector2(wide, 1.0)
			if d.length() < (radius(o) + radius(id)) * 0.97:
				return o
	return ""
