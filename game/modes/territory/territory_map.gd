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
	if with_nav:
		_bake()
	_point_markers()
	if with_environment:
		palette.night_environment()
		_lamps()


# ---------------------------------------------------------------- ground, edges and spawns

func _ground() -> void:
	_batch.box("ground", Vector3(0, -0.5, 0), Vector3(2 * C.HALF_X + 20, 1, 2 * C.HALF_Z + 20), "road")
	for side in [-1, 1]:   # the yard's edges: stacked containers and the harbour fence
		_batch.box("edge", Vector3(side * (C.HALF_X + 0.5), 3, 0), Vector3(1, 6, 2 * C.HALF_Z + 2), "container_blue")
		_batch.box("edge", Vector3(0, 3, side * (C.HALF_Z + 0.5)), Vector3(2 * C.HALF_X + 2, 6, 1), "container_red")
	# Painted lane lines on the tarmac.
	for x in [-20.0, 20.0]:
		_batch.box("ground", Vector3(x, 0.005, 0), Vector3(0.18, 0.01, 2 * C.HALF_Z - 20), "rope", Vector3.ZERO, false)


func _spawns() -> void:
	for team in [0, 1]:
		var c := C.spawn_center(team)
		var s := 1.0 if team == 0 else -1.0
		# A canopy on posts over the spawn.
		_batch.box("spawn", c + Vector3(0, 4.2, 0), Vector3(20, 0.3, 8), "iron")
		for x in [-9.5, 9.5]:
			for z in [-3.6, 3.6]:
				_batch.box("spawn", c + Vector3(x, 2.05, z), Vector3(0.3, 4.1, 0.3), "iron")
		# The barrier wall in front, with a gap in the middle and at both ends.
		for x in [-9.0, 9.0]:
			_batch.box("spawn", Vector3(x, 1.5, c.z - s * 7.0), Vector3(8.0, 3.0, 0.4), "wall")
		# Jersey barriers either side so the spawn can't be shot into from the flanks.
		for x in [-16.0, 16.0]:
			_batch.box("spawn", Vector3(x, 0.55, c.z - s * 2.0), Vector3(0.6, 1.1, 8.0), "wall")


# ---------------------------------------------------------------- the three points

func _dry_dock() -> void:
	var a: Vector3 = C.POINTS.A
	# Low walls in a broken square: cover to crouch behind, openings on every side.
	for side in [-1, 1]:
		_batch.box("a", a + Vector3(side * 7.5, 0.55, -4.5), Vector3(0.5, 1.1, 5.0), "wall")
		_batch.box("a", a + Vector3(side * 7.5, 0.55, 4.5), Vector3(0.5, 1.1, 5.0), "wall")
		_batch.box("a", a + Vector3(-4.5, 0.55, side * 7.5), Vector3(5.0, 1.1, 0.5), "wall")
		_batch.box("a", a + Vector3(4.5, 0.55, side * 7.5), Vector3(5.0, 1.1, 0.5), "wall")
	# The dock's bollards and a pump hut.
	for k in 4:
		_batch.box("a", a + Vector3(-12.0, 0.4, -6.0 + k * 4.0), Vector3(0.6, 0.8, 0.6), "iron")
	_batch.box("a", a + Vector3(2.0, 1.4, -1.5), Vector3(3.0, 2.8, 2.6), "warehouse")
	_batch.box("a", a + Vector3(-2.5, 0.6, 2.5), Vector3(2.4, 1.2, 1.2), "crate")


func _crane_shed() -> void:
	var b: Vector3 = C.POINTS.B
	_batch.box("b", b + Vector3(0, 6.2, 0), Vector3(20, 0.35, 15), "warehouse")   # roof
	for x in [-9.6, -3.2, 3.2, 9.6]:
		for z in [-7.2, 7.2]:
			_batch.box("b", b + Vector3(x, 3.0, z), Vector3(0.4, 6.0, 0.4), "iron")
	# Crates and pallets inside: cover at different heights.
	var crates := [[-5.5, -3.0, 1.2], [4.0, 3.5, 1.2], [-1.0, 4.5, 2.0], [1.5, -4.0, 2.0], [6.5, -2.0, 1.0], [-6.5, 3.0, 1.0]]
	for c in crates:
		_batch.box("b", b + Vector3(c[0], c[2] * 0.5, c[1]), Vector3(1.8, c[2], 1.8), "crate")
	# The gantry crane over the shed: legs outside, beam across (only the legs are solid at head height).
	for x in [-13.0, 13.0]:
		for z in [-9.5, 9.5]:
			_batch.box("crane", b + Vector3(x, 7.0, z), Vector3(0.8, 14.0, 0.8), "crane")
	_batch.box("crane", b + Vector3(0, 14.2, -9.5), Vector3(27.0, 1.0, 1.0), "crane")
	_batch.box("crane", b + Vector3(0, 14.2, 9.5), Vector3(27.0, 1.0, 1.0), "crane")
	_batch.box("crane", b + Vector3(2.0, 13.0, 0), Vector3(3.0, 1.6, 20.0), "crane")
	var hook := BoxMesh.new()
	hook.size = Vector3(6.1, 2.6, 2.44)
	NightKit.mesh(self, hook, palette.material_for("container_green"), b + Vector3(2.0, 10.0, 0), Vector3(0, 0.4, 0))


func _cold_store() -> void:
	var c: Vector3 = C.POINTS.C
	var hx := 8.0
	var hz := 7.0
	var h := 4.2
	# Walls with a doorway in the middle of each side.
	for side in [-1, 1]:
		for half in [-1, 1]:
			_batch.box("c", c + Vector3(half * (hx + 1.0) * 0.5 + half * 0.5, h * 0.5, side * hz), Vector3(hx - 1.0, h, 0.4), "plaster")
			_batch.box("c", c + Vector3(side * hx, h * 0.5, half * (hz + 1.0) * 0.5 + half * 0.5), Vector3(0.4, h, hz - 1.0), "plaster")
		_batch.box("c", c + Vector3(0, h - 0.5, side * hz), Vector3(2.0, 1.0, 0.4), "plaster")   # door lintels
		_batch.box("c", c + Vector3(side * hx, h - 0.5, 0), Vector3(0.4, 1.0, 2.0), "plaster")
	_batch.box("c", c + Vector3(0, h + 0.15, 0), Vector3(2 * hx + 0.4, 0.3, 2 * hz + 0.4), "warehouse")   # roof
	_batch.box("c", c + Vector3(0, 0.02, 0), Vector3(2 * hx - 0.4, 0.04, 2 * hz - 0.4), "tile", Vector3.ZERO, false)
	# Cold-room shelving and an island counter.
	for x in [-5.0, 5.0]:
		_batch.box("c", c + Vector3(x, 1.0, -4.5), Vector3(3.0, 2.0, 0.8), "iron")
		_batch.box("c", c + Vector3(x, 1.0, 4.5), Vector3(3.0, 2.0, 0.8), "iron")
	_batch.box("c", c + Vector3(0, 0.55, 0), Vector3(3.0, 1.1, 1.4), "iron")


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
	for i in STACKS.size():
		var s: Array = STACKS[i]
		var size := Vector3(CONT.z, CONT.y, CONT.x) if s[3] else CONT
		for lv in int(s[2]):
			var kind: String = CONT_KINDS[(i + lv) % CONT_KINDS.size()]
			_batch.box("containers", Vector3(float(s[0]), CONT.y * (lv + 0.5), float(s[1])), size, kind,
				Vector3(0, (i % 3 - 1) * 2.0 * lv, 0))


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
