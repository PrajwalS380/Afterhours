extends Node3D
## Training Range, greybox (SP-002).
## Open floor, distance lane with markers every 10 m, cover crates and low walls, a ramp up to a
## 2 m platform, a low tunnel for crouching, and dummy targets at 10–75 m (two of them moving).
## Uses the shared CombatHud with a DPS readout. Built in code so it is easy to edit from a phone.

const PlayerScene := preload("res://game/actors/player.tscn")
const RigScene := preload("res://game/camera/camera_rig.tscn")
const WEAPONS := ["res://game/data/weapons/kestrel_ar.tres", "res://game/data/weapons/vesper9.tres"]

const SPAWN := Vector3(0.0, 0.0, 40.0)   ## facing -Z, down the distance lane

## Set by the lobby before opening this scene: run the first-time tutorial (ACC-007).
static var tutorial_next := false

var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud

var _hud_label: Label
var _settings: SettingsPanel
var _layer: CanvasLayer
var _greybox: Greybox


func _ready() -> void:
	EventBus.back_requested.connect(_on_back)
	_greybox = Greybox.new(self)
	_greybox.night_environment()
	_build_world()
	_spawn_targets()
	_spawn_rack()
	_spawn_vehicles()
	_flood_masts()
	_spawn_player()
	_build_ui()
	SceneFx.install(self, rig, player, [player], "range")
	if tutorial_next:
		tutorial_next = false
		start_tutorial()


func start_tutorial() -> TutorialGuide:
	var guide := TutorialGuide.new()
	guide.player = player
	guide.touch = touch
	guide.vault_point = Vector3(-16, 0, 25)           # the low wall by the start
	guide.step_started.connect(func(id: String) -> void: _tutorial_setup(guide, id))
	_layer.add_child(guide)
	guide.finished.connect(func(play_now: bool) -> void:
		guide.queue_free()
		if play_now:
			get_tree().change_scene_to_file.call_deferred("res://game/modes/last_call/last_call.tscn"))
	return guide


## SP-001 AC3: set the scene up for the heal, revive and extract steps.
var tutorial_partner: PlayerBody
var _extract_ring: MeshInstance3D


func _tutorial_setup(guide: TutorialGuide, id: String) -> void:
	match id:
		"heal":
			player.vitals.health = minf(player.vitals.health, 55.0)
			if player.inventory.med_count("bandage") == 0:
				player.inventory.add_med("bandage", 1)
		"revive":
			if tutorial_partner == null:
				tutorial_partner = PlayerScene.instantiate()
				tutorial_partner.team = player.team
				tutorial_partner.display_name = "Partner (bot)"
				add_child(tutorial_partner)
				tutorial_partner.global_position = player.global_position + Vector3(3.0, 0.0, -3.0)
				tutorial_partner.take_hit(500.0, "torso", null)   # downed, not out: you're still standing
			guide.set_partner(tutorial_partner)
		"extract":
			var point := SPAWN + Vector3(0.0, 0.0, -8.0)
			if _extract_ring == null:
				_extract_ring = MeshInstance3D.new()
				var ring := CylinderMesh.new()
				ring.top_radius = TutorialGuide.EXTRACT_RADIUS
				ring.bottom_radius = TutorialGuide.EXTRACT_RADIUS
				ring.height = 0.05
				_extract_ring.mesh = ring
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.3, 1.0, 0.5, 0.45)
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.emission_enabled = true
				m.emission = Color(0.3, 1.0, 0.5)
				_extract_ring.material_override = m
				add_child(_extract_ring)
				_extract_ring.global_position = point + Vector3(0, 0.03, 0)
			guide.extract_point = point


func _process(_delta: float) -> void:
	# The tutorial partner waits for you: no bleeding out while you learn to revive.
	if tutorial_partner and tutorial_partner.is_downed():
		tutorial_partner.vitals.bleed_left = Vitals.BLEED_OUT_TIME
	if _hud_label:
		# D-1332: a dev readout; it shows with SET → "Show performance", under the perf line.
		_hud_label.visible = bool(Settings.get_value("graphics", "show_performance"))
	if _hud_label and player.vehicle:
		var v := player.vehicle
		_hud_label.text = UiKit.t("%d FPS · %s · %d km/h · %d%%") % [Engine.get_frames_per_second(),
				v.data.display_name, v.kmh(), roundi(100.0 * v.health / v.data.health)]
	elif _hud_label:
		_hud_label.text = UiKit.t("%d FPS · %.1f m/s · %s%s · %s") % [
			Engine.get_frames_per_second(), player.horizontal_speed(),
			PlayerBody.Stance.keys()[player.stance], " · SPRINT" if player.is_sprinting else "",
			rig.view_name()]


