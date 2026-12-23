class_name DocksDressing
extends RefCounted
## Realism pass, Docks (D-1055 follow-up): the match map's Docks get the materials that
## the Docks hero block (game/scenes/hero_docks/) proved out. Looks only:
##   • Medium/High on a real screen (Greybox.realistic). Low, servers, tests and sims keep the plain look.
##   • Nothing here collides or changes the nav mesh: phones and the game server must agree on every wall, so all
##     added models stand against walls, on the sea-wall edge or on top of existing boxes, never in open play space.
##   • Budget (GFX-005): a few dozen extra draw calls on top of the Docks' 250 (Medium) / 308 (High); CI's draw-call check runs.
## Props: ours (DockProps, StreetProps). Surfaces: ours (OwnSurfaces, C-13).

const SODIUM := Color(1.0, 0.56, 0.24)
const PROP_DETAIL_M := 55.0              ## props are drawn up to this far (GFX-005: each is its own draw call, D-1137)
## Container-style paints for the cargo boxes (as in the hero block): oxide red, navy, teal, mustard, grey.
const PAINTS := [Color("8c3b2e"), Color("27384f"), Color("2f5f5c"), Color("8a6a24"), Color("55585c")]

var _rng := RandomNumberGenerator.new()


## Per-sector materials for the Docks' boxes. Call before GreyboxBatch.finish().
static func materials(batch: GreyboxBatch) -> void:
	var d := DocksDressing.new()
	d._rng.seed = 317
	var put := func(kind: String, m: Material) -> void:
		if m:
			batch.set_chunk_material("docks", kind, m)
	# The warehouse's own wall shader draws the windows (and the lit ones) on the facade.
	put.call("wall", HarbourDressing._distemper(Color("7f8a80"), 0.4))   # D-1568: port-office green-grey; the pier keeps our deck boards
	put.call("crate", d.surface("container_side", 0.4, {"wetness": 0.7, "metal": 0.6,
		"tint": PAINTS[d._rng.randi() % PAINTS.size()], "tint_amount": 0.8}))


## Adds the ground overlay, props and lights. `c` is the Docks' centre, `pier` the pier's base.
static func dress(map: Node3D, c: Vector3, pier: Vector3, water_z: float) -> Node3D:
	var d := DocksDressing.new()
	d._rng.seed = 317
	var root := Node3D.new()
	root.name = "DocksDressing"
	map.add_child(root)
	d._props(root, c, pier, water_z)
	d._lights(root, c, pier)
	root.add_child(DockMarkings.build(c))   # bay grid, walkway and truck lane paint (D-1517)
	return root


## One of our own surfaces, by the name the download had (OwnSurfaces). They work in metres: the scale is not used.
func surface(id: String, _uv_scale: float, opts: Dictionary = {}) -> ShaderMaterial:
	return OwnSurfaces.make(id, opts)


## Props against the warehouse walls and along the sea wall (never in open space; see the header).
func _props(root: Node3D, c: Vector3, pier: Vector3, water_z: float) -> void:
	var wh := c + Vector3(-45, 0, -40)          # the warehouse (30 × 16) — its south face looks onto the yard
	var south := wh.z + 8.0 + 0.6
	var along: Array = [["barrel_03", -12.0], ["barrel_03", -11.1], ["propane_tank", -9.5], ["trashbag", 4.0],
		["trashbag", 4.8], ["plastic_crate_01", 9.0], ["old_tyre", 11.5], ["metal_trash_can", 13.0]]
	for a in along:
		_model(root, a[0], Vector3(wh.x + a[1], 0, south), _rng.randf_range(-0.6, 0.6))
	_model(root, "utility_box_01", Vector3(wh.x - 15.6, 0, wh.z + 3.0), PI * 0.5)
	# The sea wall: barriers and a parked hand truck along the quay edge, both sides of the pier.
	var quay := water_z - 1.2
	for x in [-60.0, -42.0, -24.0, 52.0, 70.0]:
		_model(root, "concrete_road_barrier", Vector3(c.x + x, 0, quay), _rng.randf_range(-0.1, 0.1))
	_model(root, "hand_truck", Vector3(pier.x - 5.4, 0, quay - 0.6), 0.4)
	_model(root, "wooden_crate_02", Vector3(pier.x + 5.6, 0, quay - 0.4), 0.2)


## A tall sodium pole at the pier with a glowing head. No new dynamic lights: the phone lights each 100 m ground
## piece with at most 8 lamps, and any extra light (even one set to skip the ground) pushed existing street lamps out
## of the yard, so their reflections vanished (measured in before/after shots, 2026-12-08). The LED flood-light tower
## (60 meshes) was dropped for the same draw-call reason.
func _lights(root: Node3D, c: Vector3, pier: Vector3) -> void:
	var p := Vector3(pier.x - 6.5, 0, pier.z - 16)
	_model(root, "street_lamp_01", p, PI * 0.5, 1.0, false)   # a landmark: drawn at any distance, like its glow (its lens is part of it)


func _model(root: Node3D, id: String, pos: Vector3, rot_y := 0.0, scale_f := 1.0, fade := true) -> Node3D:
	var n: Node3D
	if id in StreetProps.IDS:                  # part-built Indian street props (D-1217)
		n = StreetProps.build(id)
	elif id in DockProps.IDS:                  # drums, crates, bins, lamp posts… ours since C-12 (D-3016)
		n = DockProps.build(id, DockProps.variant_at(pos))
	else:
		return null
	n.name = id
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scale_f
	root.add_child(n)
	if fade:
		_fade(n)
	return n


## Small props stop drawing beyond PROP_DETAIL_M (fading out over the last 5 m), so a view across several sectors
## doesn't pay for hundreds of barrels it can't see (draw-call budget, D-1137).
static func _fade(n: Node) -> void:
	var end := (n as GeometryInstance3D).visibility_range_end if n is GeometryInstance3D else 0.0
	if end > 0.0 and end < PROP_DETAIL_M:
		return                                 # the close-up layer of a part-built prop stops much earlier by itself
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		g.visibility_range_end = PROP_DETAIL_M
		g.visibility_range_end_margin = 5.0
		g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for ch in n.get_children():
		_fade(ch)
