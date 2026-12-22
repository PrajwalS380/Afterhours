class_name PortView
extends RefCounted
## The working port round Pier Zero (D-1589): a loaded container ship at the berth behind the north stacks with three
## ship-to-shore cranes over it, floodlight masts at the yard's corners, the port town behind the other sides, and
## paint on the ground (container bays, truck lanes, walkways, each point's letter, STOP bars at the cold store).
## Looks only: it all stands outside the yard's edge or lies flat on the ground. Not built on servers.

const C := preload("res://game/modes/territory/territory_config.gd")
const STEEL := Color(0.5, 0.5, 0.48)
const CRANE_BLUE := Color(0.05, 0.13, 0.26)
const HULL := Color(0.03, 0.06, 0.1)
const PAINTS := [Color(0.3, 0.09, 0.05), Color(0.04, 0.12, 0.28), Color(0.05, 0.22, 0.2), Color(0.4, 0.3, 0.09), Color(0.3, 0.31, 0.31), Color(0.35, 0.16, 0.04)]
const FLOOD := Color("dfe9ff")
const MAST_H := 21.0
const SHIP_Z := -106.0                        ## the berth, behind the north stacks
const CRANE_Z := -83.0


static func dress(yard: Node3D, stacks: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_look(yard, "port_ship", ship, Transform3D(Basis(), Vector3(6, -1.5, SHIP_Z)), 420.0)
	for i in 3:
		_look(yard, "port_sts", quay_crane, Transform3D(Basis(), Vector3(-46.0 + i * 44.0, 0, CRANE_Z)), 420.0)
	masts(yard, C.HALF_X + 4.6, C.HALF_Z + 4.6, 17.0)
	_town(yard)
	yard.add_child(paint(stacks))


static func _look(root: Node3D, key: String, build: Callable, xf: Transform3D, far: float) -> void:
	var at := Node3D.new()
	at.name = key
	at.transform = xf
	root.add_child(at)
	var k := PartKit.new()
	k.custom_mats["cabin_glow"] = NightKit.glow_mat(Color(1.0, 0.82, 0.55), 1.3)
	k.custom_mats["work_glow"] = NightKit.glow_mat(Color(0.86, 0.93, 1.0), 3.0)
	k.custom_mats["red_glow"] = NightKit.glow_mat(Color(1.0, 0.12, 0.06), 3.0)
	if not PartKit.cached(key):
		build.call(k)
	k.commit(at, "Look", far, key)


# ---------------------------------------------------------------- the ship

## 150 m along x, about 26 m wide, the deck 9 m up; the bridge toward −x, the bow toward +x.
static func ship(k: PartKit) -> void:
	k.box("paint", HULL, Vector3(-3, 4.5, 0), Vector3(130, 9.0, 26))
	k.box("raw", Color(0.2, 0.05, 0.03), Vector3(-3, 0.6, 0), Vector3(130.2, 1.6, 26.2))
	for i in 10:                                                         # the bow narrows and rises in steps
		var u := i / 9.0
		k.box("paint", HULL, Vector3(62.0 + i * 2.0, 4.8 + u * 1.2, 0), Vector3(2.05, 9.4 + u * 2.4, 26.0 * (1.0 - u * u * 0.9)))
	k.box("paint", Color(0.55, 0.55, 0.52), Vector3(-3, 8.4, 13.04), Vector3(130, 0.14, 0.05))
	for i in 44:                                                         # deck rail on the quay side
		k.box("metal", STEEL, Vector3(-66.0 + i * 3.0, 9.55, 12.8), Vector3(0.07, 1.1, 0.07))
	for y: float in [9.6, 10.05]:
		k.box("metal", STEEL, Vector3(-3, y, 12.8), Vector3(130, 0.05, 0.05))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1589
	for bay in 7:                                                        # deck cargo, bay by bay, not all full
		var x := -30.0 + bay * 13.4
		var top: int = [4, 6, 5, 7, 6, 4, 3][bay]
		for row in 9:
			var tiers := clampi(top - (rng.randi() % 3), 1, 7)
			for t in tiers:
				if row > 1 and row < 7 and t < tiers - 1:
					continue                                             # hidden inside the block
				var col: Color = PAINTS[rng.randi() % PAINTS.size()]
				k.box("paint", col.darkened(rng.randf_range(0.0, 0.25)), Vector3(x, 10.5 + t * 2.62, -10.4 + row * 2.6), Vector3(12.2, 2.56, 2.44))
				if row == 8:
					for rib in 11:                                       # corrugation on the faces you see
						k.box("paint", col.darkened(0.35), Vector3(x - 5.6 + rib * 1.12, 10.5 + t * 2.62, 11.63), Vector3(0.22, 2.2, 0.02))
		k.box("metal", STEEL.darkened(0.4), Vector3(x + 6.7, 15.0, 0), Vector3(0.5, 12.0, 25.0))   # the lashing bridge
	# the accommodation block: seven decks, lit cabins, the bridge with its wings on top, a funnel behind
	k.box("paint", Color(0.62, 0.62, 0.58), Vector3(-48, 19.0, 0), Vector3(12, 20.0, 24))
	for d in 7:
		var y := 11.6 + d * 2.7
		k.box("paint", Color(0.4, 0.4, 0.38), Vector3(-48, y - 1.0, 0), Vector3(12.5, 0.12, 24.6))
		for i in 9:
			var on := rng.randf() < 0.55
			k.box("cabin_glow" if on else "gloss", Color.WHITE if on else Color(0.02, 0.025, 0.03), Vector3(-41.96, y, -10.0 + i * 2.5), Vector3(0.05, 0.8, 0.7))
		for i in 4:
			var on := rng.randf() < 0.5
			k.box("cabin_glow" if on else "gloss", Color.WHITE if on else Color(0.02, 0.025, 0.03), Vector3(-52.0 + i * 2.6, y, 12.03), Vector3(0.7, 0.8, 0.05))
	k.box("paint", Color(0.66, 0.66, 0.62), Vector3(-46.5, 30.6, 0), Vector3(8, 3.2, 31))
	k.box("cabin_glow", Color.WHITE, Vector3(-42.46, 31.0, 0), Vector3(0.05, 1.1, 29.0))
	for i in 15:
		k.box("paint", Color(0.5, 0.5, 0.48), Vector3(-42.4, 31.0, -14.0 + i * 2.0), Vector3(0.1, 1.2, 0.16))
	k.cyl("metal", STEEL, Vector3(-47, 32.2, 0), Vector3(-47, 40.5, 0), 0.24, 0.12, 12)
	for y: float in [35.0, 37.2]:
		k.box("metal", STEEL, Vector3(-47, y, 0), Vector3(0.16, 0.16, 5.0))
	k.box("metal", STEEL, Vector3(-46.5, 38.6, 0), Vector3(0.3, 0.25, 3.4))
	k.blob("red_glow", Color.WHITE, Vector3(-47, 40.7, 0), Vector3.ONE * 0.22)
	k.box("paint", Color(0.07, 0.15, 0.26), Vector3(-60, 20.0, 0), Vector3(7, 16.0, 9))
	k.box("paint", Color(0.7, 0.55, 0.15), Vector3(-60, 24.5, 0), Vector3(7.1, 2.2, 9.1))
	for z: float in [-2.0, 0.0, 2.0]:
		k.cyl("metal", Color(0.05, 0.05, 0.05), Vector3(-60, 28.0, z), Vector3(-60.4, 30.4, z), 0.5, -1.0, 14)
	for i in 6:                                                          # deck lights over the holds
		k.blob("work_glow", Color.WHITE, Vector3(-23.3 + i * 13.4, 21.3, 12.4), Vector3(0.2, 0.14, 0.2))


## A ship-to-shore crane: legs 15 m apart, the boom out over the ship (−z), a machinery house, cab and spreader.
static func quay_crane(k: PartKit) -> void:
	for x: float in [-9.0, 9.0]:
		for z: float in [-6.0, 7.0]:
			k.box("paint", CRANE_BLUE, Vector3(x, 17.5, z), Vector3(1.3, 32.0, 1.3))
			k.box("metal", Color(0.08, 0.08, 0.08), Vector3(x, 0.9, z), Vector3(2.4, 1.6, 1.5))
			for w: float in [-0.7, 0.7]:
				k.cyl("metal", Color(0.12, 0.12, 0.12), Vector3(x + w, 0.35, z - 0.3), Vector3(x + w, 0.35, z + 0.3), 0.35, -1.0, 12)
			for i in 3:
				k.box("paint", Color(0.75, 0.55, 0.05), Vector3(x, 2.4 + i * 0.9, z), Vector3(1.34, 0.42, 1.34))
		k.box("paint", CRANE_BLUE, Vector3(x, 12.5, 0.5), Vector3(0.9, 1.1, 12.0))
		k.cyl("paint", CRANE_BLUE, Vector3(x, 13.0, 6.6), Vector3(x, 32.0, -5.6), 0.36, -1.0, 10, false)
	for z: float in [-6.0, 7.0]:
		for y: float in [12.5, 33.0]:
			k.box("paint", CRANE_BLUE, Vector3(0, y, z), Vector3(18.0, 1.2, 1.1))
	for x: float in [-3.0, 3.0]:                                         # the boom: two girders with cross ties
		k.box("paint", CRANE_BLUE.lightened(0.05), Vector3(x, 34.6, -13.0), Vector3(0.9, 1.7, 70.0))
	for i in 18:
		k.box("paint", CRANE_BLUE, Vector3(0, 34.6, -46.0 + i * 3.9), Vector3(6.0, 0.4, 0.4))
	for x: float in [-3.0, 3.0]:                                         # the A-frame and its stays
		k.cyl("paint", CRANE_BLUE, Vector3(x * 2.4, 33.6, -6.0), Vector3(x * 0.4, 54.0, -5.0), 0.5, 0.34, 10, false)
		k.cyl("paint", CRANE_BLUE, Vector3(x * 0.4, 54.0, -5.0), Vector3(x * 1.2, 34.6, 7.0), 0.3, -1.0, 8, false)
		k.cyl("metal", STEEL, Vector3(x * 0.4, 54.0, -5.0), Vector3(x, 35.4, -42.0), 0.11, -1.0, 6, false)
		k.cyl("metal", STEEL, Vector3(x * 0.4, 54.0, -5.0), Vector3(x, 35.4, -24.0), 0.11, -1.0, 6, false)
	k.box("paint", Color(0.55, 0.55, 0.52), Vector3(0, 37.6, 12.0), Vector3(6.4, 4.2, 10.0))
	k.box("raw", Color(0.2, 0.2, 0.2), Vector3(0, 39.8, 12.0), Vector3(6.8, 0.2, 10.4))
	k.box("cabin_glow", Color.WHITE, Vector3(1.4, 32.2, -20.0), Vector3(1.7, 1.1, 2.0))
	k.box("paint", Color(0.6, 0.6, 0.58), Vector3(1.4, 33.1, -20.0), Vector3(2.0, 0.8, 2.4))
	for x: float in [-1.1, 1.1]:
		for z: float in [-23.0, -25.4]:
			k.cyl("metal", Color(0.06, 0.06, 0.06), Vector3(x, 33.8, z), Vector3(x, 26.4, z), 0.035, -1.0, 5, false)
	k.box("paint", Color(0.75, 0.55, 0.05), Vector3(0, 26.2, -24.2), Vector3(2.4, 0.5, 6.4))
	for z: float in [-44.0, -30.0, -12.0, 4.0]:
		for x: float in [-3.6, 3.6]:
			k.box("work_glow", Color.WHITE, Vector3(x, 33.6, z), Vector3(0.5, 0.12, 0.7))
	for i in 3:
		k.blob("red_glow", Color.WHITE, [Vector3(0, 54.6, -5), Vector3(0, 35.9, -48), Vector3(0, 40.2, 16.5)][i], Vector3.ONE * 0.26)


# ---------------------------------------------------------------- light

## A lighting mast: a tapered pole, a ring gallery and eight heads tipped down at the yard (+z).
static func mast(k: PartKit) -> void:
	k.cyl("metal", STEEL.darkened(0.3), Vector3.ZERO, Vector3(0, MAST_H, 0), 0.34, 0.15, 16)
	k.cyl("raw", Color(0.2, 0.2, 0.2), Vector3.ZERO, Vector3(0, 0.6, 0), 0.8, -1.0, 16)
	k.torus("metal", STEEL.darkened(0.3), Vector3(0, MAST_H - 0.6, 0), Vector3.UP, 1.3, 0.06, 24, 6)
	for i in 8:
		var a := -PI * 0.42 + i * PI * 0.12
		var d := Vector3(sin(a), 0, cos(a))
		k.cyl("metal", STEEL.darkened(0.3), Vector3(0, MAST_H - 0.6, 0), Vector3(0, MAST_H - 0.6, 0) + d * 1.3, 0.035, -1.0, 6, false)
		k.push(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.7), Vector3(0, MAST_H - 0.3, 0) + d * 1.35))
		k.box("metal", Color(0.1, 0.1, 0.1), Vector3.ZERO, Vector3(0.5, 0.42, 0.2))
		k.box("work_glow", Color.WHITE, Vector3(0, 0, 0.11), Vector3(0.44, 0.36, 0.02))
		k.pop()


