class_name PrisonVenue
extends Node3D
## Kalapur Central (DR-061 part 1, D-1117), built from the shared box kit (AC1): one cell block with a central
## corridor, the cells along the back wall behind bars, the mess hall with its serving counter, the workshop with
## benches and parts crates, the library with shelves and a desk, and the rain-soaked yard behind a chain-link fence
## with floodlights, a watchtower and the gate. Hard concrete, institutional green paint to shoulder height, buzzing
## fluorescent tubes (AC10, realism tiers get the procedural concrete and volumetric haze; low tiers plain colours).
## A small solitary room sits behind the block (no door: the guards bring you and take you back).

const C := preload("res://game/modes/prison/prison_config.gd")
const E := preload("res://game/modes/prison/escape_config.gd")
const SOLITARY := Vector3(0, 0.05, -11.0)
var _shelf_n := 0

var palette: Greybox
var _batch: GreyboxBatch
const INSIDE_FAR := 27.0                  ## the block is 24 m x 16 m: about its corner-to-corner view
var _tubes: Array[OmniLight3D] = []
var _tower_lamp: SpotLight3D
var weather: Weather
var night := false                       ## lights-out (DR-063 breakouts): dim tubes, blue night lamps
var escape := false                      ## the breakout's extra places: streets outside, the drain, the infirmary…
var hatch: StaticBody3D                  ## the roof hatch over the workshop ladder (removed when unlocked)
var infirmary_door: StaticBody3D
var window_bars: StaticBody3D
var breach_body: StaticBody3D            ## the west yard fence section a breach tears out
var breach_mesh: MeshInstance3D
var breach_look: Node3D                  ## the barbed wire over the breach section (D-1394)
var truck: Node3D                        ## the laundry truck by the gate (outside)
var ambulance: Node3D
var _lights_all: Array[Light3D] = []     ## everything a blackout turns off
var blackout := false


func build(lights := true) -> void:
	palette = Greybox.new(self)
	_batch = GreyboxBatch.new(self, palette)
	_batch.occluders = false
	_shell()
	_cells()
	_mess()
	_workshop()
	_library()
	_yard()
	_solitary()
	if escape:
		_outside()
		_tunnel()
		_infirmary()
		_laundry()
	else:
		_grounds()
	_yard_kit()
	_roof_hatch()
	_age()
	_batch.finish()
	NightKit.roofs(self, roofs())
	if escape:
		_vehicles()
	if lights and DisplayServer.get_name() != "headless":
		_fence_mesh()
		_lighting()
		if escape:
			_tunnel_lamps()


static func station(id: String) -> Vector3:
	return C.STATIONS.get(id, Vector3.ZERO)


## The station I'm standing at ("" = none).
static func station_at(p: Vector3) -> String:
	for id in C.STATIONS:
		var d: Vector3 = p - C.STATIONS[id]
		d.y = 0.0
		if d.length() <= (C.YARD_RING_R if id == "yard" else C.STATION_R):
			return id
	return ""


## The block, the solitary cell and (in an escape) the infirmary, for the rain. The drain is under the street anyway.
func roofs() -> Array:
	var out := [{"c": Vector3(0, 0, (C.BLOCK_Z0 + C.BLOCK_Z1) * 0.5), "w": C.BLOCK_X * 2.0 + 1.0, "d": C.BLOCK_Z1 - C.BLOCK_Z0 + 1.0, "top": C.CEIL + 0.5},
		{"c": SOLITARY, "w": 3.0, "d": 3.0, "top": 2.9}]
	if escape:
		out.append({"c": Vector3((C.BLOCK_X + 16.0) * 0.5, 0, 5.5), "w": 16.0 - C.BLOCK_X + 0.5, "d": 5.8, "top": C.CEIL + 0.5})
	return out


static func in_yard(p: Vector3) -> bool:
	return p.z > C.BLOCK_Z1 + 0.3


static func in_ring(p: Vector3) -> bool:
	var d := p - C.STATIONS.yard
	d.y = 0.0
	return d.length() <= C.YARD_RING_R


## Where each cell is (its middle, on the floor).
static func cell_center(i: int) -> Vector3:
	return Vector3(-C.BLOCK_X + C.CELL_W * (i + 0.5), 0.05, C.BLOCK_Z0 + C.CELL_D * 0.5)


# ---------------------------------------------------------------- the block

const LIME := Color("a89f86")              ## the block's old limewash (C-14: it was bare grey concrete)
const PIECES := ["block_wn", "block_ws", "block_en", "block_es", "block", "upper", "far_wing", "solitary", "infirmary"]


## Limewash on the walls and what the years and the prisoners have left (C-14, PrisonDressing). Looks only.
func _age() -> void:
	if palette.realistic:
		var lime := NightKit.plaster(LIME, 0.0, 0.3, 0.75)
		lime.set_shader_parameter("room_h", 99.0)
		lime.set_shader_parameter("storey", 3.2)
		lime.set_shader_parameter("under", Color("8d887a"))
		for piece: String in PIECES:
			_batch.set_chunk_material(piece, "wall", lime)
		var yard := OwnSurfaces.make("cracked_concrete", {"puddles": 0.6, "wetness": 0.55, "brightness": 0.72})
		for q in "abcde":
			_batch.set_chunk_material("yard_%s" % q, "floor", yard)
	else:                                  # the Low tier: the same colours, plain
		var lime := _plain(LIME.darkened(0.25))
		for piece: String in PIECES:
			_batch.set_chunk_material(piece, "wall", lime)
		var yard := _plain(Color("6b655c"))
		for q in "abcde":
			_batch.set_chunk_material("yard_%s" % q, "floor", yard)
	var tall := not escape
	_look("prison_front_%s" % tall, Vector3(0, 0, C.BLOCK_Z1), 0.0, func(k: PartKit) -> void:
		k.push(Transform3D(Basis(), Vector3(0, 0, -C.BLOCK_Z1)))
		PrisonDressing.front(k, C.BLOCK_Z1 + 0.15, tall)
		k.pop(), 70.0)
	_look("prison_yard_edge", Vector3(0, 0, C.BLOCK_Z1), 0.0, func(k: PartKit) -> void:
		PrisonDressing.yard_edge(k, C.YARD_X, 0.0, C.YARD_Z1 - C.BLOCK_Z1, Vector2(7.3, 11.9)), 45.0)
	_room("prison_corridor", Vector3(0, 0, 0), PrisonDressing.corridor)
	_room("prison_cell_hall", Vector3(-6.75, 0, -4), func(k: PartKit) -> void: PrisonDressing.cell_hall(k, C.CELLS, C.CELL_W, C.BLOCK_Z0 + C.CELL_D))
	_room("prison_mess", Vector3(6.75, 0, -4), PrisonDressing.mess)
	_room("prison_workshop", Vector3(-6.75, 0, 4), PrisonDressing.workshop)
	_room("prison_library", Vector3(6.75, 0, 4), PrisonDressing.library)
	_room("prison_battens", Vector3(0, 0, -1), func(k: PartKit) -> void: PrisonDressing.battens(k, TUBES, C.CEIL))


