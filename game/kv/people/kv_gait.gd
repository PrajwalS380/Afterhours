class_name KvGait
extends RefCounted
## How real people hold themselves while they step (chapter 72): hips, chest, head and arms from recorded walks and runs, for
## the moment of the step that KvSteps says. Where the feet stand is still KvSteps' work. Made by tools/kv/moves/make.py.

const FILE := "res://game/kv/people/moves/steps.json"
const AHEAD := ["stroll", "walk", "jog", "run"]
const TURNS := ["hips", "chest", "head"]
const ALL := ["hips", "chest", "head", "armL", "foreL", "armR", "foreR", "sway"]

static var _book := {}                   ## name → {speed, stride, down, hips: PackedVector3Array …}


static func book() -> Dictionary:
	if _book.is_empty():
		var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		for n: String in told.steps:
			var g := {}
			for k: String in told.steps[n]:
				var v: Variant = told.steps[n][k]
				if v is Array:
					var line := PackedVector3Array()
					for i in range(0, v.size(), 3):
						line.append(Vector3(v[i], v[i + 1], v[i + 2]))
					v = line
				g[k] = v
			_book[n] = g
	return _book


## phase: 0 = the left foot comes down. Turns as Basis, the rest as Vector3; the arms as seen from the chest.
static func at(phase: float, speed: float, back: bool) -> Dictionary:
	var a := "back"
	var b := "back"
	var k := 0.0
	if not back:
		a = AHEAD[0]
		b = a
		for i in AHEAD.size() - 1:
			if speed >= book()[AHEAD[i]].speed:
				a = AHEAD[i]
				b = AHEAD[i + 1]
				k = clampf(inverse_lerp(book()[a].speed, book()[b].speed, speed), 0.0, 1.0)
	var out := {}
	for n: String in ALL:
		var v := _of(book()[a][n], phase)
		if k > 0.0:
			v = v.lerp(_of(book()[b][n], phase), k)
		if n in TURNS:
			out[n] = Basis(v.normalized(), v.length()) if v.length() > 0.0001 else Basis.IDENTITY
		else:
			out[n] = v if n == "sway" else v.normalized()
	if back and speed > 0.9:                 # who runs backwards bends the arms as a jogger does, and swings them less
		var fast := smoothstep(0.9, 2.4, speed)
		for n: String in ["armL", "foreL", "armR", "foreR"]:
			var mean := Vector3.ZERO
			for v: Vector3 in book().jog[n]:
				mean += v
			out[n] = (out[n] as Vector3).slerp(mean.normalized().slerp(_of(book().jog[n], phase).normalized(), 0.45), fast).normalized()
	return out


static func _of(line: PackedVector3Array, phase: float) -> Vector3:
	var x := fposmod(phase, 1.0) * line.size()
	var i := int(x)
	return line[i % line.size()].lerp(line[(i + 1) % line.size()], x - i)
