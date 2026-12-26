class_name KvTrunks
extends Node3D
## What the fallen leave behind (chapter 67, D-1896): a tin trunk with a lantern on it, and in it their real things. It isn't
## nailed shut and hardly makes a sound; whoever is first takes what they want, the rest stays. It never stands in anybody's way.
## In the look of the gun that felled them, when that gun has one.

const COMES_S := 2.2                     ## s after the fall
const HOLD_S := 0.6
const APART := 0.75                      ## m between two of them
const SEEN_M := 25.0                     ## the thin light over it
const SEEN_S := 60.0
const MOST := 24
const SIZE := Vector3(0.83, 0.27, 0.45)

signal placed(d: Dictionary)
signal opened(d: Dictionary, by: String)

const CUT := 0.193                       ## m: here the lid begins
const HINGE := Vector3(0, CUT, -0.212)

static var _lines: QuadMesh
static var _halves := []

var all := []                            ## [{id, at, turn, look, node, open, bandage, wrap, coat, arm, rounds, spare, x, since}]
var arms: KvArms
var clothes: KvClothes
var _soon := []                          ## [s left, d]


func _process(dt: float) -> void:
	for d: Dictionary in all:
		if d.line and d.line.visible:
			d.since += dt
			d.line.transparency = clampf((float(d.since) - SEEN_S + 6.0) / 6.0, 0.35, 1.0)
			d.line.visible = d.since < SEEN_S


## Where one can stand: on a floor, beside the others, in no wall and no doorway. `doors`: their places.
func spot(from: Vector3, doors: Array) -> Vector3:
	var space := get_world_3d().direct_space_state
	for ring: float in [0.0, 0.75, 1.4, 2.0]:
		for i in (1 if ring == 0.0 else 8):
			var p := from + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * ring
			var down := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.7, p + Vector3.DOWN * 3.0, 1)
			var floor_ := space.intersect_ray(down)
			if floor_.is_empty() or floor_.normal.y < 0.8:
				continue
			p = floor_.position
			if ring > 0.0 and not space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.5, p + Vector3.UP * 0.5, 1)).is_empty():
				continue                             # behind a wall it would be somebody else's room
			if all.any(func(d: Dictionary) -> bool: return d.at.distance_to(p) < APART) or doors.any(func(q: Vector3) -> bool: return q.distance_to(p) < 0.95):
				continue
			var box := PhysicsShapeQueryParameters3D.new()
			box.shape = BoxShape3D.new()
			box.shape.size = Vector3(0.62, 0.34, 0.62)
			box.transform = Transform3D(Basis(), p + Vector3.UP * 0.30)
			box.collision_mask = 1
			if space.intersect_shape(box, 1).is_empty():
				return p
	return from


## `has`: {coat, arm, rounds, spare, x}. On a phone in a shared night it's empty: what's in it is told when it's open.
func put(at: Vector3, turn: float, has := {}, look := "") -> Dictionary:
	if all.size() >= MOST:                   # the oldest one that was emptied makes room
		for d: Dictionary in all:
			if d.open and d.node and not d.bandage:
				d.node.queue_free()
				d.node = null
				d.line = null
				d.lid = null
				break
	var n := Node3D.new()
	n.position = at
	n.rotation.y = turn
	var own := KvWakings.read(look)
	var lid: Node3D
	if own and "nest" in own.powers:         # its creature made it: no tin
		lid = KvGunLook.nest(own.kind, own.design)
		n.add_child(lid)
	else:
		var two := halves()
		var trunk := _of_tin(two[0])
		n.add_child(trunk)
		lid = _of_tin(two[1])
		lid.position = HINGE
		n.add_child(lid)
		KvShelters.only_near(lid, 60.0)
		KvShelters.only_near(trunk, 60.0)
	var lamp := KvThings.make("lantern")
	lamp.position = Vector3(SIZE.x / 2 + 0.16, 0.0, 0.06)      # beside it, so that the lid is free
	n.add_child(lamp)
	var line := MeshInstance3D.new()         # an invitation, and a trap
	line.mesh = _line()
	line.position = Vector3(SIZE.x / 2 + 0.16, 1.25, 0.06)
	line.transparency = 0.35
	line.visibility_range_end = SEEN_M
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(line)
	KvShelters.only_near(lamp, 60.0)
	add_child(n)
	var d := {"id": "trunk/%d" % all.size(), "at": at, "turn": turn, "look": look, "node": n, "lid": lid, "line": line, "size": SIZE, "for": "", "n": "", "open": false, "bandage": false, "wrap": null, "since": 0.0,
		"coat": str(has.get("coat", "")), "arm": str(has.get("arm", "")), "rounds": int(has.get("rounds", 0)), "spare": int(has.get("spare", 0)), "x": int(has.get("x", 0)), "back": has.get("back", {}), "holds": has.get("holds", [])}
	all.append(d)
	placed.emit(d)
	return d


