extends RefCounted
## How KvTowns looked for a way until LB-10: every wall of the street for every point. The quick one must find the same.

## The nearest place on the net to which one can step from here without a wall between.
static func _cell(p: Vector2, kind := 0) -> Vector2i:
	var n := KvTowns.net(kind)
	var c := Vector2i(((p - n.offset) / KvTowns.CELL).round()).clamp(Vector2i.ZERO, n.region.size - Vector2i.ONE)
	if not n.is_point_solid(c) and _step_to(p, n.get_point_position(c), kind):
		return c
	var near := []
	for i in range(-12, 13):
		for j in range(-12, 13):
			var k := c + Vector2i(i, j)
			if n.is_in_boundsv(k) and not n.is_point_solid(k):
				near.append([n.get_point_position(k).distance_squared_to(p), k])
	near.sort()
	for q: Array in near:
		if _step_to(p, n.get_point_position(q[1]), kind):
			return q[1]
	return near[0][1] if not near.is_empty() else Vector2i(-1, -1)


## Does a body fit through, once it has left what it touches now?
static func _step_to(a: Vector2, b: Vector2, kind := 0) -> bool:
	var line := Rect2(a, Vector2.ZERO).expand(b).grow(0.3)
	for q: Array in KvTowns._low[kind]:
		if line.intersects(q[0]):
			var r: Rect2 = (q[0] as Rect2).grow(0.24)
			for k in 9:
				if r.has_point(a.lerp(b, k / 8.0)) and not r.has_point(a):
					return false
			if (q[0] as Rect2).has_point(a.lerp(b, 0.5)):
				return false
	return true


## Nothing between them, in the street's own metres?
static func clear(a: Vector2, b: Vector2, kind := 0) -> bool:
	var n := KvTowns.net(kind)
	var many := ceili(a.distance_to(b) / 0.2)
	for k in many + 1:
		var c := Vector2i(((a.lerp(b, float(k) / maxi(many, 1)) - n.offset) / KvTowns.CELL).round())
		if not n.is_in_boundsv(c) or n.is_point_solid(c):
			return false
	return true


## Both ends included. Empty: there is none.
static func way(t: Dictionary, from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := KvTowns._own(t, from)
	var b := KvTowns._own(t, to)
	var kind: int = t.kind
	if clear(a, b, kind):
		return PackedVector2Array([from, to])
	var ca := _cell(a, kind)
	var cb := _cell(b, kind)
	if ca.x < 0 or cb.x < 0:
		return PackedVector2Array()
	var raw := KvTowns.net(kind).get_point_path(ca, cb)
	if raw.is_empty():
		return PackedVector2Array()
	var out := PackedVector2Array([from])
	var i := 0
	while i < raw.size() - 1:
		var far := i + 1
		for step: int in [64, 48, 32, 20, 12, 8, 6, 4, 2]:
			if i + step < raw.size() and clear(raw[i], raw[i + step], kind) and _easy(raw, i, step, kind):
				far = i + step
				break
		out.append(KvTowns._out(t, raw[far]))
		i = far
	out.append(to)
	return out


## The straight line may not hug a corner that the found way kept away from.
static func _easy(raw: PackedVector2Array, i: int, step: int, kind: int) -> bool:
	var tight := 0
	var was := 0
	for k in step + 1:
		tight += 1 if KvTowns.net(kind).get_point_weight_scale(_cell(raw[i].lerp(raw[i + step], float(k) / step), kind)) > 1.0 else 0
		was += 1 if KvTowns.net(kind).get_point_weight_scale(_cell(raw[i + k], kind)) > 1.0 else 0
	return tight <= was + 1
