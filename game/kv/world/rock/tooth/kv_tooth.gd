class_name KvTooth
extends Node3D
## The rock of level 25, made again (K-42, contracts/mountain.md): body, pieces that break, the wreck, all from rock_ways.json and
## the clock. No chance in it, so a server and every phone have the same rock.
##   var t := KvTooth.put(rock.body); then each moment t.stand(s), s = seconds since the great storm began
## In metres from the rock's middle: x towards the quay, y over its foot, z south.

const PATH := "res://game/kv/survive/news/rock_ways.json"
const LUMPS := 8
const SLIDE_S := 3.0
const TIPS := 4.0                        ## degrees that the wreck leans over more while it warns

## Broken boulders where there is room (O-4), to kneel behind: which one, where on its floor, turned (°). Off every way up, off the
## fire, and off the side of the top where the last people stand (KvLastHall.place).
const BOULDERS := [
	[0, Vector3(20.2, 0, 2.6), 82.0], [1, Vector3(19.8, 0, -2.4), 97.0],
	[1, Vector3(3.2, 30, 2.2), -20.0], [0, Vector3(2.8, 30, -2.4), 195.0], [0, Vector3(-2.3, 30, 3.7), 12.0]]
const WIDE := [Rect2(-1.46, -0.62, 2.84, 1.34), Rect2(-1.18, -0.62, 1.92, 1.38)]      ## what each covers before it's turned

static var _plan: Dictionary
static var _legs: Array = []

var pieces := {}                         ## name → AnimatableBody3D: piece_ledge, piece_wreck, piece_mast


static func plan() -> Dictionary:
	if _plan.is_empty():
		_plan = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _plan


static func piece(n: String) -> Dictionary:
	for p: Dictionary in plan().pieces:
		if p.name == n:
			return p
	return {}


## Puts the rock's shapes into a body that moves with it, and its pieces below that.
static func put(body: PhysicsBody3D) -> KvTooth:
	var t := KvTooth.new()
	t.name = "Tooth"
	body.add_child(t)
	for i in LUMPS:
		var m: ArrayMesh = load("res://game/kv/world/rock/tooth/tooth_%d.res" % i)
		body.add_child(t._shape(m))
		t.add_child(t._look(m, "tooth_%d" % i))
	for i in BOULDERS.size():
		var m: ArrayMesh = load("res://game/kv/world/rock/tooth/boulder%d_0.res" % BOULDERS[i][0])
		var c := t._shape(m)
		var l := t._look(m, "boulder_%d" % i)
		c.transform = _lies(i)
		l.transform = c.transform
		body.add_child(c)
		t.add_child(l)
	t._piece("piece_ledge", load("res://game/kv/world/rock/tooth/ledge_0.res"), body.collision_layer)
	t._piece("piece_wreck", KvWreckShape.mesh(plan().wreck), body.collision_layer)
	t._piece("piece_mast", _pole(), body.collision_layer)
	t.stand(-1.0)
	return t


static func _lies(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(BOULDERS[i][2])), BOULDERS[i][1])


## For KvHiding: [what it covers (x, z), its floor] of each boulder, with the rock's middle and foot at `at`.
static func low_things(at: Vector3) -> Array:
	var out := []
	for i in BOULDERS.size():
		var w: Rect2 = WIDE[BOULDERS[i][0]]
		var box := _lies(i) * AABB(Vector3(w.position.x, 0, w.position.y), Vector3(w.size.x, 1, w.size.y))
		out.append([Rect2(at.x + box.position.x, at.z + box.position.z, box.size.x, box.size.z), at.y + BOULDERS[i][1].y])
	return out


func _shape(m: ArrayMesh) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = m.create_trimesh_shape()
	(c.shape as ConcavePolygonShape3D).backface_collision = true
	return c


func _look(m: ArrayMesh, n: String) -> MeshInstance3D:
	var l := MeshInstance3D.new()
	l.name = n
	l.mesh = m
	return l


func _piece(n: String, m: ArrayMesh, layer: int) -> void:
	var b := AnimatableBody3D.new()
	b.name = n
	b.sync_to_physics = false
	b.collision_layer = layer
	b.add_child(_look(m, "look"))
	b.add_child(_shape(m))
	add_child(b)
	pieces[n] = b


## The broken mast that leans from the rocks to the hole in the stern.
static func _pole() -> ArrayMesh:
	var c := climb("fallen_mast")
	var a := Vector3(c.foot[0], c.foot[1] - 0.6, c.foot[2])
	var b := Vector3(c.head[0], c.head[1], c.head[2])
	b += (b - a).normalized() * 1.2
	var k := KvBuild.new()
	var down := Vector3(0, -0.24, 0)         # hands and feet are on top of it
	k.uv2 = Vector2(KvBuild.WOOD, 0)
	k.rod([a + down, b + down], 0.22, Color(1, 0, 0, 1), 7)        # squared timber, for kv_wreck.gdshader
	return k.mesh(null)


