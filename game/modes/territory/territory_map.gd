class_name TerritoryMap
extends NavigationRegion3D
## Pier Zero (FUT-007, D-1205): a rain-wet container yard on the docks at night, built from text like the other maps.
## A · Dry Dock (west): low concrete walls round an old dock pit edge. B · Crane Shed (middle): an open shed under a
## gantry crane, crates inside. C · Cold Store (east): a cold store with four doorways. Container stacks make the
## lanes between them; each team's spawn has a canopy and a barrier wall with a gap. The nav mesh is baked from the
## colliders so bots know the whole yard.

const C := preload("res://game/modes/territory/territory_config.gd")
const CONT := Vector3(6.1, 2.6, 2.44)    ## a container (long side along x)
const CONT_KINDS := ["container_red", "container_blue", "container_green"]

var palette: Greybox
var _batch: GreyboxBatch
static var _meshes := {}                 ## PartKit models drawn as MultiMeshes, built once per key
var rings := {}                          ## point id → {ring: MeshInstance3D, beacon: MeshInstance3D, light: OmniLight3D}


func build(with_nav := true, with_environment := true) -> void:
	palette = Greybox.new(self)
	_batch = GreyboxBatch.new(self, palette)
	_ground()
	_spawns()
	_dry_dock()
	_crane_shed()
	_cold_store()
	_containers()
	_batch.finish()
	NightKit.roofs(self, [{"c": C.POINTS.B, "w": 20.0, "d": 15.0, "top": 6.2}, {"c": C.POINTS.C, "w": 16.0, "d": 14.0, "top": 4.2}])
	if with_nav:
		_bake()
	_point_markers()
	if with_environment:
		palette.night_environment()
		_lamps()
		PortView.dress(self, STACKS)


# ---------------------------------------------------------------- ground, edges and spawns

func _ground() -> void:
	_batch.box("ground", Vector3(0, -0.5, 0), Vector3(2 * C.HALF_X + 20, 1, 2 * C.HALF_Z + 20), GreyboxBatch.HIDDEN + "road")
	for i in 4:   # drawn in 16 tiles: a phone lights a mesh with at most 8 lamps, so each tile takes its nearest (D-1589)
		for j in 4:
			var t := Vector3((2 * C.HALF_X + 20) / 4.0, 1, (2 * C.HALF_Z + 20) / 4.0)
			_batch.box("ground_%d_%d" % [i, j], Vector3((i - 1.5) * t.x, -0.5, (j - 1.5) * t.z), t, "floor", Vector3.ZERO, false)
	for side in [-1, 1]:   # the yard's edges: stacked containers and the harbour fence
		_batch.box("edge", Vector3(side * (C.HALF_X + 0.5), 3, 0), Vector3(1, 6, 2 * C.HALF_Z + 2), GreyboxBatch.HIDDEN + "container_blue")
		_batch.box("edge", Vector3(0, 3, side * (C.HALF_Z + 0.5)), Vector3(2 * C.HALF_X + 2, 6, 1), GreyboxBatch.HIDDEN + "container_red")
	_edge_stacks()


