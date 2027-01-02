class_name KvPortFar
extends Node3D
## The port as somebody sees it from a distance (chapter 70): ten parts of it, each joined into two meshes. A part near the eye
## is the real one with its hundreds of pieces, the others are these. Baked by tests/tools/kv_port_far_bake.tscn; bake again
## when the port changes.
##   var f := KvPortFar.new(); f.setup([nodes that are drawn near]); add_child(f); f.see(eye)

const DIR := "res://game/kv/world/quarter/far/"
const BOX := AABB(Vector3(-2, 0, 18), Vector3(110, 20, 211))
const PARTS := Vector2i(2, 5)
const FROM := 40.0                       ## m from a part
const BACK := 35.0                       ## and here the real one comes again
const FARTHER := 62.0                    ## m: from there the coarser of the two
const ROWS := 10                         ## one more part: the lane's neighbours (KvBackRows), for the island far away (W-5)
const ROWS_FROM := 120.0
const LOOKS_AGAIN := 40                  ## pictures: pieces may have been made meanwhile

var far := false                         ## all of it is
var parts := []                          ## [{far, nodes: its two meshes, hid: [[GeometryInstance3D, its layers]]}]
var rows: Node3D                         ## the real ones of ROWS
var _rows := []                          ## their far meshes
var _rows_box := AABB()
var _near: Array[Node] = []
var _n := 0
var ground := Callable()                 ## KvLanePlan.level, for KvSeen


## Which part a piece belongs to: where its middle is. −1: none.
static func part_of(at: Vector3) -> int:
	var b := BOX.grow(20.0)
	if not b.has_point(at):
		return -1
	var k := Vector2i(((Vector2(at.x, at.z) - Vector2(BOX.position.x, BOX.position.z)) / _size()).floor()).clamp(Vector2i.ZERO, PARTS - Vector2i.ONE)
	return k.y * PARTS.x + k.x


static func _size() -> Vector2:
	return Vector2(BOX.size.x, BOX.size.z) / Vector2(PARTS)


static func box_of(part: int) -> AABB:
	var s := _size()
	return AABB(BOX.position + Vector3(part % PARTS.x * s.x, 0, part / PARTS.x * s.y), Vector3(s.x, BOX.size.y, s.y))


func setup(near: Array[Node]) -> void:
	name = "PortFar"
	_near = near
	var files := []
	for i in PARTS.x * PARTS.y + 1:
		for what: String in ["things", "sheet", "coarse_things", "coarse_sheet"]:
			if ResourceLoader.exists("%s%s%d.res" % [DIR, what, i]):
				files.append("%s%s%d.res" % [DIR, what, i])
	var got := KvPressedMesh.all(files)
	for i in PARTS.x * PARTS.y + 1:
		var nodes := []
		for what: String in ["things", "sheet", "coarse things", "coarse sheet"]:
			var file := "%s%s%d.res" % [DIR, what.replace(" ", "_"), i]
			if not got.has(file):
				continue
			var m := MeshInstance3D.new()
			m.name = "%s %d" % [what, i]
			m.mesh = got[file]
			m.material_override = KvThings.material() if what.ends_with("things") else KvHouseSheet.material()
			if what.ends_with("things"):
				m.set_instance_shader_parameter("wet", 0.8)
				KvThings.outside(m, 0.6)
			else:
				m.set_instance_shader_parameter("under", Color(0.62, 0.58, 0.50, 0.25))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visible = false
			add_child(m)
			nodes.append(m)
		if i == ROWS:
			_rows = nodes
			for m: MeshInstance3D in nodes:
				_rows_box = m.get_aabb() if _rows_box.size == Vector3.ZERO else _rows_box.merge(m.get_aabb())
			break
		var box := box_of(i)                 # cranes stand higher
		for m: MeshInstance3D in nodes:
			box = box.merge(m.get_aabb())
		parts.append({"far": false, "nodes": nodes, "hid": [], "box": box})
	shine(1.0)


func also(n: Node) -> void:
	_near.append(n)
	_hide()


func shine(power: float) -> void:
	for m: MeshInstance3D in get_children():
		m.set_instance_shader_parameter("room_light", Color(KvQuarterLook.BULB, KvQuarterLook.GLOW * power))


static func away(eye: Vector3, box := BOX) -> float:
	return eye.distance_to(eye.clamp(box.position, box.end))


func see(eye: Vector3) -> void:
	_n += 1
	var new := _n % LOOKS_AGAIN == 0
	far = true
	var seen := KvSeen.from(eye, ground)
	if rows and not _rows.is_empty():
		var gone := away(eye, _rows_box) > ROWS_FROM - (8.0 if not rows.visible else 0.0)
		rows.visible = not gone
		for m: MeshInstance3D in _rows:
			m.visible = gone and not KvSeen.behind_land("rows", eye, _rows_box)
	for i in parts.size():
		var p: Dictionary = parts[i]
		var m_ := away(eye, box_of(i))
		var now := m_ > (BACK if p.far else FROM)
		var land := now and KvSeen.behind_land("far %d" % i, eye, p.box)      # a river bank, a hill
		far = far and now
		for m: MeshInstance3D in p.nodes:
			m.visible = now and not land and KvSeen.has(seen, "far %d" % i) and str(m.name).begins_with("coarse") == (m_ > FARTHER)
		if now == p.far:
			continue
		p.far = now
		if now:
			new = true
		else:
			for h: Array in p.hid:
				if is_instance_valid(h[0]):
					h[0].layers = h[1]
			p.hid.clear()
	if new:
		_hide()


## The real pieces of far parts aren't drawn.
func _hide() -> void:
	if not parts.any(func(p: Dictionary) -> bool: return p.far):
		return
	for n in _near:
		if not is_instance_valid(n):
			continue
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			if g.layers == 0:
				continue
			var i := part_of(g.global_transform * g.get_aabb().get_center())
			if i >= 0 and parts[i].far:
				parts[i].hid.append([g, g.layers])
				g.layers = 0
