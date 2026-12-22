class_name FightClubVenue
extends Node3D
## The fight club under the fish market (DR-019 part 2, D-1115): a low concrete basement, wet floor, pipes and cable
## trays under the slab, stacked fish crates and ice boxes, the stairs up to the market. The octagon cage stands under
## four hard work lamps in a haze of cigarette-free dust and breath; the roped warm-up area is lit by bare bulbs and two
## tired fluorescent tubes. There are no seats or stands anywhere (D-94): the only places to be are the cage and the
## warm-up ropes. Built from boxes (GreyboxBatch) so it is a few draw calls; realism tiers get the procedural concrete
## and canvas, volumetric haze and glow.

const C := preload("res://game/modes/fight_club/fight_club_config.gd")
const ROOM_X := 9.0
const ROOM_Z0 := -10.0
const ROOM_Z1 := 14.5
const CEIL := 3.7

var palette: Greybox
var _batch: GreyboxBatch
var _with_lights := true
var _tubes: Array[OmniLight3D] = []
var _cage_lamps: Array[SpotLight3D] = []
static var _meshes := {}                 ## PartKit models drawn as MultiMeshes, built once per key


func build(lights := true) -> void:
	_with_lights = lights
	palette = Greybox.new(self)
	_batch = GreyboxBatch.new(self, palette)
	_batch.occluders = false
	_room()
	_cage()
	_warmup()
	_dressing()
	_gym()
	if palette.realistic:   # D-1581: dry, stained concrete (it was wet road under a roof: a black mirror)
		_batch.set_chunk_material("ground", "floor", NightKit.dry_concrete(Color(0.3, 0.29, 0.27)))
	_batch.finish()
	if lights and DisplayServer.get_name() != "headless":
		_cage_mesh()
		_lighting()


## Where the two fighters of a bout start: their corners, facing each other.
static func corner(i: int) -> Vector3:
	return C.CAGE_CENTER + Vector3((-0.5 if i == 0 else 0.5) * C.CORNER_GAP, 0.05, 0)


## The 8 sparring spots of the warm-up area (2 rows of 4); each pair of waiting fighters gets one.
static func spar_spot(i: int) -> Vector3:
	var col := i % 4
	var row := (i / 4) % 2
	return C.WARMUP_CENTER + Vector3(-4.5 + col * 3.0, 0.05, -1.6 if row == 0 else 1.6)


static func in_cage(p: Vector3) -> bool:
	var d := p - C.CAGE_CENTER
	d.y = 0.0
	return d.length() <= C.CAGE_RADIUS + 0.2


static func in_warmup(p: Vector3) -> bool:
	var d := p - C.WARMUP_CENTER
	return absf(d.x) <= C.WARMUP_HALF.x + 0.2 and absf(d.z) <= C.WARMUP_HALF.y + 0.2


# ---------------------------------------------------------------- the basement

