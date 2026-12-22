class_name LocalInput
extends Node
## Turns this phone's touches, gyroscope (or keyboard/mouse on desktop) into one InputCommand per
## physics tick and applies it to the local PlayerBody (T-19).
## Looking is applied every frame to the camera for smoothness; the body takes the latest aim each tick.

const DEG_PER_SCREEN := 180.0     ## look: dragging across the full screen height turns this many degrees
const MOUSE_DEG_PER_PIXEL := 0.15
const AIM_PROBE_RANGE := 600.0

var body: PlayerBody
## false = don't apply commands here (online: ClientMatch builds, predicts and sends them).
var drive := true
var rig: CameraRig
var touch: TouchControls
var yaw := 0.0
var pitch := 0.0
var tick := 0
var ads_toggled := false          ## ADS button is a toggle (tap to aim, tap again to stop)
var _pressed_once := 0            ## one-shot buttons (reload, swap) for the next tick
var _pending_action := 0          ## one-shot item action (InputCommand.Action) for the next tick
var aiming_throw := ""            ## holding FRAG / SMOKE: show the arc; releasing throws (CBT-009)
var _arc: MeshInstance3D
## Optional: returns a label ("VAULT KEY", "CALL") when the mode offers an Interact action here, else "".
var extra_interact: Callable


func _ready() -> void:
	_ensure_keyboard_actions()
	if touch:
		connect_touch(touch)


## A one-shot action for the next tick from a screen button (e.g. SIT on the date rooftop, DATE-002).
func queue_action(action: int) -> void:
	_pending_action = action


func connect_touch(t: TouchControls) -> void:
	touch = t
	if not touch.button_pressed.is_connected(_on_touch_button):
		touch.button_pressed.connect(_on_touch_button)


func _on_touch_button(id: String) -> void:
	match id:
		"ads": ads_toggled = not ads_toggled
		"reload": _pressed_once |= InputCommand.Flag.RELOAD
		"bandage": _pending_action = InputCommand.Action.USE_BANDAGE
		"medkit": _pending_action = InputCommand.Action.USE_MEDKIT
		"adrenaline": _pending_action = InputCommand.Action.USE_ADRENALINE
		"frag", "smoke", "flash": aiming_throw = id   # hold to aim (arc shown), release to throw
		"prone": _pending_action = InputCommand.Action.PRONE
		"interact":
			if vehicle_context() != "":
				_pending_action = InputCommand.Action.VEHICLE
		"swap":
			_pressed_once |= InputCommand.Flag.SWITCH
			ads_toggled = false


## CBT-014: the inventory screen asks to drop an item; it goes out with the next command.
func request_drop(item_id: String) -> void:
	var a := InputCommand.drop_action(item_id)
	if a != InputCommand.Action.NONE:
		_pending_action = a


func _process(delta: float) -> void:
	var aiming := body != null and body.is_ads
	var sens := float(Settings.get_value("controls", look_key(aiming, scope_of(body))))
	if touch:
		var d := touch.consume_look()
		var rad_per_px := deg_to_rad(DEG_PER_SCREEN) / maxf(get_viewport().get_visible_rect().size.y, 1.0)
		yaw -= d.x * rad_per_px * sens
		pitch -= d.y * rad_per_px * sens
	_apply_gyro(delta, aiming)
	pitch = clampf(pitch, -PlayerBody.Tuning.MAX_PITCH, PlayerBody.Tuning.MAX_PITCH)
	if rig:
		var kick := Vector2.ZERO
		if body and body.current_weapon():
			kick = body.current_weapon().recoil
		rig.yaw = yaw - deg_to_rad(kick.y)
		rig.pitch = pitch + deg_to_rad(kick.x)


## The sight in use while aiming (CBT-011 AC2): "reddot", "2x", "4x", or "" for iron sights. A weapon with a
## built-in scope (narrow ADS view, like the Longshot) counts as 2×.
static func scope_of(b: Node) -> String:
	if b == null or not b.has_method("current_weapon") or b.current_weapon() == null:
		return ""
	var w = b.current_weapon()
	match str(w.attachments.get("optic", "")):
		"optic_reddot":
			return "reddot"
		"optic_2x":
			return "2x"
		"optic_4x":
			return "4x"
	if w.data != null and float(w.data.ads_fov) <= 32.0:
		return "2x"
	return ""


## Settings keys for touch look and gyro: hip, iron-sight ADS, or the scope's own value.
static func look_key(aiming: bool, scope: String) -> String:
	if not aiming:
		return "look_sensitivity"
	return "ads_look_" + scope if scope != "" else "ads_look_sensitivity"