# ---------------------------------------------------------------- world

## D-1332: a painted range board on two legs, turned to face `toward`, instead of text floating in the air.
func _board_sign(text: String, at: Vector3, toward: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "BoardSign"
	add_child(holder)
	holder.position = at
	var flat := Vector3(toward.x, at.y, toward.z)
	if flat.distance_to(at) > 0.1:
		holder.look_at(at + (at - flat), Vector3.UP)
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.0035
	label.outline_size = 0
	label.modulate = Color("e8ecef")
	label.position = Vector3(0, 0, 0.03)
	holder.add_child(label)
	# Measured from the font: a fresh Label3D's AABB is still empty here, which made every board 0.4 m wide (D-1459).
	var font: Font = label.font if label.font else ThemeDB.fallback_font
	var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size + 0.4
	# D-1459: a pressed-steel sign on two galvanised posts.
	var k := PartKit.new()
	var key := "range_sign_%d_%d" % [roundi(width * 100.0), roundi(at.y * 100.0)]
	if not PartKit.cached(key):
		RangeFittings.sign_board(k, width, at.y)
	k.commit(holder, "Look", 60.0, key)


## D-1332: a weathered white sign plate with a dark rim, bolted to the marker post.
func _distance_plate(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "DistancePlate"
	n.position = at
	add_child(n)
	var k := PartKit.new()
	if not PartKit.cached("range_distance_plate"):
		RangeFittings.distance_plate(k, at.y - 0.98)
	k.commit(n, "Look", 60.0, "range_distance_plate")


func _build_world() -> void:
	var g := _greybox
	var floor := g.box("floor", Vector3(0, -0.5, 0), Vector3(100, 1, 100), "floor")
	if g.realistic:   # D-1592: dry concrete in tiles, painted lanes, the town over the walls
		var ground := YardView.concrete()
		YardView.tiles(floor, 100.0, 5, ground)
		for n in get_children():
			if n is RoadLights:
				(n as RoadLights).roads.append(ground)
		YardView.town(self, 50.0)
		if not YardView.headless():
			add_child(YardView.range_paint(SPAWN.z - 1.6, 76.0))
	_backstop()
	for i in 4:   # perimeter walls
		var side := Vector3.FORWARD.rotated(Vector3.UP, i * PI * 0.5)
		var size := Vector3(100, 4, 1) if absf(side.z) > 0.5 else Vector3(1, 4, 100)
		var wall := g.box("wall", side * 50.0 + Vector3(0, 2, 0), size, "wall")
		if g.realistic:   # precast bays with wire on top, facing in (D-1255; the Harbour's boundary wall, D-1247)
			_hide_box(wall)
	if g.realistic:
		_perimeter_bays()

	# Distance lane: markers every 10 m from the spawn point.
	for k in range(1, 9):
		var z := SPAWN.z - 10.0 * k
		var post := g.box("post", Vector3(-6, 0.5, z), Vector3(0.2, 1, 0.2), "neon_cyan")
		if g.realistic:   # a galvanised marker post (D-1268)
			_fitting(post, "range_post", func(k: PartKit) -> void: RangeFittings.post(k))
		var label := Label3D.new()
		label.text = "%d m" % (10 * k)
		label.font_size = 96
		label.pixel_size = 0.01
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(-6, 1.6, z)
		label.modulate = Color("bfe9ff")
		if g.realistic:   # D-1332: a painted plate on the post, facing the firing line, not floating text
			_distance_plate(Vector3(-6, 1.25, z))
			label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			label.font_size = 64
			label.pixel_size = 0.0036   # D-1592: the plate is 0.6 m wide; at 0.01 only the middle letters landed on it
			label.outline_size = 0
			label.modulate = Color("1b1d22")
			label.position = Vector3(-6, 1.25, z + 0.035)
		add_child(label)
	var lane := g.box("lane_line", Vector3(-5.2, 0.01, SPAWN.z - 40.0), Vector3(0.08, 0.02, 80), "neon_cyan")
	if g.realistic:   # a painted range line, not neon (D-1427)
		_fitting(lane, "range_lane_line", func(k: PartKit) -> void: RangeFittings.lane_line(k, 80.0))

	# Cover: crates of different heights and low walls (vaulting comes later).
	var crates := [
		[Vector3(-14, 0.5, 30), Vector3(1, 1, 1)], [Vector3(-12.5, 1.0, 30), Vector3(2, 2, 2)],
		[Vector3(-16, 0.25, 25), Vector3(3, 0.5, 0.4)], [Vector3(-12, 0.5, 22), Vector3(4, 1, 0.4)],
		[Vector3(4, 1.0, 15), Vector3(1.2, 2, 1.2)], [Vector3(-4, 1.0, 5), Vector3(1.2, 2, 1.2)],
		[Vector3(3, 0.6, -5), Vector3(2.4, 1.2, 1.2)],
	]
	for i in crates.size():
		var c: Array = crates[i]
		var body := g.box("crate", c[0], c[1], "crate")
		if not g.realistic:
			continue
		# On screens, part by part over the same box (D-1255): the thin ones are low concrete walls, the rest are
		# loaded pallets like the Harbour's.
		var size: Vector3 = c[1]
		var base: Vector3 = c[0] - Vector3(0, size.y * 0.5, 0)
		_hide_box(body)
		if size.z < 0.5:
			_look(body, "quay_wall", Transform3D(Basis().scaled(Vector3(size.x / 5.0, size.y / 1.2, size.z / 0.6)), base))
		else:
			_look(body, CargoParts.IDS[i % CargoParts.IDS.size()], Transform3D(Basis(Vector3.UP, PI * (i % 2)).scaled(size), base))

	# Ramp (about 20°) up to a 2 m platform.
	var ramp := g.box("ramp", Vector3(15, 1.0, 16.5), Vector3(4, 0.3, 5.8), "wall", Vector3(20, 0, 0))
	if g.realistic:   # a steel ramp (D-1268)
		_fitting(ramp, "range_ramp", func(k: PartKit) -> void: RangeFittings.ramp(k, Vector3(4, 0.3, 5.8)))
	var platform := g.box("platform", Vector3(15, 1.0, 9), Vector3(6, 2, 10), "pier" if g.realistic else "crate")
	if g.realistic:   # a cast concrete block: wall bays round its sides under a concrete top (D-1255)
		for side in 4:
			var yaw := side * PI * 0.5
			var along_x := side % 2 == 0
			var length := 6.0 if along_x else 10.0
			var half_other := 5.0 if along_x else 3.0
			var bays := 1 if along_x else 2
			for k in bays:
				var t := -length * 0.5 + length / bays * (k + 0.5)
				var basis := Basis(Vector3.UP, yaw)
				var at := Vector3(15, 0, 9) + basis * Vector3(t, 0, half_other - 0.31)
				_look(platform, "quay_wall", Transform3D(basis.scaled(Vector3(length / bays / 5.0, 2.0 / 1.2, 1.0)), at))
	var edge := g.box("neon_edge", Vector3(15, 2.02, 4.1), Vector3(6, 0.04, 0.08), "neon_pink")
	if g.realistic:   # hazard paint on the drop, not neon (D-1428)
		_fitting(edge, "range_hazard_edge", func(k: PartKit) -> void: RangeFittings.hazard_edge(k, 6.0))

	# Low tunnel: 1.4 m roof — you must crouch to get through.
	for x: float in [-21.0, -19.0]:
		var side_wall := g.box("tunnel_l" if x < -20.0 else "tunnel_r", Vector3(x, 0.7, 10), Vector3(0.4, 1.4, 6), "wall")
		if g.realistic:   # concrete walls under the roof (D-1255), their good face outward
			_hide_box(side_wall)
			var yaw := -PI * 0.5 if x < -20.0 else PI * 0.5
			_look(side_wall, "quay_wall", Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(6.0 / 5.0, 1.4 / 1.2, 0.4 / 0.6)), Vector3(x, 0, 10)))
	var roof := g.box("tunnel_roof", Vector3(-20, 1.6, 10), Vector3(2.4, 0.4, 6), "crate")
	if g.realistic:   # a precast slab with hazard stripes on its low ends (D-1268)
		_fitting(roof, "range_slab", func(k: PartKit) -> void: RangeFittings.slab(k, Vector3(2.4, 0.4, 6)))
	var sign := g.box("tunnel_sign", Vector3(-20, 1.82, 13.05), Vector3(2.0, 0.06, 0.06), "neon_pink")
	if g.realistic:   # a low-clearance chevron plate (D-1428)
		_fitting(sign, "range_clearance", func(k: PartKit) -> void: RangeFittings.clearance_plate(k, 2.0))

	if not g.realistic:   # the greybox's neon; on screens the masts light the range (D-1592)
		g.light(Vector3(-13, 3, 28), Color("ff3d7f"))
		g.light(Vector3(15, 4, 6), Color("3de0ff"))


