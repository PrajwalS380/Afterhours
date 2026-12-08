class_name HackPuzzle
extends RefCounted
## One hacking puzzle (DR-057 AC1, AC2; D-1100). Made from a seed and a security level (0–3) by whoever is the
## authority (the game server, or an offline scene); a phone only renders `public_view()` and sends moves. `move()`
## checks every move and `solved()` decides, so a modified phone can't skip a puzzle. Subclasses: SignalMatchPuzzle,
## CircuitPuzzle, CodeCrackPuzzle, FrequencyPuzzle. Nothing in a puzzle depends on colour or English words (AC4, AC9).

const KINDS := ["signal", "circuit", "code", "frequency"]

var kind := ""
var level := 0
var seed_value := 0
var failed := false                   ## the code crack ran out of tries (the alarm goes, D-1100)
var moves := 0


## A puzzle of `kind` for `seed` at security `level` (clamped 0–3).
static func make(puzzle_kind: String, seed: int, security: int) -> HackPuzzle:
	var p: HackPuzzle
	match puzzle_kind:
		"signal": p = SignalMatchPuzzle.new()
		"circuit": p = CircuitPuzzle.new()
		"code": p = CodeCrackPuzzle.new()
		"frequency": p = FrequencyPuzzle.new()
		_: return null
	p.kind = puzzle_kind
	p.level = clampi(security, 0, 3)
	p.seed_value = seed
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([puzzle_kind, seed, p.level])
	p._generate(rng)
	return p


## Seconds allowed at this level (base 40, less as security rises; gear can add, D-1100).
func time_limit() -> float:
	return 40.0 - 5.0 * level


func _generate(_rng: RandomNumberGenerator) -> void:
	pass


## Applies one move from the phone; false (and nothing changes) when it isn't a valid move.
func move(_m: Dictionary) -> bool:
	return false


func solved() -> bool:
	return false


## Time passes (only the frequency hunt cares).
func tick(_dt: float) -> void:
	pass


## What the phone may see to draw the puzzle (never a secret).
func public_view() -> Dictionary:
	return {}


## A hint from hacker gear (D-1100): one fact that narrows the puzzle, never the whole answer.
func hint() -> Dictionary:
	return {}