func _room() -> void:
	var w := ROOM_X * 2.0
	var l := ROOM_Z1 - ROOM_Z0
	var mid := (ROOM_Z0 + ROOM_Z1) * 0.5
	_batch.box("ground", Vector3(0, -0.5, mid), Vector3(w + 1, 1, l + 1), "floor")
	_batch.box("room", Vector3(0, CEIL + 0.25, mid), Vector3(w + 1, 0.5, l + 1), "wall")
	for sx in [-1, 1]:
		_batch.box("room", Vector3(sx * (ROOM_X + 0.25), CEIL * 0.5, mid), Vector3(0.5, CEIL, l + 1), "wall")
	_batch.box("room", Vector3(0, CEIL * 0.5, ROOM_Z0 - 0.25), Vector3(w + 1, CEIL, 0.5), "wall")
	# The back wall has the stair opening to the market (x 5.5 … 8.5).
	_batch.box("room", Vector3(-1.75, CEIL * 0.5, ROOM_Z1 + 0.25), Vector3(14.5, CEIL, 0.5), "wall")
	_batch.box("room", Vector3(8.75, CEIL * 0.5, ROOM_Z1 + 0.25), Vector3(0.5, CEIL, 0.5), "wall")
	_batch.box("room", Vector3(7.0, CEIL - 0.4, ROOM_Z1 + 0.25), Vector3(3.0, 0.8, 0.5), "wall")
	# D-1421: painted blockwork, a damp line and conduits on the walls; downstand beams on the column lines.
	var walls := [[Vector3(-ROOM_X, 0, ROOM_Z1), PI * 0.5, l], [Vector3(ROOM_X, 0, ROOM_Z0), -PI * 0.5, l],
		[Vector3(-ROOM_X, 0, ROOM_Z0), 0.0, w], [Vector3(5.5, 0, ROOM_Z1), PI, 14.5]]
	for i in walls.size():
		var wl: Array = walls[i]
		_look("fc_wall_%d" % i, Transform3D(Basis(Vector3.UP, wl[1]), wl[0]), func(k: PartKit) -> void:
			FightParts.basement_wall(k, wl[2], CEIL, 90 + i))
	for z: float in [-3.0, 4.0, 10.5]:
		_look("fc_beam", Transform3D(Basis(), Vector3(0, CEIL, z)), func(k: PartKit) -> void: FightParts.slab_beam(k, w))
	for i in 5:   # the stairs up, beyond the opening
		_batch.box("stairs", Vector3(7.0, 0.18 + i * 0.36, ROOM_Z1 + 0.8 + i * 0.32), Vector3(3.0, 0.36 + i * 0.72, 0.32), GreyboxBatch.HIDDEN + "wall")
	_look("fc_stair", Transform3D(Basis(), Vector3(7.0, -0.36, ROOM_Z1 + 0.64)), func(k: PartKit) -> void: FightParts.stair(k, 5, 0.72, 0.32, 3.0))   # D-1419
	# Columns holding up the market above (D-1401: board-marked concrete, hazard tape, a conduit).
	var cols := []
	for p in [Vector3(-5.5, 0, -3), Vector3(5.5, 0, -3), Vector3(-7.5, 0, 4.0), Vector3(7.5, 0, 4.0)]:
		_batch.box("room", p + Vector3(0, CEIL * 0.5, 0), Vector3(0.6, CEIL, 0.6), GreyboxBatch.HIDDEN + "wall")
		cols.append(Transform3D(Basis(Vector3.UP, PI * 0.5 * cols.size()), p))
	_instances("Columns", "fc_column", cols, func(k: PartKit) -> void: FightParts.column(k, CEIL))
	# Pipes and a cable tray under the slab, on their hangers (overhead, not solid).
	var along_z := Basis(Vector3.UP, -PI * 0.5)
	for x in [-6.8, -6.4]:
		_look("fc_pipe_z", Transform3D(along_z, Vector3(x, CEIL, ROOM_Z0)), func(k: PartKit) -> void:
			FightParts.pipe_run(k, l, 0.08, 0.25, Color(0.12, 0.13, 0.12)))
	_look("fc_pipe_z_red", Transform3D(along_z, Vector3(6.6, CEIL, ROOM_Z0)), func(k: PartKit) -> void:
		FightParts.pipe_run(k, l, 0.08, 0.25, Color(0.3, 0.03, 0.02)))
	_look("fc_pipe_x", Transform3D(Basis(), Vector3(-ROOM_X, CEIL, 2.0)), func(k: PartKit) -> void:
		FightParts.pipe_run(k, w, 0.06, 0.18, Color(0.14, 0.14, 0.13)))
	_look("fc_tray", Transform3D(Basis(), Vector3(-ROOM_X, CEIL, -8.0)), func(k: PartKit) -> void: FightParts.cable_tray(k, w))
	# A floor drain and wet patches near the ice boxes.
	_batch.box("ground", Vector3(-6.0, 0.005, 12.0), Vector3(0.6, 0.01, 0.6), "iron", Vector3.ZERO, false)


## The octagon: canvas, padded posts, a top rail and a closed door panel; the mesh is drawn by _cage_mesh().
func _cage() -> void:
	var cc := C.CAGE_CENTER
	var r := C.CAGE_RADIUS
	_look("fc_canvas", Transform3D(Basis(), cc), func(k: PartKit) -> void: FightParts.canvas(k, r))   # D-1401
	var side := 2.0 * r * tan(PI / 8.0)
	var posts := []
	var sides := []
	for k in 8:
		var a := k * PI / 4.0
		var out := Vector3(sin(a), 0, cos(a))
		var mid := cc + out * r
		# Solid but see-through: the collision is here, the chain-link is drawn separately.
		_solid_only(mid + Vector3(0, 1.0, 0), Vector3(side, 2.0, 0.06), a)
		sides.append(Transform3D(Basis(Vector3.UP, a), mid))
		var post_a := a + PI / 8.0
		var post := cc + Vector3(sin(post_a), 0, cos(post_a)) * (r / cos(PI / 8.0))
		_batch.box("cage", post + Vector3(0, 1.05, 0), Vector3(0.14, 2.1, 0.14), GreyboxBatch.HIDDEN + "iron", Vector3(0, rad_to_deg(post_a), 0))
		posts.append(Transform3D(Basis(Vector3.UP, post_a), post))
	_instances("CagePosts", "fc_cage_post", posts, FightParts.cage_post)
	_instances("CageSides", "fc_cage_side", sides, func(k: PartKit) -> void: FightParts.cage_side(k, side))