## Lane end (D-1592): an earth bank against the far wall and a shelter over the bench behind the firing line.
func _backstop() -> void:
	var bank := _greybox.box("backstop", Vector3(3.2, 1.2, -48.2), Vector3(26, 2.4, 2.6), "wall")
	_fitting(bank, "range_backstop", func(k: PartKit) -> void:
		k.push(Transform3D(Basis(), Vector3(0, -1.2, 0)))
		YardView.backstop(k, 26.0)
		k.pop())
	for x: float in [-5.0, 11.0]:   # the bank's own lights, on the ground either side of the targets
		var s := SpotLight3D.new()
		s.light_color = Color(1.0, 0.86, 0.66)
		s.light_energy = 5.0
		s.spot_range = 22.0
		s.spot_angle = 52.0
		s.spot_attenuation = 0.8
		add_child(s)
		s.look_at_from_position(Vector3(x, 0.5, -38.0), Vector3(3.2, 1.4, -48.0), Vector3.UP)
		if not YardView.headless():
			FortDressing._many(self, "BankFlood", [Transform3D(Basis(Vector3.UP, atan2(3.2 - x, -10.0)), Vector3(x, 0, -38.0))], FortDressing.flood, 80.0)
	for x: float in [-9.5, 0.0, 9.5]:
		for z: float in [44.4, 48.6]:
			_hide_box(_greybox.box("shelter_post", Vector3(x, 1.6, z), Vector3(0.2, 3.2, 0.2), "wall"))
	var shelter := _greybox.box("shelter_roof", Vector3(0, 3.35, 46.5), Vector3(20, 0.2, 5), "wall")
	_fitting(shelter, "range_shelter", func(k: PartKit) -> void:
		k.push(Transform3D(Basis(), Vector3(0, -3.35, 0)))
		AlleyParts.canopy(k, 20.0, 5.0, 3.3)
		k.pop())