## The yard's edges as real container stacks (D-1434): one box per container in its paint, two high with every third
## stack three high, each with the frame, castings and doors over it (three MultiMeshes, one per colour). The long
## collision boxes stay; the stacks stand just outside them.
func _edge_stacks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var frames := {"red": [], "blue": [], "green": []}
	var cols := ["red", "blue", "green"]
	for side in 4:
		var along_x := side % 2 == 0
		var sgn := -1.0 if side < 2 else 1.0
		var l := 2.0 * (C.HALF_X if along_x else C.HALF_Z) + 2.0
		var n := int(l / CONT.x)
		for i in n:
			var t := -l * 0.5 + (i + 0.5) * l / n
			var out := (C.HALF_Z if along_x else C.HALF_X) + CONT.z * 0.5 + rng.randf_range(0.0, 0.3)
			var tiers := 3 if i % 3 == 1 else 2
			for tier in tiers:
				var col: String = cols[rng.randi() % 3]
				var nudge := rng.randf_range(-0.12, 0.12)
				var p := Vector3(t + nudge, CONT.y * (tier + 0.5), sgn * out) if along_x else Vector3(sgn * out, CONT.y * (tier + 0.5), t + nudge)
				var size := Vector3(CONT.x - 0.05, CONT.y, CONT.z) if along_x else Vector3(CONT.z, CONT.y, CONT.x - 0.05)
				_batch.box("edge", p, size, "container_" + col, Vector3.ZERO, false)
				var yaw := (0.0 if along_x else PI * 0.5) + (PI if rng.randf() < 0.5 else 0.0)
				(frames[col] as Array).append(Transform3D(Basis(Vector3.UP, yaw), p))
	for col: String in frames:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = BuildingParts.unit_mesh("container_frame_" + col)
		var xfs: Array = frames[col]
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "EdgeFrames_" + col
		mi.multimesh = mm
		add_child(mi)


func _spawns() -> void:
	for team in [0, 1]:
		var c := C.spawn_center(team)
		var s := 1.0 if team == 0 else -1.0
		# A canopy on posts over the spawn.
		_batch.box("spawn", c + Vector3(0, 4.2, 0), Vector3(20, 0.3, 8), GreyboxBatch.HIDDEN + "iron")
		for x in [-9.5, 9.5]:
			for z in [-3.6, 3.6]:
				_batch.box("spawn", c + Vector3(x, 2.05, z), Vector3(0.3, 4.1, 0.3), GreyboxBatch.HIDDEN + "iron")
		_instances("SpawnCanopy%d" % team, "pz_spawn_canopy", [Transform3D(Basis(), Vector3(c.x, 0, c.z))], func(k: PartKit) -> void:
			AlleyParts.canopy(k, 20.0, 8.0, 4.05))   # D-1416
		# The barrier wall in front, with a gap in the middle and at both ends.
		var walls := []
		for x in [-9.0, 9.0]:
			_batch.box("spawn", Vector3(x, 1.5, c.z - s * 7.0), Vector3(8.0, 3.0, 0.4), GreyboxBatch.HIDDEN + "wall")
			walls.append(Transform3D(Basis(), Vector3(x, 0, c.z - s * 7.0)))
		_instances("SpawnWalls%d" % team, "pz_spawn_wall", walls, func(k: PartKit) -> void: AlleyParts.block_wall(k, 8.0, 3.0, 0.4, 5))
		# Jersey barriers either side so the spawn can't be shot into from the flanks.
		var jerseys := []
		for x in [-16.0, 16.0]:
			_batch.box("spawn", Vector3(x, 0.55, c.z - s * 2.0), Vector3(0.6, 1.1, 8.0), GreyboxBatch.HIDDEN + "wall")
			jerseys.append(Transform3D(Basis(), Vector3(x, 0, c.z - s * 2.0)))
		_instances("Jerseys%d" % team, "pz_jersey_8", jerseys, func(k: PartKit) -> void: AlleyParts.jersey_row(k, 8.0, 3))


# ---------------------------------------------------------------- the three points

