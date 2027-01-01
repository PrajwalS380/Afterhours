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
## D-1316: places to mark on the compass, each [world position, colour] (a mode fills this: partner, pings).
var compass_marks: Array = []
var team: Array = []               ## D-1329: your teammates (PlayerBody), shown under the minimap
var team_at := Vector2(20, 290)    ## where their rows start (pixels)
var _banner: Array = []            ## D-1323: [time, text, knocked] for your latest knock or elimination
var _my_kills := 0
const BANNER_TIME := 2.4
var _trail := 1.0                  ## D-1314: the pale strip behind the health bar
const RECAP_TIME := 8.0
## D-1314: weapon slots and health bar at the bottom centre, like big shooters: where the row is centred
## (fraction of the screen width), each tile's size, and how far up the tiles sit.
const SLOTS_X := 0.42
const SLOT_W := 0.092
const SLOT_H := 0.075
const SLOTS_Y := 0.865


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit_marker = HitMarker.new()
	add_child(hit_marker)
	add_child(PerfOverlay.new())
	_weapon_label = _text(Vector2(SLOTS_X, 0.83), 18)
	# Vertical lanes (top → centre): clock 0.06 · events 0.17 · hit info 0.23 · banner 0.29 · status 0.36 · message 0.42
	_hit_label = _text(Vector2(0.5, 0.23), 24)
	_status_label = _text(Vector2(0.5, 0.36), 30)
	_center_label = _text(Vector2(0.5, 0.42), 44)
	_feed_label = _text(Vector2(0.80, 0.20), 20)
	_feed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gear_label = _text(Vector2(0.11, 0.955), 16)
	_toast_label = _text(Vector2(0.5, 0.62), 22)
	_recap_label = _text(Vector2(0.5, 0.52), 28)
	_recap_label.add_theme_color_override("font_color", Color(1, 0.55, 0.6, 0.95))
	# GFX-001 edge case: when the automatic fallback lowers what the player picked by hand, say so once.
	Graphics.auto_lowered.connect(_on_lowered)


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


## D-1617: the mode in three pictures as the match opens, the first few times you play it.
func story(id: String) -> void:
	if Cue.story_due(id):
		var c := Cue.on(self)
		c.top = 0.24
		c.show_icons(Cue.STORIES[id], 6.0)
		get_tree().create_timer(7.0).timeout.connect(c.queue_free)


## A short line under the crosshair for `seconds` (pickups, heals, notes).
func toast(text: String, seconds := 2.0) -> void:
	_toasts.append([_now(), text, seconds])


## Adds a line to the kill feed (chat, pings, notes).
## `icon` (HudIcons): a small picture before the words (D-1616).
func feed(text: String, icon := "") -> void:
	_feed.append([_now(), text, {}, icon])
	while _feed.size() > FEED_LINES:
		_feed.pop_front()


## D-1315: a knock or an elimination for the kill feed, drawn as "killer [gun] victim". `by` may be null (bled out).
## The gun is whatever `by` holds now; the text form ("Raven ▸ You  (Kestrel AR)") is kept for the tests and logs.
func kill(by: Node, by_name: String, victim_name: String, knocked: bool) -> void:
	var gun: WeaponData = null
	if by is PlayerBody and (by as PlayerBody).current_weapon():
		gun = (by as PlayerBody).current_weapon().data
	var text := "%s ▸ %s%s" % [by_name, victim_name, "  (knocked)" if knocked else ("  (%s)" % gun.display_name if gun else "")]
	feed(text)
	if by == body and body != null:   # D-1323: your own knock or elimination gets a banner
		if not knocked:
			_my_kills += 1
		_banner = [_now(), (UiKit.t("YOU KNOCKED %s") if knocked else UiKit.t("YOU ELIMINATED %s")) % victim_name.to_upper(), knocked]
	_feed[-1][2] = {"by": by_name, "victim": victim_name, "knocked": knocked, "gun": gun,
		"mine": by == body, "me_hit": by != body and (victim_name == "You" or (body != null and victim_name == body.display_name))}


