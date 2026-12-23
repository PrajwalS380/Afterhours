class_name GlassTowersMap
extends NavigationRegion3D
## The Glass Towers bank block for the "Job" match (DR-016, Stage A greybox, D-1050). Built from code and baked into a
## navigation mesh like the Harbour. North = -Z.
##
##          rival lane (north)                    ← rivals arrive here at the escape (AC7)
##   roof line ▲            jetty + boat ▲          ← the two escapes (Stage A: no cars)
##        ─────── back alley ──────────────
##        ┌── fire exit ───────────────┐
##        │   VAULT  (drill, bags)     │
##        │ ═══ vault wall, door ═════ │
##        │   lobby: counters, pillars │  guards start inside
##        └────── front door ──────────┘  door panel beside it
##            Bank Street (crew start, police arrive)
## The front door and the vault door are StaticBody3D blocks the rules open (`open_door`).

const HALF_X := 70.0
const HALF_Z := 110.0
const BANK_X := 24.0                  ## half width of the bank
const BANK_FRONT := 20.0              ## z of the front wall
const BANK_BACK := -30.0              ## z of the back wall
const VAULT_WALL := -12.0             ## z of the wall between lobby and vault
const WALL_H := 7.0
const DOOR_W := 5.0
const CEILING_Y := 6.4                ## the hall's suspended ceiling, under the roof slab (D-1403)

var zones := {
	"start": Vector3(0, 0, 80),
	"entry": Vector3(0, 0, BANK_FRONT + 2.0),
	"door": Vector3(0, 0, BANK_FRONT + 1.0),
	"panel": Vector3(4.2, 0, BANK_FRONT + 1.2),
	"drill": Vector3(0, 0, VAULT_WALL + 1.2),
	"bags": Vector3(0, 0, -22.0),
	"fire_exit": Vector3(14, 0, BANK_BACK - 2.0),
	"escape_boat": Vector3(42, 0, -78),
	"escape_roof": Vector3(-40, 0, -74),
	"rivals": Vector3(0, 0, -102),
}
var guard_posts: Array[Vector3] = [Vector3(-12, 0, 10), Vector3(12, 0, 10), Vector3(-16, 0, -4), Vector3(16, 0, -4),
	Vector3(-8, 0, -22), Vector3(8, 0, -22), Vector3(0, 0, 4), Vector3(-20, 0, 14)]
var police_spawns: Array[Vector3] = [Vector3(-30, 0, 100), Vector3(30, 0, 100), Vector3(-60, 0, 40), Vector3(60, 0, 40)]
var doors := {}                       ## "front" | "vault" → StaticBody3D (null once open)
var palette: Greybox
var _batch: GreyboxBatch
static var _meshes := {}              ## PartKit models drawn as MultiMeshes, built once per key


func build(with_nav := true, with_lights := true) -> void:
	palette = Greybox.new(self)
	_batch = GreyboxBatch.new(self, palette)
	_batch.cell_size = 60.0
	_batch.no_fade_chunks = ["ground", "skyline"]
	_ground()
	_bank()
	_back_alley()
	_street()
	_forecourt()
	_entrance()
	_skyline()
	# The yard behind the bank is old concrete in pieces, each lit by the lamps near it; the tarmac was one black sheet.
	for ix in 3:
		for iz in 2:
			_batch.box("yard_%d%d" % [ix, iz], Vector3((ix - 1) * 44.0, 0.003, BANK_BACK - 0.3 - 17.0 - iz * 34.0), Vector3(44.0, 0.014, 34.0), "pavement", Vector3.ZERO, false)
			if palette.realistic:
				_batch.set_chunk_material("yard_%d%d" % [ix, iz], "pavement", OwnSurfaces.make("cracked_concrete", {"puddles": 0.6, "wetness": 0.5, "brightness": 0.6}))
	if palette.realistic:                 # fewer, larger puddles on the open tarmac (C-15: it looked like camouflage)
		_batch.set_chunk_material("ground", "road", NightKit.wet_road(0.6))
	_batch.finish()
	NightKit.roofs(self, [{"c": Vector3(0, 0, (BANK_FRONT + BANK_BACK) * 0.5), "w": BANK_X * 2.0, "d": BANK_FRONT - BANK_BACK, "top": WALL_H + 0.6}])
	if with_lights:
		_lights()
	doors["front"] = palette.box("FrontDoor", Vector3(0, 1.6, BANK_FRONT), Vector3(DOOR_W, 3.2, 0.5), "safe")
	doors["vault"] = palette.box("VaultDoor", Vector3(0, 1.6, VAULT_WALL), Vector3(DOOR_W, 3.2, 0.9), "safe")
	# The doors' looks ride on their blocks, so they go when the rules open them (D-1403).
	_door_look(doors["front"], "gt_front_doors", func(k: PartKit) -> void: BankParts.front_doors(k, DOOR_W, 3.2))
	_door_look(doors["vault"], "gt_vault_door", func(k: PartKit) -> void: BankParts.vault_door(k, DOOR_W, 3.2))
	if with_nav:
		_bake()


func _door_look(body: Node3D, key: String, build: Callable) -> void:
	for c in body.get_children():
		if c is MeshInstance3D:
			c.visible = false
	var n := Node3D.new()
	n.name = "Look"
	n.position = Vector3(0, -1.6, 0)
	body.add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", 80.0, key)