func _dry_dock() -> void:
	var a: Vector3 = C.POINTS.A
	# Low walls in a broken square: cover to crouch behind, openings on every side.
	var low := []
	for side in [-1, 1]:
		for z in [-4.5, 4.5]:
			_batch.box("a", a + Vector3(side * 7.5, 0.55, z), Vector3(0.5, 1.1, 5.0), GreyboxBatch.HIDDEN + "wall")
			low.append(Transform3D(Basis(Vector3.UP, PI * 0.5), a + Vector3(side * 7.5, 0, z)))
		for x in [-4.5, 4.5]:
			_batch.box("a", a + Vector3(x, 0.55, side * 7.5), Vector3(5.0, 1.1, 0.5), GreyboxBatch.HIDDEN + "wall")
			low.append(Transform3D(Basis(), a + Vector3(x, 0, side * 7.5)))
	_instances("DockWalls", "pz_low_wall", low, func(k: PartKit) -> void: AlleyParts.block_wall(k, 5.0, 1.1, 0.5, 9))   # D-1416
	# The dock's bollards and a pump hut.
	var bollards := []
	for k in 4:
		_batch.box("a", a + Vector3(-12.0, 0.4, -6.0 + k * 4.0), Vector3(0.6, 0.8, 0.6), GreyboxBatch.HIDDEN + "iron")
		bollards.append(Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(1.1, 1.15, 1.1)), a + Vector3(-12.0, 0, -6.0 + k * 4.0)))
	_instances("Bollards", "pz_bollard", bollards, DockParts.bollard)   # D-1402
	_batch.box("a", a + Vector3(2.0, 1.4, -1.5), Vector3(3.0, 2.8, 2.6), GreyboxBatch.HIDDEN + "warehouse")
	_instances("PumpHut", "pz_pump_hut", [Transform3D(Basis(), a + Vector3(2.0, 0, -1.5))], AlleyParts.pump_hut)   # D-1416
	_batch.box("a", a + Vector3(-2.5, 0.6, 2.5), Vector3(2.4, 1.2, 1.2), GreyboxBatch.HIDDEN + "crate")
	_instances("DockLoad", "pz_cargo_tarp", [Transform3D(Basis.from_scale(Vector3(2.4, 1.2, 1.2)), a + Vector3(-2.5, 0, 2.5))],
		func(k: PartKit) -> void: CargoParts.build(k, "cargo_tarp"))


func _crane_shed() -> void:
	var b: Vector3 = C.POINTS.B
	_batch.box("b", b + Vector3(0, 6.2, 0), Vector3(20, 0.35, 15), GreyboxBatch.HIDDEN + "warehouse")   # roof
	for x in [-9.6, -3.2, 3.2, 9.6]:
		for z in [-7.2, 7.2]:
			_batch.box("b", b + Vector3(x, 3.0, z), Vector3(0.4, 6.0, 0.4), GreyboxBatch.HIDDEN + "iron")
	_instances("ShedRoof", "pz_shed_roof", [Transform3D(Basis(), b)], func(k: PartKit) -> void:
		AlleyParts.canopy(k, 20.0, 15.2, 6.0, [-9.6, -3.2, 3.2, 9.6]))   # D-1417
	# Crates and pallets inside: cover at different heights.
	var crates := [[-5.5, -3.0, 1.2], [4.0, 3.5, 1.2], [-1.0, 4.5, 2.0], [1.5, -4.0, 2.0], [6.5, -2.0, 1.0], [-6.5, 3.0, 1.0]]
	var loads := {"cargo_cartons": [], "cargo_sacks": [], "cargo_tarp": []}
	for i in crates.size():
		var c: Array = crates[i]
		_batch.box("b", b + Vector3(c[0], c[2] * 0.5, c[1]), Vector3(1.8, c[2], 1.8), GreyboxBatch.HIDDEN + "crate")
		loads[CargoParts.IDS[i % 3]].append(Transform3D(Basis.from_scale(Vector3(1.8, c[2], 1.8)), b + Vector3(c[0], 0, c[1])))
	for id: String in loads:   # loaded pallets (D-1402)
		_instances("Shed_" + id, "pz_" + id, loads[id], func(k: PartKit) -> void: CargoParts.build(k, id))
	# The gantry crane over the shed: legs outside, beam across (only the legs are solid at head height).
	var legs := []
	for x in [-13.0, 13.0]:
		for z in [-9.5, 9.5]:
			_batch.box("crane", b + Vector3(x, 7.0, z), Vector3(0.8, 14.0, 0.8), GreyboxBatch.HIDDEN + "crane")
			legs.append(Transform3D(Basis(Vector3.UP, 0.0 if z < 0.0 else PI).scaled(Vector3(1.34, 1.0, 1.34)), b + Vector3(x, 0, z)))
	_instances("CraneLegs", "pz_crane_leg", legs, func(k: PartKit) -> void: DockParts.crane_leg(k, 14.0))   # D-1402
	_batch.box("crane", b + Vector3(0, 14.2, -9.5), Vector3(27.0, 1.0, 1.0), GreyboxBatch.HIDDEN + "crane")
	_batch.box("crane", b + Vector3(0, 14.2, 9.5), Vector3(27.0, 1.0, 1.0), GreyboxBatch.HIDDEN + "crane")
	_batch.box("crane", b + Vector3(2.0, 13.0, 0), Vector3(3.0, 1.6, 20.0), GreyboxBatch.HIDDEN + "crane")
	var girders := []   # D-1417: the beams as box-girder sections, the trolley beam turned across them
	for z in [-9.5, 9.5]:
		for i in 11:
			girders.append(Transform3D(Basis.from_scale(Vector3(27.0 / 26.4, 1.0 / 0.7, 1.0 / 0.9)), b + Vector3(-13.5 + 27.0 / 22.0 + i * 27.0 / 11.0, 14.2, z)))
	for i in 8:
		girders.append(Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(20.0 / 19.2, 1.6 / 0.7, 3.0 / 0.9)), b + Vector3(2.0, 13.0, -10.0 + 1.25 + i * 2.5)))
	_instances("CraneGirders", "pz_girder", girders, DockParts.girder)
	_instances("HookedContainer", "pz_container_green_hook", [Transform3D(Basis(Vector3.UP, 0.4), b + Vector3(2.0, 10.0 - CONT.y * 0.5, 0))],
		func(k: PartKit) -> void: DockParts.container(k, CONT.x, CargoParts.CONTAINER_PAINT.green, 2))


