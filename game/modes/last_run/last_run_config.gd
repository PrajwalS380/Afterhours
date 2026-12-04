class_name LastRunConfig
extends RefCounted
## The Last Run (DR-051 AC5–AC8, D-1086): city 3:00–3:17, the night's final rush. 17 city minutes are about 4 real
## minutes in a 2-hour night (15 s per city minute). Played on the Glass Towers streets for now, like the contracts.

const PLAYER_TEAM := 0
const HOSTILE_TEAM := 5
const RUN_S := 255.0                  ## 17 city minutes at 15 s each; online the server sends the real time left
const HOLD_S := 10.0                  ## hold use beside a cache to open it (two crews at once: whoever holds 10 s first)
const USE_RANGE := 2.0
const START := Vector3(0, 0, 80)

## The World's cache spots (server ids, night.ts NIGHT_SPOTS_DEFAULT) on this map. Unknown ids get a free spot.
const SPOTS := {
	"pier4_yard": Vector3(48, 0, -70), "customs_roof": Vector3(-40, 0, -72), "net_market_lane": Vector3(-20, 0, 86),
	"clock_square": Vector3(-52, 0, -2), "ferry_ramp": Vector3(42, 0, -80), "signal_hut": Vector3(-30, 0, -50),
	"rail_bridge": Vector3(52, 0, 4), "cold_store": Vector3(14, 0, -36), "temple_steps": Vector3(-8, 0, 100),
	"tea_stall_row": Vector3(-40, 0, 66),
}

## The courier van's loop around the bank block (clear lanes), then its break for the city exit (AC7).
const VAN_LOOP := [Vector3(-32, 0, 78), Vector3(31.5, 0, 78), Vector3(31.5, 0, -56), Vector3(-32, 0, -56)]
const VAN_EXIT := Vector3(0, 0, 104)
const VAN_LAPS := 2
const VAN_LEAVES_S := 25.0            ## it pulls out 25 s into the run
const VAN_SPEED := 8.0                ## m/s on the straights …
const VAN_CORNER_SPEED := 3.5         ## … and through the corners
const VAN_HEALTH := 900.0
const VAN_ESCORTS := 2
const VAN_CASH := 1200                ## what stopping it is worth (the server pays it, LR_COURIER_PAY)

## Police patrol posts; how many patrol comes from the phase table (2 × police multiplier, AC8).
const POLICE_POSTS := [Vector3(30, 0, 40), Vector3(-30, 0, 40), Vector3(-28, 0, -60), Vector3(28, 0, -60)]
const POLICE_BASE := 2


static func police_count(police_mult: float) -> int:
	return clampi(roundi(POLICE_BASE * police_mult), 1, POLICE_POSTS.size())


## Where a server cache spot sits on this map; unknown spots get a seeded free one.
static func spot_pos(spot: String, used: Array) -> Vector3:
	if SPOTS.has(spot) and not used.has(SPOTS[spot]):
		return SPOTS[spot]
	var all: Array = SPOTS.values()
	var start := absi(hash(spot)) % all.size()
	for i in all.size():
		var p: Vector3 = all[(start + i) % all.size()]
		if not used.has(p):
			return p
	return START


## Offline practice: the night's caches made up from the seed (6–10 of the spots), the same each time for a seed.
static func practice_caches(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ids: Array = SPOTS.keys()
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	var out := []
	for i in 6 + rng.randi_range(0, 4):
		out.append({"id": "practice_%d" % i, "spot": ids[i], "pay": 900 + rng.randi_range(0, 1200)})
	return out
