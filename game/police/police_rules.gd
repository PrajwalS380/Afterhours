class_name PoliceRules
extends Node
## Arrests (DR-058 AC4, AC5; D-1094). Officers hold USE next to a suspect who is downed, stunned by a taser or has
## their hands up to cuff them (CUFF_S); a cuffed suspect can't act and walks after the officer, who books them at the
## station. Shooting a suspect with their hands up or in cuffs is a police violation: logged with who, whom and when;
## VIOLATIONS_MAX of them and the badge is taken (the officer can no longer arrest). Only the authority (the game server
## or an offline scene) runs this.

signal arrested(officer: PlayerBody, suspect: PlayerBody)
signal booked(officer: PlayerBody, suspect: PlayerBody)
signal violation(officer: PlayerBody, suspect: PlayerBody, kind: String)
signal badge_removed(officer: PlayerBody)

const CUFF_S := 2.0
const CUFF_RANGE := 1.6               ## m from officer to suspect
const STATION_RADIUS := 6.0           ## m: a cuffed suspect brought this close to the station is booked
const VIOLATIONS_MAX := 3
## D-1545: a hit this soon after the suspect raised their hands or was cuffed is not a violation: a trigger already
## pulled, a taser already in the air, or a phone that hadn't yet seen it over the network (about a human's reaction
## time). Later than this it counts.
const GRACE_S := 0.5

var officers: Array[PlayerBody] = []
var suspects: Array[PlayerBody] = []
var station := Vector3.ZERO
var time := 0.0
var progress := {}                    ## officer → {suspect, s}
var violations: Array = []            ## [{officer, suspect, kind, at}]
var badges_taken := {}                ## officer → true
var booked_list: Array = []           ## [{officer, suspect, at}]
var _restrained_at := {}              ## suspect → when the hands went up or the cuffs went on (GRACE_S)


func setup(cops: Array[PlayerBody], people: Array[PlayerBody], station_at: Vector3) -> void:
	officers = cops
	station = station_at
	suspects = []
	for s in people:
		add_suspect(s)


## Someone the officers may arrest (a suspect who turns up later, e.g. the academy's second lesson).
func add_suspect(s: PlayerBody) -> void:
	if suspects.has(s):
		return
	suspects.append(s)
	s.damaged.connect(func(_amount: float, from: Node) -> void: _on_hurt(s, from))
	s.stunned.connect(func(from: Node) -> void: _on_hurt(s, from, true))
	s.surrender_changed.connect(func(on: bool) -> void: note_surrender(s, on))
	note_surrender(s, s.surrendered)   # hands already up when they turn up
	_restrained_at.erase(s)            # ... and plain to see: no grace for those


func _physics_process(dt: float) -> void:
	tick(dt)


## One rules tick (public so tests can step it).
func tick(dt: float) -> void:
	time += dt
	for o in officers:
		if not o.is_alive() or o.is_restrained() or badges_taken.has(o):
			progress.erase(o)
			continue
		var s := suspect_in_reach(o)
		if s == null or not o.interact_held:
			progress.erase(o)
		else:
			var p: Dictionary = progress.get(o, {})
			if p.get("suspect") != s:
				p = {"suspect": s, "s": 0.0}
				progress[o] = p
			p.s += dt
			if p.s >= CUFF_S:
				progress.erase(o)
				s.cuff(o)
				_restrained_at[s] = time
				arrested.emit(o, s)
		for s2 in suspects:
			if s2.cuffed and s2.escort == o and _flat(s2.global_position, station) <= STATION_RADIUS \
					and not booked_list.any(func(b: Dictionary) -> bool: return b.suspect == s2):
				booked_list.append({"officer": o, "suspect": s2, "at": snappedf(time, 0.1)})
				booked.emit(o, s2)


## The suspect this officer could cuff right now, or null.
func suspect_in_reach(o: PlayerBody) -> PlayerBody:
	var best: PlayerBody = null
	for s in suspects:
		if s.can_be_cuffed() and s.global_position.distance_to(o.global_position) <= CUFF_RANGE \
				and (best == null or s.global_position.distance_to(o.global_position) < best.global_position.distance_to(o.global_position)):
			best = s
	return best


## AC5: hurting (or tasing) someone with their hands up or in cuffs. A taser on a surrendered suspect counts too.
func _on_hurt(s: PlayerBody, from: Node, taser := false) -> void:
	var o := from as PlayerBody
	if o == null or not officers.has(o):
		return
	var kind := ""
	if s.cuffed:
		kind = "cuffed"
	elif s.surrendered or (taser and _was_surrendered.has(s)):
		kind = "surrendered"
	if kind == "" or time - float(_restrained_at.get(s, -INF)) < GRACE_S:
		return
	violations.append({"officer": o, "suspect": s, "kind": kind, "at": snappedf(time, 0.1)})
	violation.emit(o, s, kind)
	if violations.filter(func(v: Dictionary) -> bool: return v.officer == o).size() >= VIOLATIONS_MAX and not badges_taken.has(o):
		badges_taken[o] = true
		badge_removed.emit(o)


var _was_surrendered := {}


## Hands up / down (from surrender_changed): a taser while the hands are up is a violation.
func note_surrender(s: PlayerBody, on: bool) -> void:
	if on:
		_was_surrendered[s] = true
		_restrained_at[s] = time
	else:
		_was_surrendered.erase(s)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