## The box's own mesh hides; a detailed model stands in for it (D-1255). Collision is unchanged.
func _hide_box(body: StaticBody3D) -> void:
	for ch in body.get_children():
		if ch is MeshInstance3D:
			(ch as MeshInstance3D).visible = false


## A detailed model (BuildingParts.unit_mesh) at a world transform, under the box it dresses.
func _look(body: StaticBody3D, id: String, xf: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Look%d" % body.get_child_count()
	mi.mesh = BuildingParts.unit_mesh(id)
	body.add_child(mi)
	mi.global_transform = xf


## A fitting built part by part in the box's own space (RangeFittings, D-1268), the box's plain mesh hidden; the
## same fitting built once and shared by every box that uses `key`.
## D-1358: LED flood masts along the firing lane, as on any range used at night: a galvanised pole on a concrete
## footing, a cross-arm with two lit panels angled down-range, a junction box and its conduit. One spotlight each
## (spots count apart from the 8 point lights a phone gives each mesh), no shadows: people and targets read, the
## range still looks like night.
const MASTS := [Vector3(-11.0, 0.0, 44.0), Vector3(11.0, 0.0, 44.0), Vector3(-11.0, 0.0, 6.0)]
const LED := Color(0.86, 0.92, 1.0)


func _flood_masts() -> void:
	var glow := NightKit.glow_mat(LED, 6.0)
	for i in MASTS.size():
		var at: Vector3 = MASTS[i]
		var aim := Vector3(0.0, 0.0, at.z - 26.0)
		var mast := Node3D.new()
		mast.name = "FloodMast%d" % i
		mast.position = at
		add_child(mast)
		mast.look_at(Vector3(aim.x, at.y, aim.z), Vector3.UP)   # the cross-arm faces down-range
		var k := PartKit.new()
		k.custom_mats = {"led": glow}
		if not PartKit.cached("range_mast"):
			flood_mast(k)
		k.commit(mast, "Look", 160.0, "range_mast")
		var spot := SpotLight3D.new()
		spot.light_color = LED
		spot.light_energy = 5.0
		spot.spot_range = 48.0
		spot.spot_angle = 48.0
		spot.spot_attenuation = 0.6
		spot.shadow_enabled = false
		add_child(spot)
		spot.global_position = at + Vector3(0, 9.6, 0)
		spot.look_at(aim, Vector3.UP)


## One flood mast, built facing −Z (its lamps aim that way): 10 m galvanised pole, footing, cross-arm, two LED
## panels tilted 35° down, a junction box at shoulder height with conduit up the pole.
static func flood_mast(k: PartKit) -> void:
	var galv := Color(0.55, 0.57, 0.58)
	k.box("raw", Color(0.5, 0.49, 0.46), Vector3(0, 0.15, 0), Vector3(0.7, 0.3, 0.7))                 # footing
	k.box("metal", galv, Vector3(0, 0.31, 0), Vector3(0.4, 0.02, 0.4))                                  # base plate
	for sx: float in [-0.15, 0.15]:
		for sz: float in [-0.15, 0.15]:
			k.bolt(Vector3(sx, 0.32, sz), Vector3.UP, 0.012, galv.darkened(0.2))
	k.cyl("metal", galv, Vector3(0, 0.32, 0), Vector3(0, 9.9, 0), 0.11, 0.07, 12)                      # tapered pole
	k.box("metal", galv, Vector3(0, 9.75, -0.1), Vector3(1.8, 0.08, 0.08))                              # cross-arm
	for sx: float in [-0.6, 0.6]:
		k.push(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-35.0)), Vector3(sx, 9.55, -0.3)))
		k.box("metal_dark", Color(0.15, 0.15, 0.16), Vector3.ZERO, Vector3(0.6, 0.08, 0.45))               # panel housing
		for i in 6:   # cooling fins on the back
			k.box("metal_dark", Color(0.2, 0.2, 0.21), Vector3(-0.25 + i * 0.1, 0.06, 0), Vector3(0.012, 0.05, 0.4))
		k.box("led", LED, Vector3(0, -0.045, 0), Vector3(0.54, 0.01, 0.39))                                # lit face
		k.pop()
		k.box("metal", galv, Vector3(sx, 9.66, -0.15), Vector3(0.04, 0.16, 0.04))                          # bracket
	k.box("paint", Color(0.6, 0.62, 0.6), Vector3(0, 1.5, 0.14), Vector3(0.3, 0.4, 0.14))                # junction box
	k.cyl("polymer", Color(0.3, 0.3, 0.3), Vector3(0.06, 1.7, 0.1), Vector3(0.06, 9.6, 0.09), 0.015, -1.0, 6)   # conduit


