class_name TerritoryConfig
extends RefCounted
## TERRITORY ZERO (FUT-007, D-1205): 6v6 capture-and-hold in Pier Zero, a container yard on the docks.
## Three points (A west, B middle, C east). Holding a point scores; the first team to WIN_SCORE (or the higher score
## when the clock ends) wins. Out players come back together in waves, at protected spawns.

const TEAM_SIZE := 6
const TEAM_NAMES := ["Harbour Six", "Signal Six"]
const TEAM_COLORS := [Color("3de0ff"), Color("ff8a3d")]
const NEUTRAL := Color("d8d8d8")

const WIN_SCORE := 300
const MATCH_S := 420.0              ## 7 minutes
const SCORE_PER_S := 1.0            ## per point held
const CAPTURE_S := 8.0              ## one player, neutral → yours (an enemy point takes twice as long: down, then up)
const CAPTURE_BOOST := 0.5          ## each extra teammate on the point adds this much speed...
const CAPTURE_MAX := 2.0            ## ...up to this many times faster
const POINT_R := 6.0

const WAVE_S := 10.0                ## everyone who is out comes back on the next wave...
const MIN_OUT_S := 4.0              ## ...once they've been out at least this long
const SPAWN_SHIELD_S := 4.0         ## protected after spawning (firing ends it)
const SPAWN_ZONE_DPS := 25.0        ## an enemy in your spawn takes this much damage a second
const HALF_X := 60.0
const HALF_Z := 56.0

const POINTS := {
	"A": Vector3(-38.0, 0.0, 2.0),
	"B": Vector3(0.0, 0.0, 0.0),
	"C": Vector3(38.0, 0.0, -2.0),
}
const POINT_NAMES := {"A": "A · Dry Dock", "B": "B · Crane Shed", "C": "C · Cold Store"}


## Team 0 spawns at the south edge (+z), team 1 at the north edge (−z).
static func spawn_center(team: int) -> Vector3:
	return Vector3(0.0, 0.1, 48.0 if team == 0 else -48.0)


static func spawn_spot(team: int, k: int) -> Vector3:
	return spawn_center(team) + Vector3((k % 6 - 2.5) * 2.4, 0.0, (int(k / 6.0) % 2) * (1.0 if team == 0 else -1.0) * 2.0)


## The protected area round a team's spawn.
static func spawn_zone(team: int) -> AABB:
	var c := spawn_center(team)
	return AABB(Vector3(-14.0, -2.0, c.z - 6.0), Vector3(28.0, 8.0, 12.0))


static func on_point(id: String, p: Vector3) -> bool:
	var c: Vector3 = POINTS[id]
	return Vector2(p.x - c.x, p.z - c.z).length() <= POINT_R and absf(p.y - c.y) < 4.0
