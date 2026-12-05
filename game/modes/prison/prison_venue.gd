class_name PrisonVenue
extends Node3D
## Kalapur Central (DR-061 part 1, D-1117), built from the shared box kit (AC1): one cell block with a central
## corridor, the cells along the back wall behind bars, the mess hall with its serving counter, the workshop with
## benches and parts crates, the library with shelves and a desk, and the rain-soaked yard behind a chain-link fence
## with floodlights, a watchtower and the gate. Hard concrete, institutional green paint to shoulder height, buzzing
## fluorescent tubes (AC10, realism tiers get the procedural concrete and volumetric haze; low tiers plain colours).
## A small solitary room sits behind the block (no door: the guards bring you and take you back).

const C := preload("res://game/modes/prison/prison_config.gd")
const SOLITARY := Vector3(0, 0.05, -11.0)

var palette: Greybox
var _batch: GreyboxBatch
var _tubes: Array[OmniLight3D] = []
var _tower_lamp: SpotLight3D
var weather: Weather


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
	_batch.finish()
	if lights and DisplayServer.get_name() != "headless":
		_fence_mesh()
		_lighting()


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

func _wall(pos: Vector3, size: Vector3) -> void:
	_batch.box("block", pos, size, "wall")


## A wall along x (constant z) from x0 to x1 with door gaps [[a, b], …] (each gap a full-height opening).
func _wall_x(z: float, x0: float, x1: float, gaps: Array) -> void:
	var x := x0
	for g in gaps:
		if g[0] > x:
			_wall(Vector3((x + g[0]) * 0.5, C.CEIL * 0.5, z), Vector3(g[0] - x, C.CEIL, 0.3))
			_paint(Vector3((x + g[0]) * 0.5, 0.6, z), Vector3(g[0] - x, 1.2, 0.34))
		_wall(Vector3((g[0] + g[1]) * 0.5, C.CEIL - 0.4, z), Vector3(g[1] - g[0], 0.8, 0.3))   # the lintel
		x = g[1]
	if x1 > x:
		_wall(Vector3((x + x1) * 0.5, C.CEIL * 0.5, z), Vector3(x1 - x, C.CEIL, 0.3))
		_paint(Vector3((x + x1) * 0.5, 0.6, z), Vector3(x1 - x, 1.2, 0.34))


func _wall_z(x: float, z0: float, z1: float, gaps: Array) -> void:
	var z := z0
	for g in gaps:
		if g[0] > z:
			_wall(Vector3(x, C.CEIL * 0.5, (z + g[0]) * 0.5), Vector3(0.3, C.CEIL, g[0] - z))
			_paint(Vector3(x, 0.6, (z + g[0]) * 0.5), Vector3(0.34, 1.2, g[0] - z))
		_wall(Vector3(x, C.CEIL - 0.4, (g[0] + g[1]) * 0.5), Vector3(0.3, 0.8, g[1] - g[0]))
		z = g[1]
	if z1 > z:
		_wall(Vector3(x, C.CEIL * 0.5, (z + z1) * 0.5), Vector3(0.3, C.CEIL, z1 - z))
		_paint(Vector3(x, 0.6, (z + z1) * 0.5), Vector3(0.34, 1.2, z1 - z))


## Institutional green to shoulder height (a skin over the concrete, not solid).
func _paint(pos: Vector3, size: Vector3) -> void:
	_batch.box("paint", pos, size, "prison_paint", Vector3.ZERO, false)


func _shell() -> void:
	var bx := C.BLOCK_X
	var z0 := C.BLOCK_Z0
	var z1 := C.BLOCK_Z1
	_batch.box("ground", Vector3(0, -0.5, 0), Vector3(bx * 2 + 1, 1, z1 - z0 + 1), "tile")
	_batch.box("block", Vector3(0, C.CEIL + 0.25, 0), Vector3(bx * 2 + 1, 0.5, z1 - z0 + 1), "wall", Vector3.ZERO, true)
	_wall_x(z0, -bx, bx, [])
	_wall_x(z1, -bx, bx, [[-1.5, 1.5]])                      # the yard door
	_wall_z(-bx, z0, z1, [])
	_wall_z(bx, z0, z1, [])
	# The corridor down the middle (x −1.5 … 1.5) with a door into each room.
	_wall_z(-1.5, z0, z1, [[-4.2, -2.6], [2.6, 4.2]])
	_wall_z(1.5, z0, z1, [[-4.2, -2.6], [2.6, 4.2]])
	_wall_x(0.0, -bx, -1.5, [])
	_wall_x(0.0, 1.5, bx, [])
	# A painted line down the corridor (walk on the right) and a sign over each door.
	_batch.box("paint", Vector3(0, 0.003, 0), Vector3(0.08, 0.006, z1 - z0), "rope", Vector3.ZERO, false)
	for p in [Vector3(-1.5, 2.55, -3.4), Vector3(-1.5, 2.55, 3.4), Vector3(1.5, 2.55, -3.4), Vector3(1.5, 2.55, 3.4)]:
		_batch.box("signs", p + Vector3(signf(p.x) * -0.18, 0, 0), Vector3(0.04, 0.3, 1.2), "plaster", Vector3.ZERO, false)
	# Pipes and cable trays along the ceiling.
	for x in [-0.9, 0.9]:
		_batch.box("pipes", Vector3(x, C.CEIL - 0.2, 0), Vector3(0.12, 0.12, z1 - z0), "iron", Vector3.ZERO, false)