func _cold_store() -> void:
	var c: Vector3 = C.POINTS.C
	var hx := 8.0
	var hz := 7.0
	var h := 4.2
	# Walls with a doorway in the middle of each side.
	var walls_x := []
	var walls_z := []
	var lintels := []
	for side in [-1, 1]:
		for half in [-1, 1]:
			var px := c + Vector3(half * (hx + 1.0) * 0.5 + half * 0.5, 0, side * hz)
			var pz := c + Vector3(side * hx, 0, half * (hz + 1.0) * 0.5 + half * 0.5)
			_batch.box("c", px + Vector3(0, h * 0.5, 0), Vector3(hx - 1.0, h, 0.4), GreyboxBatch.HIDDEN + "plaster")
			_batch.box("c", pz + Vector3(0, h * 0.5, 0), Vector3(0.4, h, hz - 1.0), GreyboxBatch.HIDDEN + "plaster")
			walls_x.append(Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI), px))   # the grimy face outward
			walls_z.append(Transform3D(Basis(Vector3.UP, PI * 0.5 if side > 0 else -PI * 0.5), pz))
		_batch.box("c", c + Vector3(0, h - 0.5, side * hz), Vector3(2.0, 1.0, 0.4), GreyboxBatch.HIDDEN + "plaster")   # door lintels
		_batch.box("c", c + Vector3(side * hx, h - 0.5, 0), Vector3(0.4, 1.0, 2.0), GreyboxBatch.HIDDEN + "plaster")
		lintels.append(Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI), c + Vector3(0, h - 1.0, side * hz)))
		lintels.append(Transform3D(Basis(Vector3.UP, PI * 0.5 if side > 0 else -PI * 0.5), c + Vector3(side * hx, h - 1.0, 0)))
	# D-1435: insulated panel walls, both faces dressed.
	_instances("ColdWallsX", "pz_cold_wall_x", walls_x, func(k: PartKit) -> void: AlleyParts.cold_wall(k, hx - 1.0, h, 0.4))
	_instances("ColdWallsZ", "pz_cold_wall_z", walls_z, func(k: PartKit) -> void: AlleyParts.cold_wall(k, hz - 1.0, h, 0.4))
	_instances("ColdLintels", "pz_cold_lintel", lintels, func(k: PartKit) -> void: AlleyParts.cold_wall(k, 2.0, 1.0, 0.4, false))
	_batch.box("c", c + Vector3(0, h + 0.15, 0), Vector3(2 * hx + 0.4, 0.3, 2 * hz + 0.4), "warehouse")   # roof
	_batch.box("c", c + Vector3(0, 0.02, 0), Vector3(2 * hx - 0.4, 0.04, 2 * hz - 0.4), "tile", Vector3.ZERO, false)
	# Cold-room shelving and an island counter.
	var racks := []
	for x in [-5.0, 5.0]:
		_batch.box("c", c + Vector3(x, 1.0, -4.5), Vector3(3.0, 2.0, 0.8), GreyboxBatch.HIDDEN + "iron")
		_batch.box("c", c + Vector3(x, 1.0, 4.5), Vector3(3.0, 2.0, 0.8), GreyboxBatch.HIDDEN + "iron")
		racks.append(Transform3D(Basis(), c + Vector3(x, 0, -4.5)))
		racks.append(Transform3D(Basis(Vector3.UP, PI), c + Vector3(x, 0, 4.5)))
	_instances("ColdRacks", "pz_cold_rack", racks, func(k: PartKit) -> void: AlleyParts.cold_rack(k, 1))   # D-1417
	_batch.box("c", c + Vector3(0, 0.55, 0), Vector3(3.0, 1.1, 1.4), GreyboxBatch.HIDDEN + "iron")
	_instances("GuttingTable", "pz_gutting_table", [Transform3D(Basis(), c)], AlleyParts.gutting_table)