## The lid goes up, and there lie the things themselves.
func open(d: Dictionary, by: String) -> void:
	if d.open:
		return
	d.open = true
	if d.line:
		d.line.visible = false
	var w := Transform3D(Basis(Vector3.UP, d.turn), d.at)
	if d.node:
		var t := create_tween()
		if d.lid is KvNest:
			t.tween_method((d.lid as KvNest).opens, 0.0, 1.0, 0.9)
		else:
			t.tween_property(d.lid, "rotation:x", -1.85, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(d.lid, "rotation:x", -1.74, 0.12)
	if d.coat != "":
		clothes.put(d.coat, w * Vector3(-0.18, 0.10, 0.02), d.turn + 0.06, true)
	if d.arm != "":
		var where := Transform3D(Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD), Vector3(-(KvArms.LONG[d.arm] - KvArms.BACK[d.arm]) / 2.0, 0.03, SIZE.z / 2 + 0.16)) if KvGuns.is_gun(d.arm) \
			else Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(-0.35, 0.03, SIZE.z / 2 + 0.12))
		var mine := arms.put(d.arm, w * where, int(d.x))      # before it, on the ground: a long gun fits into no trunk
		if KvGuns.is_gun(d.arm):
			mine.rounds = d.rounds
			mine.spare = d.spare
	if not d.back.is_empty():                # the second one lies behind the first
		var b: Dictionary = d.back
		var two := Transform3D(Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD) if KvGuns.is_gun(b.kind) else Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(-(KvArms.LONG[b.kind] - KvArms.BACK.get(b.kind, 0.0)) / 2.0, 0.03, SIZE.z / 2 + 0.36))
		var its := arms.put(b.kind, w * two, int(b.x))
		if KvGuns.is_gun(b.kind):
			its.rounds = b.rounds
			its.spare = b.spare
	d.wrap = KvThings.make("bandage")
	d.wrap.transform = Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.24, 0.12, 0.0))
	if d.node:
		d.node.add_child(d.wrap)
	d.bandage = true
	KvSupplies.lay(d, d.holds, func(i: int) -> Vector3: return Vector3(-0.30 + 0.115 * (i % 5), 0.045 if d.coat == "" else 0.13, -0.09 + 0.15 * (i / 5)))
	opened.emit(d, by)


func bandage(d: Dictionary) -> bool:
	if not d.bandage:
		return false
	d.bandage = false
	d.wrap.queue_free()
	d.wrap = null
	return true


func of(id: String) -> Dictionary:
	for d: Dictionary in all:
		if d.id == id:
			return d
	return {}


func options(life: float, room := func(_k: String) -> bool: return false) -> Array:
	var out := []
	for d: Dictionary in all:
		if not d.open:
			out.append({"id": d.id, "at": d.at + Vector3.UP * 0.25, "verb": "trunk", "reach": 1.9, "hold": HOLD_S, "first": 1, "piece": d})
		elif d.bandage and life < 85.0:
			out.append({"id": "roll/" + str(d.id), "at": Transform3D(Basis(Vector3.UP, d.turn), d.at) * Vector3(0.24, 0.2, 0), "verb": "bandage", "reach": 1.9, "hold": KvCrates.BANDAGE_S, "first": 1, "piece": d})
		elif d.bandage and room.call("wrap"):
			out.append({"id": "pick/%s/wrap" % d.id, "at": Transform3D(Basis(Vector3.UP, d.turn), d.at) * Vector3(0.24, 0.2, 0), "verb": "bandage", "reach": 1.9, "hold": 0.22, "first": 1, "piece": d, "kind": "wrap"})
		if d.open:
			out.append_array(KvSupplies.options(d, room))
	return out


## The nearest shut one, for whoever has less than they need.
func nearest(to: Vector3, far: float) -> Dictionary:
	var best := {}
	for d: Dictionary in all:
		if not d.open and d.at.distance_to(to) < far:
			far = d.at.distance_to(to)
			best = d
	return best


