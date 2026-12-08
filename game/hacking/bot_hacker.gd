class_name BotHacker
extends RefCounted
## A bot crew member working a panel (DR-057 test plan "a bot hacker solves with a solver"; D-1104). It plays at a
## human pace (one move every THINK_S, slower with lower skill) and mostly honestly: it reads what a player sees.
## - signal match: turns each dial the short way to its reference wave (both are on screen);
## - code crack: real deduction: keeps every code that fits all the feedback so far and guesses one of them;
## - frequency hunt: climbs the signal strength, then holds still;
## - circuit route: follows the made route (a fair stand-in for a player tracing it; the only shortcut it takes).
## Returns one move per call, or {} while thinking.

const THINK_S := 0.45
## How long a move takes a person, per kind (typing a whole code and thinking is slower than one dial click).
const PACE := {"signal": 1.0, "circuit": 1.2, "code": 8.0, "frequency": 0.6}

var skill := 0.7                          ## 0–1: faster and steadier when higher
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _puzzle: HackPuzzle
var _cands: Array = []                    ## code crack: codes still possible
var _step := 0.08                         ## frequency hunt: the current slide step
var _dir := 1.0
var _last_strength := -1.0


func _init(seed_value := 1, bot_skill := 0.7) -> void:
	_rng.seed = seed_value
	skill = clampf(bot_skill, 0.0, 1.0)


func step(s: HackSession, dt: float) -> Dictionary:
	if s == null or s.is_over() or s.paused_left > 0.0:
		return {}
	if s.puzzle != _puzzle:
		_reset(s.puzzle)
	_wait -= dt
	if _wait > 0.0:
		return {}
	_wait = THINK_S * float(PACE.get(_puzzle.kind, 1.0)) * (1.6 - skill) * _rng.randf_range(0.7, 1.3)
	match _puzzle.kind:
		"signal": return _signal(_puzzle as SignalMatchPuzzle)
		"code": return _code(_puzzle as CodeCrackPuzzle)
		"frequency": return _frequency(_puzzle as FrequencyPuzzle)
		"circuit": return _circuit(_puzzle as CircuitPuzzle)
	return {}


func _reset(p: HackPuzzle) -> void:
	_puzzle = p
	_cands.clear()
	_step = 0.08
	_dir = 1.0
	_last_strength = -1.0
	_wait = THINK_S * 2.0   # reading the new screen


func _signal(p: SignalMatchPuzzle) -> Dictionary:
	for i in p.dials.size():
		if p.dials[i] != p.targets[i]:
			return {"dial": i, "dir": 1 if posmod(p.targets[i] - p.dials[i], SignalMatchPuzzle.STEPS) <= SignalMatchPuzzle.STEPS / 2 else -1}
	return {}


func _code(p: CodeCrackPuzzle) -> Dictionary:
	if _cands.is_empty() and p.history.is_empty():
		_cands = all_codes(p.length)
	if not p.history.is_empty():
		var h: Dictionary = p.history[-1]
		_cands = _cands.filter(func(c: String) -> bool:
			var f := feedback(str(h.guess), c)
			return f.x == int(h.exact) and f.y == int(h.near))
	if _cands.is_empty():
		return {}
	return {"guess": _cands[_rng.randi() % _cands.size()]}


## Every code of `length` different digits.
static func all_codes(length: int) -> Array:
	var out := []
	var build := func(f: Callable, prefix: String) -> void:
		if prefix.length() == length:
			out.append(prefix)
			return
		for d in "0123456789":
			if not prefix.contains(d):
				f.call(f, prefix + d)
	build.call(build, "")
	return out


## (exact, near) for a guess against a code.
static func feedback(guess: String, code: String) -> Vector2i:
	var exact := 0
	var near := 0
	for i in guess.length():
		if guess[i] == code[i]:
			exact += 1
		elif code.contains(guess[i]):
			near += 1
	return Vector2i(exact, near)


func _frequency(p: FrequencyPuzzle) -> Dictionary:
	var st := p.strength()
	if st >= 1.0 - p.window() * 0.6 / 0.4:   # the meter says we are inside the window
		_wait = 0.1   # locked on: keep checking while holding
		return {}
	if _last_strength >= 0.0 and st < _last_strength:
		_dir = -_dir   # got weaker: turn round, smaller steps
		_step = maxf(_step * 0.5, p.window() * 0.5)
	_last_strength = st
	if st <= 0.0:
		_step = 0.15   # no signal yet: sweep, turning at the ends
		if (p.tuner >= 1.0 and _dir > 0.0) or (p.tuner <= 0.0 and _dir < 0.0):
			_dir = -_dir
	_wait *= 0.5
	return {"pos": clampf(p.tuner + _dir * _step, 0.0, 1.0)}


func _circuit(p: CircuitPuzzle) -> Dictionary:
	var moves := p.solution_moves()
	return moves[0] if not moves.is_empty() else {}