# ---------------------------------------------------------------- the lanes

## Container stacks: [x, z, levels, turned]. Kept off the points, the spawns and the three lanes' middles.
const STACKS := [
	[-20, -30, 2, false], [-20, -18, 1, true], [-20, 16, 2, false], [-20, 30, 1, false],
	[20, -30, 1, false], [20, -16, 2, true], [20, 18, 1, true], [20, 30, 2, false],
	[-48, -28, 3, false], [-48, 26, 2, false], [-32, -20, 1, true], [-32, 22, 1, false],
	[48, -28, 2, false], [48, 26, 3, false], [32, -22, 1, false], [32, 20, 1, true],
	[-8, -22, 1, false], [8, 22, 1, false], [8, -24, 2, true], [-8, 24, 2, true],
	[-40, -40, 1, true], [40, 40, 1, true], [-40, 40, 2, false], [40, -40, 2, false],
]


func _containers() -> void:
	var looks := {}
	for i in STACKS.size():
		var s: Array = STACKS[i]
		var size := Vector3(CONT.z, CONT.y, CONT.x) if s[3] else CONT
		for lv in int(s[2]):
			var kind: String = CONT_KINDS[(i + lv) % CONT_KINDS.size()]
			var twist := (i % 3 - 1) * 2.0 * lv
			_batch.box("containers", Vector3(float(s[0]), CONT.y * (lv + 0.5), float(s[1])), size, GreyboxBatch.HIDDEN + kind,
				Vector3(0, twist, 0))
			# The container itself, part by part (D-1402); half of them doors the other way.
			var yaw := deg_to_rad(twist) + (PI * 0.5 if s[3] else 0.0) + (PI if (i + lv) % 2 == 0 else 0.0)
			if not looks.has(kind):
				looks[kind] = []
			looks[kind].append(Transform3D(Basis(Vector3.UP, yaw), Vector3(float(s[0]), CONT.y * lv, float(s[1]))))
	for kind: String in looks:
		var col: Color = CargoParts.CONTAINER_PAINT[kind.trim_prefix("container_")]
		_instances("Containers_" + kind, "pz_" + kind, looks[kind], func(k: PartKit) -> void:
			DockParts.container(k, CONT.x, col, CONT_KINDS.find(kind)))


