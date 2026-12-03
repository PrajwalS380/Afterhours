class_name ContractRun
extends Node3D
## One Solo Contract run (SP-004) on the Harbour map: just you, the goal, a timer and stars at the end.
## The lobby sets `ContractRun.next_kind` (and tests may set `next_week`) before opening this scene.
## Offline only: nothing is sent to the server and nothing is earned except the best stars on this phone.

const PlayerScene := preload("res://game/actors/player.tscn")
const RigScene := preload("res://game/camera/camera_rig.tscn")
const WEAPONS := ["res://game/data/weapons/longshot.tres", "res://game/data/weapons/vesper9.tres"]
const CHECKPOINT_R := 3.0
const TERMINAL_R := 2.5

static var next_kind := "time_trial"
static var next_week := -1           ## -1 = this week
static var save_path := SoloContracts.SAVE_PATH   ## tests use their own file

var contract := {}
var map: HarbourMap
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var elapsed := 0.0
var finished := false
var result := {}                     ## {done, time_s, seen, stars}
var reached := 0                     ## time trial: checkpoints passed
var downed_targets := 0              ## sharpshooter
var seen := 0                        ## stealth: times spotted
var hold := 0.0                      ## stealth: seconds INTERACT held at the terminal
var sentries: Array = []             ## [{node, pos, facing, sweep, cooldown}]
var with_ui := true                  ## tests: false (no touch/HUD)

var _markers: Array[Node3D] = []
var _layer: CanvasLayer
var _goal_label: Label
var _end_panel: Control


func _ready() -> void:
	map = HarbourMap.new()
	add_child(map)
	map.build(2026)
	map.palette.night_environment()
	if contract.is_empty():
		var week := next_week if next_week >= 0 else SoloContracts.current_week()
		var all := SoloContracts.weekly(week, SoloContracts.places_of(map))
		var i := maxi(0, SoloContracts.KINDS.find(next_kind))
		contract = all[i]
	_spawn_player()
	_build_goal()
	if with_ui:
		_build_ui()
		SceneFx.install(self, rig, player, [player])
	EventBus.back_requested.connect(_leave)


func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	player.display_name = "You"
	add_child(player)
	player.global_position = contract.start
	player.reset_physics_interpolation()
	player.inventory.infinite_ammo = true
	for path in WEAPONS:
		player.give_weapon(load(path))
	rig = RigScene.instantiate()
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	add_child(controller)
	controller.yaw = -float(contract.get("facing", 0.0))   # contract facing: 0 = -Z, clockwise; yaw = rotation.y


func _build_goal() -> void:
	match str(contract.kind):
		"time_trial":
			for i in (contract.checkpoints as Array).size():
				_markers.append(_ring(contract.checkpoints[i], Color("3de0ff") if i == 0 else Color(0.2, 0.5, 0.6, 0.5), str(i + 1)))
		"sharpshooter":
			for t in contract.targets:
				var dummy := TargetDummy.new()
				dummy.move_distance = float(t.move)
				dummy.position = t.pos
				add_child(dummy)
				dummy.hit_taken.connect(func(_d: float, _z: String, killed: bool) -> void:
					if killed and not finished:
						downed_targets += 1)
		"stealth_vault":
			_markers.append(_ring(contract.terminal, Color("ff3d7f"), "VAULT"))
			for s in contract.sentries:
				var h := StandInHuman.new()
				h.accent = Color("ff3d4f")
				h.position = s.pos
				h.rotation.y = -float(s.facing)
				add_child(h)
				sentries.append({"node": h, "pos": s.pos, "base": float(s.facing), "facing": float(s.facing),
					"sweep": float(s.sweep), "cooldown": 0.0})


func _ring(pos: Vector3, color: Color, text: String) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	var mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = CHECKPOINT_R - 0.3
	torus.outer_radius = CHECKPOINT_R
	mesh.mesh = torus
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	mesh.material_override = m
	mesh.position.y = 0.1
	root.add_child(mesh)
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = 0.02
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 3.0
	root.add_child(l)
	add_child(root)
	return root