func _cells() -> void:
	var z_front := C.BLOCK_Z0 + C.CELL_D
	for i in C.CELLS:
		var x0 := -C.BLOCK_X + C.CELL_W * i
		if i > 0:
			_wall(Vector3(x0, C.CEIL * 0.5, C.BLOCK_Z0 + C.CELL_D * 0.5), Vector3(0.2, C.CEIL, C.CELL_D))
		var mid := x0 + C.CELL_W * 0.5
		# Bars across the front, the door standing open in the day (0.9 m gap at the corridor end of each cell).
		var bar_x := x0 + 0.12
		while bar_x < x0 + C.CELL_W - 1.0:
			_batch.box("bars", Vector3(bar_x, C.CEIL * 0.5, z_front), Vector3(0.05, C.CEIL, 0.05), "iron")
			bar_x += 0.16
		_batch.box("bars", Vector3(mid, 2.25, z_front), Vector3(C.CELL_W, 0.08, 0.08), "iron", Vector3.ZERO, false)
		# The open door: a barred frame swung out into the corridor.
		var hinge := Vector3(x0 + C.CELL_W - 0.1, 0, z_front)
		var swing := Vector3(-0.34, 0, 0.94)
		for k in 6:
			_batch.box("bars", hinge + swing * (0.08 + k * 0.16) + Vector3(0, 1.1, 0), Vector3(0.04, 2.2, 0.04), "iron", Vector3.ZERO, false)
		for y in [0.1, 1.1, 2.18]:
			_batch.box("bars", hinge + swing * 0.45 + Vector3(0, y, 0), Vector3(0.9, 0.05, 0.05), "iron", Vector3(0, -70, 0), false)
		# A steel bunk with a thin mattress, a steel sink-toilet unit, a shelf.
		_batch.box("cell_props", Vector3(mid, 0.45, C.BLOCK_Z0 + 0.55), Vector3(C.CELL_W - 0.35, 0.08, 0.8), "iron")
		_batch.box("cell_props", Vector3(mid, 0.53, C.BLOCK_Z0 + 0.55), Vector3(C.CELL_W - 0.45, 0.08, 0.72), "plaster", Vector3.ZERO, false)
		_batch.box("cell_props", Vector3(x0 + 0.35, 0.4, z_front - 0.7), Vector3(0.45, 0.8, 0.45), "iron")
		_batch.box("cell_props", Vector3(mid, 1.6, C.BLOCK_Z0 + 0.12), Vector3(0.8, 0.04, 0.22), "iron", Vector3.ZERO, false)


func _mess() -> void:
	# The serving counter along the back wall with the hatch to the kitchen, and the long steel tables.
	_batch.box("mess", Vector3(6.5, 0.5, -7.0), Vector3(7.0, 1.0, 0.7), "iron")
	_batch.box("mess", Vector3(6.5, 1.02, -7.0), Vector3(7.0, 0.04, 0.8), "plaster", Vector3.ZERO, false)
	_batch.box("mess", Vector3(6.5, 1.9, -7.95), Vector3(3.0, 1.0, 0.06), "iron", Vector3.ZERO, false)   # the hatch shutter
	for z in [-4.2, -1.6]:
		for x in [4.0, 9.0]:
			_batch.box("mess", Vector3(x, 0.75, z), Vector3(3.2, 0.06, 0.9), "iron")
			_batch.box("mess", Vector3(x, 0.38, z), Vector3(0.2, 0.75, 0.6), "iron")
			for s in [-1, 1]:   # benches bolted to the table
				_batch.box("mess", Vector3(x, 0.45, z + s * 0.75), Vector3(3.0, 0.05, 0.3), "iron")
	for i in 6:   # trays stacked on the counter
		_batch.box("mess_props", Vector3(3.6 + i * 0.08, 1.06 + i * 0.02, -7.0), Vector3(0.45, 0.02, 0.35), "plaster", Vector3.ZERO, false)


