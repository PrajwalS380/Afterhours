class_name KvCoverPlan
extends RefCounted
## Something to kneel behind, everywhere (O-4): nowhere under the open sky more than 8 m to it. What stands there belongs to
## this town: boats on trestles, wet nets on frames, tea carts, stone troughs, stacked fish crates.
## Where they stand comes from tools/kv/cover.py, which measures the whole map. Shared by phones and server.

const FILE := "res://game/kv/world/shore/cover.json"
## How long, wide and high a body meets them, and how far that is over the ground (m)
const SIZES := {"boat": [Vector3(4.3, 1.30, 1.36), 0.26], "nets": [Vector3(3.2, 1.62, 0.70), 0.1], "cart": [Vector3(1.8, 1.15, 0.90), 0.0], "trough": [Vector3(2.2, 0.95, 0.85), 0.0], "crates": [Vector3(1.9, 1.35, 1.25), 0.0]}
const NAMES := {"boat": "beached boat", "nets": "net frame", "cart": "tea cart", "trough": "stone trough", "crates": "fish crates"}

static var _all := {}


## [{kind, at: where it stands, turn: radians}]
static func places(quarter: bool) -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var all := (_all["quarter" if quarter else "lane"] as Array).map(func(p: Array) -> Dictionary:
		return {"kind": p[0], "at": Vector3(p[1], p[2], p[3]), "turn": PI / 2.0 * float(p[4])})
	return all.filter(_on_the_land) if quarter and KvGroundPlan.wanted else all


## On the big island there's a hill where the port's beach was: up onto it, and away with what would stand in a tree or a slope.
static func _on_the_land(p: Dictionary) -> bool:
	if not KvGroundPlan.beyond(p.at.x, p.at.z):
		return true
	var g := KvGroundPlan.the()
	var s: Vector3 = SIZES[p.kind][0]
	var half := (Vector2(s.z, s.x) if p.turn > 0.1 else Vector2(s.x, s.z)) / 2.0
	var low := INF
	var high := -INF
	for u: float in [-1.0, 0.0, 1.0]:
		for v: float in [-1.0, 0.0, 1.0]:
			var x: float = p.at.x + half.x * u
			var z: float = p.at.z + half.y * v
			if not g.is_free(x, z) or not KvTowns.of(x, z).is_empty():
				return false
			low = minf(low, g.level(x, z))
			high = maxf(high, g.level(x, z))
	p.at.y = (low + high) / 2.0
	return high - low < 0.36


static func add(plan: KvLanePlan) -> void:
	plan._group = "cover"
	for p: Dictionary in places(plan.quarter):
		var s: Vector3 = SIZES[p.kind][0]
		var half := (Vector2(s.z, s.x) if p.turn > 0.1 else Vector2(s.x, s.z)) / 2.0
		var low: float = SIZES[p.kind][1]
		plan.block(NAMES[p.kind], p.at.x - half.x, p.at.x + half.x, p.at.y + (low if low > 0.0 else -0.2), p.at.y + s.y, p.at.z - half.y, p.at.z + half.y)