## A PartKit look placed at `xf`, built once per key.
func _look(key: String, xf: Transform3D, build: Callable) -> void:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.transform = xf
	add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", 40.0, key)


## One PartKit model drawn at every transform in `xfs` with a single MultiMesh.
func _instances(node_name: String, key: String, xfs: Array, build: Callable) -> void:
	if xfs.is_empty():
		return
	if not _meshes.has(key):
		var k := PartKit.new(false)
		build.call(k)
		_meshes[key] = k.mesh()
	var mesh: Mesh = _meshes[key]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	add_child(mmi)


func _solid_only(pos: Vector3, size: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "CageWall"
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	body.add_child(cs)
	body.position = pos
	body.rotation.y = yaw
	add_child(body)


## The roped square: four corner posts and three ropes a side (solid: you don't walk out between them).
func _warmup() -> void:
	var wc := C.WARMUP_CENTER
	var hx := C.WARMUP_HALF.x
	var hz := C.WARMUP_HALF.y
	_batch.box("warmup", wc + Vector3(0, 0.02, 0), Vector3(hx * 2.0, 0.04, hz * 2.0), "fight_mat", Vector3.ZERO, false)
	var corners := []
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_batch.box("warmup", wc + Vector3(sx * hx, 0.7, sz * hz), Vector3(0.12, 1.4, 0.12), GreyboxBatch.HIDDEN + "iron")
			var yaw := {Vector2i(1, 1): 0.0, Vector2i(-1, 1): -PI * 0.5, Vector2i(1, -1): PI * 0.5, Vector2i(-1, -1): PI}[Vector2i(sx, sz)] as float
			corners.append(Transform3D(Basis(Vector3.UP, yaw), wc + Vector3(sx * hx, 0, sz * hz)))
	_instances("RingPosts", "fc_ring_post", corners, FightParts.ring_post)   # D-1401
	var long_ropes := []
	var short_ropes := []
	for y in [0.45, 0.85, 1.25]:
		for sz in [-1, 1]:
			_batch.box("warmup", wc + Vector3(0, y, sz * hz), Vector3(hx * 2.0, 0.04, 0.04), GreyboxBatch.HIDDEN + "rope")
			long_ropes.append(Transform3D(Basis(), wc + Vector3(-hx, y, sz * hz)))
		for sx in [-1, 1]:
			_batch.box("warmup", wc + Vector3(sx * hx, y, 0), Vector3(0.04, 0.04, hz * 2.0), GreyboxBatch.HIDDEN + "rope")
			short_ropes.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), wc + Vector3(sx * hx, y, -hz)))
	_instances("RopesLong", "fc_rope_long", long_ropes, func(k: PartKit) -> void: FightParts.ring_rope(k, hx * 2.0))
	_instances("RopesShort", "fc_rope_short", short_ropes, func(k: PartKit) -> void: FightParts.ring_rope(k, hz * 2.0))