static func _plain(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


## A room's dressing, built in the prison's coordinates, standing at the room's middle so it fades by its own distance.
func _room(key: String, at: Vector3, build: Callable) -> void:
	_look(key, at, 0.0, func(k: PartKit) -> void:
		k.push(Transform3D(Basis(), -at))
		build.call(k)
		k.pop())


func _wall(pos: Vector3, size: Vector3) -> void:
	_batch.box("block_%s%s" % ["w" if pos.x < 0.0 else "e", "n" if pos.z < 0.0 else "s"], pos, size, "wall")


## A wall along x (constant z) from x0 to x1 with door gaps [[a, b], …] (each gap a full-height opening).
func _wall_x(z: float, x0: float, x1: float, gaps: Array) -> void:
	var x := x0
	for g in gaps:
		if g[0] > x:
			_wall(Vector3((x + g[0]) * 0.5, C.CEIL * 0.5, z), Vector3(g[0] - x, C.CEIL, 0.3))
			_paint(Vector3((x + g[0]) * 0.5, 0.6, z), Vector3(g[0] - x, 1.2, 0.34))
		_wall(Vector3((g[0] + g[1]) * 0.5, C.CEIL - 0.4, z), Vector3(g[1] - g[0], 0.8, 0.3))   # the lintel
		_frame(Vector3((g[0] + g[1]) * 0.5, 0, z), 0.0, g[1] - g[0])
		x = g[1]
	if x1 > x:
		_wall(Vector3((x + x1) * 0.5, C.CEIL * 0.5, z), Vector3(x1 - x, C.CEIL, 0.3))
		_paint(Vector3((x + x1) * 0.5, 0.6, z), Vector3(x1 - x, 1.2, 0.34))


func _wall_z(x: float, z0: float, z1: float, gaps: Array) -> void:
	var z := z0
	for g in gaps:
		if g[0] > z:
			_wall(Vector3(x, C.CEIL * 0.5, (z + g[0]) * 0.5), Vector3(0.3, C.CEIL, g[0] - z))
			_paint(Vector3(x, 0.6, (z + g[0]) * 0.5), Vector3(0.38, 1.2, g[0] - z))
		_wall(Vector3(x, C.CEIL - 0.4, (g[0] + g[1]) * 0.5), Vector3(0.3, 0.8, g[1] - g[0]))
		_frame(Vector3(x, 0, (g[0] + g[1]) * 0.5), PI * 0.5, g[1] - g[0])
		z = g[1]
	if z1 > z:
		_wall(Vector3(x, C.CEIL * 0.5, (z + z1) * 0.5), Vector3(0.3, C.CEIL, z1 - z))
		_paint(Vector3(x, 0.6, (z + z1) * 0.5), Vector3(0.38, 1.2, z1 - z))


## Institutional green to shoulder height (a skin over the concrete, not solid), with a dark line along its top
## and a scuffed dark skirting (D-1422).
func _paint(pos: Vector3, size: Vector3) -> void:
	_batch.box("paint", pos, size, "prison_paint", Vector3.ZERO, false)
	var thin := Vector3(size.x + 0.02 if size.x > 0.4 else 0.36, 0.04, size.z + 0.02 if size.z > 0.4 else 0.36)
	_batch.box("paint", Vector3(pos.x, 1.2, pos.z), thin, "iron", Vector3.ZERO, false)
	_batch.box("paint", Vector3(pos.x, 0.06, pos.z), Vector3(thin.x, 0.12, thin.z), "iron", Vector3.ZERO, false)


## A steel frame in a door gap (D-1422), its opening `w` wide; `yaw` 0 for a wall along x.
func _frame(at: Vector3, yaw: float, w: float) -> void:
	_look("prison_frame_%d" % roundi(w * 100.0), at, yaw, func(k: PartKit) -> void: PrisonParts.door_frame(k, w, C.CEIL - 0.8, 0.3))


func _shell() -> void:
	var bx := C.BLOCK_X
	var z0 := C.BLOCK_Z0
	var z1 := C.BLOCK_Z1
	_batch.box("ground", Vector3(0, -0.5, 0), Vector3(bx * 2 + 1, 1, z1 - z0 + 1), "tile")
	# The roof slab, with a hatch hole over the workshop ladder (x −11.85 … −10.85, z 6.6 … 7.6).
	var hy := C.CEIL + 0.25
	_batch.box("block", Vector3((-10.85 + bx + 0.5) * 0.5, hy, 0), Vector3(bx + 0.5 + 10.85, 0.5, z1 - z0 + 1), "wall")
	_batch.box("block", Vector3((-bx - 0.5 - 11.85) * 0.5, hy, 0), Vector3(bx + 0.5 - 11.85, 0.5, z1 - z0 + 1), "wall")
	_batch.box("block", Vector3(-11.35, hy, (z0 - 0.5 + 6.6) * 0.5), Vector3(1.0, 0.5, 6.6 - z0 + 0.5), "wall")
	_batch.box("block", Vector3(-11.35, hy, (7.6 + z1 + 0.5) * 0.5), Vector3(1.0, 0.5, z1 + 0.5 - 7.6), "wall")
	_wall_x(z0, -bx, bx, [])
	_wall_x(z1, -bx, bx, [[-1.5, 1.5]])                      # the yard door
	_wall_z(-bx, z0, z1, [])
	_wall_z(bx, z0, z1, [[4.6, 6.2]] if escape else [])   # the infirmary door (DR-063)
	# The corridor down the middle (x −1.5 … 1.5) with a door into each room.
	_wall_z(-1.5, z0, z1, [[-4.2, -2.6], [2.6, 4.2]])
	_wall_z(1.5, z0, z1, [[-4.2, -2.6], [2.6, 4.2]])
	_wall_x(0.0, -bx, -1.5, [])
	_wall_x(0.0, 1.5, bx, [])
	# A painted line down the corridor (walk on the right) and a sign over each door.
	_batch.box("paint", Vector3(0, 0.003, 0), Vector3(0.08, 0.006, z1 - z0), "rope", Vector3.ZERO, false)
	for p in [Vector3(-1.5, 2.55, -3.4), Vector3(-1.5, 2.55, 3.4), Vector3(1.5, 2.55, -3.4), Vector3(1.5, 2.55, 3.4)]:
		var room := (0 if p.x < 0.0 else 1) + (0 if p.z < 0.0 else 2)
		_look("prison_sign_%d" % room, p + Vector3(signf(p.x) * -0.15, 0.32, 0), -signf(p.x) * PI * 0.5, func(k: PartKit) -> void:
			PrisonParts.door_sign(k, 1.1, room + 1, ["CELLS", "MESS", "WORKSHOP", "LIBRARY"][room]), 16.0)
	# Pipes along the ceiling on drop-rod hangers (D-1422).
	for x in [-0.9, 0.9]:
		_look("prison_pipe", Vector3(x, C.CEIL, z0), -PI * 0.5, func(k: PartKit) -> void:
			FightParts.pipe_run(k, z1 - z0, 0.06, 0.2, Color(0.14, 0.15, 0.14)))


func _cells() -> void:
	var z_front := C.BLOCK_Z0 + C.CELL_D
	for i in C.CELLS:
		var x0 := -C.BLOCK_X + C.CELL_W * i
		if i > 0:
			_wall(Vector3(x0, C.CEIL * 0.5, C.BLOCK_Z0 + C.CELL_D * 0.5), Vector3(0.2, C.CEIL, C.CELL_D))
		var mid := x0 + C.CELL_W * 0.5
		# Bars across the front (they collide), the open door, a bunk, a toilet-sink and a shelf: drawn by
		# PrisonParts.cell (D-1379); the boxes stay for collision only.
		var bar_x := x0 + 0.12
		while bar_x < x0 + C.CELL_W - 1.0:
			_batch.box("bars", Vector3(bar_x, C.CEIL * 0.5, z_front), Vector3(0.05, C.CEIL, 0.05), GreyboxBatch.HIDDEN + "iron")
			bar_x += 0.16
		_batch.box("cell_props", Vector3(mid, 0.45, C.BLOCK_Z0 + 0.55), Vector3(C.CELL_W - 0.35, 0.08, 0.8), GreyboxBatch.HIDDEN + "iron")
		_batch.box("cell_props", Vector3(x0 + 0.35, 0.4, z_front - 0.7), Vector3(0.45, 0.8, 0.45), GreyboxBatch.HIDDEN + "iron")
		var look := Node3D.new()
		look.name = "Cell%d" % i
		look.position = Vector3(x0, 0, C.BLOCK_Z0)
		add_child(look)
		var k := PartKit.new()
		if not PartKit.cached("prison_cell"):
			PrisonParts.cell(k, C.CELL_W, C.CELL_D, C.CEIL)
		k.commit(look, "Look", INSIDE_FAR, "prison_cell")


func _mess() -> void:
	# The serving counter along the back wall with the hatch to the kitchen, and the long steel tables. Drawn part by
	# part (PrisonParts.serving_counter / mess_table, D-1393); the boxes stay for collision only.
	_batch.box("mess", Vector3(6.5, 0.5, -7.0), Vector3(7.0, 1.0, 0.7), GreyboxBatch.HIDDEN + "iron")
	_look("prison_counter", Vector3(6.5, 0, -7.0), 0.0, PrisonParts.serving_counter)
	var n := 0
	for z in [-4.2, -1.6]:
		for x in [4.0, 9.0]:
			_batch.box("mess", Vector3(x, 0.75, z), Vector3(3.2, 0.06, 0.9), GreyboxBatch.HIDDEN + "iron")
			_batch.box("mess", Vector3(x, 0.38, z), Vector3(0.2, 0.75, 0.6), GreyboxBatch.HIDDEN + "iron")
			for s in [-1, 1]:   # benches bolted to the table
				_batch.box("mess", Vector3(x, 0.45, z + s * 0.75), Vector3(3.0, 0.05, 0.3), GreyboxBatch.HIDDEN + "iron")
			var left := n % 3 == 0
			_look("prison_mess_table_" + ("b" if left else "a"), Vector3(x, 0, z), PI if n % 2 else 0.0,
				func(k: PartKit) -> void: PrisonParts.mess_table(k, left))
			n += 1


func _workshop() -> void:
	# Benches, the press, parts crates and the foreman's desk part by part (D-1393); the boxes collide, unseen.
	for x in [-9.5, -6.0]:
		for z in [3.0, 6.0]:
			_batch.box("workshop", Vector3(x, 0.9, z), Vector3(2.6, 0.08, 1.0), GreyboxBatch.HIDDEN + "timber")
			for sx in [-1, 1]:
				_batch.box("workshop", Vector3(x + sx * 1.15, 0.45, z), Vector3(0.08, 0.9, 0.9), GreyboxBatch.HIDDEN + "iron")
			_look("prison_workbench", Vector3(x, 0, z), PI * 0.5, LaneGarage.workbench)
	_batch.box("workshop", Vector3(-8.0, 0.9, 7.4), Vector3(1.0, 1.8, 0.9), GreyboxBatch.HIDDEN + "container_blue")
	_look("biz_machine_press", Vector3(-8.0, 0, 7.4), PI, func(k: PartKit) -> void: BusinessParts.machine(k, "press"))
	for i in 4:
		var c := Vector3(-11.4, 0.2 + (i % 2) * 0.4, 1.0 + (i / 2) * 0.7)
		_batch.box("workshop", c, Vector3(0.8, 0.38, 0.6), GreyboxBatch.HIDDEN + "crate")
		_look("prison_crate", c - Vector3(0, 0.19, 0), 0.0 if i % 3 else PI, func(k: PartKit) -> void: PrisonParts.crate(k, Vector3(0.8, 0.38, 0.6)), 16.0)
	_batch.box("workshop", Vector3(-3.0, 0.4, 7.2), Vector3(1.4, 0.8, 0.7), GreyboxBatch.HIDDEN + "timber")
	_look("prison_desk", Vector3(-3.0, 0, 7.2), PI, func(k: PartKit) -> void: PrisonParts.desk(k, 1.4, 0.7), 16.0)


func _library() -> void:
	for z in [1.2, 3.0, 4.8, 6.6]:
		_shelf(Vector3(11.55, 0, z), 90.0)
	for x in [3.5, 8.5]:
		_shelf(Vector3(x, 0, 7.6), 0.0)
	_batch.box("library", Vector3(6.0, 0.75, 5.2), Vector3(2.0, 0.06, 0.9), GreyboxBatch.HIDDEN + "timber")
	_batch.box("library", Vector3(6.0, 0.37, 5.2), Vector3(1.8, 0.74, 0.1), GreyboxBatch.HIDDEN + "timber")
	_look("prison_library_desk", Vector3(6.0, 0, 5.2), 0.0, func(k: PartKit) -> void: PrisonParts.desk(k, 2.0, 0.9, true))   # D-1393


## The fence top along a run (D-1394): `at` the run's start, `yaw` turns local +x along it (outside +z).
func _fence_top(at: Vector3, yaw: float, l: float, h: float) -> Node3D:
	var node := Node3D.new()
	node.name = "FenceTop"
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	var k := PartKit.new()
	PrisonParts.fence_top(k, h, l)
	k.commit(node, "Look", 60.0)
	return node


## One PartKit mesh drawn at every transform (one draw call), no shadows (D-1394).
func _instances(node_name: String, xfs: Array, build: Callable) -> void:
	var k := PartKit.new(false)
	build.call(k)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.mesh()
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## A cached PartKit look at `at` turned `yaw` (D-1393).
func _look(key: String, at: Vector3, yaw: float, build: Callable, far := 40.0) -> void:
	var node := Node3D.new()
	node.name = key.to_pascal_case()
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	# D-1590: what stands inside the block is never drawn from the far end of the yard, where its walls hide it.
	k.commit(node, "Look", minf(far, INSIDE_FAR) if at.z < C.BLOCK_Z1 and at.z > C.BLOCK_Z0 else far, key)


func _shelf(p: Vector3, yaw: float) -> void:
	# The case's back and ends stay as invisible collision; the bookcase is drawn part by part (D-1405).
	var r := Vector3(0, yaw, 0)
	var along := Vector3(1, 0, 0).rotated(Vector3.UP, deg_to_rad(yaw))
	var out := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(yaw))   # towards the room
	_batch.box("library", p + Vector3(0, 1.0, 0) - out * 0.14, Vector3(1.6, 2.0, 0.06), GreyboxBatch.HIDDEN + "timber", r)   # the back
	for sx in [-1, 1]:
		_batch.box("library", p + Vector3(0, 1.0, 0) + along * sx * 0.78, Vector3(0.05, 2.0, 0.34), GreyboxBatch.HIDDEN + "timber", r)
	_shelf_n += 1
	_look("prison_bookcase_%d" % (_shelf_n % 3), p, deg_to_rad(yaw) + PI, func(k: PartKit) -> void: PrisonParts.bookcase(k, _shelf_n % 3))