static func gyro_key(aiming: bool, scope: String) -> String:
	if not aiming:
		return "gyro_sensitivity"
	return "gyro_" + scope if scope != "" else "gyro_ads_sensitivity"


## Gyroscope aiming (CBT-011). Mode: "off", "always" or "ads" (only while aiming).
func _apply_gyro(delta: float, aiming: bool) -> void:
	var mode := str(Settings.get_value("controls", "gyro_mode"))
	if mode == "off" or (mode == "ads" and not aiming):
		return
	var sens := float(Settings.get_value("controls", gyro_key(aiming, scope_of(body))))
	var look := gyro_to_look(Input.get_gyroscope(), delta, sens, bool(Settings.get_value("controls", "gyro_invert_y")),
		Settings.get_value("controls", "gyro_invert_x") == true)
	yaw += look.x
	pitch += look.y


## Phone rotation (rad/s, screen axes: x right, y up, z towards you) → (yaw change, pitch change).
## Turning the phone left turns the view left; tilting its top towards you looks up.
static func gyro_to_look(gyro: Vector3, delta: float, sensitivity: float, invert_y: bool, invert_x := false) -> Vector2:
	var dyaw := gyro.y * delta * sensitivity * (-1.0 if invert_x else 1.0)
	var dpitch := gyro.x * delta * sensitivity * (-1.0 if invert_y else 1.0)
	return Vector2(dyaw, dpitch)


func _unhandled_input(event: InputEvent) -> void:
	# Desktop helper: hold the right mouse button to look around.
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var sens := float(Settings.get_value("controls", "look_sensitivity"))
		yaw -= deg_to_rad(event.relative.x * MOUSE_DEG_PER_PIXEL) * sens
		pitch -= deg_to_rad(event.relative.y * MOUSE_DEG_PER_PIXEL) * sens
	elif event.is_action_pressed("ah_view") and rig:
		rig.toggle_view()
	elif event.is_action_pressed("ah_ads"):
		ads_toggled = not ads_toggled
	elif event.is_action_pressed("ah_reload"):
		_pressed_once |= InputCommand.Flag.RELOAD
	elif event.is_action_pressed("ah_bandage"):
		_pending_action = InputCommand.Action.USE_BANDAGE
	elif event.is_action_pressed("ah_medkit"):
		_pending_action = InputCommand.Action.USE_MEDKIT
	elif event.is_action_pressed("ah_adrenaline"):
		_pending_action = InputCommand.Action.USE_ADRENALINE
	elif event.is_action_pressed("ah_prone"):
		_pending_action = InputCommand.Action.PRONE
	elif event.is_action_pressed("ah_interact") and vehicle_context() != "":
		_pending_action = InputCommand.Action.VEHICLE
	elif event.is_action_pressed("ah_swap"):
		_pressed_once |= InputCommand.Flag.SWITCH
		ads_toggled = false


func _physics_process(delta: float) -> void:
	if body == null:
		return
	if touch:
		_update_contextual_buttons()
	_update_throw_aim()
	if not body.is_alive():
		ads_toggled = false
	if drive:
		body.apply_command(build_command(), delta)


func build_command() -> InputCommand:
	var cmd := InputCommand.new()
	tick += 1
	cmd.tick = tick
	var keys := Input.get_vector("ah_left", "ah_right", "ah_back", "ah_forward")
	cmd.move = keys if keys != Vector2.ZERO else (touch.move if touch else Vector2.ZERO)
	var aim := aim_angles()
	cmd.yaw = aim.x
	cmd.pitch = aim.y
	if Input.is_action_pressed("ah_jump") or (touch and touch.is_held("jump")):
		cmd.buttons |= InputCommand.Flag.JUMP
	if Input.is_action_pressed("ah_crouch") or (touch and touch.is_held("crouch")):
		cmd.buttons |= InputCommand.Flag.CROUCH
	if Input.is_action_pressed("ah_sprint") or (touch and touch.sprint_locked):
		cmd.buttons |= InputCommand.Flag.SPRINT
	if Input.is_action_pressed("ah_fire") or (touch and (touch.is_held("fire") or touch.is_held("fire_left"))):
		cmd.buttons |= InputCommand.Flag.FIRE
	if ads_toggled:
		cmd.buttons |= InputCommand.Flag.ADS
	if Input.is_action_pressed("ah_interact") or (touch and touch.is_held("interact")):
		cmd.buttons |= InputCommand.Flag.INTERACT
	cmd.action = _pending_action
	_pending_action = 0
	cmd.buttons |= _pressed_once
	_pressed_once = 0
	cmd.quantize()
	return cmd