## Fish crates, ice boxes, a hand cart, a bench with tape and towels, a bucket: the market's overflow.
func _dressing() -> void:
	var stacks := [Vector3(-7.6, 0, -8.6), Vector3(-6.7, 0, -8.8), Vector3(7.5, 0, -8.2), Vector3(-7.8, 0, 12.6), Vector3(7.9, 0, 1.0)]
	var crates := [[], [], []]   # plastic fish crates (D-1401), blue, red and yellow
	for i in stacks.size():
		var p: Vector3 = stacks[i]
		for k in 2 + i % 3:
			var at := p + Vector3(0.04 * (k % 2), 0.2 + k * 0.4, 0)
			_batch.box("props", at, Vector3(0.9, 0.38, 0.6), GreyboxBatch.HIDDEN + "crate", Vector3(0, 7 * k, 0))
			crates[(i + k) % 3].append(Transform3D(Basis(Vector3.UP, deg_to_rad(7 * k)), at - Vector3(0, 0.19, 0)))
	for c in 3:
		var col: Color = [Color(0.02, 0.1, 0.3), Color(0.3, 0.025, 0.02), Color(0.45, 0.3, 0.0)][c]
		_instances("FishCrates%d" % c, "fc_crate_%d" % c, crates[c], func(k: PartKit) -> void: FightParts.fish_crate(k, col))
	var ice := []
	for p in [Vector3(-7.6, 0.45, 9.5), Vector3(-7.6, 0.45, 11.0)]:   # ice boxes
		_batch.box("props", p, Vector3(1.0, 0.9, 1.3), GreyboxBatch.HIDDEN + "container_blue")
		ice.append(Transform3D(Basis(), p - Vector3(0, 0.45, 0)))
	_instances("IceBoxes", "fc_ice_box", ice, FightParts.ice_box)
	_batch.box("props", Vector3(7.6, 0.25, -5.5), Vector3(0.5, 0.5, 2.4), GreyboxBatch.HIDDEN + "timber")   # bench by the cage (fighters' kit)
	_look("fc_bench", Transform3D(Basis(), Vector3(7.6, 0, -5.5)), FightParts.kit_bench)
	_batch.box("props", Vector3(4.6, 0.3, 12.8), Vector3(1.6, 0.12, 0.9), GreyboxBatch.HIDDEN + "iron", Vector3(0, -15, 0))   # hand cart
	_look("fc_hand_cart", Transform3D(Basis(Vector3.UP, deg_to_rad(-15)), Vector3(4.6, 0, 12.8)), FightParts.hand_cart)


## What makes the basement a gym (D-1581): heavy bags, a glove rack, tonight's bracket in chalk, cloth banners.
const BAGS: Array[Vector3] = [Vector3(-7.7, 0, 5.4), Vector3(-7.7, 0, 7.4), Vector3(8.35, 0, 6.6), Vector3(8.35, 0, 8.8)]


func _gym() -> void:
	for i in BAGS.size():
		_batch.box("props", BAGS[i] + Vector3(0, 1.35, 0), Vector3(0.34, 1.2, 0.34), GreyboxBatch.HIDDEN + "crate")
		var c := i % 2
		_look("fc_bag_%d" % c, Transform3D(Basis(Vector3.UP, i * 0.8), BAGS[i]), func(k: PartKit) -> void:
			FightParts.heavy_bag(k, CEIL, [Color(0.035, 0.035, 0.04), Color(0.2, 0.1, 0.045)][c]))
	var back := Basis(Vector3.UP, PI)
	_batch.box("props", Vector3(-3.4, 0.85, ROOM_Z1 - 0.28), Vector3(2.5, 1.7, 0.45), GreyboxBatch.HIDDEN + "iron")
	_look("fc_glove_rack", Transform3D(back, Vector3(-3.4, 0, ROOM_Z1 - 0.06)), FightParts.glove_rack)
	_look("fc_bracket_board", Transform3D(back, Vector3(1.2, 1.75, ROOM_Z1 - 0.05)), FightParts.bracket_board)
	for i in 3:
		var c := i % 2
		_look("fc_banner_%d" % c, Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3(-4.6 + i * 4.6, CEIL - 0.3, 3.7)), func(k: PartKit) -> void:
			FightParts.banner(k, [Color(0.03, 0.05, 0.13), Color(0.32, 0.2, 0.02)][c], [Color(0.55, 0.36, 0.05), Color(0.03, 0.04, 0.09)][c]))


## The chain-link: a see-through diamond mesh on every panel (only drawn on screens).
func _cage_mesh() -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in 64:
		for t in 2:
			img.set_pixel(i, (i + t) % 64, Color(0.62, 0.64, 0.66, 1))
			img.set_pixel(i, (64 - i + t) % 64, Color(0.62, 0.64, 0.66, 1))
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.4
	mat.metallic = 0.8
	mat.roughness = 0.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = Vector3(6, 4, 1)
	var side := 2.0 * C.CAGE_RADIUS * tan(PI / 8.0)
	for k in 8:
		var a := k * PI / 4.0
		var q := QuadMesh.new()
		q.size = Vector2(side, 1.9)
		NightKit.mesh(self, q, mat, C.CAGE_CENTER + Vector3(sin(a), 0, cos(a)) * C.CAGE_RADIUS + Vector3(0, 1.08, 0), Vector3(0, a, 0))


