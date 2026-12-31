class_name KvLandFinds
extends RefCounted
## What waits on the open land of the big island (chapter 70, W-7): coats that hang from palms, places where people wake close
## to them, and places for crates behind boulders. Worked out from the same files on phone and server, so it's never sent.
##   KvLandFinds.the().wakes         # points (x, −z), as everywhere in the survival game

const COATS_APART := 42.0                ## m
const CRATES_APART := 34.0
const DRY := 14.0                        ## m from the water
const HIGH := 30.0                       ## m: nobody wakes on the very top
const KINDS := ["cotton", "wool", "cotton", "oilskin", "cotton", "wool"]

static var _kept: KvLandFinds

var coats := []                          ## [kind, x, −z, hook height, turn] as KvClothes.HANGS, with the way it faces
var wakes: Array[Vector2] = []
var crates: Array[Transform3D] = []      ## its back to the boulder, on the ground
var _ways := KvLandWays.the()
var _land := KvGroundPlan.the()


static func the() -> KvLandFinds:
	if _kept == null:
		_kept = KvLandFinds.new()
	return _kept


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7070
	var at: Array[Vector2] = []
	var behind: Array[Vector2] = []
	for q: Array in KvGrowth.all():
		var p := Vector2(q[1], -q[3])
		if q[0] == KvGrowth.PALM and _good(p, COATS_APART, at):
			var side: Vector2 = Vector2.from_angle(q[4])                       # below its lean: there a cord hangs free
			var hangs: Vector2 = p + side * 0.31 * float(q[5])
			var wake := _wake_near(p, rng)
			if wake == Vector2.INF or not _ways.open_at(p + side * 1.3):
				continue
			at.append(p)
			coats.append([KINDS[coats.size() % KINDS.size()], hangs.x, hangs.y, 1.5, atan2(side.x, -side.y)])
			wakes.append(wake)
		elif q[0] == KvGrowth.BOULDER and q[5] > 1.1 and _good(p, CRATES_APART, behind):
			for k in 8:
				var way: Vector2 = Vector2.from_angle(float(q[4]) + k * TAU / 8.0)
				var spot: Vector2 = p + way * (float(q[5]) * 1.3 + 0.55)
				if _ways.open_at(spot) and _ways.open_at(spot + way * 1.2) and _flat(spot):
					behind.append(p)
					crates.append(Transform3D(Basis(Vector3.UP, atan2(way.x, -way.y)), Vector3(spot.x, _land.level(spot.x, -spot.y), -spot.y)))
					break
	if (wakes.size() + 1) % 5 == 0:                                  # the night counts round in fives
		wakes.pop_back()


func _good(p: Vector2, apart: float, others: Array[Vector2]) -> bool:
	if not KvLandWays.on_land(p) or _land.off_shore(p.x, -p.y) > -DRY or _land.level(p.x, -p.y) > HIGH:
		return false
	return not others.any(func(o: Vector2) -> bool: return o.distance_to(p) < apart)


func _flat(p: Vector2) -> bool:
	return absf(_land.level(p.x + 0.5, -p.y) - _land.level(p.x - 0.5, -p.y)) < 0.16 and absf(_land.level(p.x, -p.y + 0.5) - _land.level(p.x, -p.y - 0.5)) < 0.16


## Some steps from the coat, so it's found, but not in the first second.
func _wake_near(p: Vector2, rng: RandomNumberGenerator) -> Vector2:
	for i in 14:
		var w := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(7.0, 15.0)
		if KvLandWays.on_land(w) and _ways.clear(w, w + Vector2(1.3, 0)) and _flat(w) and _ways.clear(w, w.lerp(p, 0.85)) and absf(_land.level(w.x, -w.y) - _land.level(p.x, -p.y)) < 2.0:
			return w
	return Vector2.INF
