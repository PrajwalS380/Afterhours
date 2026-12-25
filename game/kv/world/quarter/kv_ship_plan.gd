class_name KvShipPlan
extends RefCounted
## The stranded ship as numbers (K-39): the shape of its hull, how it leans, and where it is at which second of the night it
## comes. Server and phones reckon with the same numbers, so nobody has to send anything.
## Its own metres: 0 is the foot of its quay side at the bow, x runs to the sea below 0, y up from the quay, z to the stern.

const LEAN := 0.15708                    ## rad: 9°, onto the quay
const LONG := 92.0
const HALF := 6.7                        ## m, half its width
const DECK := 4.81                       ## m over the quay along its own upright side
const KEEL := -4.0
const FORE := 11.0                       ## m from the bow: the raised deck at the front
const FORE_HIGH := 2.3
const HOUSE := 81.0                      ## m from the bow: here the house with the bridge begins
const BULWARK := 1.05
const OVER_IT := 6.4                     ## m above low tide: higher than this one stands on its deck, not in its hold
const LADDER := 172.5                    ## z of the ladder on the quay
const WAY_DOWN := Vector2(-28.0, 178.6)  ## (x, z) of the ladder into the hold

const COMES := 7                         ## the level on which it comes
const HORN_S := 6.0                      ## s of the night
const STRIKES_S := 30.0
const LIES_S := 47.0
const SPEED := 3.4                       ## m/s
const YAW := 0.4189                      ## rad: 24°
const STRUCK := Vector2(7.0, -5.0)       ## (x, z) from where it will lie, when it strikes
const BITE := Rect2(-18.6, 116.5, 4.6, 18.0)      ## (x, z) of the quay that breaks


## "none": it isn't there yet. "comes": it comes in this night. "lies": since then.
static func tonight(level: int) -> String:
	return "none" if level == COMES - 1 else "comes" if level == COMES else "lies"


## Half its width, `z` m from the bow, `v` m over the quay.
static func half(z: float, v: float) -> float:
	var k := clampf((v - KEEL) / (DECK - KEEL), 0.0, 1.0)
	var t := clampf(z / (10.0 + 6.0 * (1.0 - k)), 0.0, 1.0)
	var bow := HALF * pow(sin(t * PI * 0.5), 1.3 - 0.6 * k)
	var e := clampf((LONG - z) / 7.0, 0.0, 1.0)
	return maxf(0.12, minf(bow, HALF * sqrt(1.0 - (1.0 - e) * (1.0 - e))))


## A point of its side: +1 is the side to the quay. `off`: so far outside of the steel.
static func side(z: float, v: float, s: float, off := 0.0) -> Vector3:
	var rake := maxf(0.0, DECK - v) * 0.28 * (1.0 - clampf(z / 14.0, 0.0, 1.0)) - maxf(0.0, DECK - v) * 0.22 * clampf((z - 84.0) / 8.0, 0.0, 1.0)
	return Vector3(-HALF + s * (half(z, v) + off), v, z + rake)


## Where it lies in the end.
static func lies(plan: KvLanePlan) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, -LEAN), foot(plan))


static func foot(plan: KvLanePlan) -> Vector3:
	var s: Dictionary = KvQuarterPlan.data().ship
	return Vector3(s.x1, plan.data.foot, s.z0)


## Height of the main deck over a point of the ground.
static func deck(plan: KvLanePlan, x: float) -> float:
	return float(plan.data.foot) + DECK * cos(LEAN) - (x - deck_edge(plan)) * tan(LEAN)


## x of the deck's edge over the quay.
static func deck_edge(plan: KvLanePlan) -> float:
	return foot(plan).x + DECK * sin(LEAN)


## x on the quay's map of a point `u` m from its middle line (+ to the quay), on deck.
static func deck_x(plan: KvLanePlan, u: float) -> float:
	return deck_edge(plan) + (u - HALF) * cos(LEAN)


## Where it is `t` seconds into the night on which it comes.
static func pose(plan: KvLanePlan, t: float) -> Transform3D:
	var end := lies(plan)
	if t >= LIES_S:
		return end
	if t <= STRIKES_S:
		var left := STRIKES_S - t
		var way := Vector3(sin(YAW), 0, -cos(YAW)) * (SPEED * left + 0.012 * left * left)
		var rolls := 0.022 * sin(t * 0.62) * minf(1.0, left * 0.5)
		var turn := Basis(Vector3.UP, -YAW) * Basis(Vector3.BACK, rolls) * Basis(Vector3.RIGHT, 0.006 * sin(t * 0.8) * minf(1.0, left * 0.5))
		return Transform3D(turn, foot(plan) + Vector3(STRUCK.x, 0, STRUCK.y) - way)
	var s := (t - STRIKES_S) / (LIES_S - STRIKES_S)
	var k := 1.0 - pow(1.0 - s, 2.2)
	var yaw := -YAW * (1.0 - smoothstep(0.0, 1.0, k))
	var heels := LEAN * smoothstep(0.25, 1.0, s) + 0.035 * sin(s * 17.0) * exp(-s * 5.0) * s * 6.0
	var climbs := 0.020 * exp(-s * 4.0) * sin(minf(s * 6.0, 1.0) * PI * 0.5)            # its bow rides up on the stones
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -heels) * Basis(Vector3.RIGHT, climbs), foot(plan) + Vector3(STRUCK.x, 0, STRUCK.y) * (1.0 - k) + Vector3(0, climbs * 18.0, 0))


## How hard it grinds along the quay now, 0 to 1.
static func grinds(t: float) -> float:
	return 0.0 if t < STRIKES_S or t > LIES_S else pow(1.0 - (t - STRIKES_S) / (LIES_S - STRIKES_S), 0.7)