## The kill feed as plain text, newest last.
func feed_text() -> String:
	return "\n".join(_feed.map(func(e: Array) -> String: return e[1]))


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
	_feed_label.text = ""   # drawn in _draw_feed (D-1315)
	_arcs = _arcs.filter(func(e: Array) -> bool: return now - e[0] < DAMAGE_ARC_TIME)
	_recent_damage = _recent_damage.filter(func(e: Array) -> bool: return now - e[0] < 3.0)

	var w := body.current_weapon()
	_update_crosshair(w)
	var status := ""
	if w:
		status = UiKit.t("RELOADING") if w.is_reloading() else (UiKit.t("NO AMMO — tap RELOAD") if w.ammo == 0 else "")
		if show_dps:
			var total := 0.0
			for e in _recent_damage:
				total += e[1]
			status += ("   ·   " if status != "" else "") + "DPS %d" % roundi(total / 3.0)
	_weapon_label.text = status
	_gear_label.text = ""   # cash is drawn next to the armour (D-1327)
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
	_draw_low_health(screen)
	if body.vehicle != null and is_instance_valid(body.vehicle):
		_draw_vehicle(screen, body.vehicle)
	else:
		_draw_slots(screen)
	_draw_health(screen)
	_draw_feed(screen)
	_draw_compass(screen)
	_draw_banner(screen)
	_draw_team()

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


## CBT-014: "Bag full: Bandage"
static func full_text(item_id: String) -> String:
	return UiKit.t("Bag full: %s") % str(ItemTable.item(item_id).get("name", item_id))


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


## Where slot `i` of `n` sits (D-1314).
static func slot_rect(screen: Vector2, i: int, n: int) -> Rect2:
	var w := screen.x * SLOT_W
	var gap := screen.x * 0.006
	var left := screen.x * SLOTS_X - (w * n + gap * (n - 1)) * 0.5
	return Rect2(left + i * (w + gap), screen.y * SLOTS_Y, w, screen.y * SLOT_H)


## One tile per carried gun: its silhouette, name, rounds in the mag (big) and in the bag (small). The gun in hand
## is lit and outlined; the others are dimmed. A bar along the bottom fills while reloading.
func _draw_slots(screen: Vector2) -> void:
	var n := mini(body.weapons.size(), 3)
	var font := ThemeDB.fallback_font
	for i in n:
		var ws: WeaponState = body.weapons[i]
		var r := slot_rect(screen, i, n)
		var on := i == body.current_slot
		var a := 1.0 if on else 0.5
		draw_rect(r, Color(0.02, 0.03, 0.05, 0.55 if on else 0.32))
		draw_rect(r, Color(1, 1, 1, 0.85 if on else 0.22), false, 2.0 if on else 1.0)
		if on:   # a bright tab along the top edge, as on a selected card
			draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(1, 0.78, 0.35, 0.95))
		var fs := maxi(9, int(r.size.y * 0.2))
		draw_string(font, r.position + Vector2(5, fs + 3), ws.data.display_name, HORIZONTAL_ALIGNMENT_LEFT,
			r.size.x * 0.66, fs, Color(1, 1, 1, 0.8 * a))
		var art := Rect2(r.position + Vector2(5, fs + 6), Vector2(r.size.x * 0.6, r.size.y - fs - 10))
		HudIcons.draw_gun(self, HudIcons.gun_kind(ws.data), art, Color(0.93, 0.95, 1.0, 0.92 * a))
		var big := maxi(12, int(r.size.y * 0.36))
		var mag_col := ColourMode.get_color("danger") if ws.ammo == 0 else Color(1, 1, 1, a)
		var right := r.position.x + r.size.x - 6
		draw_string(font, Vector2(right - r.size.x * 0.4, r.position.y + r.size.y * 0.58), str(ws.ammo),
			HORIZONTAL_ALIGNMENT_RIGHT, r.size.x * 0.4, big, mag_col)
		var reserve := "∞" if body.inventory.infinite_ammo else str(body.inventory.ammo_count(ws.data.ammo_type))
		draw_string(font, Vector2(right - r.size.x * 0.4, r.position.y + r.size.y - 6), reserve,
			HORIZONTAL_ALIGNMENT_RIGHT, r.size.x * 0.4, fs, Color(0.75, 0.8, 0.88, 0.85 * a))
		if on and ws.is_reloading():
			var f := 1.0 - clampf(ws.reload_left / maxf(ws.data.reload_time, 0.01), 0.0, 1.0)
			draw_rect(Rect2(r.position + Vector2(0, r.size.y - 3), Vector2(r.size.x * f, 3)), Color(1, 0.78, 0.35, 0.95))