## One PartKit model drawn at every transform in `xfs` with a single MultiMesh (D-1402).
func _instances(node_name: String, key: String, xfs: Array, build: Callable) -> void:
	if xfs.is_empty():
		return
	if not _meshes.has(key):
		var k := PartKit.new(false)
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
	mmi.visibility_range_end = 160.0
	add_child(mmi)


# ---------------------------------------------------------------- markers and lamps

func _point_markers() -> void:
	for id in C.POINTS:
		var at: Vector3 = C.POINTS[id]
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = C.POINT_R - 0.15
		tm.outer_radius = C.POINT_R
		tm.rings = 48
		ring.mesh = tm
		ring.scale = Vector3(1, 0.05, 1)
		ring.material_override = NightKit.glow_mat(C.NEUTRAL, 1.6)
		ring.position = at + Vector3(0, 0.03, 0)
		add_child(ring)
		var beacon := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.12
		cm.bottom_radius = 0.12
		cm.height = 0.5
		beacon.mesh = cm
		beacon.material_override = NightKit.glow_mat(C.NEUTRAL, 4.0)
		var pole_at := at + Vector3(C.POINT_R * 0.7, 0, -C.POINT_R * 0.7)
		var pole := CylinderMesh.new()
		pole.top_radius = 0.05
		pole.bottom_radius = 0.07
		pole.height = 3.2
		NightKit.mesh(self, pole, NightKit.paint(Color(0.15, 0.15, 0.16), 0.5, 0.6), pole_at + Vector3(0, 1.6, 0))
		beacon.position = pole_at + Vector3(0, 3.45, 0)
		add_child(beacon)
		var l := OmniLight3D.new()
		l.light_color = C.NEUTRAL
		l.light_energy = 1.4
		l.omni_range = 7.0
		l.position = pole_at + Vector3(0, 3.2, 0)
		add_child(l)
		var tag := Label3D.new()
		tag.text = id
		tag.font_size = 96
		tag.pixel_size = 0.01
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = pole_at + Vector3(0, 4.3, 0)
		tag.outline_size = 12
		add_child(tag)
		rings[id] = {"ring": ring, "beacon": beacon, "light": l, "tag": tag}


## The point's ring, beacon and letter take its owner's colour.
func show_point(id: String, owner_team: int) -> void:
	var r: Dictionary = rings.get(id, {})
	if r.is_empty():
		return
	var col: Color = C.NEUTRAL if owner_team < 0 else C.TEAM_COLORS[owner_team]
	for k in ["ring", "beacon"]:
		var m := (r[k] as MeshInstance3D).material_override as StandardMaterial3D
		m.albedo_color = col
		m.emission = col
	(r.light as OmniLight3D).light_color = col
	(r.tag as Label3D).modulate = col


func _lamps() -> void:
	var spots := [Vector3(-26, 0, 0), Vector3(26, 0, 0), Vector3(-10, 0, 36), Vector3(10, 0, -36),
		Vector3(-44, 0, -12), Vector3(44, 0, 12)]
	for i in spots.size():
		NightKit.street_lamp(self, spots[i], NightKit.SODIUM, 7.5, 1.0 if i % 2 == 0 else -1.0)
	palette.light(C.POINTS.B + Vector3(0, 5.6, 0), Color("cfe3ff"), 2.4, 14.0)   # the shed's work light
	palette.light(C.POINTS.C + Vector3(0, 3.6, 0), Color("bfefff"), 1.6, 10.0)   # cold-store tubes


func is_indoors(p: Vector3) -> bool:
	var b: Vector3 = C.POINTS.B
	var c: Vector3 = C.POINTS.C
	return (absf(p.x - b.x) < 10.0 and absf(p.z - b.z) < 7.5 and p.y < 6.0) \
		or (absf(p.x - c.x) < 8.0 and absf(p.z - c.z) < 7.0 and p.y < 4.2)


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
