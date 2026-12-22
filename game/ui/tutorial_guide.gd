class_name TutorialGuide
extends Control
## First-time tutorial (ACC-007) shown over the Training Range: one short step at a time, each ticked off when
## the player really does it (moving, looking, sprinting, crouching, prone, vaulting, shooting, reloading).
## Ends with "Play LAST CALL vs bots" (the first bot match). Skippable. Emits `finished(play_now)`.

signal finished(play_now: bool)
signal step_started(id: String)        ## the scene sets up heal / revive / extract steps

## [word, check id, icon, the touch button that does it ("" = shown another way)]. D-1616: no sentences. The button
## itself glows, a thumb shows the two drags, and arrows of light lead to the things you must walk to.
const STEPS := [
	["Move", "move", "go", ""],
	["Look", "look", "view", ""],
	["Sprint", "sprint", "run", "sprint"],
	["Crouch", "crouch", "crouch", "crouch"],
	["Lie down", "prone", "prone", "prone"],
	["Vault", "vault", "jump", "jump"],
	["Shoot", "hit", "fire", "fire"],
	["Reload", "reload", "reload", "reload"],
	# SP-001 AC3: the survival basics, set up by the Training Range when each step starts (step_started).
	["Heal", "heal", "bandage", "bandage"],
	["Revive", "revive", "help", "interact"],
	["Get out", "extract", "boat", ""],
]
const DISC := 92.0
const GOLD := Color(1.0, 0.82, 0.42)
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
var touch: TouchControls               ## to glow the real button (set by the scene)
var vault_point := Vector3.INF         ## the low wall (set by the scene)
var way: WayLight
var _word: Label
var _hint: HintOverlay                 ## knows where every button is, moved layouts included
var _done_row: HBoxContainer
var _t := 0.0
var _cheer := 0.0                      ## a tick for a moment when a step is done
var _still := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_still = Settings.reduced_motion()
	_hint = HintOverlay.new()
	_hint.touch = touch
	_hint.visible = false                    # only asked where things are; the ring is drawn here
	_hint.set_process(false)
	add_child(_hint)
	_word = UiKit.glow_label("", 30, GOLD)
	_word.name = "Word"
	_word.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_word.offset_left = -300
	_word.offset_right = 300
	_word.offset_top = 184
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_word)
	var skip := UiKit.button("Skip", 16, func() -> void: _finish(false))
	skip.name = "Skip"
	skip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	skip.offset_left = 190
	skip.offset_right = 290
	skip.offset_top = 110
	skip.offset_bottom = 160
	add_child(skip)
	_done_row = HBoxContainer.new()
	_done_row.add_theme_constant_override("separation", 14)
	_done_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_done_row.offset_left = -270
	_done_row.offset_right = 270
	_done_row.offset_top = -40
	_done_row.offset_bottom = 48
	_done_row.visible = false
	for b: Array in [["PLAY", true], ["Practise", false]]:
		var btn: Button = UiKit.primary_button(b[0], 28) if b[1] else UiKit.button(b[0], 24)
		btn.custom_minimum_size = Vector2(262, 84)
		btn.pressed.connect(func() -> void: _finish(b[1]))
		_done_row.add_child(btn)
	add_child(_done_row)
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
	if way == null and is_inside_tree():
		way = WayLight.new()
		way.walker = p
		add_child(way)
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
	_t += _dt
	_cheer = maxf(_cheer - _dt, 0.0)
	queue_redraw()
	if way:
		way.goal = way_goal()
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
		_cheer = 0.7
		Haptics.buzz(30, 0.3)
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


## Where this step happens, if you have to walk there.
func way_goal() -> Vector3:
	if step < STEPS.size():
		match str(STEPS[step][1]):
			"vault": return vault_point
			"revive": return partner.global_position if is_instance_valid(partner) else Vector3.INF
			"extract": return extract_point
	return Vector3.INF


func _show() -> void:
	if step >= STEPS.size():
		_word.text = UiKit.t("You're ready.")
		_done_row.visible = true
		return
	_word.text = UiKit.t(STEPS[step][0])
	step_started.emit(str(STEPS[step][1]))


func _draw() -> void:
	var c := Vector2(size.x * 0.5, 134.0)
	var done := step >= STEPS.size()
	var icon: String = "ok" if done or _cheer > 0.0 else STEPS[step][2]
	var tint := Color(0.5, 1.0, 0.6) if icon == "ok" else GOLD
	draw_circle(c, DISC * 0.5, Color(0.03, 0.03, 0.05, 0.75))
	draw_arc(c, DISC * 0.5, 0, TAU, 56, tint, 3.0, true)
	HudIcons.draw(self, icon, c, DISC * 0.3, Color(1, 0.97, 0.9), 3.8)
	for i in STEPS.size():                        # how far along: a row of dots
		var at := Vector2(size.x * 0.5 + (i - (STEPS.size() - 1) * 0.5) * 18.0, 74.0)
		draw_circle(at, 5.0 if i == step else 3.5, GOLD if i <= step else Color(1, 1, 1, 0.3))
	if done:
		return
	var id: String = STEPS[step][1]
	var beat := 0.5 if _still else 0.5 + 0.5 * sin(_t * 5.0)
	if id in ["move", "look"]:                     # a thumb sliding where yours should
		var from := Vector2(0.17, 0.7) * size if id == "move" else Vector2(0.62, 0.5) * size
		var way_to := Vector2(0, -90) if id == "move" else Vector2(170, 0)
		var u := 0.5 if _still else smoothstep(0.1, 0.8, fposmod(_t * 0.7, 1.0))
		draw_line(from, from + way_to, Color(GOLD, 0.35), 6.0, true)
		draw_circle(from + way_to * u, 27.0, Color(1, 1, 1, 0.3))
		draw_arc(from + way_to * u, 27.0, 0, TAU, 40, GOLD, 3.0, true)
	elif str(STEPS[step][3]) != "":
		var ring := _hint.ring_for(STEPS[step][3])
		draw_arc(ring[0], ring[1] + 8.0 * beat, 0, TAU, 56, Color(GOLD, 1.0 - 0.5 * beat), 5.0, true)
		draw_arc(ring[0], ring[1] + 16.0 * beat, 0, TAU, 56, Color(GOLD, 0.35 * (1.0 - beat)), 8.0, true)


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
