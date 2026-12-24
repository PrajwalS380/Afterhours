class_name KvHand
extends RefCounted
## Decides what the one big button does right now (piece 14, chapter 23). No drawing, no input: easy to test.
##
## An option is a Dictionary: {id, verb, at: Vector3} and maybe
##   reach  metres (default 1.6)      hold   seconds the finger must stay (default 0 = a tap)
##   tap    true: letting go before the hold is full does it too, and `done` gets the option with "quick": true
##   first  0..3, how urgent it is. A falling friend's hand is 3 and beats everything
## Promises, each with a test:
##   • While a finger is down, the button never changes its meaning.
##   • A finger that came down before the option was there never sets it off.
##   • If the thing is gone when the finger lifts, nothing happens.
##   • Two things beside each other don't flicker: a new one must be clearly better for a moment.

signal chosen_changed(option: Dictionary)          ## {} = nothing near
signal done(option: Dictionary)                    ## the action happens now
signal refused(option: Dictionary, why: String)    ## "early" (hold longer), "gone", "slid" (finger moved off)

const REACH := 1.6
const HALF_VIEW := deg_to_rad(55.0)   ## things further to the side than this don't count
const CLOSE := 0.7                    ## m. This near, the direction doesn't matter: you may stand on it
const BETTER := 0.15                  ## how much better a new option must be …
const FOR_S := 0.15                   ## … and for how long, before the button changes

var chosen := {}
var slow := 1.0                       ## × how long holds take: cold hands need twice as long
var held_s := 0.0                     ## how long the finger is down on the chosen option
var _down := false
var _locked := {}                     ## what the finger came down on
var _next_id := ""
var _next_s := 0.0


## Lower is better. INF = can't be used from here.
static func score(o: Dictionary, eye: Vector3, forward: Vector3) -> float:
	var reach := float(o.get("reach", REACH))
	var to: Vector3 = o.at - eye
	var flat := Vector2(to.x, to.z)
	var away := flat.length()
	if away > reach or absf(to.y) > 2.2:
		return INF
	var side := 0.0
	var look := Vector2(forward.x, forward.z)
	if away > CLOSE and look.length_squared() > 1e-6:
		side = absf(look.angle_to(flat))
		if side > HALF_VIEW:
			return INF
	return 0.5 * away / reach + side / HALF_VIEW - 2.0 * int(o.get("first", 0))


## Call once per physics tick with everything near.
func update(options: Array, eye: Vector3, forward: Vector3, delta: float) -> void:
	if _down:
		_hold(options, eye, delta)
		return
	var best := {}
	var best_score := INF
	var now_score := INF
	for o: Dictionary in options:
		var s := score(o, eye, forward)
		if not chosen.is_empty() and o.id == chosen.id:
			now_score = s
			if s < INF:
				chosen = o                         # it may have moved
		if s < best_score or (s == best_score and s < INF and str(o.id) < str(best.id)):
			best_score = s
			best = o
	if now_score == INF:
		_choose(best)                              # the old one is gone: no waiting
	elif best.id != chosen.id and best_score < now_score - BETTER:
		_next_s = _next_s + delta if _next_id == str(best.id) else 0.0
		_next_id = str(best.id)
		if _next_s >= FOR_S or int(best.get("first", 0)) > int(chosen.get("first", 0)):
			_choose(best)
	else:
		_next_id = ""


func press() -> void:
	if _down:
		return
	_down = true
	held_s = 0.0
	_locked = chosen


## `slid`: the finger moved off the button, which is how you change your mind.
func release(slid := false) -> void:
	if not _down:
		return
	_down = false
	var o := _locked
	_locked = {}
	var long := float(o.get("hold", 0.0)) * slow
	var s := held_s
	held_s = 0.0
	if o.is_empty():
		return
	if slid:
		refused.emit(o, "slid")
	elif long > 0.0 and o.get("tap", false):
		var quick := o.duplicate()
		quick.quick = true
		done.emit(quick)
	elif long > 0.0:
		refused.emit(o, "early")                   # a full hold fires by itself in _hold
	elif s <= 1.0:
		done.emit(o)                               # a finger resting for longer than a second isn't a tap


## 0..1 for the ring around the button.
func progress() -> float:
	var long := float(_locked.get("hold", 0.0)) * slow
	return clampf(held_s / long, 0.0, 1.0) if _down and long > 0.0 else 0.0


## What the finger is on.
func locked() -> Dictionary:
	return _locked


func is_down() -> bool:
	return _down


func _hold(options: Array, eye: Vector3, delta: float) -> void:
	if _locked.is_empty():
		return
	var here := {}
	for o: Dictionary in options:
		if o.id == _locked.id and o.verb == _locked.verb:
			here = o
	# Turning the head is fine while the finger is down. Walking away isn't.
	if here.is_empty() or score(here, eye, Vector3.ZERO) == INF:
		var o := _locked
		_locked = {}
		held_s = 0.0
		_choose({})
		refused.emit(o, "gone")
		return
	_locked = here
	chosen = here
	held_s += delta
	var long := float(here.get("hold", 0.0)) * slow
	if long > 0.0 and held_s >= long:
		_locked = {}                               # once per press, however long the finger stays
		done.emit(here)


func _choose(o: Dictionary) -> void:
	_next_id = ""
	_next_s = 0.0
	if o.get("id", "") == chosen.get("id", "") and o.get("verb", "") == chosen.get("verb", ""):
		chosen = o
		return
	chosen = o
	chosen_changed.emit(o)