func _yard() -> void:
	var z0 := C.BLOCK_Z1
	var z1 := C.YARD_Z1
	var hx := C.YARD_X
	_batch.box("ground", Vector3(0, -0.5, (z0 + z1) * 0.5), Vector3(hx * 2 + 1, 1, z1 - z0), GreyboxBatch.HIDDEN + "floor")
	# Drawn in five pieces (C-14), still one slab to walk on: a phone lights a mesh with at most 8 lamps. As one piece the
	# rooms' tubes reached under the wall and used the places of the floodlights: the yard was black.
	_batch.box("yard_a", Vector3(0, -0.5, z0 + 2.0), Vector3(hx * 2 + 1, 1, 4.0), "floor", Vector3.ZERO, false)
	for q in 4:
		var qz := (z1 - z0 - 4.0) * 0.5
		_batch.box("yard_%s" % "bcde"[q], Vector3((hx * 0.5 + 0.25) * (1.0 if q % 2 else -1.0), -0.5, z0 + 4.0 + qz * (0.5 + q / 2)), Vector3(hx + 0.5, 1, qz), "floor", Vector3.ZERO, false)
	var high := 4.5
	# The fence: solid but see-through (the chain-link is drawn by _fence_mesh). The west side is in three parts so
	# a breach (DR-063) can tear out the middle one.
	_solid(Vector3(hx, high * 0.5, (z0 + z1) * 0.5), Vector3(0.1, high, z1 - z0))
	_solid(Vector3(-hx, high * 0.5, (z0 + E.BREACH_Z.x) * 0.5), Vector3(0.1, high, E.BREACH_Z.x - z0))
	breach_body = _solid(Vector3(-hx, high * 0.5, (E.BREACH_Z.x + E.BREACH_Z.y) * 0.5), Vector3(0.1, high, E.BREACH_Z.y - E.BREACH_Z.x))
	_solid(Vector3(-hx, high * 0.5, (E.BREACH_Z.y + z1) * 0.5), Vector3(0.1, high, z1 - E.BREACH_Z.y))
	_solid(Vector3(0, high * 0.5, z1), Vector3(hx * 2, high, 0.1))
	# Posts, barbed arms, razor-wire coil, the gate, the booth, the kit and the watchtower part by part (PrisonParts,
	# D-1394); the boxes stay for collision only.
	var posts := []
	var z := z0 + 0.5
	while z <= z1:
		for sx in [-1, 1]:
			_batch.box("fence", Vector3(sx * hx, high * 0.5, z), Vector3(0.1, high, 0.1), GreyboxBatch.HIDDEN + "iron")
			posts.append(Transform3D(Basis(Vector3.UP, sx * PI * 0.5), Vector3(sx * hx, 0, z)))
		z += 3.0
	var x := -hx
	while x <= hx:
		_batch.box("fence", Vector3(x, high * 0.5, z1), Vector3(0.1, high, 0.1), GreyboxBatch.HIDDEN + "iron")
		posts.append(Transform3D(Basis(), Vector3(x, 0, z1)))
		x += 3.0
	_instances("FencePosts", posts, func(k: PartKit) -> void: PrisonParts.fence_post(k, high))
	_fence_top(Vector3(hx, 0, z1), PI * 0.5, z1 - z0, high)
	_fence_top(Vector3(-hx, 0, z0), -PI * 0.5, E.BREACH_Z.x - z0, high)
	breach_look = _fence_top(Vector3(-hx, 0, E.BREACH_Z.x), -PI * 0.5, E.BREACH_Z.y - E.BREACH_Z.x, high)
	_fence_top(Vector3(-hx, 0, E.BREACH_Z.y), -PI * 0.5, z1 - E.BREACH_Z.y, high)
	_fence_top(Vector3(-hx, 0, z1), 0.0, hx * 2.0, high)
	# The gate: a heavy frame in the fence by the guard booth.
	_batch.box("gate", Vector3(7.4, 2.4, z1), Vector3(0.25, 4.8, 0.25), GreyboxBatch.HIDDEN + "iron")
	_batch.box("gate", Vector3(10.6, 2.4, z1), Vector3(0.25, 4.8, 0.25), GreyboxBatch.HIDDEN + "iron")
	_look("prison_yard_gate", Vector3(9.0, 0, z1), 0.0, func(k: PartKit) -> void: PrisonParts.yard_gate(k, 3.2, 4.8))
	_batch.box("gate", Vector3(11.0, 1.25, 23.8), Vector3(1.6, 2.5, 2.2), GreyboxBatch.HIDDEN + "station")       # the booth
	_look("prison_booth", Vector3(11.0, 0, 23.8), 0.0, PrisonParts.guard_booth)
	# The ring painted on the tarmac (16 dashes), pull-up bars, a hoop on a pole, and the watchtower.
	for k in 16:
		var a := k * TAU / 16.0
		_batch.box("yard_paint", C.STATIONS.yard + Vector3(sin(a), 0.004, cos(a)) * C.YARD_RING_R, Vector3(0.9, 0.008, 0.1),
			"plaster", Vector3(0, rad_to_deg(a), 0), false)
	for px in [-9.0, -7.4]:
		_batch.box("yard_kit", Vector3(px, 1.15, 12.0), Vector3(0.08, 2.3, 0.08), GreyboxBatch.HIDDEN + "iron")
	_look("prison_pullups", Vector3(-8.2, 0, 12.0), 0.0, func(k: PartKit) -> void: PrisonParts.pullup_bars(k, 1.6))
	_batch.box("yard_kit", Vector3(8.0, 1.6, 12.0), Vector3(0.14, 3.2, 0.14), GreyboxBatch.HIDDEN + "iron")
	_look("prison_hoop", Vector3(8.0, 0, 12.0), 0.0, PrisonParts.hoop)
	for p in [Vector3(-12.0, 0, 25.0)]:
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				_batch.box("tower", p + Vector3(sx * 0.9, 2.5, sz * 0.9), Vector3(0.15, 5.0, 0.15), GreyboxBatch.HIDDEN + "iron")
		_batch.box("tower", p + Vector3(0, 5.1, 0), Vector3(2.4, 0.2, 2.4), GreyboxBatch.HIDDEN + "station")
		_look("prison_tower", p, 0.0, PrisonParts.watchtower)
	# The wall of the block seen from the yard is the front wall; a drain and puddle by the door.
	_look("prison_gully", Vector3(0, 0.012, 9.0), 0.0, func(k: PartKit) -> void:   # a cast gully grate (D-1438)
		k.push(Transform3D(Basis.from_scale(Vector3(0.5 / 0.9, 1.0, 0.5 / 0.6)), Vector3.ZERO))
		PrisonParts.surface_grate(k)
		k.pop())