func holding(at: Vector3) -> bool:
	return all.any(func(d: Dictionary) -> bool: return d.open and Vector2(d.at.x - at.x, d.at.z - at.z).length() < 0.75 and absf(d.at.y - at.y) < 0.6)


static func _line() -> QuadMesh:
	if _lines == null:
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.72, 0.34, 0.0))
		g.set_color(1, Color(1.0, 0.72, 0.34, 0.75))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_from = Vector2(0, 0)
		t.fill_to = Vector2(0, 1)
		t.width = 4
		t.height = 64
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.albedo_texture = t
		_lines = QuadMesh.new()
		_lines.size = Vector2(0.035, 2.0)
		_lines.material = m
	return _lines


static func _of_tin(m: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	for i in m.get_surface_count():
		n.set_surface_override_material(i, KvThings.material())
	return n


## The tin trunk of the houses, cut open where its lid begins, with the dark inside a shut one never shows. [body, lid]
static func halves() -> Array:
	if not _halves.is_empty():
		return _halves
	var from := KvThings.shape("trunk")
	var a := from.surface_get_arrays(0)
	var format := from.surface_get_format(0)
	var many: int = a[Mesh.ARRAY_VERTEX].size()
	var steps := {}                          # how many numbers of each kind belong to one corner
	for k in Mesh.ARRAY_INDEX:
		if a[k] != null and a[k].size() > 0:
			steps[k] = a[k].size() / many
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var out := [[], []]                      # corners as [i, j, how far from i to j]
	for i in range(0, ix.size(), 3):
		var t := [ix[i], ix[i + 1], ix[i + 2]]
		for side in 2:
			var poly := []
			for k in 3:
				var p: int = t[k]
				var q: int = t[(k + 1) % 3]
				var hp := (v[p].y - CUT) * (1.0 if side == 1 else -1.0)
				var hq := (v[q].y - CUT) * (1.0 if side == 1 else -1.0)
				if hp >= 0.0:
					poly.append([p, p, 0.0])
				if hp * hq < 0.0:
					poly.append([p, q, hp / (hp - hq)])
			for k in range(1, poly.size() - 1):
				out[side].append_array([poly[0], poly[k], poly[k + 1]])
	for side in 2:
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		for k: int in steps:
			var into: Variant = a[k].duplicate()
			into.resize(0)
			for c: Array in out[side]:
				for s in int(steps[k]):
					var one: Variant = a[k][int(c[0]) * int(steps[k]) + s]
					var two: Variant = a[k][int(c[1]) * int(steps[k]) + s]
					if k == Mesh.ARRAY_VERTEX and side == 1:
						one -= HINGE
						two -= HINGE
					into.append(one if c[2] == 0.0 or not (one is float or one is Vector3 or one is Vector2 or one is Color) else lerp(one, two, c[2]))
			b[k] = into
		var m := ArrayMesh.new()
		var custom := 0
		for i in 4:
			custom |= format & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + i * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, custom)
		_inside(m, side == 1)
		_halves.append(m)
	return _halves


## Bare tin from within: four walls and a floor, or the lid's own ceiling.
static func _inside(m: ArrayMesh, lid: bool) -> void:
	var b := KvBuild.new()
	var tin := Color(0.115, 0.120, 0.125, 0.62)
	var w := SIZE.x / 2 - 0.018
	var d := 0.196
	b.uv2 = Vector2(KvBuild.METAL, 0)
	if lid:
		b.box(KvBuild.at(Vector3(0, 0.052, 0.212)), Vector3(w * 2, 0.006, d * 2), tin)
		for s: float in [-1.0, 1.0]:
			b.box(KvBuild.at(Vector3(w * s, 0.026, 0.212)), Vector3(0.006, 0.052, d * 2), tin)
			b.box(KvBuild.at(Vector3(0, 0.026, 0.212 + d * s)), Vector3(w * 2, 0.052, 0.006), tin)
	else:
		b.box(KvBuild.at(Vector3(0, 0.030, 0)), Vector3(w * 2, 0.006, d * 2), tin)
		for s: float in [-1.0, 1.0]:
			b.box(KvBuild.at(Vector3(w * s, CUT / 2 + 0.012, 0)), Vector3(0.006, CUT - 0.024, d * 2), tin)
			b.box(KvBuild.at(Vector3(0, CUT / 2 + 0.012, d * s)), Vector3(w * 2, CUT - 0.024, 0.006), tin)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.lists())