## The health bar under the slots, with the armour worn to its left and the number to its right. Health lost
## recently shows as a pale strip that drains after the hit, so you can read how big the hit was.
func _draw_health(screen: Vector2) -> void:
	var n := maxi(1, mini(body.weapons.size(), 3))
	var first := slot_rect(screen, 0, maxi(n, 2))
	var last := slot_rect(screen, maxi(n, 2) - 1, maxi(n, 2))
	var bar := Rect2(first.position.x, screen.y * 0.952, last.end.x - first.position.x, maxf(6.0, screen.y * 0.011))
	var frac := clampf(body.vitals.health / Vitals.MAX_HEALTH, 0.0, 1.0)
	var col := Color("e8eef7") if frac > 0.35 else ColourMode.get_color("danger")
	if body.is_downed():
		frac = clampf(body.vitals.down_health / Vitals.DOWN_HEALTH, 0.0, 1.0)
		col = ColourMode.get_color("danger")
	_trail = frac if _trail < frac else move_toward(_trail, frac, get_process_delta_time() * 0.35)
	draw_rect(bar.grow(1.5), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _trail, bar.size.y)), Color(1, 0.55, 0.5, 0.55))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col)
	for q in [0.25, 0.5, 0.75]:   # quarter ticks
		draw_line(bar.position + Vector2(bar.size.x * q, 0), bar.position + Vector2(bar.size.x * q, bar.size.y), Color(0, 0, 0, 0.35), 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(bar.end.x + 6, bar.end.y + 1), "%d" % ceili(body.vitals.health), HORIZONTAL_ALIGNMENT_LEFT, -1,
		maxi(10, int(screen.y * 0.022)), Color(1, 1, 1, 0.85))
	var s := screen.y * 0.014
	var x := bar.position.x - s * 1.6
	for spec: Array in [["vest", body.inventory.vest_level], ["helmet", body.inventory.helmet_level]]:
		var lvl: int = spec[1]
		var c := Vector2(x, bar.position.y + bar.size.y * 0.5)
		HudIcons.draw_armour(self, spec[0], c, s, Color(1, 1, 1, 0.9) if lvl > 0 else Color(1, 1, 1, 0.22))
		if lvl > 0:
			draw_string(font, c + Vector2(-s * 0.45, s * 0.55), str(lvl), HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(8, int(s * 1.0)), Color(0, 0, 0, 0.9))
		x -= s * 2.4
	# D-1327: Cash carried, as a small green pill left of the armour.
	var cfs := maxi(10, int(screen.y * 0.022))
	var cash := "$%d" % body.inventory.cash
	var cw := font.get_string_size(cash, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x + 12.0
	var pill := Rect2(x - cw + s * 0.6, bar.position.y + bar.size.y * 0.5 - cfs * 0.75, cw, cfs * 1.5)
	draw_rect(pill, Color(0.02, 0.03, 0.05, 0.55))
	draw_rect(Rect2(pill.position, Vector2(2, pill.size.y)), Color("7dff9a"))
	draw_string(font, Vector2(pill.position.x + 6, pill.position.y + pill.size.y * 0.5 + cfs * 0.35), cash, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs,
		Color("7dff9a") if body.inventory.cash > 0 else Color(1, 1, 1, 0.5))


## The kill feed, top right: one dark strip per line, fading out at the end. Kills read "killer [gun] victim" with
## the gun's silhouette (a broken-cross mark for a knock, a drop for a bleed-out); yours are amber, your own fall red.
func _draw_feed(screen: Vector2) -> void:
	var font := ThemeDB.fallback_font
	var fs := maxi(11, int(screen.y * 0.024))
	var row := fs * 1.75
	var right := screen.x * 0.86
	var y := screen.y * 0.17
	var now := _now()
	for e: Array in _feed:
		var age := now - float(e[0])
		var a := clampf((FEED_TIME - age) / 0.6, 0.0, 1.0) * clampf(age / 0.15, 0.0, 1.0)
		var info: Dictionary = e[2] if e.size() > 2 else {}
		var parts: Array = []   # [kind, value, width]
		if info.is_empty():
			if e.size() > 3 and str(e[3]) != "":
				parts.append(["pic", str(e[3]), fs * 1.2])
			parts.append(["text", str(e[1]), font.get_string_size(str(e[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x])
		else:
			parts.append(["by", info.by, font.get_string_size(info.by, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x])
			parts.append(["icon", "", fs * 2.6])
			parts.append(["victim", info.victim, font.get_string_size(info.victim, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x])
		var width := 16.0 + (parts.size() - 1) * 8.0
		for p: Array in parts:
			width += float(p[2])
		var strip := Rect2(right - width, y, width, row - 3)
		draw_rect(strip, Color(0.02, 0.03, 0.05, 0.5 * a))
		var tint := Color(1, 0.78, 0.35) if info.get("mine", false) else (Color(1, 0.35, 0.35) if info.get("me_hit", false) else Color(1, 1, 1))
		draw_rect(Rect2(strip.end.x - 3, strip.position.y, 3, strip.size.y), Color(tint, 0.9 * a))
		var x := strip.position.x + 8.0
		var base := y + row * 0.5 + fs * 0.35
		for p: Array in parts:
			match p[0]:
				"text":
					draw_string(font, Vector2(x, base), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.85, 0.9, 1.0, a))
				"pic":
					HudIcons.draw(self, p[1], Vector2(x + fs * 0.6, y + row * 0.44), fs * 0.62, Color(1.0, 0.82, 0.45, a), 1.8)
				"by":
					draw_string(font, Vector2(x, base), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(tint if info.mine else Color.WHITE, a))
				"victim":
					var vc := Color(1, 0.35, 0.35) if info.me_hit else Color(0.82, 0.84, 0.88)
					draw_string(font, Vector2(x, base), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(vc, a))
				"icon":
					var box := Rect2(x, y + row * 0.12, p[2], row * 0.62)
					if info.knocked:   # a cross broken at the centre: down, not out
						var c := box.get_center()
						var h := box.size.y * 0.42
						for d: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
							draw_line(c - d * h, c - d * h * 0.3, Color(1, 0.6, 0.4, a), 2.0, true)
							draw_line(c + d * h * 0.3, c + d * h, Color(1, 0.6, 0.4, a), 2.0, true)
					elif info.gun:
						HudIcons.draw_gun(self, HudIcons.gun_kind(info.gun), box, Color(0.93, 0.95, 1.0, 0.95 * a))
					else:   # bled out: a drop
						var c := box.get_center()
						var r := box.size.y * 0.3
						draw_circle(c + Vector2(0, r * 0.4), r, Color(0.85, 0.2, 0.25, a))
						draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.86, r * 0.0), c + Vector2(0, -r * 1.5),
							c + Vector2(r * 0.86, r * 0.0)]), Color(0.85, 0.2, 0.25, a))
			x += float(p[2]) + 8.0
		y += row


## Which way the camera looks, in degrees clockwise from north (−Z), 0…360.
static func bearing_of_yaw(yaw: float) -> float:
	return fposmod(-rad_to_deg(yaw), 360.0)


## Where a point lies from `from`, in degrees clockwise from north.
static func bearing_to(from: Vector3, to: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(to.x - from.x, -(to.z - from.z))), 360.0)