func _workshop() -> void:
	for x in [-9.5, -6.0]:
		for z in [3.0, 6.0]:
			_batch.box("workshop", Vector3(x, 0.9, z), Vector3(2.6, 0.08, 1.0), "timber")
			for sx in [-1, 1]:
				_batch.box("workshop", Vector3(x + sx * 1.15, 0.45, z), Vector3(0.08, 0.9, 0.9), "iron")
			_batch.box("workshop_props", Vector3(x - 0.6, 0.98, z - 0.1), Vector3(0.3, 0.08, 0.2), "container_green", Vector3.ZERO, false)
			_batch.box("workshop_props", Vector3(x + 0.5, 0.99, z + 0.15), Vector3(0.4, 0.1, 0.28), "iron", Vector3(0, 12, 0), false)
	# The press, parts crates and the foreman's desk by the door.
	_batch.box("workshop", Vector3(-11.0, 0.9, 7.2), Vector3(1.0, 1.8, 0.9), "container_blue")
	for i in 4:
		_batch.box("workshop", Vector3(-11.4, 0.2 + (i % 2) * 0.4, 1.0 + (i / 2) * 0.7), Vector3(0.8, 0.38, 0.6), "crate")
	_batch.box("workshop", Vector3(-3.0, 0.4, 7.2), Vector3(1.4, 0.8, 0.7), "timber")


func _library() -> void:
	for z in [1.2, 3.0, 4.8, 6.6]:
		_shelf(Vector3(11.55, 0, z), 90.0)
	for x in [3.5, 8.5]:
		_shelf(Vector3(x, 0, 7.6), 0.0)
	_batch.box("library", Vector3(6.0, 0.75, 5.2), Vector3(2.0, 0.06, 0.9), "timber")
	_batch.box("library", Vector3(6.0, 0.37, 5.2), Vector3(1.8, 0.74, 0.1), "timber")
	_batch.box("library_props", Vector3(5.6, 0.8, 5.1), Vector3(0.3, 0.04, 0.22), "plaster", Vector3(0, -8, 0), false)   # an open book
	_batch.box("library_props", Vector3(6.6, 0.8, 5.3), Vector3(0.2, 0.08, 0.28), "container_red", Vector3(0, 20, 0), false)


func _shelf(p: Vector3, yaw: float) -> void:
	var r := Vector3(0, yaw, 0)
	var along := Vector3(1, 0, 0).rotated(Vector3.UP, deg_to_rad(yaw))
	var out := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(yaw))   # towards the room
	_batch.box("library", p + Vector3(0, 1.0, 0) - out * 0.14, Vector3(1.6, 2.0, 0.06), "timber", r)   # the back
	for sx in [-1, 1]:
		_batch.box("library", p + Vector3(0, 1.0, 0) + along * sx * 0.78, Vector3(0.05, 2.0, 0.34), "timber", r)
	for k in 5:
		_batch.box("library", p + Vector3(0, 0.05 + k * 0.48, 0), Vector3(1.56, 0.04, 0.32), "timber", r, false)
	for k in 4:   # rows of book spines, a little uneven, in three colours
		for j in 6:
			var mat: String = ["container_red", "container_blue", "container_green", "crate"][(k * 3 + j) % 4]
			var h := 0.3 + 0.06 * float((k + j * 7) % 3)
			_batch.box("books", p + Vector3(0, 0.08 + k * 0.48 + h * 0.5, 0) + along * (-0.62 + j * 0.25) + out * 0.02,
				Vector3(0.2, h, 0.24), mat, r, false)


