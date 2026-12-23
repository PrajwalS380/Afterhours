class_name KvRoom
extends Node3D
## Your room, 3-A in D'Souza Building (K-13, chapters 44 and 47): 14 floor boards, one of them loose over a hole, what stands
## here today, and what stood here eleven years ago. Both are loaded from the start, so `past(true)` needs one frame.
##   lane.room.feet = func() -> Array: return [walker.body.global_position]       # the third board gives under them
##   lane.room.past(true)                    # the watch scene
##   lane.room.open(0…1)                     # the loose board turns over and lies beside its hole
##   lane.room.flash(0…1)                    # lightning through both windows
##   lane.room.evidence("wax", "left")       # what this case has on the board or below it
## It's a child of the house: x from its small side, y = 0 is this floor, -z into the depth.

signal creaked(at: Vector3, share: float)        ## the loose board went down: for the sound

const DIR := "res://game/kv/world/room/"
const HOUSE := "N3"
const FLOOR := 9.0                       ## above the ground floor
const BOARDS := 14
const WIDE := 0.24
const LOOSE := 2                         ## the third from the lane window
const THICK := 0.022
const GAP := 0.0028
const GIVES := 0.0055                    ## m that it goes down under a grown person
const NEAR := 16.0                       ## m from which its things are drawn
const LAMP := Vector3(5.98, 1.02, -3.45)

var told: Dictionary
var feet := Callable()                   ## → Array of Vector3 in the world: who stands in this room
var old := false                         ## eleven years ago
var now: Array[MeshInstance3D] = []
var then: Array[MeshInstance3D] = []
var board := Node3D.new()                ## the loose piece turns round its edge towards the room
var hole: MeshInstance3D
var given := 0.0                         ## 0…1: how far it's down
var opened := 0.0
var lamp := OmniLight3D.new()            ## the oil lamp of that night
var house: KvHouse
var _sky: Array[Light3D] = []            ## lightning: through the lane window with its bars, through the back window, and what the walls throw back
var _floor: Array[MeshInstance3D] = []
var _lean := 0.0
var _speed := 0.0
var _stands := Vector3.ZERO
var _marks := {}                         ## wax_left, wax_right, lever, knot, pin
var _coats := PackedVector4Array()       ## as painted today
var _lists := PackedVector4Array()
var _which := -1                         ## the list of this room


static func make(in_: KvHouse) -> KvRoom:
	var r := KvRoom.new()
	r.name = "Room"
	r.house = in_
	r.position.y = FLOOR
	in_.add_child(r)
	return r


func _init() -> void:
	told = JSON.parse_string(FileAccess.get_file_as_string(DIR + "room.json"))
	for n: String in told.pieces:
		var time := n.get_slice("_", 0)
		if time in ["now", "then"]:
			var m := _piece(n, 0.3 if time == "now" else 0.1)
			add_child(m)
			(now if time == "now" else then).append(m)
	var span: Array = told.board.x
	var d: Array = told.board.d
	hole = _piece("hole", 0.6)
	hole.position = Vector3((span[0] + span[1]) * 0.5, -THICK - told.board.deep, -(d[0] + d[1]) * 0.5)
	add_child(hole)
	for i in BOARDS:
		for part: Array in [[told.room[0], span[0]], [span[1], told.room[1]]] if i == LOOSE else [[told.room[0], told.room[1]]]:
			_lay(i, part[0], part[1], self, Vector3.ZERO)
	var edge := _edge(LOOSE + 1)
	board.position = Vector3((span[0] + span[1]) * 0.5, 0, -edge)
	add_child(board)
	_lay(LOOSE, span[0] + 0.0015, span[1] - 0.0015, board, board.position)
	_add_marks()
	lamp.position = LAMP
	lamp.light_color = Color(1.0, 0.68, 0.36)
	lamp.light_energy = 0.8
	lamp.omni_range = 5.0
	lamp.visible = false
	add_child(lamp)
	for q: Array in [[Vector3(4.6, 3.5, 2.6), Vector3(6.3, 0.0, -1.5), 26.0], [Vector3(5.5, 3.4, -5.9), Vector3(4.5, 0.2, -2.2), 24.0]]:
		var s := SpotLight3D.new()
		s.look_at_from_position(q[0], q[1])
		s.spot_angle = q[2]
		s.spot_range = 9.0
		s.spot_attenuation = 0.4
		s.shadow_enabled = true
		s.shadow_blur = 0.4
		_sky.append(s)
	var back := OmniLight3D.new()
	back.position = Vector3(5.8, 1.3, -1.9)
	back.omni_range = 5.0
	back.omni_attenuation = 0.4
	_sky.append(back)
	for s in _sky:
		s.light_color = Color(0.70, 0.82, 1.0)
		add_child(s)
	flash(0.0)
	_show()