func _fitting(body: StaticBody3D, key: String, build: Callable) -> void:
	_hide_box(body)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	var made := k.commit(body, "Look%d" % body.get_child_count(), 160.0, key)
	if made[1]:
		(made[1] as Node).name = "LookFine%d" % body.get_child_count()


## The range's 4 m wall in 5 m precast bays, scaled to its height, all facing in: one MultiMesh.
func _perimeter_bays() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BuildingParts.unit_mesh("perimeter_wall")
	var xfs: Array[Transform3D] = []
	for side in 4:
		var yaw := side * PI * 0.5
		var basis := Basis(Vector3.UP, yaw)
		for i in 20:
			var along := -47.5 + i * 5.0
			xfs.append(Transform3D(basis.scaled(Vector3(1, 4.0 / 6.0, 1)), basis * Vector3(along, 0, -50.0)))
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "PerimeterBays"
	mi.multimesh = mm
	add_child(mi)


## Weapon rack + armor + meds next to the spawn: walk over to try everything (items reappear).
func _spawn_rack() -> void:
	var g := _greybox
	var table := g.box("rack_table", SPAWN + Vector3(6, 0.4, 2), Vector3(1.2, 0.8, 9), "crate")
	if g.realistic:   # steel trestle tables with plywood tops (D-1268)
		_fitting(table, "range_table", func(k: PartKit) -> void: RangeFittings.table(k, Vector3(1.2, 0.8, 9)))
	var items := ["vesper9", "mamba", "kestrel_ar", "longshot", "breaker"]
	for i in items.size():
		LootItem.spawn(self, items[i], SPAWN + Vector3(6, 0.82, -1.5 + i * 1.6), -1, 2.0)
	var gear := ["vest_1", "vest_2", "vest_3", "helmet_1", "helmet_2", "helmet_3", "bandage", "medkit", "adrenaline"]
	for i in gear.size():
		LootItem.spawn(self, gear[i], SPAWN + Vector3(-7 + (i % 3) * 1.4, 0.0, -1 + int(i / 3) * 1.4), -1, 3.0)
	_board_sign(UiKit.t("WEAPONS"), SPAWN + Vector3(7.4, 1.3, 2), SPAWN)


