class_name HackSession
extends RefCounted
## A hack at one panel (DR-057 AC3, AC5; D-1100): 1–3 layers of puzzles, more with the target's security. Each layer
## has its own time; running out restarts the layer with a fresh puzzle. Taking damage PAUSES the clock and the
## puzzle for PAUSE_S (the crew has to cover the hacker); being knocked down cancels the current layer only (layers
## already broken stay broken, also when someone else takes over: edge case "hacker disconnects").
## Gear: a deck gives +25 % time on every layer; a decoder gives one hint per layer. Nothing solves a puzzle for you.
## A code crack that runs out of tries fails the whole hack: `alarm` is set and the session is over.

signal layer_done(index: int)
signal done
signal alarm_raised

const PAUSE_S := 1.5
const DECK_TIME := 1.25

var panel := ""                       ## "camera", "alarm", "keycard", "vault", "phone", "terminal"
var security := 0
var seed_value := 0
var kinds: Array[String] = []         ## the puzzle kind of each layer
var layer := 0                        ## the layer being worked (== kinds.size() when done)
var puzzle: HackPuzzle
var time_left := 0.0
var time_full := 0.0                  ## the layer's whole time (the phone's timer bar)
var paused_left := 0.0
var attempt := 0                      ## restarts of the current layer (each makes a fresh puzzle)
var alarm := false
var gear := {}                        ## {"deck": true, "decoder": true}
var hints_left := 0
var elapsed := 0.0


## Which puzzles a panel uses (the first is always the panel's own kind, the rest mix in).
static func kinds_for(panel_kind: String, security_level: int, seed: int) -> Array[String]:
	var first := {"camera": "signal", "alarm": "circuit", "keycard": "frequency", "vault": "code", "phone": "code",
		"terminal": "circuit"}.get(panel_kind, "signal") as String
	var out: Array[String] = [first]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([panel_kind, seed])
	var layers := 1 + clampi(security_level, 0, 3) * 2 / 3   # 1, 1, 2, 3
	while out.size() < layers:
		var k: String = HackPuzzle.KINDS[rng.randi() % HackPuzzle.KINDS.size()]
		if not out.has(k):
			out.append(k)
	return out


func setup(panel_kind: String, security_level: int, seed: int, with_gear := {}) -> void:
	panel = panel_kind
	security = clampi(security_level, 0, 3)
	seed_value = seed
	gear = with_gear.duplicate()
	kinds = kinds_for(panel, security, seed)
	layer = 0
	_start_layer()


func _start_layer() -> void:
	puzzle = HackPuzzle.make(kinds[layer], hash([seed_value, layer, attempt]), security)
	time_left = puzzle.time_limit() * (DECK_TIME if gear.get("deck", false) else 1.0)
	time_full = time_left
	hints_left = 1 if gear.get("decoder", false) else 0


func is_done() -> bool:
	return layer >= kinds.size()


func is_over() -> bool:
	return is_done() or alarm


## Time passes for the hacker at the panel.
func tick(dt: float) -> void:
	if is_over():
		return
	elapsed += dt
	if paused_left > 0.0:
		paused_left = maxf(0.0, paused_left - dt)
		return
	puzzle.tick(dt)
	time_left -= dt
	_check()
	if not is_over() and time_left <= 0.0:
		attempt += 1
		_start_layer()   # out of time: this layer starts over with a fresh puzzle


## A move from the phone. Ignored while paused or over.
func move(m: Dictionary) -> bool:
	if is_over() or paused_left > 0.0:
		return false
	var ok := puzzle.move(m)
	if ok:
		_check()
	return ok


func _check() -> void:
	if puzzle.failed:
		alarm = true
		alarm_raised.emit()
		return
	if puzzle.solved():
		layer_done.emit(layer)
		layer += 1
		attempt = 0
		if is_done():
			done.emit()
		else:
			_start_layer()


## The hacker took damage: everything waits a moment (AC3).
func on_damaged() -> void:
	if not is_over():
		paused_left = PAUSE_S


## The hacker went down: only the current layer is lost (AC3).
func on_knocked_down() -> void:
	if is_over():
		return
	attempt += 1
	paused_left = 0.0
	_start_layer()


## The decoder's hint for this layer (AC5); {} when there is none left.
func use_hint() -> Dictionary:
	if hints_left <= 0 or is_over():
		return {}
	hints_left -= 1
	return puzzle.hint()


## What the phone draws (AC2: never a secret).
func public_view() -> Dictionary:
	var v := {"panel": panel, "layer": layer, "layers": kinds.size(), "time_left": snappedf(maxf(time_left, 0.0), 0.1),
		"time_full": snappedf(time_full, 0.1), "paused": paused_left > 0.0, "alarm": alarm, "done": is_done(), "hints": hints_left}
	if not is_over():
		v["puzzle"] = puzzle.public_view()
	return v