func _yard() -> void:
	var z0 := C.BLOCK_Z1
	var z1 := C.YARD_Z1
	var hx := C.YARD_X
	_batch.box("ground", Vector3(0, -0.5, (z0 + z1) * 0.5), Vector3(hx * 2 + 1, 1, z1 - z0), "floor")
	var high := 4.5
	for sx in [-1, 1]:   # the fence: solid but see-through (the chain-link is drawn by _fence_mesh)
		_solid(Vector3(sx * hx, high * 0.5, (z0 + z1) * 0.5), Vector3(0.1, high, z1 - z0))
	_solid(Vector3(0, high * 0.5, z1), Vector3(hx * 2, high, 0.1))
	var z := z0 + 0.5
	while z <= z1:
		for sx in [-1, 1]:
			_batch.box("fence", Vector3(sx * hx, high * 0.5, z), Vector3(0.1, high, 0.1), "iron")
		z += 3.0
	var x := -hx
	while x <= hx:
		_batch.box("fence", Vector3(x, high * 0.5, z1), Vector3(0.1, high, 0.1), "iron")
		x += 3.0
	for sx in [-1, 1]:   # the top rail with the wire coil (outward lean)
		_batch.box("fence", Vector3(sx * hx, high + 0.1, (z0 + z1) * 0.5), Vector3(0.08, 0.08, z1 - z0), "iron", Vector3.ZERO, false)
	_batch.box("fence", Vector3(0, high + 0.1, z1), Vector3(hx * 2, 0.08, 0.08), "iron", Vector3.ZERO, false)
	# The gate: a heavy frame in the fence by the guard booth.
	_batch.box("gate", Vector3(7.4, 2.4, z1), Vector3(0.25, 4.8, 0.25), "iron")
	_batch.box("gate", Vector3(10.6, 2.4, z1), Vector3(0.25, 4.8, 0.25), "iron")
	_batch.box("gate", Vector3(9.0, 4.7, z1), Vector3(3.4, 0.25, 0.25), "iron", Vector3.ZERO, false)
	_batch.box("gate", Vector3(9.0, 1.2, z1 + 0.05), Vector3(3.0, 0.08, 0.08), "iron", Vector3.ZERO, false)
	_batch.box("gate", Vector3(11.0, 1.25, 23.8), Vector3(1.6, 2.5, 2.2), "station")       # the booth
	_batch.box("gate", Vector3(10.17, 1.6, 23.8), Vector3(0.05, 0.9, 1.4), "iron", Vector3.ZERO, false)   # its window frame
	# The ring painted on the tarmac (16 dashes), pull-up bars, a hoop on a pole, and the watchtower.
	for k in 16:
		var a := k * TAU / 16.0
		_batch.box("yard_paint", C.STATIONS.yard + Vector3(sin(a), 0.004, cos(a)) * C.YARD_RING_R, Vector3(0.9, 0.008, 0.1),
			"plaster", Vector3(0, rad_to_deg(a), 0), false)
	for px in [-9.0, -7.4]:
		_batch.box("yard_kit", Vector3(px, 1.15, 12.0), Vector3(0.08, 2.3, 0.08), "iron")
	_batch.box("yard_kit", Vector3(-8.2, 2.25, 12.0), Vector3(1.6, 0.05, 0.05), "iron", Vector3.ZERO, false)
	_batch.box("yard_kit", Vector3(8.0, 1.6, 12.0), Vector3(0.14, 3.2, 0.14), "iron")
	_batch.box("yard_kit", Vector3(8.0, 3.2, 12.35), Vector3(1.2, 0.8, 0.05), "plaster", Vector3.ZERO, false)
	for p in [Vector3(-12.0, 0, 25.0)]:
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				_batch.box("tower", p + Vector3(sx * 0.9, 2.5, sz * 0.9), Vector3(0.15, 5.0, 0.15), "iron")
		_batch.box("tower", p + Vector3(0, 5.1, 0), Vector3(2.4, 0.2, 2.4), "station")
		_batch.box("tower", p + Vector3(0, 6.4, 0), Vector3(2.6, 0.15, 2.6), "iron", Vector3.ZERO, false)
	# The wall of the block seen from the yard is the front wall; a drain and puddle by the door.
	_batch.box("ground", Vector3(0, 0.005, 9.0), Vector3(0.5, 0.01, 0.5), "iron", Vector3.ZERO, false)


func _solitary() -> void:
	var c := SOLITARY
	_batch.box("solitary", c + Vector3(0, -0.55, 0), Vector3(3.0, 1, 3.0), "tile")
	_batch.box("solitary", c + Vector3(0, 2.8, 0), Vector3(3.0, 0.3, 3.0), "wall")
	for s in [-1, 1]:
		_batch.box("solitary", c + Vector3(s * 1.4, 1.3, 0), Vector3(0.2, 2.8, 3.0), "wall")
		_batch.box("solitary", c + Vector3(0, 1.3, s * 1.4), Vector3(3.0, 2.8, 0.2), "wall")
	_batch.box("solitary", c + Vector3(0, 0.35, -1.0), Vector3(1.9, 0.1, 0.7), "iron")