## Opens a door: the block is removed and the navigation is rebaked so bots walk through.
func open_door(id: String) -> void:
	var d: StaticBody3D = doors.get(id)
	if d == null:
		return
	doors[id] = null
	d.get_parent().remove_child(d)
	d.queue_free()
	if navigation_mesh != null:
		bake_navigation_mesh(false)


## Under the bank's roof (the weather stops drawing rain there).
func is_indoors(p: Vector3) -> bool:
	return absf(p.x) < BANK_X and p.z < BANK_FRONT and p.z > BANK_BACK and p.y < WALL_H


func is_open(id: String) -> bool:
	return doors.get(id) == null


func _bake() -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 46.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation_mesh = nm
	bake_navigation_mesh(false)


## Sodium lamps on Bank Street and the alley, the bank's lit sign and glass, cool lobby light, the vault's red work
## light and the jetty lamp: the routes read at night (Stage A greybox; the realism pass replaces the boxes, D-65).
func _lights() -> void:
	for x in [-30.0, -10.0, 10.0, 30.0]:
		NightKit.street_lamp(self, Vector3(x, 0, 34), NightKit.SODIUM, 7.0, -1.0)
	var pools: Array[Vector3] = []
	for x in [-30.0, -10.0, 10.0, 30.0]:
		pools.append(Vector3(x, 0.045, 32.5))
	for p in [Vector3(-12.2, 0, 56), Vector3(11, 0, 56), Vector3(-23.5, 0, 74), Vector3(20.5, 0, 74), Vector3(-12.2, 0, 92), Vector3(11, 0, 92)]:
		NightKit.street_lamp(self, p, NightKit.SODIUM, 7.0, -1.0)   # D-1579: the car park was unlit
		pools.append(p + Vector3(0, 0.045, -1.5))
	var pool_mat := ShaderMaterial.new()
	pool_mat.shader = preload("res://game/art/shaders/light_pool.gdshader")
	pool_mat.set_shader_parameter("grain", NightKit.noise(0.08, 128))
	pool_mat.set_shader_parameter("tint", Color(1.0, 0.66, 0.34))
	pool_mat.set_shader_parameter("strength", 0.11)
	var pool := AlleyParts.light_pools(pools, 11.0, 10.0, pool_mat)
	pool.name = "LampPools"
	add_child(pool)
	for p in [Vector3(-24, 0, -48), Vector3(14, 0, -50), Vector3(42, 0, -70), Vector3(-36, 0, -66)]:
		NightKit.street_lamp(self, p, NightKit.SODIUM, 6.0, 1.0)
	var sign := Label3D.new()
	sign.text = "GLASS TOWERS BANK"
	sign.font_size = 160
	sign.pixel_size = 0.01
	sign.modulate = Color(0.75, 0.95, 1.0)
	sign.outline_size = 0
	sign.position = Vector3(0, WALL_H - 1.2, BANK_FRONT + 0.35)
	add_child(sign)
	var glow := NightKit.glow_mat(Color(0.35, 0.75, 1.0), 1.1)
	var band := BoxMesh.new()
	band.size = Vector3(BANK_X * 2.0 - 1.0, 0.25, 0.1)
	NightKit.mesh(self, band, glow, Vector3(0, WALL_H - 0.3, BANK_FRONT + 0.36))
	# D-1579: a slim line of light round the tower's crown (it was seven glowing bars across the front).
	var tower_z := (BANK_FRONT + BANK_BACK) * 0.5 - 4.0
	for side in 4:
		var line := BoxMesh.new()
		line.size = Vector3(16.3 if side % 2 == 0 else 14.3, 0.16, 0.1)
		var out := Basis(Vector3.UP, side * PI * 0.5) * Vector3.BACK
		var crown := NightKit.mesh(self, line, glow, Vector3(0, 32.7, tower_z) + out * (7.08 if side % 2 == 0 else 8.08))
		crown.rotation.y = side * PI * 0.5
	for p in [Vector3(-14, 5.2, 10), Vector3(0, 5.2, 10), Vector3(14, 5.2, 10), Vector3(-14, 5.2, -5), Vector3(0, 5.2, -5), Vector3(14, 5.2, -5)]:
		_light(p, Color("ffe3bd"), 2.3, 13.5)     # C-15: six warm lamps under the rings (three cold ones left the hall black)
	for x: float in [-15.0, 15.0]:
		_light(Vector3(x, 5.0, -21), Color("dcebff"), 1.5, 13.0)
	_light(Vector3(0, 4.5, -20), Color(1.0, 0.25, 0.2), 1.1, 12.0)      # the vault's red work light
	for x: float in [-20.0, 4.0]:        # floodlights on the bank's back wall: the alley was black (C-15)
		var flood := SpotLight3D.new()
		flood.light_color = Color("ffd8a4")
		flood.light_energy = 5.5
		flood.spot_range = 46.0
		flood.spot_angle = 62.0
		flood.spot_attenuation = 0.8
		add_child(flood)
		flood.look_at_from_position(Vector3(x, 6.3, BANK_BACK - 1.0), Vector3(x + 4.0, 0, BANK_BACK - 26.0))
	_light(Vector3(0, 3.0, BANK_FRONT + 3), Color(0.5, 0.8, 1.0), 1.2, 9.0)


