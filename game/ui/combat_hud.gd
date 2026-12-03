class_name CombatHud
extends Control
## The in-match HUD shared by Training Range, Bot Practice and (later) LAST CALL (CBT-015).
## Health bar, weapon + ammo, hit info, hit marker, damage-direction arcs, kill feed,
## downed/revive banner and a centre message. Reads the local PlayerBody every frame.

const FEED_LINES := 4
const FEED_TIME := 6.0
const DAMAGE_ARC_TIME := 1.2

var body: PlayerBody
var camera_rig: CameraRig
var show_dps := false

var hit_marker: HitMarker
var _weapon_label: Label
var _hit_label: Label
var _status_label: Label
var _center_label: Label
var _feed_label: Label
var _gear_label: Label
var _toast_label: Label
var _toasts: Array = []          ## [time, text]
var _feed: Array = []            ## [time, text]
var _arcs: Array = []            ## [time, world position of attacker]
var _recent_damage: Array = []   ## [time, damage] for DPS
var _whiteout: ColorRect            ## flashbang (CBT-009)
var _recap_label: Label             ## CBT-015 death recap
var _recap_until := 0.0
const RECAP_TIME := 8.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit_marker = HitMarker.new()
	add_child(hit_marker)
	add_child(PerfOverlay.new())
	_weapon_label = _text(Vector2(0.17, 0.86), 26)
	# Vertical lanes (top → centre): clock 0.06 · events 0.17 · hit info 0.23 · banner 0.29 · status 0.36 · message 0.42
	_hit_label = _text(Vector2(0.5, 0.23), 24)
	_status_label = _text(Vector2(0.5, 0.36), 30)
	_center_label = _text(Vector2(0.5, 0.42), 44)
	_feed_label = _text(Vector2(0.80, 0.20), 20)
	_feed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gear_label = _text(Vector2(0.17, 0.80), 20)
	_toast_label = _text(Vector2(0.5, 0.62), 22)
	_recap_label = _text(Vector2(0.5, 0.52), 28)
	_recap_label.add_theme_color_override("font_color", Color(1, 0.55, 0.6, 0.95))
	# GFX-001 edge case: when the automatic fallback lowers what the player picked by hand, say so once.
	Graphics.auto_lowered.connect(func(text: String) -> void: toast(text, 5.0))


func attach(new_body: PlayerBody, rig: CameraRig) -> void:
	body = new_body
	camera_rig = rig
	var ind := SoundIndicators.new()
	ind.camera_rig = rig
	ind.listener = new_body
	add_child(ind)
	body.shot_fired.connect(_on_shot)
	body.picked_up.connect(func(item_id: String, amount: int) -> void:
		var info := ItemTable.item(item_id)
		var kind := str(info.get("kind", ""))
		var text := "+%d %s" % [amount, info.get("name", item_id)] if kind in ["ammo", "med", "cash"] else "Picked up %s" % info.get("name", item_id)
		_toasts.append([_now(), text]))
	body.pickup_full.connect(func(item_id: String) -> void:
		_toasts.append([_now(), full_text(item_id)]))
	body.healed.connect(func(kind: String) -> void: _toasts.append([_now(), "%s used" % kind.capitalize()]))
	body.damaged.connect(func(amount: float, from: Node) -> void:
		Haptics.buzz(60 if amount < 30.0 else 110, 0.7)   # UX-006: a harder hit, a longer buzz
		if from is Node3D:
			_arcs.append([_now(), (from as Node3D).global_position]))


func _update_toasts() -> void:
	var now := _now()
	_toasts = _toasts.filter(func(e: Array) -> bool: return now - e[0] < (float(e[2]) if e.size() > 2 else 2.0))
	_toast_label.text = "\n".join(_toasts.map(func(e: Array) -> String: return e[1]))


## A short line under the crosshair for `seconds` (pickups, heals, notes).
func toast(text: String, seconds := 2.0) -> void:
	_toasts.append([_now(), text, seconds])


## Adds a line to the kill feed, e.g. "Raven ▸ You (Kestrel AR)".
func feed(text: String) -> void:
	_feed.append([_now(), text])
	while _feed.size() > FEED_LINES:
		_feed.pop_front()


## CBT-015 AC3: who, weapon, distance, for a few seconds after you're out.
func show_recap(recap: Dictionary) -> void:
	if recap.is_empty():
		return
	_recap_label.text = DeathRecap.text(recap)
	_recap_until = _now() + RECAP_TIME


func recap_text() -> String:
	return _recap_label.text if _now() < _recap_until else ""


func center_message(text: String) -> void:
	_center_label.text = UiKit.t(text)


func _on_shot(result: Dictionary) -> void:
	if result.damage > 0.0:
		Haptics.buzz(40 if result.killed else 15, 0.35)
		hit_marker.flash(result.zone, result.killed)
		_recent_damage.append([_now(), result.damage])
		_hit_label.text = UiKit.t("%d dmg · %s · %.0f m%s") % [roundi(result.damage), str(result.zone).to_upper(),
			result.distance, " · DOWN" if result.killed else ""]


