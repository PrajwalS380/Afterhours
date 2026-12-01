extends Node3D
## Training Range, greybox (SP-002, first version — Step 1.1).
## Built in code from simple boxes so it is easy to read and change from a phone.
## Contents: open floor, distance lane with markers every 10 m, cover crates and low walls,
## a ramp up to a 2 m platform, and a low tunnel to practise crouching.
## Step 1.2: Vesper 9 + Kestrel AR, dummy targets at 10/25/50/75 m (some moving), hit markers,
## damage numbers, DPS readout and the aim settings panel.

const PlayerScene := preload("res://game/actors/player.tscn")
const RigScene := preload("res://game/camera/camera_rig.tscn")
const WEAPONS := ["res://game/data/weapons/kestrel_ar.tres", "res://game/data/weapons/vesper9.tres"]
const DPS_WINDOW := 3.0

const SPAWN := Vector3(0.0, 0.0, 40.0)   ## facing -Z, down the distance lane

var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls

var _hud_label: Label
var _weapon_label: Label
var _hit_label: Label
var _hit_marker: HitMarker
var _settings: SettingsPanel
var _layer: CanvasLayer
var _materials := {}
var _recent_damage: Array = []   ## [time, damage] for the DPS readout


func _ready() -> void:
	_build_environment()
	_build_world()
	_spawn_targets()
	_spawn_player()
	_build_ui()


func _process(_delta: float) -> void:
	_update_weapon_hud()
	if _hud_label:
		_hud_label.text = "%d FPS · %.1f m/s · %s%s · %s" % [
			Engine.get_frames_per_second(), player.horizontal_speed(),
			PlayerBody.Stance.keys()[player.stance], " · SPRINT" if player.is_sprinting else "",
			rig.view_name()]


# ---------------------------------------------------------------- world

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("070912")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5b6b94")
	env.ambient_light_energy = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color("141a2b")
	env.fog_density = 0.008
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color("9fb4ff")
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(moon)


func _build_world() -> void:
	_box("floor", Vector3(0, -0.5, 0), Vector3(100, 1, 100), "floor")
	for i in 4:   # perimeter walls
		var side := Vector3.FORWARD.rotated(Vector3.UP, i * PI * 0.5)
		var pos := side * 50.0 + Vector3(0, 2, 0)
		var size := Vector3(100, 4, 1) if absf(side.z) > 0.5 else Vector3(1, 4, 100)
		_box("wall", pos, size, "wall")

	# Distance lane: markers every 10 m from the spawn point.
	for k in range(1, 9):
		var z := SPAWN.z - 10.0 * k
		_box("post", Vector3(-6, 0.5, z), Vector3(0.2, 1, 0.2), "neon_cyan")
		var label := Label3D.new()
		label.text = "%d m" % (10 * k)
		label.font_size = 96
		label.pixel_size = 0.01
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(-6, 1.6, z)
		label.modulate = Color("bfe9ff")
		add_child(label)
	_box("lane_line", Vector3(-5.2, 0.01, SPAWN.z - 40.0), Vector3(0.08, 0.02, 80), "neon_cyan")

	# Cover: crates of different heights and low walls (vaulting comes later).
	var crates := [
		[Vector3(-14, 0.5, 30), Vector3(1, 1, 1)], [Vector3(-12.5, 1.0, 30), Vector3(2, 2, 2)],
		[Vector3(-16, 0.25, 25), Vector3(3, 0.5, 0.4)], [Vector3(-12, 0.5, 22), Vector3(4, 1, 0.4)],
		[Vector3(4, 1.0, 15), Vector3(1.2, 2, 1.2)], [Vector3(-4, 1.0, 5), Vector3(1.2, 2, 1.2)],
		[Vector3(3, 0.6, -5), Vector3(2.4, 1.2, 1.2)],
	]
	for c in crates:
		_box("crate", c[0], c[1], "crate")

	# Ramp (about 20°) up to a 2 m platform.
	var ramp := _box("ramp", Vector3(15, 1.0, 16.5), Vector3(4, 0.3, 5.8), "wall")
	ramp.rotation.x = deg_to_rad(20.0)
	_box("platform", Vector3(15, 1.0, 9), Vector3(6, 2, 10), "crate")
	_box("neon_edge", Vector3(15, 2.02, 4.1), Vector3(6, 0.04, 0.08), "neon_pink")

	# Low tunnel: 1.4 m roof — you must crouch to get through.
	_box("tunnel_l", Vector3(-21, 0.7, 10), Vector3(0.4, 1.4, 6), "wall")
	_box("tunnel_r", Vector3(-19, 0.7, 10), Vector3(0.4, 1.4, 6), "wall")
	_box("tunnel_roof", Vector3(-20, 1.6, 10), Vector3(2.4, 0.4, 6), "crate")
	_box("tunnel_sign", Vector3(-20, 1.82, 13.05), Vector3(2.0, 0.06, 0.06), "neon_pink")

	# A couple of coloured lights to hint at the night-city look (GFX-002 comes later).
	_light(Vector3(-13, 3, 28), Color("ff3d7f"))
	_light(Vector3(15, 4, 6), Color("3de0ff"))