func _light(pos: Vector3, color: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.position = pos
	add_child(l)


func _ground() -> void:
	_batch.box("ground", Vector3(0, -0.5, 0), Vector3(HALF_X * 2, 1, HALF_Z * 2), "road")
	for side in [-1, 1]:
		_batch.box("ground", Vector3(side * (HALF_X + 0.5), 4, 0), Vector3(1, 8, HALF_Z * 2), GreyboxBatch.HIDDEN + "wall")
	_batch.box("ground", Vector3(0, 4, -HALF_Z - 0.5), Vector3(HALF_X * 2, 8, 1), GreyboxBatch.HIDDEN + "wall")
	_batch.box("ground", Vector3(0, 4, HALF_Z + 0.5), Vector3(HALF_X * 2, 8, 1), GreyboxBatch.HIDDEN + "wall")
	# D-1436: the boundary drawn as precast bays with wire on top, 8 m high, facing in, in one MultiMesh.
	var xfs: Array[Transform3D] = []
	for side in 4:
		var basis := Basis(Vector3.UP, side * PI * 0.5)
		var l := HALF_X * 2.0 if side % 2 == 0 else HALF_Z * 2.0
		var other := HALF_Z if side % 2 == 0 else HALF_X
		var n := ceili(l / 5.0)
		for i in n:
			xfs.append(Transform3D(basis.scaled(Vector3(l / n / 5.0, 8.0 / 6.0, 1)), basis * Vector3(-l * 0.5 + (i + 0.5) * l / n, 0, -other - 0.5)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BuildingParts.unit_mesh("perimeter_wall")
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "BoundaryBays"
	mi.multimesh = mm
	add_child(mi)


func _bank() -> void:
	var depth := BANK_FRONT - BANK_BACK
	var mid_z := (BANK_FRONT + BANK_BACK) * 0.5
	_batch.box("bank", Vector3(0, 0.05, mid_z), Vector3(BANK_X * 2, 0.1, depth), "floor")
	# Front wall with the door gap; the glass towers rise above the banking hall.
	var seg := BANK_X - DOOR_W * 0.5
	for side in [-1, 1]:
		_batch.box("bank", Vector3(side * (DOOR_W * 0.5 + seg * 0.5), WALL_H * 0.5, BANK_FRONT), Vector3(seg, WALL_H, 0.6), "curtain_glass")
		_batch.box("bank", Vector3(side * BANK_X, WALL_H * 0.5, mid_z), Vector3(0.6, WALL_H, depth), "curtain_glass")
	_batch.box("bank", Vector3(0, 3.2 + (WALL_H - 3.2) * 0.5, BANK_FRONT), Vector3(DOOR_W, WALL_H - 3.2, 0.6), "curtain_glass")   # over the doors
	_batch.box("bank", Vector3(0, WALL_H + 0.3, mid_z), Vector3(BANK_X * 2, 0.6, depth), "wall")   # roof
	_batch.box("bank", Vector3(0, 20, mid_z - 4), Vector3(16, 26, 14), "curtain_glass")                     # tower block above
	# Back wall with the fire exit gap at x = 14.
	_batch.box("bank", Vector3(-5, WALL_H * 0.5, BANK_BACK), Vector3(38, WALL_H, 0.6), "curtain_glass")
	_batch.box("bank", Vector3(20.5, WALL_H * 0.5, BANK_BACK), Vector3(7, WALL_H, 0.6), "curtain_glass")
	# Vault wall with the vault door gap.
	for side in [-1, 1]:
		_batch.box("bank", Vector3(side * (DOOR_W * 0.5 + seg * 0.5), WALL_H * 0.5, VAULT_WALL), Vector3(seg, WALL_H, 0.9), "safe")
	# Lobby: teller counters and pillars (cover for the vault fight), drawn part by part (D-1403).
	var counters := []
	for x in [-14.0, -5.0, 5.0, 14.0]:
		_batch.box("bank", Vector3(x, 0.55, 6.0), Vector3(6.0, 1.1, 1.0), GreyboxBatch.HIDDEN + "stall")
		counters.append(Transform3D(Basis(), Vector3(x, 0, 6.0)))
	_instances("TellerCounters", "gt_counter", counters, BankParts.teller_counter)
	var pillars := []
	for x in [-18.0, -9.0, 9.0, 18.0]:
		_batch.box("bank", Vector3(x, WALL_H * 0.5, -3.0), Vector3(1.2, WALL_H, 1.2), GreyboxBatch.HIDDEN + "wall")
		pillars.append(Transform3D(Basis(), Vector3(x, 0.1, -3.0)))
	_instances("Pillars", "gt_pillar", pillars, func(k: PartKit) -> void: BankParts.pillar(k, CEILING_Y - 0.1))
	# Vault: deposit boxes along the walls, the cash cage in the middle.
	var boxes := []
	for side in [-1, 1]:
		_batch.box("bank", Vector3(side * (BANK_X - 1.0), 1.5, -21.0), Vector3(1.4, 3.0, 14.0), GreyboxBatch.HIDDEN + "safe")
		boxes.append(Transform3D(Basis(Vector3.UP, 0.0 if side < 0 else PI), Vector3(side * (BANK_X - 1.0), 0.1, -21.0)))
	_instances("DepositBoxes", "gt_deposit_wall", boxes, func(k: PartKit) -> void: BankParts.deposit_wall(k, 14.0))
	_batch.box("bank", Vector3(0, 0.5, -25.0), Vector3(5.0, 1.0, 2.0), GreyboxBatch.HIDDEN + "crate")
	_instances("CashCart", "gt_cash_cart", [Transform3D(Basis(), Vector3(0, 0.1, -25.0))], BankParts.cash_cart)
	_hall_finish(mid_z, depth)


## The banking hall's finishes (D-1403): marble floor, lined walls (marble wainscot, plaster, pilasters, cornice) on
## the inside faces, a suspended ceiling with light panels under the roof.
func _hall_finish(mid_z: float, depth: float) -> void:
	var inner := BANK_X - 0.3
	# The floor and the ceiling in eight pieces each (C-15): a phone lights a mesh with at most 8 lamps.
	var stone := HeistRooms.indoor(0, Color("8f8472"))
	var tiles := HeistRooms.indoor(5, Color("b4b1a6"))
	var glow := NightKit.glow_mat(Color("ffe6c0"), 1.7)
	for ix in 2:
		for iz in 4:
			var w2 := inner
			var d2 := (depth - 0.6) / 4.0
			var at := Vector3((ix - 0.5) * w2, 0, BANK_BACK + 0.3 + (iz + 0.5) * d2)
			var key := "gt_hall_%d%d" % [ix, iz]
			_instances("HallFloor%d%d" % [ix, iz], key + "f", [Transform3D(Basis(), at + Vector3(0, 0.1, 0))], func(k: PartKit) -> void:
				k.custom_mats["stone"] = stone
				k.box("stone", Color.WHITE, Vector3(0, 0.0055, 0), Vector3(w2, 0.011, d2)))
			_instances("HallCeiling%d%d" % [ix, iz], key + "c", [Transform3D(Basis(), at + Vector3(0, CEILING_Y, 0))], func(k: PartKit) -> void:
				k.custom_mats["tiles"] = tiles
				k.custom_mats["panel"] = glow
				k.box("tiles", Color.WHITE, Vector3(0, 0.01, 0), Vector3(w2, 0.02, d2))
				for x in 6:                                 # downlights in rows, a deep beam between the bays
					for z in 3:
						var l := Vector3(-w2 * 0.5 + (x + 0.5) * w2 / 6.0, 0, -d2 * 0.5 + (z + 0.5) * d2 / 3.0)
						k.cyl("paint", Color(0.5, 0.5, 0.47), l, l - Vector3(0, 0.02, 0), 0.19, -1.0, 16)
						k.cyl("panel", Color.WHITE, l - Vector3(0, 0.02, 0), l - Vector3(0, 0.024, 0), 0.15, -1.0, 16)
				k.box("paint_matte", BankParts.PLASTER, Vector3(0, -0.13, -d2 * 0.5), Vector3(w2, 0.26, 0.5))
				k.box("paint_matte", BankParts.PLASTER, Vector3(0, -0.1, 0), Vector3(0.45, 0.2, d2)))
	var h := CEILING_Y - 0.1
	var seg := inner - DOOR_W * 0.5
	var walls := [   # [origin, yaw, length]: each run of wall face inside, +z of the run into the room
		[Vector3(inner, 0.1, BANK_FRONT - 0.3), PI, seg], [Vector3(-DOOR_W * 0.5, 0.1, BANK_FRONT - 0.3), PI, seg],
		[Vector3(-inner, 0.1, BANK_FRONT - 0.3), PI * 0.5, depth - 0.6], [Vector3(inner, 0.1, BANK_BACK + 0.3), -PI * 0.5, depth - 0.6],
		[Vector3(-inner, 0.1, BANK_BACK + 0.3), 0.0, 14.0 + inner], [Vector3(17.0, 0.1, BANK_BACK + 0.3), 0.0, inner - 17.0],
		[Vector3(-inner, 0.1, VAULT_WALL + 0.45), 0.0, seg], [Vector3(DOOR_W * 0.5, 0.1, VAULT_WALL + 0.45), 0.0, seg],
		[Vector3(inner, 0.1, VAULT_WALL - 0.45), PI, seg], [Vector3(-DOOR_W * 0.5, 0.1, VAULT_WALL - 0.45), PI, seg],
	]
	# The side walls run through both rooms: lined in stone up to the vault's wall, in steel behind it (C-15).
	var front_l := BANK_FRONT - 0.3 - VAULT_WALL
	var back_l := VAULT_WALL - BANK_BACK - 0.3
	walls[2] = [Vector3(-inner, 0.1, BANK_FRONT - 0.3), PI * 0.5, front_l]
	walls[3] = [Vector3(inner, 0.1, VAULT_WALL), -PI * 0.5, front_l]
	for run: Array in [[Vector3(-inner, 0.1, VAULT_WALL), PI * 0.5, back_l], [Vector3(inner, 0.1, BANK_BACK + 0.3), -PI * 0.5, back_l], walls[4], walls[5], walls[8], walls[9]]:
		var l: float = run[2]
		_instances("Steel%d" % get_child_count(), "gt_steel_%d" % int(l * 10.0), [Transform3D(Basis(Vector3.UP, run[1]), run[0])], func(k: PartKit) -> void:
			BankParts.steel_lining(k, l, h))
	for i: int in [0, 1, 2, 3, 6, 7]:
		var w: Array = walls[i]
		var l: float = w[2]
		_instances("Lining%d" % i, "gt_lining_%d" % int(l * 10.0), [Transform3D(Basis(Vector3.UP, w[1]), w[0])], func(k: PartKit) -> void:
			BankParts.lining(k, l, h))
	_lobby_life(inner)


## What makes it a bank's hall (C-15): the vault's portal, lifts, arches, banners, clocks, ring lights, ropes, a star in the
## floor. Looks only, all on the walls, the floor or the ceiling (queue ropes never collided anywhere in the game).
func _lobby_life(inner: float) -> void:
	_instances("VaultPortal", "gt_portal", [Transform3D(Basis(), Vector3(0, 0.0, VAULT_WALL))], func(k: PartKit) -> void:
		k.custom_mats["panel"] = NightKit.glow_mat(Color("ffe6c0"), 1.7)
		BankParts.vault_portal(k, DOOR_W, 3.2, CEILING_Y, 0.9))
	_instances("Lifts", "gt_lifts", [Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(inner - 0.03, 0.1, -3.5)),
		Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-inner + 0.03, 0.1, -3.5))], BankParts.lifts)
	var lamp := NightKit.glow_mat(Color("ffe2b4"), 2.2)
	var hung := func(k: PartKit, pieces: Array) -> void:      # [piece, x, scale]
		k.custom_mats["lamp"] = lamp
		for p: Array in pieces:
			k.push(Transform3D(Basis().scaled(Vector3(p[2], p[2], 1.0)), Vector3(p[1], 0, 0.06)))
			HeistDressing.wall_piece(k, p[0], int(absf(p[1])) % 3, "lamp")
			k.pop()
	_instances("SideWalls", "gt_side_wall", [Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-inner, 0.1, 9.5)), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(inner, 0.1, 9.5))], func(k: PartKit) -> void:
		hung.call(k, [["arch", -6.5, 1.35], ["sconce", -4.2, 1.2], ["drape", -2.4, 1.3], ["canvas", 0.6, 1.2], ["drape", 3.4, 1.3], ["sconce", 5.2, 1.2], ["arch", 7.4, 1.35]]))
	_instances("VaultWallLife", "gt_vault_wall", [Transform3D(Basis(), Vector3(-13.3, 0.1, VAULT_WALL + 0.45)), Transform3D(Basis(), Vector3(13.3, 0.1, VAULT_WALL + 0.45))], func(k: PartKit) -> void:
		hung.call(k, [["arch", -7.6, 1.35], ["sconce", -5.2, 1.2], ["drape", -3.3, 1.3], ["crest", 0.0, 1.3], ["drape", 3.3, 1.3], ["sconce", 5.2, 1.2], ["arch", 7.6, 1.35]]))
	var rings := []
	for x: float in [-13.5, 0.0, 13.5]:
		rings.append(Transform3D(Basis().scaled(Vector3(1.7, 1.0, 1.7)), Vector3(x, CEILING_Y - 0.12, 1.5)))
	_instances("RingLights", "gt_ring", rings, func(k: PartKit) -> void:
		k.custom_mats["lamp"] = lamp
		k.lathe("paint", BankParts.BRASS, Vector3.ZERO, Vector3.DOWN, PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.19, 0.05), Vector2(0.05, 0.1), Vector2(0.0, 0.1)]), 24)
		for n in 3:
			var r: float = [1.15, 0.8, 0.45][n]
			var y := -1.5 + n * 0.32
			for q in 4:
				var a := q * PI * 0.5 + n * 0.5
				k.cyl("paint", BankParts.BRASS, Vector3(cos(a) * 0.05, -0.06, sin(a) * 0.05), Vector3(cos(a) * r, y, sin(a) * r), 0.006, -1.0, 5, false)
			k.torus("paint", BankParts.BRASS, Vector3(0, y + 0.03, 0), Vector3.UP, r, 0.03, 44, 8)
			k.torus("lamp", Color.WHITE, Vector3(0, y - 0.015, 0), Vector3.UP, r, 0.024, 44, 6))
	_instances("FloorStar", "gt_star", [Transform3D(Basis(), Vector3(0, 0.107, 11.5))], func(k: PartKit) -> void:
		k.push(Transform3D(Basis().scaled(Vector3(1.6, 1.0, 1.6)), Vector3.ZERO))
		HeistDressing.on_floor(k, "medallion", Vector2(26.0, 9.4), [], 0)
		k.pop())
	var ropes := []
	for x: float in [-14.0, -5.0, 5.0, 14.0]:
		for s: float in [-1.0, 1.0]:
			ropes.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + s * 1.0, 0.11, 7.9)))
	_instances("QueueRopes", "gt_rope", ropes, HeistRoomParts.queue_rope)
	_instances("DoorMat", "gt_mat", [Transform3D(Basis(), Vector3(0, 0.111, BANK_FRONT - 2.6))], func(k: PartKit) -> void:
		k.box("rubber", Color(0.022, 0.023, 0.024), Vector3(0, 0.006, 0), Vector3(4.4, 0.012, 2.2))
		for i in 26:
			k.box("fabric", Color(0.06, 0.06, 0.065), Vector3(0, 0.0125, -1.0 + i * 0.08), Vector3(4.2, 0.004, 0.045)))
	_instances("VaultMarks", "gt_vault_marks", [Transform3D(Basis(), Vector3(0, 0.111, -21.0))], func(k: PartKit) -> void:
		HeistDressing.on_floor(k, "lanes", Vector2(30.0, 16.0), [[Vector3(0, 0, 8.2), Vector3.FORWARD], [Vector3(14.0, 0, -8.6), Vector3.BACK]], 2))