## Four masts at (±hx, ±hz), each with one wide floodlight on the yard between them.
static func masts(yard: Node3D, hx: float, hz: float, energy: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := Vector3(x * hx, 0, z * hz)
			var yaw := atan2(-at.x, -at.z)
			_look(yard, "port_mast", mast, Transform3D(Basis(Vector3.UP, yaw), at), 260.0)
			var s := SpotLight3D.new()
			s.light_color = FLOOD
			s.light_energy = energy
			s.spot_range = 84.0
			s.spot_angle = 50.0
			s.spot_attenuation = 0.7
			s.spot_angle_attenuation = 0.8
			s.light_specular = 0.08   # the glossy cold-store panels mirrored it as a white glare
			yard.add_child(s)
			s.look_at_from_position(at + Vector3(0, MAST_H - 0.4, 0), Vector3(at.x * 0.42, 0, at.z * 0.42), Vector3.UP)
			var h := NightKit.halo(FLOOD, 2.6, 0.55)
			h.position = at + Vector3(0, MAST_H - 0.4, 0)
			yard.add_child(h)


static func _town(yard: Node3D) -> void:
	for side in [0, 1, 3]:
		for i in 5:
			var mi := MeshInstance3D.new()
			mi.name = "Town%d_%d" % [side, i]
			mi.mesh = TracksideParts.section((side * 3 + i * 3) % 8, [1.0])
			mi.material_override = TracksideParts.material()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var b := Basis(Vector3.UP, side * PI * 0.5)
			mi.transform = Transform3D(b, b * Vector3(-80.0 + i * 40.0, 0.0, 78.0))
			yard.add_child(mi)


# ---------------------------------------------------------------- paint on the ground

static func paint(stacks: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1589
	var y := DockMarkings.Y
	var w := DockMarkings.WHITE
	var yel := DockMarkings.YELLOW
	for i in stacks.size():   # a bay round each stack, with an empty one beside it, and the bay's number
		var s: Array = stacks[i]
		var half := Vector2(1.7, 3.5) if s[3] else Vector2(3.5, 1.7)
		for n in 2:
			var c := Vector3(s[0], y, s[1]) + (Vector3(half.x * 2.0, 0, 0) if s[3] else Vector3(0, 0, half.y * 2.0)) * n
			var p := [c + Vector3(-half.x, 0, -half.y), c + Vector3(half.x, 0, -half.y), c + Vector3(half.x, 0, half.y), c + Vector3(-half.x, 0, half.y)]
			for e in 4:
				DockMarkings._stroke(st, rng, p[e], p[(e + 1) % 4], 0.12, w)
			if n == 1:
				DockMarkings._text(st, rng, "%s%d" % [DockMarkings.ROWS[i % 8], i / 8 + 1], c, 0.13, w)
	for x: float in [-28.0, 28.0]:   # truck lanes north to south between the points
		for e: float in [-2.2, 2.2]:
			DockMarkings._stroke(st, rng, Vector3(x + e, y, -44), Vector3(x + e, y, 44), 0.14, w)
		var z := -42.0
		while z < 42.0:
			DockMarkings._stroke(st, rng, Vector3(x, y, z), Vector3(x, y, z + 2.4), 0.1, w)
			z += 5.0
		for az: float in [-34.0, 12.0]:
			DockMarkings._arrow(st, rng, Vector3(x - 1.1, y, az), 1.0)
			DockMarkings._arrow(st, rng, Vector3(x + 1.1, y, az + 6.0), -1.0)
	for id: String in C.POINTS:   # the point's letter, 3 m tall, read from both spawns
		var at: Vector3 = C.POINTS[id]
		for dz: float in [-1.0, 1.0]:
			DockMarkings._text(st, rng, id, Vector3(at.x, y, at.z + dz * (C.POINT_R + 3.0)), 0.36, yel)
	for z: float in [-38.5, 38.5]:   # a walkway in front of each spawn wall, hatched in the middle
		for e: float in [-0.9, 0.9]:
			DockMarkings._stroke(st, rng, Vector3(-52, y, z + e), Vector3(52, y, z + e), 0.14, yel)
		for i in 12:
			DockMarkings._stroke(st, rng, Vector3(-6.6 + i * 1.1, y, z - 0.8), Vector3(-5.6 + i * 1.1, y, z + 0.8), 0.12, yel)
	var cs: Vector3 = C.POINTS.C
	for side: float in [-1.0, 1.0]:   # keep-clear bars at the cold store's doors
		for i in 5:
			DockMarkings._stroke(st, rng, cs + Vector3(side * 8.8, y, -1.6 + i * 0.8), cs + Vector3(side * 10.8, y, -1.6 + i * 0.8), 0.34, yel)
	var mi := MeshInstance3D.new()
	mi.name = "YardPaint"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/ground_paint.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
