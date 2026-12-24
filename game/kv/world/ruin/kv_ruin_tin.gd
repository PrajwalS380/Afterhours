class_name KvRuinTin
extends KvRuin
## A tin roof torn off. Signs: a sheet rattles on its nails; two sheets lift and slam; one stands up in every gust and the sky
## shows. Then the wind takes one after the other over the lane. One hangs on by its last nails and swings from then on.

## Corner, the way the water runs, the way the waves run, and how many sheets that is: [along the fall, across].
var from := Vector3.ZERO
var along := Vector3.ZERO
var across := Vector3.ZERO
var grid := Vector2i(1, 1)
var hole := AABB()
var lean := Vector3.ZERO
var hangs := 0                            ## the sheet that hangs on

var _at: Array[Transform3D] = []          ## each sheet as it lies: its middle
var _half := Vector3.ZERO                 ## from a sheet's middle to the edge its nails hold
var _hinge := Vector3.RIGHT
var _bang := 0.0
var _gone := {}


func build() -> void:
	lands = "tin"
	var rows := [[hole.position.x, hole.end.x]]
	house.cut(hole, Vector3.UP, Vector3.RIGHT, hole.size.y, rows, lean)
	var a := along / grid.x
	var c := across / grid.y
	_hinge = across.normalized()
	_half = -a * 0.5
	var up := _hinge.cross(a.normalized())
	up = up if up.y > 0.0 else -up
	var frame := Basis(_hinge, up, _hinge.cross(up))
	var made := []
	for k in 2:                                            # two kinds of sheet: rusty and less so
		var b := KvBuild.new()
		var la := frame.inverse() * a
		var lc := frame.inverse() * c * 1.03
		b.tin(-la * 0.5 - lc * 0.5, la, lc, Color(0.1, 0.35, 0, 1), 0.152 if grid.x * grid.y > 2 else 0.076, 0.010)
		made.append(dressed(b, "rusted_tin" if k == 0 else "tin"))
	for i in grid.x:
		for j in grid.y:
			var t := Transform3D(frame, from + a * (i + 0.5) + c * (j + 0.5) + up * 0.004 * ((i + j) % 2))
			_at.append(t)
			pieces.lay(made[0 if rng.randf() < 0.6 else 1], Vector3(c.length(), 0.04, a.length()) * 0.92, t)


func ready_hole() -> void:
	house.open_hole()
	for i in _at.size():
		pieces.hold(i, _at[i])


func signs(n: int) -> void:
	say("tin_flap", -10.0 + 4.0 * n, 1.1)


func breaks() -> void:
	say("tin_tear", 5.0)
	pieces.blow(wind.normalized() * 11.0 + Vector3(0, 6.0, 0), 1.7)


## How far sheet i stands up now, rad.
func _lift(i: int) -> float:
	var gust := maxf(sin(since * 1.7 + i * 1.3) * 0.6 + sin(since * 4.1 + i * 2.1) * 0.4, 0.0)
	var shiver := 0.5 + 0.5 * sin(since * 41.0 + i * 5.0)
	match stage:
		1: return 0.012 * shiver * gust if i % 2 == 0 else 0.0
		2: return (0.10 * gust * gust + 0.015 * shiver * gust) * (1.0 if i % 3 != 1 else 0.3)
		3: return 0.34 * gust * (0.8 + 0.2 * shiver) * (1.0 if i % 3 != 1 else 0.45)
	return 0.0


func _raised(i: int, angle: float) -> Transform3D:
	var t := _at[i]
	var edge := t.origin + _half
	var way := 1.0 if (Basis(_hinge, 0.1) * -_half).y > (-_half).y else -1.0
	return turn(_hinge, angle * way, edge) * t


func move(dt: float) -> void:
	if stage < 4:
		for i in _at.size():
			var a := _lift(i)
			pieces.hold(i, _raised(i, a))
			if stage > 1 and i == 0:
				if a < 0.01 and _bang > 0.05:              # it slams back
					tap("tin", -14.0 + 7.0 * stage, rng.randf_range(0.7, 1.0), _at[i].origin)
					_bang = 0.0
				_bang = maxf(_bang, a)
		if not voice.playing:
			say("tin_flap", -12.0 + 4.0 * stage, rng.randf_range(0.9, 1.2))
		return
	for i in _at.size():
		if _gone.has(i):
			continue
		var s := since - 0.21 * absi(i - hangs) - 0.05
		if i == hangs:                                     # torn along three sides, it hangs down into the room and swings
			var swing := 1.05 * (1.0 - exp(-2.2 * maxf(s, 0.0)) * cos(5.0 * maxf(s, 0.0))) + 0.05 * sin(since * 2.1) * exp(-0.04 * since)
			pieces.hold(i, _raised(i, -swing))
		elif s > 0.0:
			var angle := 9.0 * s * s
			pieces.hold(i, _raised(i, angle))
			if angle > 0.9:
				_gone[i] = true
				pieces.let_go(i, wind.normalized() * rng.randf_range(4.0, 6.5) + Vector3(0, rng.randf_range(3.0, 5.0), 0), _hinge * rng.randf_range(4.0, 8.0) * (1.0 if along.z < 0.0 else -1.0) + Vector3(0, rng.randf_range(-2, 2), 0))