## Hold FRAG/SMOKE: draw where it will go. Let go: throw it. Dying or running out cancels.
func _update_throw_aim() -> void:
	if aiming_throw == "":
		return
	var still_held := touch != null and touch.is_held(aiming_throw)
	if not body.is_alive() or body.inventory.throwable_count(aiming_throw) <= 0:
		aiming_throw = ""
		_show_arc(PackedVector3Array())
		return
	if still_held:
		var aim := aim_angles()
		var l := Throwables.launch(body.eye_position(), aim.x, aim.y)
		var space := body.get_world_3d().direct_space_state
		_show_arc(Throwables.predict(space, l.pos, l.vel, float(ItemTable.THROWABLES[aiming_throw].fuse)))
		return
	_pending_action = {"frag": InputCommand.Action.THROW_FRAG, "smoke": InputCommand.Action.THROW_SMOKE,
		"flash": InputCommand.Action.THROW_FLASH}[aiming_throw]
	aiming_throw = ""
	_show_arc(PackedVector3Array())


func _show_arc(points: PackedVector3Array) -> void:
	if _arc == null:
		if points.is_empty() or body.get_parent() == null:
			return
		_arc = MeshInstance3D.new()
		_arc.mesh = ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("ffb35c")
		mat.no_depth_test = true   # visible through the wall it will bounce off
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED   # the ribbon and ring show from above and below
		_arc.material_override = mat
		_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.get_parent().add_child(_arc)
	var m := _arc.mesh as ImmediateMesh
	m.clear_surfaces()
	_arc.visible = points.size() >= 2
	if points.size() < 2:
		return
	# D-1330: a dashed ribbon (a 1-pixel line is lost on a phone) in the grenade's colour, and a ring on the ground
	# as wide as what it does there (the frag's blast, the smoke cloud, the flash's reach).
	var col: Color = {"frag": Color("ffb35c"), "smoke": Color("dfe6ee"), "flash": Color("fff3a0")}.get(aiming_throw, Color("ffb35c"))
	(_arc.material_override as StandardMaterial3D).albedo_color = col
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		if i % 3 == 2:   # every third piece left out: dashes
			continue
		var a := points[i]
		var b := points[i + 1]
		var seg := b - a
		if seg.length() < 0.001:
			continue
		var side := seg.cross(Vector3.UP).normalized() * 0.045
		if side.length() < 0.001:
			side = Vector3(0.045, 0, 0)
		for v: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
			m.surface_add_vertex(v)
	var end := points[points.size() - 1] + Vector3(0, 0.04, 0)
	var radius := float(ItemTable.THROWABLES.get(aiming_throw, {}).get("radius", 1.0))
	var n := 40
	for i in n:   # the ring: a thin band
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		var o0 := Vector3(cos(t0), 0, sin(t0))
		var o1 := Vector3(cos(t1), 0, sin(t1))
		for v: Vector3 in [end + o0 * radius, end + o1 * radius, end + o1 * (radius - 0.12),
				end + o0 * radius, end + o1 * (radius - 0.12), end + o0 * (radius - 0.12)]:
			m.surface_add_vertex(v)
	for d: Vector3 in [Vector3(0.35, 0, 0), Vector3(0, 0, 0.35)]:   # and a cross at the exact spot
		var w := Vector3(-d.z, 0, d.x) * 0.15
		for v: Vector3 in [end - d - w, end - d + w, end + d + w, end - d - w, end + d + w, end + d - w]:
			m.surface_add_vertex(v)
	m.surface_end()


## SYS-W12: "out" in a vehicle, "drive" / "ride" next to one with a free seat, "" otherwise. Reviving a teammate and
## picking up a weapon come first: Interact does those when they're possible.
func vehicle_context() -> String:
	if body == null or not body.is_alive():
		return ""
	if body.vehicle:
		return "out"
	if body.downed_teammate_in_reach() or body.weapon_loot_in_reach():
		return ""
	var v := body.vehicle_in_reach()
	if v == null:
		return ""
	return "drive" if v.free_seat() == 0 else "ride"


## SYS-W12 part 3 (AC3): in a vehicle the same buttons drive. The stick steers and sets the speed (down = brake,
## then reverse) and JUMP becomes HANDBRAKE; the driver's weapon buttons go away, a passenger keeps theirs (they
## can shoot out of the window); nobody inside crouches or lies down. The HUD editor moves and sizes these buttons
## like any others, since they are the same buttons. Changed only when getting in or out, so scenes that hide
## buttons for their own reasons keep them hidden.
var _ui_seat := -1