func _physics_process(delta: float) -> void:
	if finished or player == null:
		return
	elapsed += delta
	var p := player.global_position
	match str(contract.kind):
		"time_trial":
			var cps: Array = contract.checkpoints
			if reached < cps.size() and Vector2(p.x - cps[reached].x, p.z - cps[reached].z).length() <= CHECKPOINT_R:
				_markers[reached].visible = false
				reached += 1
				if reached < cps.size():
					((_markers[reached].get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color("3de0ff")
			if reached >= cps.size():
				_finish(true)
			elif elapsed > float(contract.limit_s):
				_finish(false)
		"sharpshooter":
			if downed_targets >= (contract.targets as Array).size():
				_finish(true)
			elif elapsed > float(contract.limit_s):
				_finish(false)
		"stealth_vault":
			_watch(delta, p)
			var t: Vector3 = contract.terminal
			if Vector2(p.x - t.x, p.z - t.z).length() <= TERMINAL_R and player.interact_held:
				hold += delta
			else:
				hold = 0.0
			if hold >= SoloContracts.VAULT_HOLD_S:
				_finish(true)
			elif seen >= SoloContracts.SEEN_LIMIT or elapsed > float(contract.limit_s):
				_finish(false)
	if _goal_label:
		_goal_label.text = progress_text()


## Sentries sweep their gaze; each sighting counts once, then that sentry looks away for 3 s.
func _watch(delta: float, p: Vector3) -> void:
	for s in sentries:
		s.facing = float(s.base) + sin(elapsed * 0.6) * float(s.sweep)
		(s.node as Node3D).rotation.y = -float(s.facing)
		s.cooldown = maxf(0.0, float(s.cooldown) - delta)
		if s.cooldown <= 0.0 and SoloContracts.in_view(s.pos, s.facing, p) and _clear_line(s.pos, p):
			seen += 1
			s.cooldown = 3.0
			if hud:
				hud.center_message(UiKit.t("Spotted! (%d of %d)") % [seen, SoloContracts.SEEN_LIMIT])


func _clear_line(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3(0, 1.6, 0), to + Vector3(0, 1.2, 0), ShotResolver.WORLD_MASK)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func progress_text() -> String:
	var left := maxf(0.0, float(contract.limit_s) - elapsed)
	match str(contract.kind):
		"time_trial": return UiKit.t("Checkpoint %d of %d · %.1f s") % [mini(reached + 1, SoloContracts.CHECKPOINTS), SoloContracts.CHECKPOINTS, elapsed]
		"sharpshooter": return UiKit.t("Targets %d of %d · %d s left") % [downed_targets, SoloContracts.TARGETS, ceili(left)]
		"stealth_vault": return UiKit.t("Seen %d of %d · %d s left") % [seen, SoloContracts.SEEN_LIMIT, ceili(left)]
	return ""


func _finish(done: bool) -> void:
	finished = true
	result = {"done": done, "time_s": elapsed, "seen": seen}
	result.stars = SoloContracts.stars(contract, result)
	result.new_best = SoloContracts.record(str(contract.id), int(result.stars), save_path)
	if with_ui:
		_show_end()


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	hud = CombatHud.new()
	_layer.add_child(hud)
	hud.attach(player, rig)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.menu_pressed.connect(_leave)
	touch.view_pressed.connect(rig.toggle_view)
	_goal_label = UiKit.label("", 22, UiKit.TEXT)
	_goal_label.position = Vector2(220, 70)
	_layer.add_child(_goal_label)
	var goal := UiKit.label(str(contract.title) + " — " + str(contract.goal), 20, UiKit.CYAN)
	goal.position = Vector2(220, 104)
	_layer.add_child(goal)


func _show_end() -> void:
	touch.enabled = false
	touch.release_all()
	var page := UiKit.page(str(contract.title))
	_end_panel = page.root
	_layer.add_child(_end_panel)
	var body: VBoxContainer = page.body
	body.add_child(UiKit.label(end_text(result), 26, UiKit.NEON if result.done else UiKit.MUTED))
	if result.get("new_best", false):
		body.add_child(UiKit.label("New best on this phone!", 20, UiKit.OK))
	body.add_child(UiKit.label("Solo Contracts are just for fun: nothing is earned offline.", 17, UiKit.MUTED))
	body.add_child(UiKit.button("Try again", 22, func() -> void: get_tree().reload_current_scene.call_deferred()))
	body.add_child(UiKit.button("Back to the lobby", 22, _leave))
	(page.back as Button).pressed.connect(_leave)


static func end_text(r: Dictionary) -> String:
	if not r.get("done", false):
		return UiKit.t("Not this time. Try again!")
	var s := int(r.get("stars", 0))
	return UiKit.t("%s  ·  %.1f s") % [SoloContracts.stars_text(s), float(r.get("time_s", 0.0))]


func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