func _solid(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Fence"
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	body.add_child(cs)
	body.position = pos
	add_child(body)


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
	var len := C.YARD_Z1 - C.BLOCK_Z1
	for sx in [-1, 1]:
		var q := QuadMesh.new()
		q.size = Vector2(len, 4.4)
		var m := mat.duplicate() as StandardMaterial3D
		m.uv1_scale = Vector3(len * 1.6, 7, 1)
		NightKit.mesh(self, q, m, Vector3(sx * C.YARD_X, 2.25, (C.BLOCK_Z1 + C.YARD_Z1) * 0.5), Vector3(0, PI * 0.5, 0))
	var back := QuadMesh.new()
	back.size = Vector2(C.YARD_X * 2.0, 4.4)
	var mb := mat.duplicate() as StandardMaterial3D
	mb.uv1_scale = Vector3(C.YARD_X * 3.2, 7, 1)
	NightKit.mesh(self, back, mb, Vector3(0, 2.25, C.YARD_Z1), Vector3.ZERO)
	# Razor-wire coils along the top: thin dark tori.
	for sx in [-1, 1]:
		var z := C.BLOCK_Z1 + 0.6
		while z < C.YARD_Z1:
			var coil := TorusMesh.new()
			coil.inner_radius = 0.2
			coil.outer_radius = 0.24
			NightKit.mesh(self, coil, NightKit.paint(Color("5a5d60"), 0.4, 0.9), Vector3(sx * C.YARD_X, 4.75, z), Vector3(0, 0, PI * 0.5))
			z += 0.45


func _lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("070a10")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("3c4650")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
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
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("8ea4c8")
	moon.light_energy = 0.25
	moon.rotation_degrees = Vector3(-50, 30, 0)
	add_child(moon)
	# Fluorescent tubes: two per room and three down the corridor; one in the cell block stutters.
	var tubes := [Vector3(-8.5, 0, -2.5), Vector3(-4.0, 0, -2.5), Vector3(4.5, 0, -3.5), Vector3(9.0, 0, -3.5), Vector3(-8.0, 0, 4.5),
		Vector3(-4.0, 0, 4.5), Vector3(4.5, 0, 3.5), Vector3(9.0, 0, 3.5), Vector3(0, 0, -5.0), Vector3(0, 0, 0.0), Vector3(0, 0, 5.0)]
	for p in tubes:
		var l := OmniLight3D.new()
		l.light_color = Color("dcefff")
		l.light_energy = 1.1
		l.omni_range = 6.5
		l.shadow_enabled = _tubes.size() < 2
		l.position = p + Vector3(0, C.CEIL - 0.35, 0)
		add_child(l)
		_tubes.append(l)
		var tube := BoxMesh.new()
		tube.size = Vector3(1.2, 0.05, 0.1)
		NightKit.mesh(self, tube, NightKit.glow_mat(Color("eef6ff"), 3.0), p + Vector3(0, C.CEIL - 0.08, 0))
	# Floodlights on the yard: hard white cones through the rain.
	for p in [Vector3(-C.YARD_X + 0.3, 6.0, 10.0), Vector3(C.YARD_X - 0.3, 6.0, 10.0), Vector3(C.YARD_X - 0.3, 6.0, 22.0)]:
		var s := SpotLight3D.new()
		s.light_color = Color("f2f6ff")
		s.light_energy = 5.0
		s.spot_range = 22.0
		s.spot_angle = 45.0
		s.shadow_enabled = true
		s.position = p
		add_child(s)
		s.look_at(C.STATIONS.yard + Vector3(-p.x * 0.2, 0, 0))
		var head := BoxMesh.new()
		head.size = Vector3(0.5, 0.3, 0.3)
		NightKit.mesh(self, head, NightKit.glow_mat(Color("ffffff"), 4.0), p)
	# The watchtower's searchlight sweeps the yard.
	_tower_lamp = SpotLight3D.new()
	_tower_lamp.light_color = Color("fff4dc")
	_tower_lamp.light_energy = 7.0
	_tower_lamp.spot_range = 30.0
	_tower_lamp.spot_angle = 12.0
	_tower_lamp.position = Vector3(-12.0, 6.0, 25.0)
	add_child(_tower_lamp)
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


func _process(_dt: float) -> void:
	if _tubes.is_empty() or Settings.reduced_motion():
		return
	var t := Time.get_ticks_msec() / 1000.0
	if _tower_lamp:
		var a := sin(t * 0.25) * 0.8
		_tower_lamp.look_at(C.STATIONS.yard + Vector3(sin(a) * 8.0, 0, cos(a) * 6.0 - 2.0))
	var bad := sin(t * 1.1) > 0.9
	_tubes[0].light_energy = 0.1 if bad and sin(t * 37.0) > 0.0 else 1.1