func _vehicle_buttons() -> void:
	var now := body.vehicle_seat if body.vehicle else -1
	if now == _ui_seat:
		return
	var was := _ui_seat
	_ui_seat = now
	var driving := now == 0
	var riding := now >= 0
	if was == -1 or now == -1 or (was == 0) != driving:
		for id in ["fire", "fire_left", "ads", "reload", "swap"]:
			touch.set_button_visible(id, not driving)
		for id in ["crouch", "prone"]:
			touch.set_button_visible(id, not riding)
		touch.set_button_visible("jump", driving or not riding)
		touch.set_button_label("jump", UiKit.t("HANDBRAKE") if driving else "JUMP")
		if driving:
			ads_toggled = false


## REVIVE / PICK UP and med buttons only show when they would do something.
func _update_contextual_buttons() -> void:
	var mate := body.downed_teammate_in_reach() if body.is_alive() else null
	var weapon_loot := body.weapon_loot_in_reach() if body.is_alive() else null
	var extra := str(extra_interact.call()) if extra_interact.is_valid() and body.is_alive() else ""
	_vehicle_buttons()
	var ride := vehicle_context()
	if ride != "":
		touch.set_button_label("interact", {"out": UiKit.t("GET OUT"), "drive": UiKit.t("DRIVE"),
				"ride": UiKit.t("GET IN")}[ride])
		touch.set_button_visible("interact", true)
		return
	if mate:
		touch.set_button_label("interact", "REVIVE")
	elif weapon_loot:
		touch.set_button_label("interact", "PICK UP\n" + str(weapon_loot.info().get("name", "")))
	elif extra != "":
		touch.set_button_label("interact", extra)
	touch.set_button_visible("interact", mate != null or weapon_loot != null or extra != "")
	for kind in ["bandage", "medkit", "adrenaline"]:
		var n := body.inventory.med_count(kind)
		touch.set_button_visible(kind, n > 0 and body.is_alive())
		touch.set_button_label(kind, "%s\n%d" % [{"bandage": "BANDAGE", "medkit": "MEDKIT", "adrenaline": "ADREN"}[kind], n])
	for kind in ["frag", "smoke", "flash"]:
		var n := body.inventory.throwable_count(kind)
		touch.set_button_visible(kind, n > 0 and body.is_alive())
		touch.set_button_label(kind, "%s\n%d" % [kind.to_upper(), n])


## The body aims from its eyes. In third person the camera sits beside the head, so we find what the
## crosshair is pointing at and aim from the eyes at that same point — bullets land on the crosshair.
func aim_angles() -> Vector2:
	if rig == null or body == null or rig.view == CameraRig.View.FPP or not body.is_inside_tree():
		return Vector2(yaw, pitch)
	var cam := rig.camera
	var from := cam.global_position
	var forward := -(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).z
	var to := from + forward * AIM_PROBE_RANGE
	var query := PhysicsRayQueryParameters3D.create(from, to, ShotResolver.WORLD_MASK | ShotResolver.HITBOX_MASK, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	var point: Vector3 = hit.position if not hit.is_empty() else to
	var dir := (point - body.eye_position())
	if dir.length() < 1.0:   # target right next to us: trust the camera direction
		return Vector2(yaw, pitch)
	dir = dir.normalized()
	return Vector2(atan2(-dir.x, -dir.z), asin(clampf(dir.y, -1.0, 1.0)))


## Keyboard actions are created in code (easier to read and edit on a phone than project.godot).
static func _ensure_keyboard_actions() -> void:
	var keys := {
		"ah_forward": [KEY_W, KEY_UP], "ah_back": [KEY_S, KEY_DOWN],
		"ah_left": [KEY_A, KEY_LEFT], "ah_right": [KEY_D, KEY_RIGHT],
		"ah_jump": [KEY_SPACE], "ah_crouch": [KEY_C], "ah_prone": [KEY_Z], "ah_sprint": [KEY_SHIFT], "ah_view": [KEY_V],
		"ah_fire": [KEY_F], "ah_ads": [KEY_E], "ah_reload": [KEY_R], "ah_swap": [KEY_X], "ah_interact": [KEY_G],
		"ah_bandage": [KEY_1], "ah_medkit": [KEY_2], "ah_adrenaline": [KEY_3],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