## Vehicle lot beside the spawn (SYS-W12): one of each model, nose out; walk up and tap DRIVE.
const VEHICLES := ["pikoo", "saranga", "dabba", "tez", "tuk"]
var vehicles: Array[Vehicle] = []


func _spawn_vehicles() -> void:
	var g := _greybox
	for i in VEHICLES.size():
		var v := Vehicle.create(load("res://game/data/vehicles/%s.tres" % VEHICLES[i]))
		v.position = Vector3(26.0 + i * 3.6, 0.05, 36.0)
		add_child(v)
		vehicles.append(v)
		var line := MeshInstance3D.new()          # painted bay lines, not neon
		var lm := BoxMesh.new()
		lm.size = Vector3(0.1, 0.01, 5.0)
		line.mesh = lm
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.75, 0.74, 0.68)
		paint.roughness = 0.6
		line.material_override = paint
		line.position = Vector3(24.2 + i * 3.6, 0.005, 36.0)
		add_child(line)
	for x in [29.0, 40.0]:                        # sodium lamps over the lot
		g.light(Vector3(x, 5.5, 37.5), Color(1.0, 0.72, 0.42), 4.0, 14.0)
	_board_sign(UiKit.t("VEHICLES"), Vector3(33, 2.4, 39.5), Vector3(33, 1.6, 30))


func _spawn_targets() -> void:
	# distance from spawn, sideways offset, moving distance
	var setup := [[10.0, 0.0, 0.0], [25.0, 2.0, 0.0], [25.0, -2.5, 2.5], [50.0, 0.0, 0.0],
		[50.0, 3.0, 4.0], [75.0, 0.5, 0.0]]
	for t in setup:
		var dummy := TargetDummy.new()
		dummy.position = SPAWN + Vector3(t[1], 0.0, -t[0])
		dummy.move_distance = t[2]
		add_child(dummy)


# ---------------------------------------------------------------- player + UI

func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	player.set_avatar(str(Settings.get_value("profile", "avatar")), true)   # my look (AVA-002)
	player.position = SPAWN
	player.display_name = "You"
	add_child(player)
	player.reset_physics_interpolation()
	player.inventory.infinite_ammo = true
	for path in WEAPONS:
		player.give_weapon(load(path))
	player.shot_fired.connect(_on_shot)

	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player

	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	add_child(controller)


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	hud = CombatHud.new()
	hud.show_dps = true
	_layer.add_child(hud)
	hud.attach(player, rig)

	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.view_pressed.connect(_on_view_pressed)
	touch.menu_pressed.connect(_on_menu_pressed)
	touch.button_pressed.connect(func(id: String) -> void:
		if id == "settings":
			_open_settings())

	_hud_label = Label.new()
	_hud_label.position = Vector2(24, 108)
	_hud_label.add_theme_font_size_override("font_size", 16)
	_hud_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_hud_label.add_theme_constant_override("outline_size", 5)
	_hud_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	_layer.add_child(_hud_label)


func _on_shot(result: Dictionary) -> void:
	var spark := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.04
	sphere.height = 0.08
	spark.mesh = sphere
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ff3d7f") if result.zone != "" else Color("ffd27a")
	spark.material_override = m
	spark.position = result.position
	add_child(spark)
	get_tree().create_timer(0.35).timeout.connect(spark.queue_free)


func _on_view_pressed() -> void:
	rig.toggle_view()
	Settings.set_value("controls", "camera_view", "fpp" if rig.view == CameraRig.View.FPP else "tpp")


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


## Android back / edge swipe: open the settings panel instead of quitting; back again closes it.
func _on_back() -> void:
	if _settings == null:
		_open_settings()
	elif _settings.visible:
		_settings.closed.emit()


func _open_settings() -> void:
	if _settings:
		return
	touch.enabled = false
	touch.release_all()
	_settings = SettingsPanel.new()
	_settings.touch = touch
	_layer.add_child(_settings)
	_settings.closed.connect(func() -> void:
		_settings.queue_free()
		_settings = null
		touch.enabled = true)