func _lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("050506")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6a6456")   # D-1581: people away from the cage were black shapes
	env.ambient_light_energy = 1.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color("2a2520")
	env.fog_density = 0.02
	if palette.realistic and NightKit.forward_plus():
		env.volumetric_fog_enabled = true   # dust hanging in the lamp cones
		env.volumetric_fog_density = 0.035
		env.volumetric_fog_albedo = Color("d8cdb8")
		env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Four hard work lamps over the cage: bright canvas, faces readable, shadows under the brows.
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		var s := SpotLight3D.new()
		s.light_color = Color("ffe2b8")
		s.light_energy = 6.0
		s.spot_range = 7.0
		s.spot_angle = 38.0
		s.shadow_enabled = k < 2
		s.position = C.CAGE_CENTER + Vector3(sin(a) * 1.8, CEIL - 0.35, cos(a) * 1.8)
		add_child(s)
		s.look_at(C.CAGE_CENTER + Vector3(-sin(a) * 0.6, 0, -cos(a) * 0.6))
		_cage_lamps.append(s)
		_look("fc_work_lamp", Transform3D(Basis(), Vector3(s.position.x, CEIL, s.position.z)), func(k: PartKit) -> void:
			FightParts.work_lamp(k, 0.45))
		var bulb := SphereMesh.new()
		bulb.radius = 0.07
		bulb.height = 0.1
		NightKit.mesh(self, bulb, NightKit.glow_mat(Color("fff0d0"), 6.0), s.position - Vector3(0, 0.02, 0))
	# Bare bulbs over the warm-up ropes and two fluorescent tubes that flicker.
	for x in [-3.0, 3.0]:
		var b := OmniLight3D.new()
		b.light_color = Color("ffc27a")
		b.light_energy = 2.4
		b.omni_range = 9.0
		b.position = C.WARMUP_CENTER + Vector3(x, CEIL - 0.6, 0)
		add_child(b)
		var bulb := SphereMesh.new()
		bulb.radius = 0.06
		bulb.height = 0.12
		NightKit.mesh(self, bulb, NightKit.glow_mat(Color("ffd08a"), 5.0), b.position)
		_look("fc_pendant", Transform3D(Basis(), Vector3(b.position.x, CEIL, b.position.z)), func(k: PartKit) -> void:
			FightParts.pendant(k, CEIL - b.position.y - 0.04))
	for p in [Vector3(-6.0, CEIL - 0.08, 3.0), Vector3(6.0, CEIL - 0.08, -8.0)]:
		var t := OmniLight3D.new()
		t.light_color = Color("cfe8ff")
		t.light_energy = 0.9
		t.omni_range = 6.0
		t.position = p + Vector3(0, -0.2, 0)
		add_child(t)
		_tubes.append(t)
		var tube := BoxMesh.new()
		tube.size = Vector3(1.14, 0.035, 0.035)
		NightKit.mesh(self, tube, NightKit.glow_mat(Color("e4f2ff"), 3.0), p + Vector3(0, -0.05, 0))
		_look("fc_tube", Transform3D(Basis(), Vector3(p.x, CEIL, p.z)), func(k: PartKit) -> void: FightParts.tube_fitting(k, 0.12))
	# D-1581: the house name in neon on the wall behind the cage, and its glow.
	var neon := Label3D.new()
	neon.name = "Neon"
	neon.text = "THE BASEMENT"
	neon.font_size = 200
	neon.pixel_size = 0.0036
	neon.modulate = Color(0.3, 0.85, 1.0) * 1.5
	neon.outline_modulate = Color(0.1, 0.5, 0.8, 0.35)
	neon.outline_size = 20
	neon.position = Vector3(0, 2.45, ROOM_Z0 + 0.12)
	add_child(neon)
	var cool := OmniLight3D.new()
	cool.light_color = Color(0.3, 0.8, 1.0)
	cool.light_energy = 1.6
	cool.omni_range = 5.5
	cool.position = Vector3(0, 2.4, ROOM_Z0 + 0.9)
	add_child(cool)
	# Light from the market falling down the stairs.
	var door := SpotLight3D.new()
	door.light_color = Color("9fb6d8")
	door.light_energy = 2.0
	door.spot_range = 8.0
	door.spot_angle = 40.0
	door.position = Vector3(7.0, CEIL + 0.8, ROOM_Z1 + 1.6)
	add_child(door)
	door.look_at(Vector3(6.0, 0, ROOM_Z1 - 2.0))


func _process(_dt: float) -> void:
	if _tubes.is_empty() or Settings.reduced_motion():
		return
	var t := Time.get_ticks_msec() / 1000.0
	var bad := sin(t * 1.3) > 0.92   # now and then the old tube stutters
	_tubes[1].light_energy = (0.15 if bad and sin(t * 41.0) > 0.0 else 0.9)
	_tubes[0].light_energy = 0.85 + 0.05 * sin(t * 100.0)