## One PartKit model drawn at every transform in `xfs` with a single MultiMesh (D-1403).
func _instances(node_name: String, key: String, xfs: Array, build: Callable) -> void:
	if xfs.is_empty():
		return
	if not _meshes.has(key):
		var k := PartKit.new(false)
		k.main_words = true
		build.call(k)
		_meshes[key] = k.mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _meshes[key]
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.visibility_range_end = 120.0
	add_child(mmi)


func _back_alley() -> void:
	# Dumpsters and crates in the alley; the jetty to the boat (east) and the roof line anchor (west). Drawn part by
	# part over invisible blocks (D-1404).
	var bins := [Vector3(-20, 0.8, -40), Vector3(4, 0.8, -44), Vector3(28, 0.8, -40)]
	for i in bins.size():
		var p: Vector3 = bins[i]
		_batch.box("alley", p, Vector3(3.0, 1.6, 1.6), GreyboxBatch.HIDDEN + "container_green")
		_instances("Dumpster%d" % i, "gt_dumpster_%d" % (i % 2), [Transform3D(Basis(Vector3.UP, PI if p.z < -42.0 else 0.0),
			Vector3(p.x, 0, p.z))], func(k: PartKit) -> void: AlleyParts.dumpster(k, i % 2))
	_batch.box("alley", Vector3(42, 0.1, -86), Vector3(12, 0.2, 14), GreyboxBatch.HIDDEN + "pier")
	_instances("BoatApron", "gt_boat_apron", [Transform3D(Basis(Vector3.UP, PI), Vector3(42, 0, -86))], func(k: PartKit) -> void: AlleyParts.boat_apron(k, 12.0, 14.0))   # D-1437
	_batch.box("alley", Vector3(42, 0.6, -92), Vector3(3.0, 1.2, 6.0), GreyboxBatch.HIDDEN + "boat")
	_boat_ashore(Vector3(42, 0.2, -92))
	_batch.box("alley", Vector3(-40, 6.0, -80), Vector3(4.0, 12.0, 4.0), GreyboxBatch.HIDDEN + "tower")      # the roof line's building
	_instances("RoofLineTower", "gt_service_tower", [Transform3D(Basis(), Vector3(-40, 0, -80))], func(k: PartKit) -> void: AlleyParts.service_tower(k, 4.0, 12.0))   # D-1436
	_batch.box("alley", Vector3(-40, 0.05, -74), Vector3(5.0, 0.1, 3.0), GreyboxBatch.HIDDEN + "rail")       # the line's landing mark
	_instances("LandingMark", "gt_landing_mark", [Transform3D(Basis(), Vector3(-40, 0.0, -74))], func(k: PartKit) -> void: AlleyParts.landing_mark(k, 5.0, 3.0))
	var loads := ["cargo_cartons", "cargo_sacks", "cargo_tarp", "cargo_cartons"]
	var crates := [Vector3(-12, 0.6, -64), Vector3(16, 0.6, -60), Vector3(-30, 0.6, -52), Vector3(34, 0.6, -64)]
	for i in crates.size():
		var p: Vector3 = crates[i]
		_batch.box("alley", p, Vector3(2.0, 1.2, 2.0), GreyboxBatch.HIDDEN + "crate")
		var id: String = loads[i]
		_instances("Cargo%d" % i, "gt_" + id, [Transform3D(Basis(Vector3.UP, i * 0.7).scaled(Vector3(2.0, 1.2, 2.0)),
			Vector3(p.x, 0, p.z))], func(k: PartKit) -> void: CargoParts.build(k, id))