## Around the yard (D-1582, looks only): two more floors of cells over the block, the high wall with its walkway lamps, the
## strip of tarmac in between and another wing beyond. Breakouts have their own streets there instead (_outside).
const WALL_X := 19.0
const WALL_Z := 33.0
const WALL_TOP := 7.5


func _grounds() -> void:
	for side in [-1.0, 1.0]:
		_batch.box("ground", Vector3(side * 16.25, -0.5, 12.0), Vector3(7.5, 1, 42.0), "floor", Vector3.ZERO, false)
	_batch.box("ground", Vector3(0, -0.5, 29.5), Vector3(25.0, 1, 7.0), "floor", Vector3.ZERO, false)
	_look("prison_high_wall_x", Vector3(0, 0, WALL_Z), PI, func(k: PartKit) -> void: PrisonParts.perimeter_wall(k, WALL_X * 2.0, WALL_TOP), 90.0)
	for side in [-1.0, 1.0]:
		_look("prison_high_wall_z", Vector3(side * WALL_X, 0, WALL_Z - 21.0), -side * PI * 0.5, func(k: PartKit) -> void:
			PrisonParts.perimeter_wall(k, 42.0, WALL_TOP), 90.0)
	var base := C.CEIL + 0.5
	_batch.box("upper", Vector3(0, base + 3.2, 0), Vector3(C.BLOCK_X * 2.0 + 0.6, 6.4, 16.6), "wall", Vector3.ZERO, false)
	_batch.box("upper", Vector3(0, base + 6.55, 0), Vector3(C.BLOCK_X * 2.0 + 1.2, 0.3, 17.2), "station", Vector3.ZERO, false)
	_batch.box("upper", Vector3(0, base + 3.2, 8.4), Vector3(C.BLOCK_X * 2.0 + 0.7, 0.22, 0.2), "station", Vector3.ZERO, false)
	_batch.box("far_wing", Vector3(0, 7.5, 52.0), Vector3(52.0, 15.0, 14.0), "wall", Vector3.ZERO, false)
	var lit := []
	var dark := []
	for row in 2:
		for i in 10:
			(lit if (i * 7 + row * 3) % 5 < 2 else dark).append(Transform3D(Basis(), Vector3(-10.8 + i * 2.4, base + 1.7 + row * 3.2, 8.32)))
	for row in 2:                       # the far wing's top floors look over the wall
		for i in 18:
			(lit if (i * 5 + row * 2) % 7 < 2 else dark).append(Transform3D(Basis(Vector3.UP, PI), Vector3(-23.8 + i * 2.8, 9.6 + row * 3.2, 44.98)))
	_instances("CellWindowsLit", lit, func(k: PartKit) -> void: PrisonParts.cell_window(k, true))
	_instances("CellWindowsDark", dark, func(k: PartKit) -> void: PrisonParts.cell_window(k, false))


