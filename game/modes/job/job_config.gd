class_name JobConfig
extends RefCounted
## "Job" match tuning (DR-016, D-1050), like LastCallConfig. A job is a list of STAGES (data, AC1): each has an
## objective kind the rules know, a soft time limit, and what happens when it ends. Later heists and events reuse the
## same engine with other stage lists. Stage A cut: no Heat, police are bots, the escape is by boat or rooftop line.

const CREW_TEAM := 0
const HOSTILE_TEAM := 5              ## guards and police (bots)
const RIVAL_TEAM := 3                ## a rival crew that joins at the escape (AC7)
const CREW_SIZE := 4

## id, objective, max_s (the watchdog moves on after max_s + WATCHDOG_GRACE, logged).
const STAGES := [
	{"id": "approach", "objective": "reach", "zone": "entry", "max_s": 120.0, "title": "Approach: reach the Glass Towers bank"},
	{"id": "breach", "objective": "breach", "max_s": 150.0, "title": "Breach: hack the door panel or blow the door"},
	{"id": "vault", "objective": "drill", "max_s": 300.0, "title": "Hold the vault: keep the drill running"},
	{"id": "escape", "objective": "escape", "max_s": 240.0, "title": "Escape: get the bags to the boat or the roof line"},
]
const WATCHDOG_GRACE := 60.0

## The approach chosen at the planning table (AC2).
const APPROACHES := {
	"quiet": {"guards": 4, "alarm": "silent", "police_after": 75.0, "police_waves": 3},
	"loud": {"guards": 6, "alarm": "loud", "police_after": 30.0, "police_waves": 4},
}
const POLICE_PER_WAVE := 2
const POLICE_WAVE_EVERY := 35.0
const POLICE_MAX := 8                 ## alive at once

const ENTRY_RADIUS := 7.0             ## m from the front door: the approach is done
const USE_RANGE := 1.8                ## m: panel, door, drill and bag spots
const PUZZLE_S := 14.0                ## s of hacking at the panel (DR-057 style puzzle stands in as a hold, Stage A)
const PUZZLE_INTERRUPT_S := 2.0       ## s the hack pauses after the hacker is hit (progress is kept, AC3)
const CHARGE_PLANT_S := 3.0
const CHARGE_FUSE_S := 4.0
const DRILL_S := 90.0                 ## 60–120 s in the story
const DRILL_JAM_RADIUS := 4.0         ## a guard or officer this close with no crew near stops the drill (AC4)
const BAGS := 4
const BAG_TAKE_S := 1.5
const MAX_CARRY := 2
const BAG_SLOW := 0.10                ## −10% speed per bag (AC5), through PlayerBody.carry_slow
const BAG_VALUE := 25000              ## dirty in-game cash per bag (AC10; crew bank in Stage B, DR-018)
const RIVAL_WARN_S := 10.0            ## AC7
const RIVALS := 2
const MAX_TIME := 900.0               ## hard stop for the whole job
