class_name SiegeConfig
extends RefCounted
## Siege of the Fort tuning (DR-021, D-1105), all data: the phases (a stage list like the Job engine's, AC3), the
## Fort's zones and spawns, the items each side can buy and their caps (AC4), spawn protection and the no-score
## radius (AC5). DR-052 sieges reuse the same rules with another layout and item list.

const DEFENDER_TEAM := 1
const ATTACKER_TEAM_BASE := 10       ## attacking crew i plays as team 10 + i (they fight each other too, AC6)
const MAX_ATTACK_CREWS := 10         ## AC1
const MAX_PLAYERS := 60              ## AC2: Stage B launch (100+ after load tests, DR-052)
const LOAD_TEST_PLAYERS := 120       ## DR-052 AC7: the bot load test goes past Stage C's 100 before it is opened

## The phases (AC3): id, objective, max_s (the phase's own clock; the watchdog moves on after max_s + grace).
const STAGES := [
	{"id": "walls", "objective": "breach", "max_s": 900.0, "title": "Phase 1: the outer walls"},
	{"id": "courtyard", "objective": "control", "max_s": 720.0, "title": "Phase 2: the courtyard"},
	{"id": "tower", "objective": "tower", "max_s": 900.0, "title": "Phase 3: the clock tower"},
]
const WATCHDOG_GRACE := 30.0
const WALLS_FOOTHOLD_S := 20.0       ## attackers on the battlements this long (by ladder) also end phase 1
const COURTYARD_HOLD_S := 60.0       ## attackers outnumbering defenders in the courtyard, in total
const TOWER_HOLD_S := 180.0          ## AC3: hold the tower's top for 3 minutes (one team alone there)

const RESPAWN_S := 10.0
const SPAWN_PROTECT_S := 3.0         ## AC5; firing ends it early
const NO_SCORE_R := 15.0             ## m around the victim's live spawn: such kills score nothing (spawn camping)
const KILL_POINTS := 10
const OBJECTIVE_POINTS_S := 1        ## per second on an objective (foothold, courtyard, tower)

## Timed actions (AC2 of DR-052): interrupted (paused) by damage.
const USE_RANGE := 2.5
const REPAIR_HP_S := 60.0
const BUILD_S := 6.0                 ## put up a planned item that was knocked down... or a new barricade from stock
const CHARGE_PLANT_S := 3.0
const CHARGE_FUSE_S := 5.0
const CHARGE_DAMAGE := 900.0
const CHARGE_RADIUS := 4.5
const HIT_PAUSE_S := 1.5
const FIELD_POST_R := 8.0
const FIELD_POST_REVIVE := 1.6       ## revives are this much faster near a field post (AC5 of DR-052)

## What each side can buy (AC4): side, price in crew-bank money, cap per side (defender) or per crew (attackers), hp.
const ITEMS := {
	"barricade": {"side": "defend", "price": 2000, "cap": 12, "hp": 600},
	"gate_plate": {"side": "defend", "price": 5000, "cap": 2, "hp": 800},       ## +hp on a gate
	"mounted_light": {"side": "defend", "price": 1500, "cap": 8, "hp": 150},
	"field_post": {"side": "both", "price": 4000, "cap": 1, "hp": 400},
	"ladder": {"side": "attack", "price": 1000, "cap": 4, "hp": 200},
	"breach_charge": {"side": "attack", "price": 2500, "cap": 3, "hp": 0},
	"smoke": {"side": "attack", "price": 800, "cap": 6, "hp": 0},
}
const GATE_HP := 2000.0
const SMOKE_COOLDOWN_S := 20.0


## Checks a side's shopping list against caps and budget. side "defend" | "attack".
## Returns {ok, cost, problems: [..]} (problems are plain words for the planning view).
static func check_order(side: String, order: Dictionary, budget: int) -> Dictionary:
	var cost := 0
	var problems: Array[String] = []
	for kind in order:
		var n := int(order[kind])
		if not ITEMS.has(kind):
			problems.append("unknown item %s" % kind)
			continue
		var it: Dictionary = ITEMS[kind]
		if it.side != "both" and it.side != side:
			problems.append("%s is not for this side" % kind)
		if n < 0 or n > int(it.cap):
			problems.append("%s: at most %d" % [kind, int(it.cap)])
		cost += maxi(n, 0) * int(it.price)
	if cost > budget:
		problems.append("over budget")
	return {"ok": problems.is_empty(), "cost": cost, "problems": problems}
