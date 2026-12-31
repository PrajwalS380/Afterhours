class_name KvPace
extends RefCounted
## How fast people go on foot in Kaalvansh (chapter 14). PlayerBody asks this in apply_command, so the phone and the
## server follow the same numbers. The thumb decides: a little = creep, half = walk, all the way = jog, pulled further = sprint.

const RADIUS := 0.26                    ## m, half of a person's width
const STICK := [[0.0, 0.0], [0.25, 0.7], [0.45, 1.6], [0.65, 1.6], [1.0, 4.5]]        ## how far the stick is → m/s. Walking has room
const SPRINT := 6.3
const RUNS := 4.7                        ## m/s: whoever is faster sprints. It is louder, and the gun lies across the chest
const SIDE := 0.9                        ## × to the side …
const BACK := 0.75                       ## … and backwards, where nobody sprints (chapter 72)
const SPRINT_S := 9.0                    ## s of full sprint
const REST_S := 14.0                     ## s of not sprinting until all of it is back
const AGAIN := 0.25                      ## share of breath needed to start again after running out
const CROUCH := 1.3
const CRAWL := 0.75
const SLIDE := 6.5                       ## at its start, on wet stones
const SLIDE_BREATH := 0.12
const JUMP := 3.6                        ## m/s up: about 0.65 m
const JUMP_BREATH := 0.08                ## whoever hops all the time stands there panting

var breath := 1.0                        ## 1 rested … 0 out of breath
var load_kg := 0.0                       ## what is carried: 0–12 free, 12–25 slower, 25–40 no sprint, more = you drag it
var _spent := false


func speed(stick: float, wants_sprint: bool, stance: int, dt: float) -> float:
	var v := KvSteps.along(STICK, clampf(stick, 0.0, 1.0))
	if stance == PlayerBody.Stance.CROUCH:
		v = minf(v, CROUCH)
	elif stance == PlayerBody.Stance.PRONE:
		v = minf(v, CRAWL)
	var sprints := wants_sprint and not _spent and load_kg <= 25.0
	if sprints:
		breath = maxf(breath - dt / SPRINT_S, 0.0)
		_spent = breath <= 0.0
		v = lerpf(SPRINT * 0.8, SPRINT, smoothstep(0.0, 0.3, breath))
	else:
		breath = minf(breath + dt / REST_S, 1.0)
		_spent = _spent and breath < AGAIN
	if load_kg > 40.0:
		v = minf(v, 0.8)
	elif load_kg > 12.0:
		v *= 1.0 - 0.30 * clampf((load_kg - 12.0) / 13.0, 0.0, 1.0)
	return v


## × for the way against where you look: `move` as InputCommand has it, y forward.
static func toward(move: Vector2) -> float:
	if move == Vector2.ZERO:
		return 1.0
	var off := absf(rad_to_deg(Vector2(move.y, move.x).angle()))
	return lerpf(1.0, SIDE, smoothstep(60.0, 90.0, off)) if off < 90.0 else lerpf(SIDE, BACK, smoothstep(90.0, 135.0, off))


## Stairs and steep ground: nobody jogs up 0.6 as on the flat (D-1868), and legs that try fold up like a frog's.
## `grade`: m up for each m of way, − is down.
static func climbs(speed_: float, grade: float) -> float:
	var steep := smoothstep(0.25, 0.58, absf(grade))
	return lerpf(speed_, minf(speed_ * (0.68 if grade > 0.0 else 0.82), 3.1 if grade > 0.0 else 3.9), steep)


## How fast you leave the ground. Tired people hardly do.
func jump() -> float:
	var up := lerpf(0.62, 1.0, smoothstep(0.0, 0.35, breath)) * JUMP
	breath = maxf(breath - JUMP_BREATH, 0.0)
	return up * (1.0 - 0.30 * clampf((load_kg - 12.0) / 13.0, 0.0, 1.0))


## People need a moment to start, and less to stop. Whoever changes sides in a fight pushes off hard (D-1868): the first two
## steps are quick, the rest of the run comes as slowly as before. `turn`: 1 the same way … −1 the other way.
func accel(now: float, to: float, turn := 1.0) -> float:
	if to <= 0.05:
		return 20.0                          # one step, and you stand
	if turn < 0.7:
		return lerpf(14.0, 22.0, clampf((0.7 - turn) / 1.2, 0.0, 1.0))
	return lerpf(18.0, 7.0, smoothstep(2.8, 5.2, now)) if to > now + 0.05 else 10.0