## The escape boat: a small trawler hauled out on keel blocks at the end of the slip (looks only; the old block is
## the deck you stand on).
func _boat_ashore(foot: Vector3) -> void:
	var sc := 0.67
	_instances("BoatCradle", "gt_boat_cradle", [Transform3D(Basis(), foot)], func(k: PartKit) -> void:
		AlleyParts.boat_cradle(k, Trawler.LENGTH * sc, Trawler.BEAM * sc))
	var boat := Trawler.build()
	boat.name = "BoatLook"
	boat.scale = Vector3.ONE * sc
	boat.position = foot + Vector3(0, 0.16 + Trawler.DRAFT * sc, 0)
	add_child(boat)
	boat.set_process(false)   # on the blocks it doesn't ride a swell


func _street() -> void:
	var cars := [Vector3(-18, 0.75, 44), Vector3(14, 0.75, 52), Vector3(-6, 0.75, 64), Vector3(24, 0.75, 34), Vector3(-28, 0.75, 30)]
	for i in cars.size():
		var p: Vector3 = cars[i]
		_batch.box("street", p, Vector3(4.2, 1.5, 1.9), GreyboxBatch.HIDDEN + "car")
		var car := MeshInstance3D.new()   # the drivable cars' parts, baked (D-1404)
		car.name = "ParkedCar%d" % i
		car.mesh = ParkedCars.mesh(ParkedCars.pick("glass_towers", i))
		car.position = Vector3(p.x, 0, p.z)
		car.rotation.y = PI * 0.5 + (PI if i % 2 == 1 else 0.0)
		car.visibility_range_end = 140.0
		add_child(car)
	var parts := BuildingParts.Batch.new()   # D-1418: loading shutters, bands and pipes on the warehouses' street faces
	for side in [-1, 1]:
		_batch.box("street", Vector3(side * 48, 6.0, 40), Vector3(26, 12, 40), "warehouse")
		_batch.box("street", Vector3(side * 50, 5.0, -40), Vector3(24, 10, 30), "warehouse")
		_warehouse_face(parts, Vector3(side * 35.0, 0, 40.0), side, 40.0, 12.0)
		_warehouse_face(parts, Vector3(side * 38.0, 0, -40.0), side, 30.0, 10.0)
	parts.finish(self)