## The yard's iron and benches (D-1582), along the fences, clear of the fighting circle and the gate.
const YARD_KIT := {"bench_a": Vector3(-11.1, 0, 15.6), "bench_b": Vector3(-11.1, 0, 18.6), "weights": Vector3(-9.6, 0, 22.0), "table": Vector3(9.6, 0, 18.0)}


func _yard_kit() -> void:
	for id in ["bench_a", "bench_b"]:
		_batch.box("yard_kit", YARD_KIT[id] + Vector3(0, 0.23, 0), Vector3(0.4, 0.46, 2.2), GreyboxBatch.HIDDEN + "wall")
		_look("prison_yard_bench", YARD_KIT[id], PI * 0.5, PrisonParts.yard_bench)
	_batch.box("yard_kit", YARD_KIT.weights + Vector3(0, 0.55, 0), Vector3(1.9, 1.1, 1.5), GreyboxBatch.HIDDEN + "iron")
	_look("prison_weights", YARD_KIT.weights, 0.0, PrisonParts.weight_bench)
	_batch.box("yard_kit", YARD_KIT.table + Vector3(0, 0.38, 0), Vector3(1.7, 0.76, 1.7), GreyboxBatch.HIDDEN + "wall")
	_look("prison_carrom", YARD_KIT.table, 0.3, PrisonParts.carrom_table)


func _solitary() -> void:
	var c := SOLITARY
	_batch.box("solitary", c + Vector3(0, -0.55, 0), Vector3(3.0, 1, 3.0), "tile")
	_batch.box("solitary", c + Vector3(0, 2.8, 0), Vector3(3.0, 0.3, 3.0), "wall")
	for s in [-1, 1]:
		_batch.box("solitary", c + Vector3(s * 1.4, 1.3, 0), Vector3(0.2, 2.8, 3.0), "wall")
		_batch.box("solitary", c + Vector3(0, 1.3, s * 1.4), Vector3(3.0, 2.8, 0.2), "wall")
	_batch.box("solitary", c + Vector3(0, 0.35, -1.0), Vector3(1.9, 0.1, 0.7), GreyboxBatch.HIDDEN + "iron")
	_look("prison_solitary", c, 0.0, PrisonParts.solitary)   # D-1405