const COMPASS_SPAN := 150.0   ## degrees shown across the strip


## The compass strip along the top centre (D-1316): a tick every 5°, numbers every 15°, letters for the eight
## winds (N in amber), the heading in a box at the centre, and marks for `compass_marks` (pinned to the edge when
## they are behind you).
func _draw_compass(screen: Vector2) -> void:
	if camera_rig == null:
		return
	var font := ThemeDB.fallback_font
	var w := screen.x * 0.34
	var h := maxf(22.0, screen.y * 0.042)
	var strip := Rect2(screen.x * 0.5 - w * 0.5, screen.y * 0.008, w, h)
	var head := bearing_of_yaw(camera_rig.yaw)
	var px := w / COMPASS_SPAN
	var fs := maxi(9, int(h * 0.36))
	var centre := strip.position.x + w * 0.5
	var box_w := fs * 2.8
	# A dark backing that fades out at both ends, so the strip reads against fog and sky.
	var dark := Color(0.02, 0.03, 0.05, 0.42)
	var clear := Color(dark, 0.0)
	var q := w * 0.2
	draw_polygon(PackedVector2Array([strip.position, strip.position + Vector2(q, 0), strip.position + Vector2(q, h), strip.position + Vector2(0, h)]),
		PackedColorArray([clear, dark, dark, clear]))
	draw_rect(Rect2(strip.position + Vector2(q, 0), Vector2(w - q * 2.0, h)), dark)
	draw_polygon(PackedVector2Array([strip.position + Vector2(w - q, 0), strip.position + Vector2(w, 0), strip.end, strip.position + Vector2(w - q, h)]),
		PackedColorArray([dark, clear, clear, dark]))
	var start := int(floor((head - COMPASS_SPAN * 0.5) / 5.0)) * 5
	var d := start
	while d <= head + COMPASS_SPAN * 0.5:
		var x := centre + (d - head) * px
		var edge := clampf(1.0 - absf(x - centre) / (w * 0.5), 0.0, 1.0)
		var a := smoothstep(0.0, 0.25, edge)
		var deg := posmod(d, 360)
		if x > strip.position.x and x < strip.end.x and absf(x - centre) > box_w * 0.5 + 2.0:
			var major := deg % 15 == 0
			var tick_h := h * (0.3 if major else 0.16)
			draw_line(Vector2(x, strip.end.y - tick_h), Vector2(x, strip.end.y), Color(1, 1, 1, 0.75 * a), 1.0 if not major else 1.5)
			var clear_of_box := absf(x - centre) > box_w * 0.5 + fs * 1.3
			if deg % 45 == 0 and clear_of_box:
				var wind: String = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][deg / 45]
				var wc := Color(1, 0.78, 0.35, a) if deg == 0 else Color(1, 1, 1, 0.95 * a)
				draw_string(font, Vector2(x - fs * 2.0, strip.position.y + fs + 1), wind, HORIZONTAL_ALIGNMENT_CENTER, fs * 4.0, fs + 2, wc)
			elif major and deg % 45 != 0 and clear_of_box:
				draw_string(font, Vector2(x - fs * 2.0, strip.position.y + fs), str(deg), HORIZONTAL_ALIGNMENT_CENTER, fs * 4.0, fs - 1, Color(1, 1, 1, 0.7 * a))
		d += 5
	var box := Rect2(centre - box_w * 0.5, strip.position.y, box_w, h * 0.62)
	draw_rect(box, Color(0.02, 0.03, 0.05, 0.6))
	draw_rect(box, Color(1, 1, 1, 0.7), false, 1.0)
	draw_string(font, Vector2(box.position.x, box.position.y + fs + 1), "%03d" % (roundi(head) % 360), HORIZONTAL_ALIGNMENT_CENTER, box_w, fs + 1, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(centre - 4, strip.end.y + 6), Vector2(centre + 4, strip.end.y + 6), Vector2(centre, strip.end.y + 1)]), Color(1, 1, 1, 0.9))
	if body == null:
		return
	for m: Array in compass_marks:
		var rel := wrapf(bearing_to(body.global_position, m[0]) - head, -180.0, 180.0)
		var x := centre + clampf(rel, -COMPASS_SPAN * 0.5, COMPASS_SPAN * 0.5) * px
		var c: Color = m[1]
		var y := strip.end.y + 14.0   # under the strip and its centre notch, pointing up at the bearing
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 6), Vector2(x + 5, y), Vector2(x, y + 6), Vector2(x - 5, y)]), c)
		draw_polyline(PackedVector2Array([Vector2(x, y - 6), Vector2(x + 5, y), Vector2(x, y + 6), Vector2(x - 5, y), Vector2(x, y - 6)]), Color(0, 0, 0, 0.6), 1.0)


