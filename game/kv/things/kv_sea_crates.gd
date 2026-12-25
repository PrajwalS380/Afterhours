class_name KvSeaCrates
extends RefCounted
## What the sea brings in one night (K-35): three crates. One lies in the lane when the night begins, left there by the last
## high water. The other two come up the lane with the water and strike the ground where the water ends.
## Everything here follows from the level, the seed and the time: server and phones say the same.

## [metres uphill, turn]: against the house walls on the north side, where no door, step or alley is.
const FIRST := [[23.4, 0.06], [24.0, -0.05], [24.7, 0.08]]
const LOWER := [[10.6, -0.07], [11.3, 0.09], [12.0, 0.05]]
const UPPER := [[14.9, 0.07], [15.2, -0.06]]
## The same in a flood night (KvNightKind), when the sea stands higher
const HIGH := [[[36.1, 0.05], [36.4, -0.04]], [[23.5, 0.07], [24.1, -0.05]], [[26.2, -0.06], [26.6, 0.05]]]
const DRAFT := 0.13                          ## m of it are under water
const FLOATS_S := 26.0                       ## s from the harbour to where it stays
const FROM := Vector2(-19.0, 0.4)
const LAG_S := 5.0                           ## s: the picture's sea follows its weather a little late
const APART_S := 25.0


## [{size, where, at_s, coat, arm}], in the order they come.
static func plan(level: int, seed_: int, long: float, lane: KvLanePlan) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 17 + 3
	var small_first := rng.randf() < 0.5
	var out := []
	for k in 3:
		var spots: Array = (HIGH if KvNightKind.has(level, "flood") else [FIRST, LOWER, UPPER])[k]
		var spot: Array = spots[rng.randi() % spots.size()]
		var size: int = KvCrateShapes.LARGE if k == 0 else KvCrateShapes.SMALL if (k == 1) == small_first else KvCrateShapes.MIDDLE
		var s := KvCrateShapes.SIZES[size]
		var ground := lane.street(spot[0])
		var where := Transform3D(Basis(Vector3.UP, spot[1]) * Basis(Vector3.BACK, atan(float(lane.data.slope))), Vector3(spot[0], ground + 0.004, -KvLanePlan.HALF + s.z / 2 + 0.12))
		var at_s := 0.0
		if k > 0:
			at_s = when(ground + DRAFT, level, long) + LAG_S
			if k == 2:
				at_s = maxf(at_s, out[1].at_s + APART_S)
			at_s = minf(at_s, long * KvSurvive.BELL - 8.0)      # before everybody runs to the last shelter
		out.append({"size": size, "where": where, "at_s": at_s,
			"coat": ["", "oilskin", "wool"][size], "arm": ["knife", "bat", "bat"][size]})
	return out


## The sea of a night before the bell: as KvFlood lets it rise to what the level's sky says.
static func sea(t: float, level: int, long: float) -> float:
	var stands := 0.0
	var from := 0.0
	for part: Array in [["search", KvSurvive.FIRST], ["first", KvSurvive.SECOND], ["second", KvSurvive.STILL]]:
		var to: float = minf(t, long * part[1])
		stands = move_toward(stands, KvNightKind.sky(level, part[0], KvSurviveNight.SKY)[5], maxf(to - from, 0.0) * KvFlood.RISE)
		from = long * part[1]
	return stands


static func when(height: float, level: int, long: float) -> float:
	var t := 0.0
	while sea(t, level, long) < height and t < long * KvSurvive.BELL:
		t += 0.5
	return t


## Where a crate is on its way in. `left` s before it lands. The water carries it up the middle and turns it as it goes.
static func afloat(c: Dictionary, left: float, level: float, wave: float, lane: KvLanePlan) -> Transform3D:
	var to: Vector3 = c.where.origin
	var k := 1.0 - clampf(left / FLOATS_S, 0.0, 1.0)
	var on := 1.0 - pow(1.0 - k, 1.35)                       # slower and slower
	var p := Vector2(FROM.x, FROM.y).lerp(Vector2(to.x, 0.25), on)
	p.y = lerpf(p.y, to.z, smoothstep(0.62, 1.0, k))
	var floor_ := KvFlood.ground(lane, p.x, p.y)
	var swims := smoothstep(0.0, 0.2, 1.0 - k)              # what is left of the rocking
	var y := maxf(level - DRAFT + wave, floor_)
	y = lerpf(to.y, y, minf(swims * 3.0, 1.0)) if k > 0.93 else y
	var rock := Basis(Vector3.RIGHT, (0.10 * sin(left * 1.9) + wave) * swims) * Basis(Vector3.BACK, 0.12 * sin(left * 1.43 + 1.0) * swims)
	var turn := Basis(Vector3.UP, 2.6 * smoothstep(0.0, 1.0, left / FLOATS_S))
	return Transform3D(turn * c.where.basis * rock, Vector3(p.x, y, p.y))