## A look riding on a removable body (D-1424): turned so its x runs along the wall's z, at `offset` (world axes).
func _body_look(body: StaticBody3D, key: String, offset: Vector3, build: Callable) -> void:
	var n := Node3D.new()
	n.name = "Look"
	n.position = offset
	n.rotation.y = PI * 0.5 if key != "prison_roof_hatch" else 0.0
	body.add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Mesh", 40.0, key)


func _solid(pos: Vector3, size: Vector3, node_name := "Fence") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	body.add_child(cs)
	body.position = pos
	add_child(body)
	return body


## The chain-link on the yard fence: a see-through diamond mesh (screens only).
func _fence_mesh() -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in 64:
		for t in 2:
			img.set_pixel(i, (i + t) % 64, Color(0.6, 0.62, 0.64, 1))
			img.set_pixel(i, (64 - i + t) % 64, Color(0.6, 0.62, 0.64, 1))
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.4
	mat.metallic = 0.8
	mat.roughness = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var runs := [[C.YARD_X, C.BLOCK_Z1, C.YARD_Z1], [-C.YARD_X, C.BLOCK_Z1, E.BREACH_Z.x], [-C.YARD_X, E.BREACH_Z.x, E.BREACH_Z.y],
		[-C.YARD_X, E.BREACH_Z.y, C.YARD_Z1]]
	for i in runs.size():
		var len: float = runs[i][2] - runs[i][1]
		var q := QuadMesh.new()
		q.size = Vector2(len, 4.4)
		var m := mat.duplicate() as StandardMaterial3D
		m.uv1_scale = Vector3(len * 1.6, 7, 1)
		var mi := NightKit.mesh(self, q, m, Vector3(runs[i][0], 2.25, (runs[i][1] + runs[i][2]) * 0.5), Vector3(0, PI * 0.5, 0))
		if i == 2:
			breach_mesh = mi
	var back := QuadMesh.new()
	back.size = Vector2(C.YARD_X * 2.0, 4.4)
	var mb := mat.duplicate() as StandardMaterial3D
	mb.uv1_scale = Vector3(C.YARD_X * 3.2, 7, 1)
	NightKit.mesh(self, back, mb, Vector3(0, 2.25, C.YARD_Z1), Vector3.ZERO)


## Where the fluorescent tubes hang (on the ceiling).
const TUBES := [Vector3(-8.5, 0, -2.5), Vector3(-4.0, 0, -2.5), Vector3(4.5, 0, -3.5), Vector3(9.0, 0, -3.5), Vector3(-8.0, 0, 4.5),
	Vector3(-4.0, 0, 4.5), Vector3(4.5, 0, 3.5), Vector3(9.0, 0, 3.5), Vector3(0, 0, -5.0), Vector3(0, 0, 0.0), Vector3(0, 0, 5.0)]