## D-1317: turns the weapon's current spread cone into the crosshair gap in pixels for this camera.
func _update_crosshair(w: WeaponState) -> void:
	if w == null or camera_rig == null or camera_rig.camera == null or body.is_downed():
		hit_marker.lines_alpha = 0.0
		return
	var fov := deg_to_rad(camera_rig.camera.fov)
	hit_marker.spread_px = tan(deg_to_rad(body.current_spread_deg() + (w.data.pellet_spread_deg if w.data.pellets > 1 else 0.0))) / tan(fov * 0.5) * size.y * 0.5
	hit_marker.ring = w.data.pellets > 1
	hit_marker.lines_alpha = clampf(1.0 - body.ads_amount * 2.0, 0.0, 1.0)


## D-1317: below a third of health the screen edges glow red and beat slowly; every hit also flashes them briefly.
func _draw_low_health(screen: Vector2) -> void:
	var low := clampf((0.34 - body.vitals.health / Vitals.MAX_HEALTH) / 0.34, 0.0, 1.0)
	var flash := 0.0
	if not _arcs.is_empty():
		flash = clampf(1.0 - (_now() - float(_arcs[-1][0])) / 0.5, 0.0, 1.0) * 0.6
	var a := maxf(low * (0.55 + 0.25 * sin(_now() * 5.0)), flash)
	if body.is_downed():
		_draw_downed(screen)
		return
	if a <= 0.01:
		return
	var red := Color(0.55, 0.0, 0.02, 0.6 * a)
	var none := Color(red, 0.0)
	var t := screen.y * 0.16
	var r := Rect2(Vector2.ZERO, screen)
	for side in [[r.position, Vector2(screen.x, 0), Vector2(screen.x - t, t), Vector2(t, t)],
			[Vector2(0, screen.y), screen, Vector2(screen.x - t, screen.y - t), Vector2(t, screen.y - t)],
			[r.position, Vector2(0, screen.y), Vector2(t, screen.y - t), Vector2(t, t)],
			[Vector2(screen.x, 0), screen, Vector2(screen.x - t, screen.y - t), Vector2(screen.x - t, t)]]:
		draw_polygon(PackedVector2Array(side), PackedColorArray([red, red, none, none]))