const PLAZA_FRONT := 37.0             ## z where the bank's paved plaza meets the car park
const TREES: Array[Vector3] = [Vector3(-8.5, 0, 27), Vector3(8.5, 0, 27), Vector3(-16.5, 0, 24), Vector3(16.5, 0, 24)]


## D-1579: the bank's forecourt. A stone plaza with trees in planters up to the doors, a paved car park with painted
## bays round every parked car, and the drive in the middle left as tarmac. The paving is looks only.
func _forecourt() -> void:
	_batch.box("ground", Vector3(0, 0.005, (BANK_FRONT + PLAZA_FRONT) * 0.5), Vector3(46, 0.03, PLAZA_FRONT - BANK_FRONT), "plaza", Vector3.ZERO, false)
	for side in [-1.0, 1.0]:
		for z in [52.5, 83.5]:   # in pieces, so the lamps near each one light it
			_batch.box("ground", Vector3(side * 19.0, 0.003, z), Vector3(31, 0.026, 31), "pavement", Vector3.ZERO, false)
	var planters := []
	for at in TREES:
		planters.append(Transform3D(Basis(Vector3.UP, at.x), at))
		for body: Array in YardParts.BODIES["planter_tree"]:
			_batch.box("street", at + (body[0] as Vector3), body[1], GreyboxBatch.HIDDEN + "wall")
	_instances("PlazaTrees", "gt_tree", planters, func(k: PartKit) -> void: YardParts.build(k, "planter_tree"))
	var white := Color(0.78, 0.77, 0.72)
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	for col: Array in [[-6.4, 44.0, 9], [-18.0, 44.0, 9], [-29.0, 44.0, 9], [6.4, 44.0, 9], [15.0, 44.0, 9], [26.0, 44.0, 9]]:
		for i in int(col[2]) + 1:       # bays 2.9 m wide, cars side on to the drive
			_stripe(paint, Vector2(col[0], float(col[1]) - 1.45 + i * 2.9), Vector2(5.0, 0.1), white)
	for i in 12:                        # the drive's centre line
		_stripe(paint, Vector2(0, 42.0 + i * 5.0), Vector2(0.12, 2.4), white)
	for i in 9:                         # zebra from the car park to the plaza
		_stripe(paint, Vector2(-3.2 + i * 0.8, 38.7), Vector2(0.42, 2.6), white)
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/ground_paint.gdshader")
	var mi := MeshInstance3D.new()
	mi.name = "ForecourtPaint"
	mi.mesh = paint.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The bank's front and back (C-15): a glass canopy over the revolving door, fins of light up the wall, flags, benches and bins