func _lighting() -> void:
	# D-1582: the night's cloud sky over the yard (it was one flat blue colour) and more fill light.
	var env := NightKit.environment("steady rain", Graphics.profile()) if palette.realistic else Environment.new()
	if not palette.realistic:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("070a10")
	env.fog_sky_affect = 0.2
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("3c4650")
	env.ambient_light_energy = 1.9   # was 1.5: the moon is behind the block now (C-10)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.35
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.06
	env.fog_enabled = true
	env.fog_light_color = Color("2b3340")
	env.fog_density = 0.012
	if palette.realistic and NightKit.forward_plus():
		env.volumetric_fog_enabled = true   # rain haze in the floodlights, stale air under the tubes
		env.volumetric_fog_density = 0.025
		env.volumetric_fog_albedo = Color("c9d4e0")
		env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	NightKit.moonlight(self, 0.38, Color("8ea4c8"))   # stronger than before C-10 because the moon stands lower: the ground gets the same
	# Fluorescent tubes: two per room and three down the corridor; one in the cell block stutters.
	for p: Vector3 in TUBES:
		var l := OmniLight3D.new()
		l.light_color = Color("dcefff") if not night else Color("9fb8e6")
		l.light_energy = 1.1 if not night else 0.4
		l.omni_range = 6.5
		l.shadow_enabled = _tubes.size() < 2
		l.position = p + Vector3(0, C.CEIL - 0.35, 0)
		add_child(l)
		_tubes.append(l)
		_lights_all.append(l)
		var tube := BoxMesh.new()
		tube.size = Vector3(1.2, 0.05, 0.1)
		NightKit.mesh(self, tube, NightKit.glow_mat(Color("eef6ff"), 3.0), p + Vector3(0, C.CEIL - 0.08, 0))
	# Floodlights on the yard: hard white cones through the rain.
	var poles := PartKit.new()        # D-1463: each fitting on a galvanised pole by the fence
	for p in [Vector3(-C.YARD_X + 0.3, 6.0, 10.0), Vector3(C.YARD_X - 0.3, 6.0, 10.0), Vector3(C.YARD_X - 0.3, 6.0, 22.0)]:
		var s := SpotLight3D.new()
		s.light_color = Color("f2f6ff")
		s.light_energy = 6.0   # was 10, which nobody saw: the housing's shadow swallowed it (C-14)
		s.spot_range = 22.0
		s.spot_angle = 45.0
		s.shadow_enabled = true
		s.position = p
		add_child(s)
		_lights_all.append(s)
		s.look_at(C.STATIONS.yard + Vector3(-p.x * 0.2, 0, 0))
		var lamp := Node3D.new()      # D-1463: the fitting itself, turned with its beam
		lamp.name = "Floodlight"
		lamp.transform = s.transform
		add_child(lamp)
		var fk := PartKit.new()
		if not PartKit.cached("prison_floodlight"):
			PrisonParts.floodlight(fk)
		for part: Variant in fk.commit(lamp, "Look", 60.0, "prison_floodlight"):
			if part:                      # C-14: the housing sits round the light and threw its shadow over the whole yard
				(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var foot: Vector3 = lamp.transform * Vector3(0, 0, 0.31)
		poles.cyl("metal", Color(0.55, 0.57, 0.57), Vector3(foot.x, 0, foot.z), foot + Vector3(0, 0.25, 0), 0.07, 0.055, 12)
		poles.lathe("polymer", Color(0.1, 0.1, 0.1), foot + Vector3(0, 0.25, 0), Vector3.UP, PackedVector2Array([Vector2(0.06, 0.0),
			Vector2(0.06, 0.02), Vector2(0.0, 0.04)]), 12)
		poles.box("metal", Color(0.5, 0.52, 0.52), Vector3(foot.x, 0.01, foot.z), Vector3(0.3, 0.02, 0.3))
		poles.box("metal", Color(0.45, 0.47, 0.47), foot + Vector3(0, -0.1, 0), Vector3(0.16, 0.3, 0.16))
	poles.commit(self, "FloodPoles", 80.0)
	# The watchtower's searchlight sweeps the yard.
	_tower_lamp = SpotLight3D.new()
	_tower_lamp.light_color = Color("fff4dc")
	_tower_lamp.light_energy = 7.0
	_tower_lamp.spot_range = 30.0
	_tower_lamp.spot_angle = 12.0
	_tower_lamp.position = Vector3(-12.0, 6.0, 25.0)
	add_child(_tower_lamp)
	var beam := NightKit.shaft(Color("fff4dc"), 24.0, 4.2, 0.014)   # its beam through the rain (C-14)
	beam.name = "Beam"
	(beam.material_override as ShaderMaterial).set_shader_parameter("rain", 0.0)   # its rain falls along the cone: right for a street lamp only
	beam.position = Vector3(0, 0, -12.0)
	beam.rotation.x = PI * 0.5
	_tower_lamp.add_child(beam)
	_lights_all.append(_tower_lamp)
	# The gate booth's warm window.
	var booth := OmniLight3D.new()
	booth.light_color = Color("ffc98a")
	booth.light_energy = 1.2
	booth.omni_range = 5.0
	booth.position = Vector3(11.0, 2.0, 23.8)
	add_child(booth)
	# Rain over the yard (the scene turns it off indoors).
	weather = Weather.new()
	weather.environment = env
	weather.auto_lightning = false
	add_child(weather)


# ---------------------------------------------------------------- breakouts (DR-063)

## The streets around the walls: the way to freedom once you're out.
func _outside() -> void:
	_batch.box("street", Vector3(-17.25, -0.5, 10.0), Vector3(9.5, 1, 48.0), "floor")
	_batch.box("street", Vector3(17.25, -0.5, 10.0), Vector3(9.5, 1, 48.0), "floor")
	_batch.box("street", Vector3(0, -0.5, 30.25), Vector3(25.0, 1, 7.5), "road")
	_batch.box("street", Vector3(0, -0.5, -11.25), Vector3(25.0, 1, 5.5), "floor")
	# The outer wall of the compound beyond the street (keeps the night city at a distance).
	# Drawn as the perimeter wall over invisible blocks (D-1407): [centre, size, yaw of the inner face].
	for p in [[Vector3(-22.25, 2.0, 10.0), Vector3(0.5, 4.0, 48.0), PI * 0.5], [Vector3(22.25, 2.0, 10.0), Vector3(0.5, 4.0, 48.0), -PI * 0.5],
			[Vector3(0, 2.0, 34.25), Vector3(45.0, 4.0, 0.5), PI], [Vector3(0, 2.0, -14.25), Vector3(45.0, 4.0, 0.5), 0.0]]:
		_batch.box("street", p[0], p[1], GreyboxBatch.HIDDEN + "tower")
		var size: Vector3 = p[1]
		var l := maxf(size.x, size.z)
		_look("prison_perimeter_%d" % int(l), Vector3(p[0].x, 0, p[0].z), p[2], func(k: PartKit) -> void: PrisonParts.perimeter_wall(k, l, 4.0), 90.0)
	# The river outflow where the drain comes out.
	_batch.box("street", Vector3(0, 0.6, 32.6), Vector3(2.4, 1.2, 0.3), GreyboxBatch.HIDDEN + "wall")
	_look("prison_outflow", Vector3(0, 0, 32.6), PI, PrisonParts.outflow)


## The old storm drain: a low concrete pipe under the block and the yard, out to the river (crouch to get through).
func _tunnel() -> void:
	# A brick storm drain under the block: 2.2 m high, a channel of black water down the middle, a walkway each side.
	var y := -6.0
	var z0 := -7.0
	var z1 := 32.0
	var mid := (z0 + z1) * 0.5
	var w := 2.6
	# The shell stays as collision; the brickwork, walkways, water and pipes are drawn by PrisonParts.drain (D-1406).
	_batch.box("tunnel", Vector3(0, y - 0.5, mid), Vector3(w + 0.4, 1.0, z1 - z0), GreyboxBatch.HIDDEN + "wall")
	_batch.box("tunnel", Vector3(0, y + 2.35, mid), Vector3(w + 0.4, 0.3, z1 - z0), GreyboxBatch.HIDDEN + "wall")
	for sx in [-1, 1]:
		_batch.box("tunnel", Vector3(sx * (w * 0.5 + 0.1), y + 1.1, mid), Vector3(0.2, 2.2, z1 - z0), GreyboxBatch.HIDDEN + "wall")
	_batch.box("tunnel", Vector3(0, y + 1.1, z0 - 0.1), Vector3(w, 2.2, 0.2), GreyboxBatch.HIDDEN + "wall")
	_batch.box("tunnel", Vector3(0, y + 1.1, z1 + 0.1), Vector3(w, 2.2, 0.2), GreyboxBatch.HIDDEN + "wall")
	_look("prison_drain_end_a", Vector3(0, y, z0), 0.0, func(k: PartKit) -> void: PrisonParts.drain_end(k, w, false))   # D-1423
	_look("prison_drain_end_b", Vector3(0, y, z1), PI, func(k: PartKit) -> void: PrisonParts.drain_end(k, w, true))
	_look("prison_drain", Vector3(0, y, z0), 0.0, func(k: PartKit) -> void: PrisonParts.drain(k, w, z1 - z0))
	_look("prison_grate", Vector3(0, 0.012, -6.6), 0.0, PrisonParts.surface_grate)   # the grate above (D-1423)


## Caged work lamps down the drain, dim and yellow; the far end glows with street light.
func _tunnel_lamps() -> void:
	for z in [-4.0, 6.0, 16.0, 26.0]:
		var l := OmniLight3D.new()
		l.light_color = Color("ffcf8a")
		l.light_energy = 0.55
		l.omni_range = 7.0
		l.position = Vector3(1.22, -4.2, z)
		add_child(l)
		var bulb := SphereMesh.new()
		bulb.radius = 0.05
		bulb.height = 0.1
		NightKit.mesh(self, bulb, NightKit.glow_mat(Color("ffd9a0"), 1.6), l.position + Vector3(0.05, 0, 0))
	var street := OmniLight3D.new()
	street.light_color = Color("9fb8e6")
	street.light_energy = 1.2
	street.omni_range = 6.0
	street.position = Vector3(0, -4.5, 31.2)
	add_child(street)


## A small infirmary off the library: two beds, a cabinet, and a barred window to the street.
func _infirmary() -> void:
	var x0 := C.BLOCK_X
	var x1 := 16.0
	_batch.box("infirmary", Vector3((x0 + x1) * 0.5, -0.5, 5.5), Vector3(x1 - x0, 1, 5.5), "tile")
	_batch.box("infirmary", Vector3((x0 + x1) * 0.5, C.CEIL + 0.25, 5.5), Vector3(x1 - x0 + 0.5, 0.5, 5.8), "wall")
	_wall(Vector3((x0 + x1) * 0.5, C.CEIL * 0.5, 2.85), Vector3(x1 - x0, C.CEIL, 0.3))
	_wall(Vector3((x0 + x1) * 0.5, C.CEIL * 0.5, 8.15), Vector3(x1 - x0, C.CEIL, 0.3))
	# The east wall with the window (z 5.0 … 6.2, 1.0 … 2.1 m up).
	_wall(Vector3(x1, C.CEIL * 0.5, 3.9), Vector3(0.3, C.CEIL, 2.2))
	_wall(Vector3(x1, C.CEIL * 0.5, 7.1), Vector3(0.3, C.CEIL, 1.8))
	_wall(Vector3(x1, 0.5, 5.6), Vector3(0.3, 1.0, 1.2))
	_wall(Vector3(x1, 2.75, 5.6), Vector3(0.3, 1.3, 1.2))
	window_bars = _solid(Vector3(x1, 1.55, 5.6), Vector3(0.3, 1.1, 1.2), "WindowBars")
	# D-1424: the looks ride on their bodies, so they go when the part is opened.
	_body_look(window_bars, "prison_window_bars", Vector3(-0.05, 0, 0), func(k: PartKit) -> void: PrisonParts.window_bars(k, 1.2, 1.1, 6))
	infirmary_door = _solid(Vector3(C.BLOCK_X, 1.3, 5.4), Vector3(0.2, 2.6, 1.6), "InfirmaryDoor")
	_body_look(infirmary_door, "prison_infirmary_door", Vector3.ZERO, func(k: PartKit) -> void: PrisonParts.steel_door(k, 1.55, 2.6))
	for z in [4.0, 7.0]:   # beds, drawn part by part over their collision (D-1405)
		_batch.box("infirmary", Vector3(14.0, 0.45, z), Vector3(1.9, 0.08, 0.85), GreyboxBatch.HIDDEN + "iron")
		_look("prison_bed", Vector3(14.0, 0, z), 0.0 if z < 5.0 else PI, PrisonParts.hospital_bed)
	_batch.box("infirmary", Vector3(15.5, 0.9, 3.4), Vector3(0.6, 1.8, 0.5), GreyboxBatch.HIDDEN + "plaster")   # the cabinet
	_look("prison_med_cabinet", Vector3(15.5, 0, 3.4), 0.0, PrisonParts.med_cabinet)


func _laundry() -> void:
	for z in [-1.0, -2.4]:
		_batch.box("laundry", Vector3(11.0, 0.5, z), Vector3(0.9, 1.0, 1.2), GreyboxBatch.HIDDEN + "container_blue")
		var n := 0 if z > -2.0 else 1
		_look("prison_washer_%d" % n, Vector3(11.0, 0, z), -PI * 0.5, func(k: PartKit) -> void: PrisonParts.washer(k, n))   # D-1405


func _roof_hatch() -> void:
	hatch = _solid(Vector3(-11.35, C.CEIL + 0.25, 7.1), Vector3(1.0, 0.5, 1.0), "Hatch")
	_body_look(hatch, "prison_roof_hatch", Vector3(0, -0.27, 0), func(k: PartKit) -> void: PrisonParts.roof_hatch(k, 0.98))
	var l := Ladder.new()
	l.height = C.CEIL + 0.5
	l.position = Vector3(-11.85, 0, 7.1)
	l.rotation.y = PI * 0.5
	add_child(l)


## The laundry truck by the gate and (for the ambulance approach) the ambulance, both outside.
func _vehicles() -> void:
	truck = _vehicle("LaundryTruck", Vector3(4.0, 0, 30.0), Color("6d7c86"), Color("d6dde2"))
	ambulance = _vehicle("Ambulance", Vector3(14.0, 0, 30.0), Color("e9edf1"), Color("2f63c9"))
	ambulance.visible = false


func _vehicle(node_name: String, at: Vector3, body_c: Color, stripe_c: Color) -> Node3D:
	var v := Node3D.new()
	v.name = node_name
	v.position = at
	add_child(v)
	if DisplayServer.get_name() == "headless":
		return v
	# D-1379: the real Dabba van (nose toward −x, as the old box's cab was), engine idling, its lamps lit.
	var d := (load("res://game/data/vehicles/dabba.tres") as VehicleData).duplicate() as VehicleData
	d.paint = body_c
	var look := VehicleLook.build(d)
	look.rotation.y = PI / 2
	v.add_child(look)
	look.set_engine(true)
	for b in look._beams:
		b.visible = false
	if node_name == "Ambulance":   # light bar, side band, Star of Life (D-1449)
		var k := PartKit.new()
		var key := "amb_livery_" + stripe_c.to_html()
		if not PartKit.cached(key):
			PrisonParts.ambulance_livery(k, stripe_c)
		k.commit(v, "Livery", 80.0, key)
	return v


## Opens a removable part (the hatch, the infirmary door, the window bars, the breach).
func open_part(id: String) -> void:
	var body: StaticBody3D = {"hatch": hatch, "door": infirmary_door, "bars": window_bars, "breach": breach_body}.get(id)
	if body and is_instance_valid(body):
		body.queue_free()
		body.get_parent().remove_child(body)
	if id == "breach" and breach_mesh:
		breach_mesh.visible = false
	if id == "breach" and breach_look:
		breach_look.visible = false


## Blackout (DR-063): every light in the prison goes out; the night is lit only by the city's glow.
func set_blackout(on: bool) -> void:
	blackout = on
	for l in _lights_all:
		if is_instance_valid(l):
			l.visible = not on


func _process(_dt: float) -> void:
	if _tubes.is_empty() or Settings.reduced_motion() or blackout:
		return
	var t := Time.get_ticks_msec() / 1000.0
	if _tower_lamp:
		var a := sin(t * 0.25) * 0.8
		_tower_lamp.look_at(C.STATIONS.yard + Vector3(sin(a) * 8.0, 0, cos(a) * 6.0 - 2.0))
	var bad := sin(t * 1.1) > 0.9
	_tubes[0].light_energy = 0.1 if bad and sin(t * 37.0) > 0.0 else (1.1 if not night else 0.4)
