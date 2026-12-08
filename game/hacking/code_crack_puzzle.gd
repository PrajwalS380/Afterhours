class_name CodeCrackPuzzle
extends HackPuzzle
## Code crack (DR-057): find a code of 4 different digits (5 from security 2) from feedback, with limited tries. Each
## guess answers how many digits are right and in the right place ("exact") and right but in the wrong place ("near").
## Running out of tries fails the puzzle (the alarm goes: edge case "brute force"). The code never leaves the authority.

var length := 4
var tries := 8
var _code: Array[int] = []
var history: Array = []               ## [{guess: "1234", exact, near}]


func _generate(rng: RandomNumberGenerator) -> void:
	length = 4 if level < 2 else 5
	tries = 8 - level / 2 + (1 if length == 5 else 0)   # 8, 8, 8, 8: more digits get a try back
	var pool := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
	for i in length:
		var k := rng.randi() % pool.size()
		_code.append(pool[k])
		pool.remove_at(k)


func move(m: Dictionary) -> bool:
	if failed or solved():
		return false
	var g := str(m.get("guess", ""))
	if g.length() != length or not g.is_valid_int() or g.begins_with("-"):
		return false
	var digits: Array[int] = []
	for ch in g:
		if digits.has(int(ch)):
			return false   # digits are all different: a repeat is not a real guess
		digits.append(int(ch))
	var exact := 0
	var near := 0
	for i in length:
		if digits[i] == _code[i]:
			exact += 1
		elif _code.has(digits[i]):
			near += 1
	history.append({"guess": g, "exact": exact, "near": near})
	moves += 1
	if exact < length and history.size() >= tries:
		failed = true
	return true


func solved() -> bool:
	return not history.is_empty() and int(history[-1].exact) == length


func tries_left() -> int:
	return maxi(0, tries - history.size())


func public_view() -> Dictionary:
	return {"kind": kind, "length": length, "tries": tries, "history": history.duplicate(true), "failed": failed}


## One digit and its place.
func hint() -> Dictionary:
	for i in length:
		if not history.any(func(h: Dictionary) -> bool: return str(h.guess)[i] == str(_code[i])):
			return {"place": i, "digit": _code[i]}
	return {}


## Tests and the headless bot hacker: the code (never sent to a phone).
func secret_for_tests() -> String:
	return "".join(_code.map(func(d: int) -> String: return str(d)))
