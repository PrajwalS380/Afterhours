class_name TutorialGuide
extends Control
## First-time tutorial (ACC-007) shown over the Training Range: one short step at a time, each ticked off when
## the player really does it (moving, looking, sprinting, crouching, prone, vaulting, shooting, reloading).
## Ends with "Play LAST CALL vs bots" (the first bot match). Skippable. Emits `finished(play_now)`.

signal finished(play_now: bool)
signal step_started(id: String)        ## the scene sets up heal / revive / extract steps

## [instruction, check id]
const STEPS := [
	["Move: drag on the left side of the screen (keys: WASD)", "move"],
	["Look around: drag on the right side", "look"],
	["Sprint: push the stick far up — it locks", "sprint"],
	["Crouch: tap CROUCH (key C)", "crouch"],
	["Go prone: tap PRONE (key Z). Tap it again to stand", "prone"],
	["Vault: run at the low wall on your left and tap JUMP", "vault"],
	["Shoot a target down the lane: hold FIRE", "hit"],
	["Reload: tap RELOAD (key R)", "reload"],
	# SP-001 AC3: the survival basics, set up by the Training Range when each step starts (step_started).
	["Heal: you took a hit. Tap BANDAGE (key 1) and keep still until it's done", "heal"],
	["Your partner is down! Walk to them and hold REVIVE (key E)", "revive"],
	["Extract: stand in the green ring for 3 seconds", "extract"],
]
const EXTRACT_RADIUS := 2.5
const EXTRACT_HOLD := 3.0

var player: PlayerBody
var step := 0
var _start_pos := Vector3.ZERO
var _start_yaw := 0.0
var _hit := false
var _healed := false
var _revived := false
var _extract_time := 0.0
var partner: PlayerBody                ## the downed AI partner of the revive step (set by the scene)
var extract_point := Vector3.INF       ## the ring of the extract step (set by the scene)
var _vaulted := false
var _card: PanelContainer
var _title: Label
var _text: Label
var _progress: Label
var _done_row: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = UiKit.card()
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_card.offset_left = -360
	_card.offset_right = 360
	_card.offset_top = 90
	add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_card.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	_progress = UiKit.label("", 16, UiKit.MUTED)
	top.add_child(_progress)
	var skip := UiKit.button("Skip", 16, func() -> void: _finish(false))
	skip.custom_minimum_size = Vector2(90, 44)
	top.add_child(skip)
	_title = UiKit.label("", 24, UiKit.NEON)
	col.add_child(_title)
	_text = UiKit.label("", 20, UiKit.TEXT)
	col.add_child(_text)
	_done_row = HBoxContainer.new()
	_done_row.add_theme_constant_override("separation", 8)
	_done_row.visible = false
	_done_row.add_child(UiKit.button("Play LAST CALL vs bots", 20, func() -> void: _finish(true)))
	_done_row.add_child(UiKit.button("Stay here", 20, func() -> void: _finish(false)))
	col.add_child(_done_row)
	if player:
		attach(player)
	# Edge case: quit mid-tutorial → carry on from the last ticked step.
	var saved: Variant = Settings.get_value("profile", "tutorial_step")
	step = clampi(int(saved) if typeof(saved) in [TYPE_INT, TYPE_FLOAT] else 0, 0, STEPS.size())
	_show()


func attach(p: PlayerBody) -> void:
	player = p
	_start_pos = p.global_position
	_start_yaw = p.rotation.y
	if not p.shot_fired.is_connected(_on_shot):
		p.shot_fired.connect(_on_shot)
	if not p.healed.is_connected(_on_healed):
		p.healed.connect(_on_healed)


func _on_healed(_kind: String) -> void:
	_healed = true


## The scene hands over the downed partner; reviving them ticks the step.
func set_partner(p: PlayerBody) -> void:
	partner = p
	p.revived.connect(func(_by: Node) -> void: _revived = true)


func _on_shot(result: Dictionary) -> void:
	if str(result.get("zone", "")) != "" or float(result.get("damage", 0.0)) > 0.0:
		_hit = true


func _process(_dt: float) -> void:
	if player == null or step >= STEPS.size():
		return
	if player.is_mantling():
		_vaulted = true
	if extract_point != Vector3.INF and player.global_position.distance_to(extract_point) <= EXTRACT_RADIUS:
		_extract_time += _dt
	else:
		_extract_time = 0.0
	if is_done(STEPS[step][1]):
		step += 1
		Settings.set_value("profile", "tutorial_step", step)
		_show()


## True once the player has done what step `id` asks (also used by tests).
func is_done(id: String) -> bool:
	match id:
		"move": return Vector2(player.global_position.x - _start_pos.x, player.global_position.z - _start_pos.z).length() > 3.0
		"look": return absf(angle_difference(_start_yaw, player.rotation.y)) > deg_to_rad(60.0)
		"sprint": return player.is_sprinting
		"crouch": return player.stance == PlayerBody.Stance.CROUCH
		"prone": return player.stance == PlayerBody.Stance.PRONE
		"vault": return _vaulted
		"hit": return _hit
		"reload":
			var w := player.current_weapon()
			return w != null and w.is_reloading()
		"heal": return _healed
		"revive": return _revived
		"extract": return _extract_time >= EXTRACT_HOLD
	return false


func _show() -> void:
	if step >= STEPS.size():
		_progress.text = UiKit.t("Tutorial done")
		_title.text = UiKit.t("You're ready.")
		_text.text = UiKit.t("Next: a full LAST CALL match against bots. Grab Cash, survive the blackouts, extract before 4:00 AM.")
		_done_row.visible = true
		return
	_progress.text = UiKit.t("Step %d of %d") % [step + 1, STEPS.size()]
	_title.text = UiKit.t("Tutorial")
	_text.text = STEPS[step][0]
	step_started.emit(str(STEPS[step][1]))


## ACC-007 AC4: from Settings: start again from step 1 in the Training Range.
static func replay(tree: SceneTree) -> void:
	prepare_replay()
	tree.change_scene_to_file.call_deferred("res://game/scenes/training/training_range.tscn")


static func prepare_replay() -> void:
	Settings.set_value("profile", "tutorial_step", 0)
	load("res://game/scenes/training/training_range.gd").tutorial_next = true


func _finish(play_now: bool) -> void:
	Settings.set_value("profile", "tutorial_done", true)
	Settings.set_value("profile", "tutorial_step", 0)
	finished.emit(play_now)