static func climb(n: String) -> Dictionary:
	for c: Dictionary in plan().climbs:
		if c.name == n:
			return c
	return {}


# ---------------------------------------------------------------- where its floors are

## The height of the floor that one stands on at a point (x, z), when one's feet are about at y. INF: no way passes here.
## Rock only: the wreck moves, see wreck_floor(). The same sum as carve.py's blend(), so mesh, server and computer players agree.
static func floor_at(x: float, y: float, z: float) -> float:
	var sum := 0.0
	var much := 0.0
	var room: float = plan().room
	for l: Array in _stone():
		var ab := Vector2(l[1].x - l[0].x, l[1].z - l[0].z)
		var from := Vector2(x - l[0].x, z - l[0].z)
		var t := clampf(from.dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
		var side := from.distance_to(ab * t)
		var h := lerpf(l[0].y, l[1].y, t)
		if side < l[2] + room and y - h < l[3] + 0.6 and y - h > -1.7:
			var w := 1.0 / (side * side + 0.02) ** 2
			sum += w * h
			much += w
	if Vector2(x, z).length() < float(plan().flat) and y > float(plan().top) - 1.7:
		return plan().top
	return sum / much if much > 0.0 else INF


## The same on board, `s` seconds into the storm, for a point in the rock's metres.
static func wreck_floor(p: Vector3, s: float) -> float:
	var to := wreck_at(s)
	var on := to.affine_inverse() * p
	var h: Dictionary = plan().wreck
	var best := INF
	for y: float in [h.hold, h.tween, h.deck, h.deck + 9.0]:
		if on.y > y - 0.6 and on.y < y + 1.9:
			best = (to * Vector3(on.x, y, on.z)).y
	return best


## [from, to, half as wide, how tall] of every stretch whose floor is stone.
static func _stone() -> Array:
	if _legs.is_empty():
		for l: Array in plan().legs:
			_legs.append([Vector3(l[0][0], l[0][1], l[0][2]), Vector3(l[1][0], l[1][1], l[1][2]), l[2], l[3]])
	return _legs


# ---------------------------------------------------------------- the clock

## Where the wreck is, `s` seconds into the storm: from its own metres to the rock's.
static func wreck_at(s: float) -> Transform3D:
	var h: Dictionary = plan().wreck
	var p := piece("piece_wreck")
	var turn := Basis(Vector3.RIGHT, deg_to_rad(h.pitch)) * Basis(Vector3.BACK, deg_to_rad(h.roll))
	var at := Vector3(h.at[0], h.at[1], h.at[2])
	var k := smoothstep(0.0, 1.0, clampf((s - p.slides) / SLIDE_S, 0.0, 1.0))
	at += Vector3(h.slides[0], h.slides[1], h.slides[2]) * k
	var warn := smoothstep(p.warns, p.falls, s)
	turn = Basis(Vector3.BACK, -deg_to_rad(TIPS) * warn * warn) * turn       # it leans out, away from the rock
	var f := maxf(s - p.falls, 0.0)
	if f > 0.0:
		at += Vector3(2.2 * f + 0.5 * f * f, -0.5 * 9.81 * f * f, 0)
		turn = Basis(Vector3(0.18, 0, -1).normalized(), 0.20 * f * f) * turn
	return Transform3D(turn, at)


## Can one stand on this piece now? "rest", "warns" (it holds, but not for long), "falls" (no body any more), "gone".
static func state(n: String, s: float) -> String:
	if n == "piece_mast":
		var at: float = climb("fallen_mast").breaks_at
		return "rest" if s < at - 4.0 else "warns" if s < at else "falls" if s < at + 4.0 else "gone"
	var p := piece(n)
	return "rest" if s < p.warns else "warns" if s < p.falls else "falls" if s < p.falls + 5.0 else "gone"


## All pieces as they are at this moment.
func stand(s: float) -> void:
	for n: String in pieces:
		var b: AnimatableBody3D = pieces[n]
		var how := state(n, s)
		b.visible = how != "gone"
		var on := how in ["rest", "warns"]
		var c: CollisionShape3D = b.get_child(1)
		if c.disabled == on:
			c.disabled = not on
		if n == "piece_wreck":
			b.transform = wreck_at(s)
			continue
		var from: float = piece(n).falls if n == "piece_ledge" else climb("fallen_mast").breaks_at
		var f := maxf(s - from, 0.0)
		var shake := 0.012 if how == "warns" else 0.0
		b.position = Vector3(sin(s * 61.0) * shake, -0.5 * 9.81 * f * f, sin(s * 47.0) * shake + 1.4 * f)
		b.rotation = Vector3(0.25 * f * f, 0, 0.1 * f)
