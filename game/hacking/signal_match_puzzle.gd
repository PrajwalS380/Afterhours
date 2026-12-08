class_name SignalMatchPuzzle
extends HackPuzzle
## Signal match (DR-057): 3–5 dials, each shifting a wave's phase in STEPS positions. The reference wave for each dial
## is shown; turn every dial until its wave lies on the reference. A move turns one dial one step either way.
## Shapes (sine, square, saw, triangle) tell the dials apart, not colours (AC4).

const STEPS := 8
const SHAPES := ["sine", "square", "saw", "triangle"]

var targets: Array[int] = []
var dials: Array[int] = []
var shapes: Array[String] = []


func _generate(rng: RandomNumberGenerator) -> void:
	var n := 3 + mini(level, 2)
	for i in n:
		targets.append(rng.randi() % STEPS)
		dials.append((targets[i] + 1 + rng.randi() % (STEPS - 1)) % STEPS)   # never already aligned
		shapes.append(SHAPES[(i + rng.randi() % SHAPES.size()) % SHAPES.size()])


func move(m: Dictionary) -> bool:
	var i = m.get("dial")
	var d = m.get("dir")
	if not (i is int or i is float) or not (d is int or d is float) or int(i) < 0 or int(i) >= dials.size() or absi(int(d)) != 1:
		return false
	dials[int(i)] = posmod(dials[int(i)] + int(d), STEPS)
	moves += 1
	return true


func solved() -> bool:
	return dials == targets


func public_view() -> Dictionary:
	return {"kind": kind, "steps": STEPS, "targets": targets.duplicate(), "dials": dials.duplicate(), "shapes": shapes.duplicate()}


func hint() -> Dictionary:
	for i in dials.size():
		if dials[i] != targets[i]:
			return {"dial": i, "dir": 1 if posmod(targets[i] - dials[i], STEPS) <= STEPS / 2 else -1}   # the short way round
	return {}