## D-1323: your knock or elimination, under the crosshair for a moment: a dark strip with an amber (eliminated) or
## orange (knocked) edge, the name, and your eliminations so far in a badge. It slides in and fades out.
func _draw_banner(screen: Vector2) -> void:
	if _banner.is_empty():
		return
	var age := _now() - float(_banner[0])
	if age > BANNER_TIME:
		_banner = []
		return
	var a := clampf(age / 0.12, 0.0, 1.0) * clampf((BANNER_TIME - age) / 0.5, 0.0, 1.0)
	var slide := (1.0 - clampf(age / 0.18, 0.0, 1.0)) * 30.0
	var font := ThemeDB.fallback_font
	var fs := maxi(14, int(screen.y * 0.034))
	var text: String = _banner[1]
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var badge := fs * 2.4
	var w := tw + badge + 44.0
	var h := fs * 1.9
	var r := Rect2(screen.x * 0.5 - w * 0.5 + slide, screen.y * 0.7, w, h)
	var edge := Color(1, 0.55, 0.3) if _banner[2] else Color(1, 0.78, 0.35)
	draw_rect(r, Color(0.02, 0.03, 0.05, 0.62 * a))
	draw_rect(Rect2(r.position, Vector2(4, h)), Color(edge, a))
	draw_rect(Rect2(r.end - Vector2(4, h), Vector2(4, h)), Color(edge, a))
	draw_string(font, Vector2(r.position.x + 18, r.position.y + h * 0.5 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))
	var b := Rect2(r.end.x - badge - 10, r.position.y + h * 0.18, badge, h * 0.64)
	draw_rect(b, Color(edge, 0.85 * a))
	draw_string(font, Vector2(b.position.x, b.position.y + b.size.y * 0.5 + fs * 0.3), "×%d" % _my_kills, HORIZONTAL_ALIGNMENT_CENTER, b.size.x,
		int(fs * 0.85), Color(0.05, 0.05, 0.08, a))