func _piece(n: String, dust: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = load(DIR + "shapes/" + n + ".res")
	for i in m.mesh.get_surface_count():
		m.set_surface_override_material(i, KvThings.material(m.mesh.surface_get_name(i) == "glass"))
	m.set_instance_shader_parameter("dust", dust)
	return m


# ---------------------------------------------------------------- the floor

## Where board `i` begins, in metres from the lane's side.
func _edge(i: int) -> float:
	return told.room[2] + (told.room[3] - told.room[2] - BOARDS * WIDE) * 0.5 + i * WIDE


## Which board somebody stands on: 0 lies below the lane window, -1 is outside. The third is 2.
func board_at(world: Vector3) -> int:
	var p := to_local(world) if is_inside_tree() else world
	if p.x < told.room[0] or p.x > told.room[1] or absf(p.y) > 0.3:
		return -1
	var i := floori((-p.z - _edge(0)) / WIDE)
	return i if i >= 0 and i < BOARDS else -1


## On the piece that is loose?
func on_loose(world: Vector3) -> bool:
	var p := to_local(world) if is_inside_tree() else world
	return board_at(world) == LOOSE and p.x > told.board.x[0] - 0.04 and p.x < told.board.x[1] + 0.04


## One board from x0 to x1: a top with worn edges, two sides, two ends, and below what nobody painted.
func _lay(i: int, x0: float, x1: float, to: Node3D, from: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chance := RandomNumberGenerator.new()
	chance.seed = 41 + i * 7
	var y := chance.randf_range(-0.0012, 0.0)
	var a := _edge(i) + GAP * 0.5
	var b := _edge(i + 1) - GAP * 0.5
	var e := 0.0035
	var slip := chance.randf_range(0.0, 3.0)
	var steps := maxi(1, roundi((x1 - x0) / 0.2))
	# across: how deep, how high, which way it looks
	var ring := [[a, y - THICK, Vector3(0, 0, 1)], [a, y - e, Vector3(0, 0, 1)], [a + e, y, Vector3.UP], [b - e, y, Vector3.UP], [b, y - e, Vector3(0, 0, -1)], [b, y - THICK, Vector3(0, 0, -1)]]
	for k in steps:
		var xa := lerpf(x0, x1, float(k) / steps)
		var xb := lerpf(x0, x1, float(k + 1) / steps)
		for q in 5:
			for c: Array in [[xa, q], [xb, q + 1], [xb, q], [xa, q], [xa, q + 1], [xb, q + 1]]:
				var r: Array = ring[c[1]]
				_corner(st, Vector3(c[0], r[1], -r[0]) - from, r[2], c[0] + slip, r[0] - _edge(0), _look(c[0], r[0]))
	for s: Array in [[x0, Vector3.LEFT], [x1, Vector3.RIGHT]]:
		var q := [Vector3(s[0], y - THICK, -a), Vector3(s[0], y - e * 0.4, -a), Vector3(s[0], y - e * 0.4, -b), Vector3(s[0], y - THICK, -b)]
		for j: int in [0, 1, 2, 0, 2, 3] if s[1] == Vector3.RIGHT else [0, 2, 1, 0, 3, 2]:
			_corner(st, q[j] - from, s[1], q[j].y * 4.0, -q[j].z - _edge(0), Color(1, 0.35, 0, 1))
	if to == board:
		var q := [Vector3(x0, y - THICK, -a), Vector3(x0, y - THICK, -b), Vector3(x1, y - THICK, -b), Vector3(x1, y - THICK, -a)]
		for j: int in [0, 2, 1, 0, 3, 2]:
			_corner(st, q[j] - from, Vector3.DOWN, q[j].x + slip + 1.3, -q[j].z - _edge(0), Color(1, 0.42, 0, 1))
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _wood()
	to.add_child(m)
	_floor.append(m)


static var _boards: ShaderMaterial
static func _wood() -> ShaderMaterial:
	if _boards == null:
		_boards = KvSurfaces.material("boards", false, true)
		_boards.set_shader_parameter("painted", true)
	return _boards


static func _corner(st: SurfaceTool, at: Vector3, out: Vector3, u: float, v: float, look: Color) -> void:
	st.set_normal(out)
	st.set_uv(Vector2(u, v))
	st.set_color(look)
	st.add_vertex(at)


## Sheltered from rain. Dirt lies where no broom comes, feet made a way from the door to the table and to the stove.
func _look(x: float, d: float) -> Color:
	var dirt := 0.12
	for t: Dictionary in told.now:
		if t.low[1] < 0.2 and t.high[1] > 0.2:
			var dx := maxf(maxf(float(t.low[0]) - x, x - float(t.high[0])), 0.0)
			var dz := maxf(maxf(-float(t.high[2]) - d, d + float(t.low[2])), 0.0)
			dirt = maxf(dirt, 0.75 * smoothstep(0.16, -0.02, Vector2(dx, dz).length()))
	dirt = maxf(dirt, 0.5 * smoothstep(0.14, 0.0, minf(minf(x - told.room[0], told.room[1] - x), minf(d - told.room[2], told.room[3] - d))))
	var worn := 0.0
	for way: Array in [[Vector2(3.7, 1.65), Vector2(6.2, 2.6)], [Vector2(6.2, 2.6), Vector2(7.4, 2.8)], [Vector2(4.8, 2.0), Vector2(4.75, 3.4)]]:
		worn = maxf(worn, smoothstep(0.45, 0.05, Vector2(x, d).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, d), way[0], way[1]))))
	return Color(1.0, dirt * (1.0 - worn * 0.6), worn * 0.8, 1.0)


