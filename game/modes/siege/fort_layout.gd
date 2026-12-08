class_name FortLayout
extends RefCounted
## The old Fort's plan (DR-021, D-1105), as data the rules and the map share: a square outer wall with a walkway, two
## gates, the courtyard among ruins, the keep with its clock tower. Distances in metres; the Fort's centre is (0, 0, 0)
## and north is −z. FortMap builds the geometry from these numbers; SiegeRules only reads the zones and spawns.

const HALF := 30.0                   ## the outer wall's half size (a 60 m square)
const WALL_H := 6.0
const WALL_T := 2.0
const WALK_Y := 5.0                  ## the battlement walkway
const GATE_W := 6.0
const GATES := {"north_gate": Vector3(0, 0, -HALF), "east_gate": Vector3(HALF, 0, 0)}
## Weak wall sections that breach charges can blow open (edge case: every wall can be breached).
const BREACHES := {"west_wall": Vector3(-HALF, 0, -12), "south_wall": Vector3(12, 0, HALF)}
const WALL_HP := 2700.0
const COURTYARD := Vector3(0, 0, -4)
const COURTYARD_R := 14.0
const TOWER := Vector3(0, 0, 20)     ## the clock tower's foot (10 x 10 m)
const TOWER_SIZE := 10.0
const TOWER_TOP_Y := 18.0
const TOWER_TOP_R := 5.5

## Spawns per phase (0 walls, 1 courtyard, 2 tower): attackers move forward, defenders fall back (AC5 rotation).
const ATTACK_SPAWNS := [
	[Vector3(0, 0, -72), Vector3(-24, 0, -70), Vector3(24, 0, -70), Vector3(72, 0, 0), Vector3(70, 0, -24), Vector3(70, 0, 24)],
	[Vector3(0, 0, -44), Vector3(-14, 0, -44), Vector3(44, 0, 0), Vector3(44, 0, 14)],
	[Vector3(-6, 0, -24), Vector3(6, 0, -24), Vector3(24, 0, -6), Vector3(24, 0, 6)],
]
const DEFEND_SPAWNS := [
	[Vector3(-10, 0, 8), Vector3(10, 0, 8), Vector3(0, 0, 11)],
	[Vector3(-8, 0, 15), Vector3(8, 0, 15)],
	[Vector3(-3, 0, 26), Vector3(3, 0, 26)],
]
## Where bought items stand (planning places them on these slots; a ladder leans on the wall from outside).
const SLOTS := {
	"barricade": [Vector3(-6, 0, -18), Vector3(6, 0, -18), Vector3(18, 0, -6), Vector3(18, 0, 6), Vector3(-12, 0, 0),
		Vector3(12, 0, 0), Vector3(-4, 0, 10), Vector3(4, 0, 10), Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(0, 0, 4),
		Vector3(0, 0, -12)],
	"mounted_light": [Vector3(-20, WALK_Y, -29), Vector3(20, WALK_Y, -29), Vector3(29, WALK_Y, -20), Vector3(29, WALK_Y, 20),
		Vector3(-29, WALK_Y, 0), Vector3(0, WALK_Y, 29), Vector3(-14, 0, 14), Vector3(14, 0, 14)],
	"ladder": [Vector3(-14, 0, -HALF - 1.2), Vector3(14, 0, -HALF - 1.2), Vector3(HALF + 1.2, 0, -14), Vector3(HALF + 1.2, 0, 14),
		Vector3(-22, 0, -HALF - 1.2), Vector3(HALF + 1.2, 0, 22)],
	"field_post_defend": [Vector3(0, 0, 13)],
	"field_post_attack": [Vector3(0, 0, -48), Vector3(48, 0, 0)],
}


## Standing on the outer walls' walkway (a foothold for attackers who climbed a ladder).
static func on_battlements(p: Vector3) -> bool:
	if p.y < WALK_Y - 0.6:
		return false
	var ax := absf(p.x)
	var az := absf(p.z)
	return (ax >= HALF - WALL_T - 0.5 and ax <= HALF + 0.5 and az <= HALF + 0.5) or (az >= HALF - WALL_T - 0.5 and az <= HALF + 0.5 and ax <= HALF + 0.5)


static func in_courtyard(p: Vector3) -> bool:
	return p.y < WALK_Y - 1.0 and Vector2(p.x - COURTYARD.x, p.z - COURTYARD.z).length() <= COURTYARD_R


static func on_tower_top(p: Vector3) -> bool:
	return p.y >= TOWER_TOP_Y - 0.8 and Vector2(p.x - TOWER.x, p.z - TOWER.z).length() <= TOWER_TOP_R


static func inside_walls(p: Vector3) -> bool:
	return absf(p.x) < HALF - WALL_T and absf(p.z) < HALF - WALL_T