## D-1326: in a vehicle the gun tiles give way to a driving panel: a 240° speed dial (needle and a neon arc up to
## the speed, ticks every 20 km/h, the number big in the middle), the vehicle's name and seat, and its damage bar
## (white, amber below half, red below a fifth). Passengers see the same dial.
func _draw_vehicle(screen: Vector2, v: Vehicle) -> void:
	var font := ThemeDB.fallback_font
	var r := screen.y * 0.085
	var c := Vector2(screen.x * SLOTS_X - r * 1.6, screen.y * 0.835)
	var top_kmh := maxf(40.0, ceilf(v.data.max_speed * 3.6 / 20.0) * 20.0)
	var a0 := deg_to_rad(150.0)
	var span := deg_to_rad(240.0)
	var f := clampf(float(v.kmh()) / top_kmh, 0.0, 1.0)
	draw_circle(c, r * 1.08, Color(0.02, 0.03, 0.05, 0.55))
	draw_arc(c, r, a0, a0 + span, 48, Color(1, 1, 1, 0.16), 4.0, true)
	if f > 0.0:
		draw_arc(c, r, a0, a0 + span * f, 48, UiKit.NEON, 4.0, true)
	var step := 20.0
	var k := 0.0
	while k <= top_kmh + 0.1:
		var ang := a0 + span * (k / top_kmh)
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(c + dir * r * 0.78, c + dir * r * 0.92, Color(1, 1, 1, 0.6), 1.5)
		k += step
	var na := a0 + span * f
	draw_line(c, c + Vector2(cos(na), sin(na)) * r * 0.86, Color(1, 0.85, 0.6), 2.5, true)
	draw_circle(c, r * 0.08, Color(1, 0.85, 0.6))
	var big := maxi(14, int(r * 0.46))
	draw_string(font, c + Vector2(-r, r * 0.42), str(v.kmh()), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, big, Color.WHITE)
	draw_string(font, c + Vector2(-r, r * 0.72), "km/h", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, maxi(9, int(r * 0.17)), UiKit.MUTED)
	# Name, seat and damage to the right of the dial.
	var x := c.x + r * 1.35
	var fs := maxi(11, int(screen.y * 0.024))
	var seat := v.occupants.find(body)
	var role := UiKit.t("DRIVER") if seat == 0 else UiKit.t("SEAT %d") % (seat + 1)
	draw_string(font, Vector2(x, c.y - r * 0.35), v.data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 4, Color.WHITE)
	draw_string(font, Vector2(x, c.y - r * 0.35 + fs * 1.3), role, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, UiKit.CYAN)
	var hp := clampf(v.health / maxf(v.data.health, 1.0), 0.0, 1.0)
	var bar := Rect2(x, c.y + r * 0.45, screen.x * 0.13, maxf(6.0, screen.y * 0.011))
	draw_rect(bar.grow(1.5), Color(0, 0, 0, 0.55))
	var hc := Color("e8eef7") if hp > 0.5 else (Color(1, 0.69, 0.24) if hp > 0.2 else ColourMode.get_color("danger"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp, bar.size.y)), hc)
	draw_string(font, Vector2(bar.position.x, bar.position.y - 4), UiKit.t("VEHICLE"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 4, UiKit.MUTED)


## D-1328: knocked down: the whole screen goes a dim grey-red with heavy dark edges, and under the DOWNED message a
## bar drains with the bleed-out time (a cyan one fills over it while someone revives you).
func _draw_downed(screen: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.22, 0.02, 0.04, 0.28))
	var t := screen.y * 0.22
	var dark := Color(0.05, 0.0, 0.01, 0.75)
	var none := Color(dark, 0.0)
	for side in [[Vector2.ZERO, Vector2(screen.x, 0), Vector2(screen.x - t, t), Vector2(t, t)],
			[Vector2(0, screen.y), screen, Vector2(screen.x - t, screen.y - t), Vector2(t, screen.y - t)],
			[Vector2.ZERO, Vector2(0, screen.y), Vector2(t, screen.y - t), Vector2(t, t)],
			[Vector2(screen.x, 0), screen, Vector2(screen.x - t, screen.y - t), Vector2(screen.x - t, t)]]:
		draw_polygon(PackedVector2Array(side), PackedColorArray([dark, dark, none, none]))
	var w := screen.x * 0.26
	var bar := Rect2(screen.x * 0.5 - w * 0.5, screen.y * 0.48, w, maxf(6.0, screen.y * 0.012))
	var left := clampf(body.vitals.bleed_left / Vitals.BLEED_OUT_TIME, 0.0, 1.0)
	draw_rect(bar.grow(2.0), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * left, bar.size.y)), ColourMode.get_color("danger"))
	if body.vitals.revive_progress > 0.0:
		var rv := clampf(body.vitals.revive_progress / Vitals.REVIVE_TIME, 0.0, 1.0)
		draw_rect(Rect2(bar.position + Vector2(0, bar.size.y + 5), Vector2(bar.size.x * rv, bar.size.y * 0.7)), Color("3de0ff"))