# ---------------------------------------------------------------- the third board

func _add_marks() -> void:
	for n: String in ["wax_left", "wax_right", "lever", "knot", "pin"]:
		_marks[n] = _piece(n, 0.0)
	for n: String in ["wax_left", "wax_right"]:                # on its underside
		_marks[n].transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(-0.06, -THICK - 0.0008, WIDE * 0.5))
		board.add_child(_marks[n])
	board.add_child(_marks.lever)
	_marks.knot.position = hole.position + Vector3(0.22, 0.004, 0)
	_marks.pin.position = Vector3(6.94, 0.0004, -_edge(4))
	add_child(_marks.knot)
	add_child(_marks.pin)
	evidence("", "")


## What a hand left here in this case: "wax", "lever", "knot" or "" and "left", "right" or "". `red_pin`: the tailor's pin between two boards.
func evidence(does: String, hand: String, red_pin := false) -> void:
	_marks.wax_left.visible = does == "wax" and hand != "right"
	_marks.wax_right.visible = does == "wax" and hand == "right"
	_marks.lever.visible = does == "lever"
	_marks.lever.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-0.30 if hand == "left" else 0.30, 0.0006, WIDE - GAP * 0.5))
	_marks.knot.visible = does == "knot"
	_marks.pin.visible = red_pin


## 0: it lies in its place. 1: it lies upside down beside the hole, and you see its other side.
func open(share: float) -> void:
	opened = clampf(share, 0.0, 1.0)
	_place()