func _process(_delta: float) -> void:
	if _recap_label.text != "" and _now() >= _recap_until:
		_recap_label.text = ""
	_update_toasts()
	if body == null:
		return
	if _whiteout == null:
		_whiteout = ColorRect.new()
		_whiteout.color = Color(1, 1, 1, 0)
		_whiteout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_whiteout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_whiteout)
	_whiteout.color.a = clampf(body.blind_left / 1.2, 0.0, 0.97)
	var now := _now()
	_feed = _feed.filter(func(e: Array) -> bool: return now - e[0] < FEED_TIME)
	_feed_label.text = "\n".join(_feed.map(func(e: Array) -> String: return e[1]))
	_arcs = _arcs.filter(func(e: Array) -> bool: return now - e[0] < DAMAGE_ARC_TIME)
	_recent_damage = _recent_damage.filter(func(e: Array) -> bool: return now - e[0] < 3.0)

	var w := body.current_weapon()
	if w:
		var status := "  RELOADING" if w.is_reloading() else ("  — tap RELOAD" if w.ammo == 0 else "")
		var dps := ""
		if show_dps:
			var total := 0.0
			for e in _recent_damage:
				total += e[1]
			dps = "   ·   DPS %d" % roundi(total / 3.0)
		var reserve := "∞" if body.inventory.infinite_ammo else str(body.inventory.ammo_count(w.data.ammo_type))
		var extras := w.attachments.values().map(func(a: String) -> String: return str(ItemTable.item(a).get("name", a)))
		var name := w.data.display_name + (" [%s]" % ", ".join(extras) if not extras.is_empty() else "")
		_weapon_label.text = "%s   %d / %d  ·  %s%s%s" % [name, w.ammo, w.data.mag_size, reserve, status, dps]
	var inv := body.inventory
	_gear_label.text = UiKit.t("Vest %s · Helmet %s · Cash %d") % [
		("L%d" % inv.vest_level) if inv.vest_level > 0 else "—", ("L%d" % inv.helmet_level) if inv.helmet_level > 0 else "—", inv.cash]

	if body.is_downed():
		_status_label.text = UiKit.t("DOWNED — bleeding out in %d s%s") % [ceili(body.vitals.bleed_left),
			"\nReviving… %d%%" % roundi(100.0 * body.vitals.revive_progress / Vitals.REVIVE_TIME) if body.vitals.revive_progress > 0.0 else "\nCrawl to your partner"]
		_status_label.add_theme_color_override("font_color", Color("ff3d7f"))
	elif body.using_med != "":
		_status_label.text = UiKit.t("Using %s… %.1f s") % [body.using_med.capitalize(), body.use_left]
		_status_label.add_theme_color_override("font_color", Color("7dff9a"))
	elif body.reviving:
		_status_label.text = UiKit.t("Reviving %s… %d%%") % [body.reviving.display_name,
			roundi(100.0 * body.reviving.vitals.revive_progress / Vitals.REVIVE_TIME)]
		_status_label.add_theme_color_override("font_color", Color("3de0ff"))
	elif body.downed_teammate_in_reach():
		_status_label.text = UiKit.t("Hold REVIVE to help %s") % body.downed_teammate_in_reach().display_name
		_status_label.add_theme_color_override("font_color", Color("3de0ff"))
	else:
		_status_label.text = ""
	queue_redraw()


func _draw() -> void:
	if body == null:
		return
	var screen := size
	# Health bar, bottom-left above the joystick area.
	var bar := Rect2(screen.x * 0.03, screen.y * 0.93, screen.x * 0.22, 14)
	draw_rect(bar, Color(0, 0, 0, 0.5))
	var frac := clampf(body.vitals.health / Vitals.MAX_HEALTH, 0.0, 1.0)
	var col := Color("e8eef7") if frac > 0.35 else ColourMode.get_color("danger")
	if body.is_downed():
		frac = clampf(body.vitals.down_health / Vitals.DOWN_HEALTH, 0.0, 1.0)
		col = ColourMode.get_color("danger")
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col)
	draw_string(ThemeDB.fallback_font, bar.position + Vector2(0, -6), "%d" % ceili(body.vitals.health),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.8))

	# Damage-direction arcs around the crosshair, pointing at whoever hit us.
	if camera_rig:
		var centre := screen * 0.5
		var cam_yaw := camera_rig.yaw
		for e in _arcs:
			var to: Vector3 = e[1] - body.global_position
			var world_angle := atan2(-to.x, -to.z)
			var rel := angle_difference(cam_yaw, world_angle)   # 0 = in front, + = to the left
			var screen_angle := -PI * 0.5 - rel
			var alpha: float = 1.0 - (_now() - float(e[0])) / DAMAGE_ARC_TIME
			draw_arc(centre, 90.0, screen_angle - 0.35, screen_angle + 0.35, 16, Color(ColourMode.get_color("danger"), 0.8 * alpha), 8.0)


## CBT-014: "No room for Bandage · open the bag to drop something"
static func full_text(item_id: String) -> String:
	return UiKit.t("No room for %s · open the bag to drop something") % str(ItemTable.item(item_id).get("name", item_id))


func _text(anchor: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.anchor_left = anchor.x
	l.anchor_right = anchor.x
	l.anchor_top = anchor.y
	l.anchor_bottom = anchor.y
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