## by the planters, bike hoops; pipes, chillers and a lit door at the back. Looks only.
func _entrance() -> void:
	_instances("Canopy", "gt_canopy", [Transform3D(Basis(), Vector3(0, 0, BANK_FRONT + 0.3))], func(k: PartKit) -> void: BankParts.canopy(k, 9.0, 3.2, 3.75))
	var fins := []
	for x: float in [-21.0, -17.0, -13.0, -9.0, 9.0, 13.0, 17.0, 21.0]:
		fins.append(Transform3D(Basis(), Vector3(x, 0, BANK_FRONT + 0.3)))
	_instances("Fins", "gt_fin", fins, func(k: PartKit) -> void:
		k.custom_mats["fin"] = NightKit.glow_mat(Color("ffd9a0"), 0.9)
		k.box("paint", Color(0.16, 0.165, 0.17), Vector3(0, 3.3, 0.14), Vector3(0.1, 6.6, 0.28))
		k.box("raw", BankParts.MARBLE * 0.7, Vector3(0, 0.3, 0.17), Vector3(0.5, 0.6, 0.34))
		k.box("fin", Color.WHITE, Vector3(0, 3.5, 0.283), Vector3(0.03, 5.6, 0.008)))
	var poles := []
	for x: float in [-22.6, -21.4, 21.4, 22.6]:
		poles.append(Transform3D(Basis(), Vector3(x, 0, BANK_FRONT + 2.2)))
	_instances("Flags", "gt_flag", poles, func(k: PartKit) -> void:
		k.cyl("raw", BankParts.MARBLE * 0.6, Vector3.ZERO, Vector3(0, 0.25, 0), 0.28, 0.24, 18)
		k.cyl("paint", Color(0.42, 0.43, 0.44), Vector3(0, 0.2, 0), Vector3(0, 8.4, 0), 0.05, 0.03, 10)
		k.blob("paint", BankParts.BRASS, Vector3(0, 8.45, 0), Vector3.ONE * 0.07, Basis(), 1.0, 12, 8)
		var rows := []                                          # wet cloth, hanging in folds
		for j in 9:
			var row := []
			for i in 13:
				var u := i / 12.0
				var v := j / 8.0
				row.append(Vector3(0.04 + u * (0.75 - 0.25 * v), 8.2 - v * 1.7 - u * (0.75 - 0.35 * v), 0.09 * sin(u * 11.0 + v * 2.0) * u))
			rows.append(row)
		for flip: bool in [false, true]:
			var n := Vector3.BACK if flip else Vector3.FORWARD
			k.grid("cloth", Color(0.02, 0.09, 0.14), rows, false, flip, func(_p: Vector3) -> Vector3: return n))
	var benches := []
	for x: float in [-12.5, 12.5]:
		benches.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, BANK_FRONT + 1.1)))
	_instances("Benches", "gt_bench", benches, HeistRoomParts.plain_bench)
	var back := []
	for x: float in [-19.0, -9.0, 3.0]:
		back.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, BANK_BACK - 0.3)))
	_instances("BackWall", "gt_back_wall", back, func(k: PartKit) -> void:
		k.custom_mats["lamp"] = NightKit.glow_mat(Color("ffd9a0"), 2.2)
		for p: Array in [["pipes", -2.2, 1.0], ["panel", -0.9, 1.0], ["cage", 0.3, 1.2], ["meter", 1.3, 1.0], ["bills", 3.2, 1.0]]:
			k.push(Transform3D(Basis().scaled(Vector3(p[2], p[2], 1.0)), Vector3(p[1], 0, 0.0)))
			HeistDressing.wall_piece(k, p[0], 1, "lamp")
			k.pop()
		k.box("raw", Color(0.12, 0.115, 0.105), Vector3(0.5, 0.18, 0.03), Vector3(8.0, 0.36, 0.06))
		for i in 2:                                             # chillers on brackets, high on the wall
			var c := Vector3(-0.6 + i * 1.5, 4.3, 0.36)
			k.box("paint", Color(0.36, 0.36, 0.33), c, Vector3(1.1, 0.85, 0.5))
			k.torus("metal_dark", Color(0.05, 0.05, 0.05), c + Vector3(-0.15, 0, 0.255), Vector3.BACK, 0.33, 0.015, 26, 5)
			k.cyl("metal_dark", Color(0.03, 0.03, 0.03), c + Vector3(-0.15, 0, 0.245), c + Vector3(-0.15, 0, 0.254), 0.32, -1.0, 24)
			for q in 5:
				k.torus("metal", Color(0.3, 0.3, 0.3), c + Vector3(-0.15, 0, 0.262), Vector3.BACK, 0.05 + q * 0.06, 0.004, 20, 3)
			for s: float in [-0.4, 0.4]:
				k.box("metal_dark", Color(0.05, 0.05, 0.05), c + Vector3(s, -0.47, -0.05), Vector3(0.05, 0.06, 0.62)))
	_instances("FireExit", "gt_fire_exit", [Transform3D(Basis(Vector3.UP, PI), Vector3(15.5, 0, BANK_BACK - 0.3))], func(k: PartKit) -> void:
		k.custom_mats["exit"] = NightKit.glow_mat(Color(0.1, 0.9, 0.35), 1.4)
		k.box("exit", Color.WHITE, Vector3(0, 3.05, 0.05), Vector3(0.9, 0.3, 0.06))
		k.words("paint", Color(0.6, 0.6, 0.55), "FIRE EXIT", Vector3(0, 3.05, 0.082), Vector3.RIGHT, Vector3.UP, 0.13)
		k.box("paint", Color(0.2, 0.21, 0.21), Vector3(0, 3.4, 0.4), Vector3(2.6, 0.06, 0.8)))