func _box(node_name: String, pos: Vector3, size: Vector3, material: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = _material(material)
	body.add_child(mesh)
	add_child(body)
	return body


func _material(kind: String) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var m := StandardMaterial3D.new()
	match kind:
		"floor": m.albedo_color = Color("4a505e"); m.roughness = 0.35
		"wall": m.albedo_color = Color("5c6476")
		"crate": m.albedo_color = Color("8a7253")
		"neon_cyan", "neon_pink":
			var c := Color("3de0ff") if kind == "neon_cyan" else Color("ff3d7f")
			m.albedo_color = c
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 2.0
	_materials[kind] = m
	return m


func _light(pos: Vector3, color: Color) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = 2.0
	l.omni_range = 9.0
	add_child(l)


# ---------------------------------------------------------------- player + UI

func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	player.position = SPAWN
	add_child(player)
	player.reset_physics_interpolation()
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
	var layer := CanvasLayer.new()
	add_child(layer)
	_layer = layer
	touch = TouchControls.new()
	layer.add_child(touch)
	controller.connect_touch(touch)
	touch.view_pressed.connect(_on_view_pressed)
	touch.menu_pressed.connect(_on_menu_pressed)
	touch.button_pressed.connect(func(id: String) -> void:
		if id == "settings":
			_open_settings())

	_hit_marker = HitMarker.new()
	layer.add_child(_hit_marker)

	_weapon_label = _hud_text(Vector2(0.45, 0.71), 28)
	_hit_label = _hud_text(Vector2(0.5, 0.20), 24)
	layer.add_child(_weapon_label)
	layer.add_child(_hit_label)

	_hud_label = Label.new()
	_hud_label.position = Vector2(140, 16)
	_hud_label.add_theme_font_size_override("font_size", 20)
	_hud_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	layer.add_child(_hud_label)


func _on_view_pressed() -> void:
	rig.toggle_view()
	Settings.set_value("controls", "camera_view", "fpp" if rig.view == CameraRig.View.FPP else "tpp")


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


# ---------------------------------------------------------------- shooting (Step 1.2)

func _spawn_targets() -> void:
	# distance from spawn, sideways offset, moving distance
	var setup := [[10.0, 0.0, 0.0], [25.0, 2.0, 0.0], [25.0, -2.5, 2.5], [50.0, 0.0, 0.0],
		[50.0, 3.0, 4.0], [75.0, 0.5, 0.0]]
	for t in setup:
		var dummy := TargetDummy.new()
		dummy.position = SPAWN + Vector3(t[1], 0.0, -t[0])
		dummy.move_distance = t[2]
		add_child(dummy)


func _on_shot(result: Dictionary) -> void:
	_impact(result.position, result.zone != "")
	if result.damage > 0.0:
		_hit_marker.flash(result.zone, result.killed)
		_recent_damage.append([Time.get_ticks_msec() / 1000.0, result.damage])
		_hit_label.text = "%d dmg · %s · %.0f m%s" % [roundi(result.damage), result.zone.to_upper(),
			result.distance, " · DOWN" if result.killed else ""]


func _impact(pos: Vector3, on_target: bool) -> void:
	var spark := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.04
	sphere.height = 0.08
	spark.mesh = sphere
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ff3d7f") if on_target else Color("ffd27a")
	spark.material_override = m
	spark.position = pos
	add_child(spark)
	get_tree().create_timer(0.35).timeout.connect(spark.queue_free)


func _update_weapon_hud() -> void:
	if _weapon_label == null:
		return
	var w := player.current_weapon()
	if w == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	while not _recent_damage.is_empty() and now - _recent_damage[0][0] > DPS_WINDOW:
		_recent_damage.pop_front()
	var total := 0.0
	for e in _recent_damage:
		total += e[1]
	var status := "  RELOADING" if w.is_reloading() else ("  — tap RELOAD" if w.ammo == 0 else "")
	_weapon_label.text = "%s   %d / %d%s   ·   DPS %d" % [w.data.display_name, w.ammo, w.data.mag_size, status, roundi(total / DPS_WINDOW)]


func _hud_text(anchor: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.anchor_left = anchor.x
	l.anchor_right = anchor.x
	l.anchor_top = anchor.y
	l.anchor_bottom = anchor.y
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _open_settings() -> void:
	if _settings:
		return
	touch.enabled = false
	touch.release_all()
	_settings = SettingsPanel.new()
	_layer.add_child(_settings)
	_settings.closed.connect(func() -> void:
		_settings.queue_free()
		_settings = null
		touch.enabled = true)