## D-1329: one row per teammate: a number badge, the name, a health bar (red while down, with the bleed-out
## seconds), OUT once eliminated, and a small car mark while they ride something.
func _draw_team() -> void:
	var font := ThemeDB.fallback_font
	var y := team_at.y
	var i := 2
	for m in team:
		if not (m is PlayerBody) or not is_instance_valid(m):
			continue
		var mate: PlayerBody = m
		var row := Rect2(team_at.x, y, 170, 26)
		draw_rect(row, Color(0.02, 0.03, 0.05, 0.5))
		var badge := Rect2(row.position, Vector2(22, row.size.y))
		draw_rect(badge, Color("3de0ff") if not mate.is_out() else Color(1, 1, 1, 0.2))
		draw_string(font, badge.position + Vector2(0, 18), str(i), HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 14, Color(0.03, 0.04, 0.06))
		var name := mate.display_name.get_slice(" ", 0)
		draw_string(font, row.position + Vector2(28, 13), name, HORIZONTAL_ALIGNMENT_LEFT, 110, 13, Color(1, 1, 1, 0.9 if not mate.is_out() else 0.4))
		var bar := Rect2(row.position + Vector2(28, 17), Vector2(row.size.x - 34, 5))
		draw_rect(bar, Color(1, 1, 1, 0.12))
		if mate.is_out():
			draw_string(font, row.position + Vector2(row.size.x - 36, 13), UiKit.t("OUT"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.45))
		elif mate.is_downed():
			var f := clampf(mate.vitals.bleed_left / Vitals.BLEED_OUT_TIME, 0.0, 1.0)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), ColourMode.get_color("danger"))
			draw_string(font, row.position + Vector2(row.size.x - 40, 13), "%d s" % ceili(mate.vitals.bleed_left), HORIZONTAL_ALIGNMENT_LEFT, -1, 12,
				ColourMode.get_color("danger"))
		else:
			var hp := clampf(mate.vitals.health / Vitals.MAX_HEALTH, 0.0, 1.0)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp, bar.size.y)), Color("e8eef7") if hp > 0.35 else ColourMode.get_color("danger"))
			if mate.vehicle != null:   # a little car: body and two wheels
				var c := row.position + Vector2(row.size.x - 18, 8)
				draw_rect(Rect2(c + Vector2(-8, -3), Vector2(16, 5)), Color(1, 1, 1, 0.8))
				draw_circle(c + Vector2(-5, 3), 2.0, Color(1, 1, 1, 0.8))
				draw_circle(c + Vector2(5, 3), 2.0, Color(1, 1, 1, 0.8))
		y += row.size.y + 4
		i += 1


## A method of its own, no lambda: it ends with this node.
func _on_lowered(text: String) -> void:
	toast(text, 5.0)
