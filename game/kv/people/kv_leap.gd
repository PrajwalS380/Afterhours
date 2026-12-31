class_name KvLeap
extends RefCounted
## How real people leap (chapter 72, M-5): from a run over something, and up from standing. In the air and in the half second
## after it. Everything as seen from the hips; the right leg is the one that pushes. Made by tools/kv/moves/leaps.py.
##   var l := KvLeap.at(0.5, -1.0, 4.0, false)     # the top of a leap at 4 m/s

const FILE := "res://game/kv/people/moves/leaps.json"
const TURNS := ["hips", "chest", "head"]
const OTHER := {"armL": "armR", "armR": "armL", "foreL": "foreR", "foreR": "foreL", "footL": "footR", "footR": "footL", "toeL": "toeR", "toeR": "toeL"}

static var _book := {}
static var _air := 12
static var after_s := 0.55               ## s it goes on on the ground


static func book() -> Dictionary:
	if _book.is_empty():
		var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		_air = int(told.air)
		after_s = float(told.after_s)
		for n: String in told.leaps:
			var g := {}
			for k: String in told.leaps[n]:
				var v: Array = told.leaps[n][k]
				var line := PackedVector3Array()
				for i in range(0, v.size(), 3):
					line.append(Vector3(v[i], v[i + 1], v[i + 2]))
				g[k] = line
			_book[n] = g
	return _book


## p: 0 just off the ground, 0.5 at the top, 1 down again. since: s since the feet are down, or −1 in the air.
static func at(p: float, since: float, speed: float, left_pushes: bool) -> Dictionary:
	var b := book()
	var x := clampf(p, 0.0, 1.0) * (_air - 1) if since < 0.0 else _air - 1 + clampf(since / after_s, 0.0, 1.0) * _air
	var k := smoothstep(0.8, 2.8, speed)
	var out := {}
	for n: String in b.up:
		var from: String = OTHER.get(n, n) if left_pushes else n
		var v := _of(b.up[from], x).lerp(_of(b.run[from], x), k)
		if left_pushes:
			v = v * (Vector3(1, -1, -1) if n in TURNS else Vector3(-1, 1, 1))
		if n in TURNS:
			out[n] = Basis(v.normalized(), v.length()) if v.length() > 0.0001 else Basis.IDENTITY
		else:
			out[n] = v.normalized() if n.begins_with("arm") or n.begins_with("fore") else v
	var flat := _tilt(b.up.toeL[-1])           # there they stand
	out.tilt = [_tilt(out.toeL) - flat, _tilt(out.toeR) - flat]
	return out


## rad the toes hang down
static func _tilt(toe: Vector3) -> float:
	return atan2(-toe.y, Vector2(toe.x, toe.z).length())


static func _of(line: PackedVector3Array, x: float) -> Vector3:
	var i := clampi(int(x), 0, line.size() - 2)
	return line[i].lerp(line[i + 1], clampf(x - i, 0.0, 1.0))