func _stripe(st: SurfaceTool, at: Vector2, size: Vector2, color: Color) -> void:
	var h := size * 0.5
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_color(color)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(at.x + c.x * h.x, 0.024, at.y + c.y * h.y))


## D-1579: the business district the place is named after: glass towers beyond the boundary wall on every side.
func _skyline() -> void:
	for t: Array in [[-62, -150, 26, 74, 24], [-22, -165, 22, 96, 22], [24, -148, 30, 62, 20], [66, -160, 24, 84, 26],
			[-112, -70, 24, 66, 30], [-120, 10, 28, 88, 24], [-108, 82, 22, 54, 26], [112, -58, 26, 78, 24],
			[118, 22, 22, 60, 30], [110, 92, 26, 92, 24], [-40, 152, 28, 58, 22], [34, 158, 24, 80, 24]]:
		var at := Vector3(t[0], 0, t[1])
		var h := float(t[3])
		_batch.box("skyline", at + Vector3(0, h * 0.5, 0), Vector3(t[2], h, t[4]), "curtain_far", Vector3.ZERO, false)
		_batch.box("skyline", at + Vector3(0, h + 5.0, 0), Vector3(float(t[2]) * 0.6, 10.0, float(t[4]) * 0.6), "curtain_far", Vector3.ZERO, false)


## Dresses a warehouse's street face (D-1418): the wall face at `at` (ground, middle), facing −`side` on x, `l` long,
## `h` tall: rolling shutters pulled down every 8 m, concrete bands at the floor line and the parapet, rainwater pipes.
func _warehouse_face(parts: BuildingParts.Batch, at: Vector3, side: int, l: float, h: float) -> void:
	var basis := Basis(Vector3.UP, -PI * 0.5 * side)
	var out := basis * Vector3.BACK
	var centre := at - out * BuildingParts.FACE
	var bays := int(l / 8.0)
	for i in bays:
		var z := -l * 0.5 + (i + 0.5) * l / float(bays)
		parts.put("street", "door_shutter_down", Transform3D(basis, centre + Vector3(0, 0, z)))
	for y in [5.95, h + 0.06]:
		parts.put("street", "band", Transform3D(basis * Basis.from_scale(Vector3(l, 1, 1)), centre + Vector3(0, y, 0)))
	for z in [-l * 0.5 + 0.4, l * 0.5 - 0.4]:
		var pipe := centre + Vector3(0, 0, z)
		parts.put("street", "pipe_shoe", Transform3D(basis, pipe))
		var f := 0
		while f * 3.0 + 0.3 < h - 0.4:
			var seg_h := minf(3.0, h - 0.4 - (f * 3.0 + 0.3))
			parts.put("street", "pipe_seg", Transform3D(basis * Basis.from_scale(Vector3(1, seg_h / 3.0, 1)), pipe + Vector3(0, f * 3.0 + 0.3, 0)))
			f += 1
		parts.put("street", "pipe_top", Transform3D(basis, pipe + Vector3(0, h - 0.4, 0)))