func _place() -> void:
	if _stands == Vector3(given, opened, _lean):              # what doesn't move keeps its lamps
		return
	_stands = Vector3(given, opened, _lean)
	board.rotation = Vector3(PI * smoothstep(0.0, 1.0, opened), 0, 0)
	board.position.y = -given * GIVES * (1.0 - opened)
	board.rotate_object_local(Vector3.BACK, _lean * given * 0.010 * (1.0 - opened))


## Everything in the old night stands open until somebody presses the board back: that board is the director's then.
func _process(dt: float) -> void:
	step(dt)


## Only this board moves: down fast under a foot, up again with a small shiver.
func step(dt: float) -> void:
	var weight := 0.0
	if opened == 0.0 and not old and feet.is_valid():
		for p: Vector3 in feet.call():
			if on_loose(p):
				weight = 1.0
				_lean = clampf((to_local(p).x - board.position.x) / 0.4, -1.0, 1.0) * -1.0
	if weight > 0.0 and given < 0.3 and _speed <= 0.0:
		creaked.emit(board.global_position, 1.0)
	_speed += ((weight - given) * 900.0 - _speed * 34.0) * minf(dt, 0.02)
	given = clampf(given + _speed * minf(dt, 0.02), -0.06, 1.1)
	if weight == 0.0 and absf(given) < 0.002 and absf(_speed) < 0.02:
		given = 0.0
		_speed = 0.0
	_place()


# ---------------------------------------------------------------- eleven years ago

## The other time, in the frame in which it's called: other things, the coat of paint from before, a door where there's none today.
func past(on: bool) -> void:
	old = on
	_show()
	if house == null or house.walls == null:
		return
	if _which < 0:
		_which = int(told_list(house))
		_coats = house.walls.get_shader_parameter("coats")
		_lists = house.walls.get_shader_parameter("coat_lists")
	var coats := _coats.duplicate()
	var lists := _lists.duplicate()
	if on:                                                    # what was painted since then isn't there yet
		for k in 4:
			coats[_which * 5 + k] = _coats[_which * 5 + k + 1]
		lists[_which].x -= 1.0
	house.walls.set_shader_parameter("coats", coats)
	house.walls.set_shader_parameter("coat_lists", lists)
	house.finest = on                                         # also on a weak phone: its plainer house knows only today's paint


static func told_list(h: KvHouse) -> int:
	return h.told.painted["0.3.a"]


## Lightning. Nothing is drawn or thrown a shadow for while it's 0.
func flash(share: float) -> void:
	for k in _sky.size():
		_sky[k].visible = share > 0.0
		_sky[k].light_energy = [14.0, 9.0, 0.35][k] * share
		_sky[k].set("omni_range" if _sky[k] is OmniLight3D else "spot_range", (5.0 if _sky[k] is OmniLight3D else 9.0) if share > 0.0 else 0.01)


func _show() -> void:
	for m in now:
		m.visible = not old
	for m in then:
		m.visible = old
	lamp.visible = old
	lamp.omni_range = 5.0 if old else 0.01
	board.visible = not old                                   # that night it's in somebody's hands (KvPast)


## Draws it only for somebody near, with fewer corners on weak phones. `eye` in the house's metres.
func look_from(eye: Vector3) -> void:
	var far := eye.distance_to(Vector3(5.8, FLOOR + 1.2, -1.9))
	visible = far < NEAR and eye.y > FLOOR - 2.0
	for m: MeshInstance3D in now + then:
		m.lod_bias = {"weak": 0.7, "middle": 1.6, "strong": 3.0}[KvHouse.level]


## Is this place of the world inside the four walls?
func holds(world: Vector3) -> bool:
	var p := to_local(world)
	return p.x > told.room[0] and p.x < told.room[1] and -p.z > told.room[2] and -p.z < told.room[3] and p.y > -0.1 and p.y < 3.6


func triangles(list: Array[MeshInstance3D]) -> int:
	var sum := 0
	for m in list:
		for i in m.mesh.get_surface_count():
			sum += (m.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	return sum
