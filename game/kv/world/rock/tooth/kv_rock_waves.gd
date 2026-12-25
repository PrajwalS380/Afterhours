class_name KvRockWaves
extends RefCounted
## The waves that strike the rock of level 25 while people climb it (chapter 64: the lower ledges are washed until 30 s before the end).
## Only place and time, always the same: server, computers and every phone know the same waves. KvToothLook draws them.
##   KvRockWaves.all() → [{when, at, way, wide, over, sweeps}]     s into the storm, rock's metres
##   KvRockWaves.push(p, s) → Vector3                              m/s with which the water pushes there at that moment; ZERO: dry

const FROM := 57.0
const TO := 92.0                         ## after this they reach no way any more
const EVERY := 4.2
const DRAWS := 1.6                       ## s before a strike the sea draws back, and one hears it: time to stand still
const WASHES := 0.55                     ## s from the strike until the water is on the ledge
const LASTS := 1.1                       ## s that it runs over it

## [where it strikes, which way the water goes on, half as wide along the rock, m above the way that it reaches]
const SITES := [
	[Vector3(17.6, 0.6, 9.6), Vector3(-0.88, 0, -0.47), 3.2, 2.2],
	[Vector3(17.6, 0.8, -9.6), Vector3(-0.94, 0, 0.34), 3.0, 2.0],
	[Vector3(11.6, 3.0, 17.0), Vector3(-0.44, 0, -0.90), 3.6, 2.4],
	[Vector3(6.2, 4.6, 19.8), Vector3(-0.10, 0, -0.99), 3.0, 1.8]]

static var _all := []


static func all() -> Array:
	if _all.is_empty():
		var i := 0
		var s := FROM
		while s < 150.0:
			var a: Array = SITES[i % SITES.size()]
			_all.append({"when": s, "at": a[0], "way": a[1], "wide": a[2], "over": a[3], "sweeps": s < TO})
			i += 1
			s += EVERY + 0.7 * sin(i * 2.3)
	return _all


## The last one that began, or nothing: one that only draws back counts too.
static func now(s: float) -> Dictionary:
	var out := {}
	for w: Dictionary in all():
		if s >= w.when - DRAWS and s < w.when + 3.4:
			out = w
	return out


static func push(p: Vector3, s: float) -> Vector3:
	for w: Dictionary in all():
		var t: float = s - w.when - WASHES
		if not w.sweeps or t < 0.0 or t > LASTS:
			continue
		var from := p - (w.at as Vector3)
		var along: Vector3 = (w.way as Vector3).cross(Vector3.UP)
		if absf(from.dot(along)) > w.wide or absf(from.dot(w.way)) > 3.2 or from.y < -2.0 or from.y > w.over:
			continue
		# in with the wave, and harder out again with what runs back
		return (w.way as Vector3) * (2.6 if t < 0.35 else -2.2 * (1.0 - (t - 0.35) / (LASTS - 0.35)))
	return Vector3.ZERO
