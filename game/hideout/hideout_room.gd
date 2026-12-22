class_name HideoutRoom
extends RoomView
## The hideout (DR-010): a rented room above a tea stall, and the room is the menu. The lobby (boot.gd) shows it
## behind its UI and maps each object to a screen that already exists:
##   phone on the bed → messages, people, crew, Memory Book, evidence board, settings · wardrobe → your look ·
##   window → what happened tonight · stash box → your things · door → go out (the lane, jobs, matches).
## Every object has a small icon on it (breathing until you've used it, quiet after: AC2, UX-009). Tapping an object is one tap;
## the screen it opens has the feature on its first row, so everything is within two taps (AC1).
## Out of the door the first time: the lane below, with the three people who offer a first life (AC4).
## Same `show_avatar` / `person` API as LobbyBackdrop, so the lobby can use either.

signal life_picked(id: String)
signal lane_closed

const OBJECTS := ["phone", "wardrobe", "window", "stash", "door", "calendar"]
const LANE := Vector3(40.0, 0.0, 0.0)           ## the lane set sits away from the room in the same little world
const GIVER_LOOKS := {
	"crew_shooter": {"build": "broad", "top_cut": "hoodie", "jacket": Color("4a3327"), "trousers": Color("23252b"), "skin": Color("7a4f36"),
		"facial_hair": "beard", "hair_style": "short", "shoes": "boot", "accessory": "chain"},
	"police": {"top_cut": "jacket", "jacket": Color("8a744a"), "trousers": Color("7d6840"), "headwear": "cap", "skin": Color("9a6a48"),
		"facial_hair": "moustache", "hair_style": "short", "shoes": "boot", "accessory": "watch"},
	"reporter": {"body": "female", "build": "slim", "top_cut": "kurta", "jacket": Color("1f5a58"), "trousers": Color("d8cdb8"), "skin": Color("b07f5c"),
		"hair_style": "long", "eyewear": "glasses", "shoes": "loafer"},
}
const GIVER_ICONS := {"crew_shooter": "mask", "police": "shield", "reporter": "camera"}
const GIVER_TINTS := {"crew_shooter": Color(1.0, 0.45, 0.35), "police": Color(0.45, 0.65, 1.0), "reporter": Color(1.0, 0.82, 0.4)}
const ROOM := Vector3(4.2, 2.9, 3.6)

var person: StandInHuman
var in_lane := false
var _lane_eye := Transform3D()
var _pivot: Node3D
var party: PartyLineup
var _lane_ui: Control
var focus := ""                                 ## the job-giver you are looking at ("" = all three)
var _pick: Array[Button] = []
var _word: Label
var _go: Button
var _key: SpotLight3D
var _beacon: Array[StandardMaterial3D] = []
var _beacon_light: OmniLight3D
var _givers: Array[StandInHuman] = []
var _env: Environment
var _fan: Node3D
var _phone_glow: StandardMaterial3D
var _tip: Label


func _build() -> void:
	_build_room()
	_build_lane()


func _after_build() -> void:
	_build_overlay()
	show_avatar(str(Settings.get_value("profile", "avatar")))


func object_names() -> Dictionary:
	var names := labels()
	var out := {}
	for id in OBJECTS:
		out[id] = names[id]
	return out


func object_icons() -> Dictionary:
	return {"phone": "phone", "wardrobe": "shirt", "window": "window", "stash": "box", "door": "door", "calendar": "calendar"}


static func labels() -> Dictionary:
	return {"phone": PhoneKit.app_name(), "wardrobe": tr_s("Wardrobe"), "window": tr_s("Tonight"),
		"stash": tr_s("Stash"), "door": tr_s("Go out"), "calendar": tr_s("Events")}


## Shows (or changes) you, standing in the room (AvatarRecipe code; "" = default look).
## Party members beside you (HUB-001): party_get's members; `me` (user id or username) is left out.
func show_party(members: Array, me: String) -> void:
	if party == null:
		party = PartyLineup.new()
		party.name = "Party"
		_pivot.add_child(party)
	party.show_members(members, me)


## AVA-009: the lobby's emote bar plays solo emotes on my character here too (paired ones need someone else).
func play_emote(id: String) -> bool:
	return person != null and is_instance_valid(person) and Emotes.solo().has(id) and person.play_emote(id)


func show_avatar(code: String) -> void:
	if person and is_instance_valid(person):
		person.queue_free()
	person = StandInHuman.new()
	if code != "":
		AvatarRecipe.from_code(code).apply_to(person)
	else:
		person.accent = AvatarRecipe.STRAPS[2]
	_pivot.add_child(person)


# ---------------------------------------------------------------- the lane: three people, three lives (AC4)

func show_lane() -> void:
	in_lane = true
	taps_blocked = true
	_set_camera(_lane_eye)
	_overlay.visible = false
	_lane_ui.visible = true
	look_at_giver("")


func show_room() -> void:
	in_lane = false
	taps_blocked = false
	_set_camera(_home_eye)
	_overlay.visible = true
	_lane_ui.visible = false


## Turns to one of the three (tap the person): the camera steps closer, they greet you, their one word and GO appear.
## "" = the whole lane again.
func look_at_giver(id: String) -> void:
	focus = id
	_go.visible = id != ""
	_word.visible = id != ""
	if id == "":
		_key.light_energy = 0.0
		if in_lane:
			_set_camera(_lane_eye)
		return
	var p := _givers[HideoutLife.ORDER.find(id)]
	_word.text = str(HideoutLife.info(id).name)
	_set_camera(eye(p.position + Vector3(0.0, 1.5, 1.75), p.position + Vector3(0, 1.22, 0)))
	_key.look_at_from_position(p.position + Vector3(0.7, 2.6, 2.0), p.position + Vector3(0, 1.2, 0))
	_key.light_energy = 2.6
	p.play_emote("salute" if id == "police" else "wave")


func pick_life(id: String) -> void:
	if HideoutLife.set_life(id):
		life_picked.emit(id)


# ---------------------------------------------------------------- per frame

func _tick(dt: float) -> void:
	if _fan and not reduced:
		_fan.rotate_y(dt * 5.5)
	if in_lane:
		_lane_tick()
	if _phone_glow:
		_phone_glow.emission_energy_multiplier = 1.6 + (0.0 if reduced else 0.6 * sin(_t * 2.4))


func _lane_tick() -> void:
	var on := 0 if fposmod(_t, 1.0) < 0.5 else 1
	for i in 2:
		_beacon[i].emission_energy_multiplier = 1.6 if reduced else (4.0 if i == on else 0.3)     # steady with reduced motion
	_beacon_light.light_color = Color(0.2, 0.4, 1.0) if reduced else (Color(1.0, 0.6, 0.15) if on == 0 else Color(0.15, 0.35, 1.0))
	for i in _givers.size():
		var b: Button = _pick[i]
		var id: String = HideoutLife.ORDER[i]
		var head := project(_givers[i].position + Vector3(0, 1.95, 0))
		var feet := project(_givers[i].position)
		b.visible = head != Vector2.INF and focus == ""
		if not b.visible:
			continue
		var h := feet.y - head.y
		b.size = Vector2(h * 0.42, h)
		b.position = Vector2(head.x - b.size.x * 0.5, head.y)
		var badge: TapBadge = b.get_child(0)
		badge.position = Vector2(b.size.x * 0.5 - badge.size.x * 0.5, -badge.size.y)


## Meera texts a tip: a small message bubble over the phone.
func show_tip(text: String) -> void:
	if _tip == null or text == "":
		return
	_tip.text = tr_s("Meera") + ": " + text
	_tip.visible = true
	get_tree().create_timer(9.0).timeout.connect(func() -> void:
		if is_instance_valid(_tip):
			_tip.visible = false)


# ---------------------------------------------------------------- UI overlay

func _build_overlay() -> void:
	_tip = Label.new()
	_tip.visible = false
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(420, 0)
	_tip.anchor_left = 0.5
	_tip.anchor_right = 0.5
	_tip.anchor_top = 0.16
	_tip.offset_left = -210
	_tip.offset_right = 210
	_tip.add_theme_font_size_override("font_size", 20)
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(0.1, 0.3, 0.28, 0.9)
	tb.set_corner_radius_all(14)
	tb.content_margin_left = 14
	tb.content_margin_right = 14
	tb.content_margin_top = 8
	tb.content_margin_bottom = 8
	_tip.add_theme_stylebox_override("normal", tb)
	_overlay.add_child(_tip)

	# The lane: three people to tap, no paragraphs (UX-009). Who they are shows in what they wear and carry.
	_lane_ui = Control.new()
	_lane_ui.visible = false
	_lane_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lane_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lane_ui)
	for id: String in HideoutLife.ORDER:
		var b := _clear_button(str(HideoutLife.info(id).name))
		b.name = "Life_" + id
		b.pressed.connect(look_at_giver.bind(id))
		b.add_child(TapBadge.make(GIVER_ICONS[id], str(HideoutLife.info(id).name), GIVER_TINTS[id]))
		_lane_ui.add_child(b)
		_pick.append(b)
	var back := _clear_button(tr_s("Back"))
	back.name = "Back"
	back.add_child(TapBadge.make("back", tr_s("Back"), Color(0.8, 0.85, 0.95)))
	(back.get_child(0) as TapBadge).fresh = false
	back.position = Vector2(24, 20)
	back.size = Vector2(72, 72)
	back.pressed.connect(func() -> void:
		if focus != "":
			look_at_giver("")
			return
		show_room()
		lane_closed.emit())
	_lane_ui.add_child(back)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -26
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lane_ui.add_child(bottom)
	_word = UiKit.glow_label("", 46, Color(1.0, 0.72, 0.3))
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(_word)
	_go = UiKit.primary_button("GO", 28, func() -> void: pick_life(focus))
	_go.name = "Go"
	_go.custom_minimum_size = Vector2(220, 68)
	_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_go)
	_word.visible = false
	_go.visible = false


## A button you see through: the person or the icon under it is the button.
static func _clear_button(spoken: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.accessibility_name = spoken
	for s: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	return b


# ---------------------------------------------------------------- the room (P3: dense, real Indian details)




func _build_room() -> void:
	var prof: Dictionary = Graphics.profile()
	_env = NightKit.environment("steady rain", prof)
	_env.ambient_light_energy = 1.0
	_env.fog_enabled = false                    # indoors: the haze is outside the window
	var we := WorldEnvironment.new()
	we.environment = _env
	_world.add_child(we)
	var hx := ROOM.x / 2.0
	var hz := ROOM.z / 2.0
	# Shell: limewashed walls with damp patches, a grey mosaic floor, a cracked ceiling.
	var wall := NightKit.plaster(Color(0.55, 0.66, 0.62), 0.0, 0.28)
	wall.set_shader_parameter("under", Color(0.34, 0.45, 0.41))   # old green under the green: grey read as reddish stains by lamp light (D-1604)
	var floor_mat := NightKit.concrete(Color(0.40, 0.39, 0.37))
	floor_mat.set_shader_parameter("mosaic", true)   # D-1533: mosaic tiles, not wet pavement (its puddles read as ink on a room floor)
	floor_mat.set_shader_parameter("slab", 0.45)
	_add(_box(Vector3(ROOM.x, 0.05, ROOM.z)), floor_mat, Vector3(0, -0.025, 0))
	_add(_box(Vector3(ROOM.x, 0.05, ROOM.z)), NightKit.plaster(Color(0.7, 0.7, 0.66), 2.5, 0.2), Vector3(0, ROOM.y, 0))
	_add(_box(Vector3(0.05, ROOM.y, ROOM.z)), wall, Vector3(-hx, ROOM.y / 2.0, 0))
	_add(_box(Vector3(0.05, ROOM.y, ROOM.z)), wall, Vector3(hx, ROOM.y / 2.0, 0))
	# Back wall with the window opening (0.6 m wide either side of x = 0.6).
	var win_c := Vector3(0.6, 1.45, -hz)
	var win := Vector2(1.2, 1.1)
	_add(_box(Vector3(win_c.x - win.x / 2.0 + hx, ROOM.y, 0.05)), wall, Vector3((-hx + win_c.x - win.x / 2.0) / 2.0, ROOM.y / 2.0, -hz))
	_add(_box(Vector3(hx - win_c.x - win.x / 2.0, ROOM.y, 0.05)), wall, Vector3((hx + win_c.x + win.x / 2.0) / 2.0, ROOM.y / 2.0, -hz))
	_add(_box(Vector3(win.x, win_c.y - win.y / 2.0, 0.05)), wall, Vector3(win_c.x, (win_c.y - win.y / 2.0) / 2.0, -hz))
	var top_h := ROOM.y - (win_c.y + win.y / 2.0)
	_add(_box(Vector3(win.x, top_h, 0.05)), wall, Vector3(win_c.x, ROOM.y - top_h / 2.0, -hz))
	# Window: green-painted wooden frame, iron grille, rain on the glass.
	_part("hideout_window", win_c + Vector3(0, 0, 0.025), func(k: PartKit) -> void: window_frame(k, win))   # D-1351
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = win
	glass.mesh = q
	glass.material_override = NightKit.rain_glass()
	glass.position = win_c + Vector3(0, 0, 0.01)
	_world.add_child(glass)
	hotspots["window"] = win_c
	_build_view_outside(win_c)

	# Steel almirah (the wardrobe), a wall calendar and the door on the left wall.
	var alm := Node3D.new()   # D-1347: the almirah built part by part (it was a box with a line and a handle)
	alm.name = "Almirah"
	alm.position = Vector3(-hx + 0.3, 0.0, -1.05)
	_world.add_child(alm)
	var ak := PartKit.new()
	if not PartKit.cached("hideout_almirah"):
		almirah(ak)
	ak.commit(alm, "AlmirahLook", 40.0, "hideout_almirah")
	hotspots["wardrobe"] = Vector3(-hx + 0.4, 1.3, -1.05)
	_part("hideout_calendar", Vector3(-hx + 0.025, 0.0, -0.2), func(k: PartKit) -> void: calendar(k))   # D-1349
	hotspots["calendar"] = Vector3(-hx + 0.03, 1.75, -0.2)
	_part("hideout_door", Vector3(-hx + 0.025, 0.0, 0.75), func(k: PartKit) -> void: door(k))   # D-1349
	var gap := OmniLight3D.new()            # light from the stairwell under the door
	gap.light_color = NightKit.SODIUM
	gap.light_energy = 0.4
	gap.omni_range = 1.4
	gap.position = Vector3(-hx + 0.15, 0.05, 0.75)
	_world.add_child(gap)
	hotspots["door"] = Vector3(-hx + 0.05, 1.1, 0.75)

	# The bed (a cot with a printed sheet), the phone on it with its charger, a pillow.
	var bed := Node3D.new()   # D-1345: a cot built part by part (it was three boxes)
	bed.name = "Bed"
	bed.position = Vector3(hx - 0.55, 0.0, -0.3)
	_world.add_child(bed)
	var bk := PartKit.new()
	if not PartKit.cached("hideout_cot"):
		cot(bk)
	bk.commit(bed, "BedLook", 40.0, "hideout_cot")
	_phone_glow = NightKit.glow_mat(Color(0.55, 0.85, 1.0), 1.8)
	_part("hideout_phone", Vector3(hx - 0.7, 0.45, 0.0), func(k: PartKit) -> void: phone(k))   # D-1452
	_add(_box(Vector3(0.066, 0.002, 0.143)), _phone_glow, Vector3(hx - 0.7, 0.4625, 0.0))
	var screen_light := OmniLight3D.new()
	screen_light.light_color = Color(0.55, 0.85, 1.0)
	screen_light.light_energy = 0.35
	screen_light.omni_range = 0.9
	screen_light.position = Vector3(hx - 0.7, 0.6, 0.0)
	_world.add_child(screen_light)
	hotspots["phone"] = Vector3(hx - 0.7, 0.47, 0.0)

	# Under the window: a small table with a steel tiffin, a glass and a table lamp; the blue tin trunk (stash).
	_part("hideout_table", Vector3(0.75, 0.0, -hz + 0.3), func(k: PartKit) -> void: table(k))   # D-1348
	_part("hideout_table_things", Vector3(0.75, 0.74, -hz + 0.3), func(k: PartKit) -> void: table_things(k))   # D-1350
	_add(_cyl(0.05, 0.124, 0.082), NightKit.glow_mat(Color(1.0, 0.8, 0.55), 1.1), Vector3(0.5, 1.092, -hz + 0.3))   # the lit cloth shade
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 1.6
	lamp.omni_range = 4.5
	lamp.shadow_enabled = bool(prof.get("shadows", false))
	lamp.position = Vector3(0.5, 1.05, -hz + 0.36)
	_world.add_child(lamp)
	_part("hideout_trunk", Vector3(-0.75, 0.0, -hz + 0.3), func(k: PartKit) -> void: trunk(k))   # D-1348
	hotspots["stash"] = Vector3(-0.75, 0.45, -hz + 0.3)

	# Ceiling fan, a tube light over the window, a stopped wall clock (3:17) and a cable along the wall.
	_fan = Node3D.new()
	_fan.position = Vector3(0, ROOM.y - 0.35, 0)
	_world.add_child(_fan)
	var fk := PartKit.new()   # D-1350: a real ceiling fan (motor, canopy, downrod, blade irons, pitched blades)
	if not PartKit.cached("hideout_fan"):
		ceiling_fan(fk)
	fk.commit(_fan, "FanLook", 40.0, "hideout_fan")
	_part("hideout_fan_rod", Vector3(0, ROOM.y - 0.025, 0), func(k: PartKit) -> void: fan_rod(k))   # D-1351
	_part("hideout_tube", Vector3(0.6, ROOM.y - 0.025, -hz + 0.025), func(k: PartKit) -> void: tube_batten(k))   # D-1350
	_add(_box(Vector3(1.12, 0.026, 0.026)), NightKit.glow_mat(Color(0.85, 0.95, 0.92), 3.0), Vector3(0.6, ROOM.y - 0.205, -hz + 0.105))
	var tube := OmniLight3D.new()
	tube.light_color = Color(0.85, 0.95, 0.92)
	tube.light_energy = 0.55
	tube.omni_range = 5.0
	tube.position = Vector3(0.6, ROOM.y - 0.4, -hz + 0.3)
	_world.add_child(tube)
	var clock_at := Vector3(hx - 0.025, 2.05, -0.9)
	_part("hideout_clock", clock_at, func(k: PartKit) -> void: wall_clock(k))   # D-1350
	var hand := NightKit.paint(Color(0.05, 0.05, 0.05), 0.5)
	for h in [[0.075, 98.5, 0.008], [0.11, 102.0, 0.005]]:
		var piv := Node3D.new()
		piv.position = clock_at + Vector3(-0.035, 0, 0)
		piv.rotation_degrees = Vector3(float(h[1]), 0, 0)
		_world.add_child(piv)
		NightKit.mesh(piv, _box(Vector3(0.003, float(h[0]), float(h[2]))), hand, Vector3(0, float(h[0]) / 2.0 - 0.015, 0))
	_add(_box(Vector3(0.012, 0.012, ROOM.z)), NightKit.paint(Color(0.9, 0.9, 0.88), 0.6), Vector3(hx - 0.02, 2.45, 0))
	# Clothes on a hook, slippers by the door: small things that make it lived-in.
	_part("hideout_clothes", Vector3(-hx + 0.025, 0.0, 1.45), func(k: PartKit) -> void: clothes_hook(k))   # D-1351
	_part("hideout_chappals", Vector3(-hx + 0.4, 0.0, 1.35), func(k: PartKit) -> void: chappals(k))   # D-1351

	# You, standing between the bed and the table.
	_pivot = Node3D.new()
	_pivot.position = Vector3(-0.15, 0.0, -0.1)
	_pivot.rotation.y = PI + 0.75           # facing the camera (D-1604: people face −Z, so everyone here showed their back)
	_world.add_child(_pivot)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_world.add_child(_cam)
	_home_eye = eye(Vector3(1.25, 1.6, 1.62), Vector3(-0.4, 0.7, -0.9))
	var fill := OmniLight3D.new()           # soft light from the doorway side so you aren't a silhouette
	fill.light_color = Color(1.0, 0.8, 0.6)
	fill.light_energy = 1.1
	fill.omni_range = 3.5
	fill.position = Vector3(0.6, 1.7, 1.0)
	_world.add_child(fill)
	var weather := Weather.new()
	weather.camera = _cam
	weather.environment = _env
	weather.indoors = true                  # the rain is outside the glass
	_world.add_child(weather)


## Through the window: the lane's sodium lamp, wet roofs, a chawl across the way and the city glow.
func _build_view_outside(win_c: Vector3) -> void:
	var out := win_c + Vector3(0, 0, -0.2)
	var lamp := NightKit.street_lamp(_world, Vector3(1.6, -3.2, out.z - 4.0), NightKit.SODIUM, 6.0, -1.0, 0.8)
	(lamp.light as OmniLight3D).light_energy = 3.0
	for k in 4:
		var h := 7.0 + float(k % 3) * 3.0
		var b := MeshInstance3D.new()
		b.mesh = _box(Vector3(5.0, h, 4.0))
		b.material_override = NightKit.brick(Color(0.3, 0.24, 0.2), 0.45)
		b.position = Vector3(-6.0 + k * 5.2, -3.2 + h / 2.0, out.z - 11.0 - float(k % 2) * 4.0)
		_world.add_child(b)
	# D-1357: the buildings across the way get their windows (some lit warm, a few lit by a TV's cool light, most
	# dark), sills, and a water tank on each roof, so the view reads as a street of homes, not brick blocks.
	var wk := PartKit.new()
	wk.custom_mats = {"lit": NightKit.glow_mat(Color(1.0, 0.72, 0.42), 1.1), "tv": NightKit.glow_mat(Color(0.6, 0.78, 1.0), 0.8)}
	if not PartKit.cached("hideout_view"):
		for b in 4:
			var h := 7.0 + float(b % 3) * 3.0
			var c := Vector3(-6.0 + b * 5.2, -3.2, out.z - 11.0 - float(b % 2) * 4.0 + 2.0)   # front face, at the foot
			for fl in int((h - 1.0) / 3.0):
				for col in 3:
					var at := c + Vector3(-1.6 + col * 1.6, 1.6 + fl * 3.0, 0.0)
					var roll := (b * 7 + fl * 5 + col * 3) % 10
					var pane := "lit" if roll < 3 else ("tv" if roll == 3 else "paint")
					wk.box("paint_matte", Color(0.12, 0.11, 0.1), at + Vector3(0, 0, 0.01), Vector3(1.1, 1.3, 0.02))   # frame
					wk.box(pane, Color(0.03, 0.035, 0.04), at + Vector3(0, 0, 0.025), Vector3(0.95, 1.15, 0.01))
					wk.box("paint_matte", Color(0.45, 0.43, 0.4), at + Vector3(0, -0.68, 0.06), Vector3(1.25, 0.07, 0.14))   # sill
					if pane == "lit" and (b + fl) % 2 == 0:   # a curtain half across a lit window
						wk.box("fabric", Color(0.55, 0.2, 0.15), at + Vector3(0.24, 0, 0.032), Vector3(0.45, 1.1, 0.005))
			var top := c + Vector3(1.2, h, -2.0)
			wk.cyl("plastic_gloss", Color(0.12, 0.12, 0.12), top, top + Vector3(0, 1.0, 0), 0.55, -1.0, 12)   # water tank
	wk.commit(_world, "ViewWindows", 60.0, "hideout_view")
	var sign := Label3D.new()
	sign.text = "CHAI"
	sign.font_size = 96
	sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.35, 0.5)
	sign.position = Vector3(-0.8, -1.6, out.z - 3.0)
	_world.add_child(sign)


func _build_lane() -> void:
	var road := NightKit.wet_road(0.65)
	NightKit.mesh(_world, _box(Vector3(10, 0.1, 14)), road, LANE + Vector3(0, -0.05, 0))
	var plaster := NightKit.plaster(Color(0.5, 0.56, 0.52), 0.0, 0.6)
	NightKit.mesh(_world, _box(Vector3(0.3, 7, 14)), plaster, LANE + Vector3(-4.0, 3.5, 0))
	NightKit.mesh(_world, _box(Vector3(0.3, 7, 14)), NightKit.brick(Color(0.36, 0.22, 0.16), 0.4), LANE + Vector3(4.0, 3.5, 0))
	# The tea stall: a lit counter, kettles, the hissing stove's glow (D-1352: built part by part), and the lane's
	# own dressing: drains, wires, a shuttered shop, a meter box, a painted shop board and a gas cylinder.
	_part("lane_chai", LANE + Vector3(-2.6, 0.0, -2.5), func(k: PartKit) -> void: chai_stall(k))
	_add(_cyl(0.03, 0.06, 0.03), NightKit.glow_mat(Color(1.0, 0.8, 0.5), 4.0), LANE + Vector3(-2.6, 2.02, -2.3))   # bare bulb
	_part("lane_dressing", LANE, func(k: PartKit) -> void: lane_dressing(k))
	NightKit.mesh(_world, _box(Vector3(8.0, 7.0, 0.3)), NightKit.plaster(Color(0.62, 0.55, 0.45), 0.0, 0.6), LANE + Vector3(0, 3.5, -7.15))
	for w: Array in [[Vector3(-1.4, 1.2, -7.15), true], [Vector3(1.6, 1.2, -7.15), false], [Vector3(-1.4, 4.2, -7.15), false],
			[Vector3(1.6, 4.2, -7.15), true]]:   # the building closing the lane: two lit windows, two dark
		var wm := MeshInstance3D.new()
		wm.mesh = BuildingParts.unit_mesh("win_blind")
		wm.position = LANE + (w[0] as Vector3)
		_world.add_child(wm)
		for si in wm.mesh.get_surface_count():   # D-1604: a real room behind the glass (they were blank cream cards)
			var glass := wm.mesh.surface_get_material(si) as ShaderMaterial
			if glass and glass.get_shader_parameter("room_depth") != null:
				var own := glass.duplicate() as ShaderMaterial
				own.set_shader_parameter("lit_share", 1.0 if bool(w[1]) else 0.0)
				wm.set_surface_override_material(si, own)
	var shutter := MeshInstance3D.new()
	shutter.mesh = BuildingParts.unit_mesh("door_shutter_down")
	shutter.position = LANE + Vector3(-4.0, 0.0, 2.6)
	shutter.rotation.y = PI * 0.5
	_world.add_child(shutter)
	for prop: Array in [["meter_box", Vector3(-3.85 + 0.6, 0.0, 0.6), PI * 0.5], ["shop_sign_b", Vector3(3.85 - 0.6, 0.0, -3.4), -PI * 0.5],
			["lpg_cylinder", Vector3(-1.3, 0.0, -2.7), 0.4]]:
		var n := StreetProps.build(str(prop[0]))
		n.position = LANE + (prop[1] as Vector3)
		n.rotation.y = float(prop[2])
		_world.add_child(n)
	var stove := OmniLight3D.new()
	stove.light_color = Color(1.0, 0.55, 0.25)
	stove.light_energy = 1.8
	stove.omni_range = 4.0
	stove.position = LANE + Vector3(-2.6, 1.4, -2.2)
	_world.add_child(stove)
	var sl := NightKit.street_lamp(_world, LANE + Vector3(3.6, 0, -1.0), NightKit.SODIUM, 5.5, -1.0, 0.7)
	NightKit.set_road_lights(road, [sl, {"pos": stove.position, "color": stove.light_color, "energy": 0.8}])
	# The three job-givers (stand-in people; accent colour hints the life).
	var accents := {"crew_shooter": Color(0.5, 0.15, 0.12), "police": Color("6a5838"), "reporter": Color(0.55, 0.4, 0.14)}
	var spots := [Vector3(-1.6, 0, -1.2), Vector3(0.1, 0, -1.8), Vector3(1.8, 0, -1.1)]
	for i in HideoutLife.ORDER.size():
		var id: String = HideoutLife.ORDER[i]
		var p := StandInHuman.new()
		p.position = LANE + spots[i]
		for k: String in GIVER_LOOKS[id]:   # three different people (D-1604: one man stood here three times, Zoya too)
			p.set(k, GIVER_LOOKS[id][k])
		p.accent = accents[id]                # before the body is made: the cap is cut from it
		p.rotation.y = PI * (1.0 - 0.1 * (i - 1))     # each turned to you
		_world.add_child(p)
		_givers.append(p)
		if id == "police":
			var uk := PartKit.new()
			uniform_parts(uk)
			uk.commit(p, "Uniform", 30.0)
		if id == "reporter":
			var ck := PartKit.new()
			press_camera(ck)
			ck.commit(p, "PressCamera", 30.0)
	_part("lane_holdall", LANE + Vector3(-1.05, 0.0, -0.75), func(k: PartKit) -> void: holdall(k))
	_part("lane_roadblock", LANE + Vector3(0.55, 0.0, -2.7), func(k: PartKit) -> void: roadblock(k))
	for s: float in [-1.0, 1.0]:              # its lamps: amber and blue, turn about (red on wet ground could read as blood)
		var glow := NightKit.glow_mat(Color(1.0, 0.55, 0.05) if s < 0 else Color(0.12, 0.3, 1.0), 3.0)
		_add(_box(Vector3(0.24, 0.07, 0.07)), glow, LANE + Vector3(0.55 + 0.16 * s, 1.055, -2.7))
		_beacon.append(glow)
	_beacon_light = OmniLight3D.new()
	_beacon_light.omni_range = 4.5
	_beacon_light.light_energy = 1.6
	_beacon_light.position = LANE + Vector3(0.55, 1.3, -2.45)
	_world.add_child(_beacon_light)
	_key = SpotLight3D.new()                 # on whoever you are looking at
	_key.light_color = Color(1.0, 0.93, 0.84)
	_key.spot_range = 5.0
	_key.spot_angle = 26.0
	_key.light_energy = 0.0
	_world.add_child(_key)
	var lane_fill := OmniLight3D.new()      # the stall's glow on their faces
	lane_fill.light_color = Color(1.0, 0.86, 0.7)
	lane_fill.light_energy = 3.0
	lane_fill.omni_range = 6.0
	lane_fill.position = LANE + Vector3(0.0, 2.2, 1.2)
	_world.add_child(lane_fill)
	var night := OmniLight3D.new()          # D-1604: the sky's cool light down the lane, or everything is one orange
	night.light_color = Color(0.5, 0.64, 1.0)
	night.light_energy = 1.6
	night.omni_range = 13.0
	night.omni_attenuation = 0.7
	night.light_specular = 0.2
	night.position = LANE + Vector3(-0.5, 7.5, 1.0)
	_world.add_child(night)
	_lane_eye = eye(LANE + Vector3(0.2, 1.45, 2.5), LANE + Vector3(0.1, 1.45, -1.4))


## What says "police" without a word (UX-009): shoulder boards with two stars, a chest name bar and a radio on its
## clip with a coiled lead. Plain shapes: no real force's badge or name. Origin at his feet, he faces −Z.
static func uniform_parts(k: PartKit) -> void:
	var gold := Color(0.75, 0.58, 0.22)
	for s: float in [-1.0, 1.0]:
		k.box("fabric", Color(0.16, 0.1, 0.05), Vector3(0.145 * s, 1.487, 0.0), Vector3(0.1, 0.012, 0.05), Basis(Vector3.BACK, -0.3 * s))
		for i in 2:
			k.cyl("metal_bright", gold, Vector3((0.125 + 0.035 * i) * s, 1.503 - 0.011 * i, 0.0), Vector3((0.127 + 0.035 * i) * s, 1.508 - 0.011 * i, 0.0), 0.012, -1.0, 5)
	k.box("plastic_gloss", Color(0.03, 0.03, 0.035), Vector3(0.1, 1.3, -0.168), Vector3(0.07, 0.018, 0.006))
	var c := Vector3(-0.12, 1.36, -0.165)
	k.box("rubber", Color(0.03, 0.03, 0.035), c, Vector3(0.05, 0.075, 0.03))
	k.cyl("rubber", Color(0.03, 0.03, 0.035), c + Vector3(0.015, 0.035, 0), c + Vector3(0.015, 0.1, 0), 0.005, -1.0, 8)
	var lead := PackedVector3Array()
	for i in 40:
		lead.append(c + Vector3(-0.012 + 0.008 * cos(i * 1.6), -0.04 - i * 0.006, 0.006 + 0.008 * sin(i * 1.6)))
	k.tube("rubber", Color(0.04, 0.04, 0.045), lead, 0.0025, 4)


## What says "crew" (UX-009): an open holdall at the fixer's feet with banded notes in it. Invented notes, no real money.
static func holdall(k: PartKit) -> void:
	var cloth := Color(0.07, 0.075, 0.08)
	k.box("fabric", cloth, Vector3(0, 0.11, 0), Vector3(0.52, 0.2, 0.26))
	for s: float in [-1.0, 1.0]:
		k.cyl("fabric", cloth.lightened(0.04), Vector3(0.26 * s, 0.11, -0.13), Vector3(0.26 * s, 0.11, 0.13), 0.02, -1.0, 10)
		k.box("fabric", cloth.lightened(0.05), Vector3(0, 0.22, 0.125 * s), Vector3(0.48, 0.06, 0.012), Basis(Vector3.RIGHT, 0.5 * s))
		var strap := PackedVector3Array()
		for i in 13:
			var a := PI * i / 12.0
			strap.append(Vector3(-0.13 * cos(a), 0.2 - 0.02 * sin(a), 0.14 * s + 0.09 * s * sin(a)))
		k.tube("fabric", Color(0.2, 0.17, 0.12), strap, 0.009, 6)
	for i in 8:
		var at := Vector3(-0.19 + 0.125 * (i % 4), 0.222 + 0.012 * (i % 3), -0.055 + 0.11 * int(i / 4.0))
		var turn := Basis(Vector3.UP, 0.22 * sin(i * 2.3))
		k.box("fabric", Color(0.42, 0.5, 0.4), at, Vector3(0.11, 0.022, 0.062), turn)
		k.box("fabric", Color(0.85, 0.8, 0.65), at, Vector3(0.022, 0.0235, 0.0635), turn)


## A roadblock with its flashing lamps behind the inspector (UX-009).
static func roadblock(k: PartKit) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.tube("metal", Color(0.5, 0.5, 0.5), PackedVector3Array([Vector3(0.55 * s, 0.98, 0), Vector3(0.55 * s, 0.0, 0.22 * z)]), 0.016, 8)
	for y: float in [0.86, 0.56]:
		for i in 6:
			k.box("metal", Color(0.75, 0.6, 0.05) if i % 2 == 0 else Color(0.03, 0.03, 0.03), Vector3(-0.525 + 0.21 * i, y, 0.02), Vector3(0.21, 0.16, 0.02))
	k.box("polymer", Color(0.05, 0.05, 0.05), Vector3(0, 1.0, 0), Vector3(0.62, 0.04, 0.09))


## Zoya's camera hanging at her chest from a neck strap (origin at her feet, she faces −Z): body with a leatherette
## band, prism hump, lens barrel with rings and glass, shutter button, strap (D-1604).
static func press_camera(k: PartKit) -> void:
	var c := Vector3(0.0, 1.13, -0.185)
	var black := Color(0.035, 0.035, 0.04)
	k.box("plastic_gloss", black, c, Vector3(0.135, 0.075, 0.05))
	k.box("rubber", black.lightened(0.05), c + Vector3(0, -0.006, -0.001), Vector3(0.137, 0.045, 0.052))
	k.box("plastic_gloss", black, c + Vector3(0, 0.046, 0), Vector3(0.05, 0.026, 0.045))
	k.box("plastic_gloss", black, c + Vector3(-0.055, -0.004, -0.028), Vector3(0.026, 0.068, 0.02))   # grip
	k.cyl("metal", Color(0.5, 0.5, 0.52), c + Vector3(-0.05, 0.038, -0.01), c + Vector3(-0.05, 0.045, -0.01), 0.008, -1.0, 10)
	k.lathe("plastic_gloss", black, c + Vector3(0.008, -0.002, -0.025), Vector3(0, 0, -1), PackedVector2Array([Vector2(0.036, 0.0), Vector2(0.036, 0.025), Vector2(0.033, 0.027), Vector2(0.035, 0.032), Vector2(0.035, 0.058), Vector2(0.03, 0.06), Vector2(0.027, 0.054)]), 20)
	k.cyl("glass", Color(0.06, 0.05, 0.1), c + Vector3(0.008, -0.002, -0.076), c + Vector3(0.008, -0.002, -0.08), 0.027, -1.0, 18)
	for s: float in [-1.0, 1.0]:
		k.tube("rubber", Color(0.05, 0.05, 0.05), PackedVector3Array([c + Vector3(s * 0.066, 0.03, 0.0), Vector3(s * 0.085, 1.27, -0.15), Vector3(s * 0.09, 1.4, -0.09), Vector3(s * 0.075, 1.49, -0.01)]), 0.005, 5)


## D-1345: the cot: four turned wooden legs and side rails, a thin cotton mattress (top at 0.45 m) under a printed
## red sheet that drapes over the edges, a folded check blanket at the foot and a soft pillow at the head (−Z).
static func cot(k: PartKit) -> void:
	var teak := Color(0.3, 0.19, 0.11)
	for sx: float in [-0.43, 0.43]:
		for sz: float in [-0.92, 0.92]:
			k.lathe("wood", teak, Vector3(sx, 0.0, sz), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0),
				Vector2(0.03, 0.04), Vector2(0.022, 0.09), Vector2(0.034, 0.14), Vector2(0.024, 0.19), Vector2(0.03, 0.26),
				Vector2(0.034, 0.33), Vector2(0.0, 0.34)]), 12)
	for sx: float in [-0.43, 0.43]:
		k.box("wood", teak.lightened(0.05), Vector3(sx, 0.3, 0), Vector3(0.055, 0.07, 1.86))
	for sz: float in [-0.92, 0.92]:
		k.box("wood", teak.lightened(0.05), Vector3(0, 0.3, sz), Vector3(0.82, 0.07, 0.055))
	var sheet := Color(0.55, 0.15, 0.2)
	k.blob("fabric", sheet.darkened(0.12), Vector3(0, 0.355, 0), Vector3(0.475, 0.03, 0.965), Basis(), 0.18)   # the sheet's drape
	k.blob("fabric", sheet, Vector3(0, 0.395, 0), Vector3(0.455, 0.055, 0.945), Basis(), 0.22)                 # mattress under it
	for i in 12:   # the print: pale bands with a darker line, across the sheet
		var z := -0.82 + i * 0.15
		k.box("fabric", Color(0.78, 0.55, 0.42), Vector3(0, 0.4505, z), Vector3(0.84, 0.002, 0.035))
		k.box("fabric", sheet.darkened(0.35), Vector3(0, 0.4505, z + 0.05), Vector3(0.84, 0.002, 0.01))
	var check := Color(0.32, 0.27, 0.2)
	k.blob("fabric", check, Vector3(0.0, 0.47, 0.72), Vector3(0.44, 0.032, 0.17), Basis(), 0.3)                # folded blanket
	# D-1539: a fine check, thin lines both ways in two muted colours, kept on the blanket's flat top (five lines and
	# one crossbar sank into its curve at the edges and left one big dark cross in the middle)
	for i in 9:
		var x := -0.32 + i * 0.08
		k.box("fabric", check.darkened(0.22) if i % 2 == 0 else Color(0.38, 0.2, 0.15), Vector3(x, 0.5015, 0.72),
			Vector3(0.007 if i % 2 == 0 else 0.004, 0.002, 0.24))
	for i in 4:
		var z := 0.63 + i * 0.06
		k.box("fabric", check.darkened(0.22) if i % 2 == 0 else Color(0.38, 0.2, 0.15), Vector3(0, 0.5015, z),
			Vector3(0.7, 0.002, 0.007 if i % 2 == 0 else 0.004))
	k.blob("fabric", check.darkened(0.06), Vector3(0.0, 0.468, 0.882), Vector3(0.43, 0.026, 0.02), Basis(), 0.6)   # the fold
	k.blob("fabric", Color(0.85, 0.82, 0.75), Vector3(0, 0.49, -0.75), Vector3(0.3, 0.055, 0.17), Basis(Vector3.UP, 0.06), 0.5)   # pillow
	k.box("fabric", Color(0.75, 0.72, 0.65), Vector3(0, 0.49, -0.75), Vector3(0.62, 0.012, 0.004), Basis(Vector3.UP, 0.06))       # its seam


## D-1347: a steel almirah, front toward +X: a pressed-steel body on a plinth under a cornice, two doors with a gap
## between, pressed panels and louvres up top, piano-style hinges on the outer edges, a chrome bar handle and a lock
## on the right door, a little worn bright at the handle, and a maker's badge.
static func almirah(k: PartKit) -> void:
	var body := Color(0.42, 0.5, 0.46)
	var dark := Color(0.12, 0.13, 0.13)
	var chrome := Color(0.8, 0.8, 0.82)
	k.box("metal_dark", dark, Vector3(0, 0.035, 0), Vector3(0.5, 0.07, 0.84))                    # plinth
	k.box("paint", body, Vector3(0, 0.96, 0), Vector3(0.55, 1.78, 0.9))                          # body
	k.box("paint", body.darkened(0.12), Vector3(0.01, 1.865, 0), Vector3(0.58, 0.035, 0.93))     # cornice
	for s: float in [-1.0, 1.0]:
		var z := s * 0.224
		k.box("paint", body.lightened(0.04), Vector3(0.281, 0.95, z), Vector3(0.012, 1.66, 0.44))  # door
		for y: float in [0.5, 1.2]:   # pressed panels
			k.box("paint", body.lightened(0.07), Vector3(0.289, y, z), Vector3(0.006, 0.6, 0.34))
		for i in 6:   # louvres in the top of each door
			k.box("paint", body.darkened(0.3), Vector3(0.29, 1.58 + i * 0.03, z), Vector3(0.006, 0.008, 0.26))
		for y: float in [0.3, 0.95, 1.6]:   # hinges on the outer edges
			k.cyl("metal", chrome.darkened(0.3), Vector3(0.288, y - 0.05, s * 0.448), Vector3(0.288, y + 0.05, s * 0.448), 0.008, -1.0, 8)
	k.box("metal_dark", dark, Vector3(0.288, 0.95, 0.0), Vector3(0.004, 1.66, 0.006))             # the gap between the doors
	k.tube("chrome", chrome, PackedVector3Array([Vector3(0.288, 0.88, 0.03), Vector3(0.315, 0.9, 0.03), Vector3(0.315, 1.1, 0.03),
		Vector3(0.288, 1.12, 0.03)]), 0.008, 8)                                                     # bar handle
	k.box("paint", body.lightened(0.18), Vector3(0.2885, 1.0, 0.05), Vector3(0.004, 0.3, 0.06))   # rubbed bright by hands
	k.cyl("chrome", chrome, Vector3(0.287, 1.2, 0.035), Vector3(0.296, 1.2, 0.035), 0.014, -1.0, 12)   # lock
	k.box("metal_dark", dark, Vector3(0.2965, 1.2, 0.035), Vector3(0.002, 0.012, 0.003))
	k.box("metal_bright", Color(0.75, 0.68, 0.45), Vector3(0.288, 1.78, 0.0), Vector3(0.004, 0.025, 0.09))   # badge


## D-1348: a PartKit look at `at` in the room, built once per `key`.
func _part(key: String, at: Vector3, build: Callable) -> void:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.position = at
	_world.add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", 40.0, key)


## D-1348: the small table under the window: a sheesham top with a rounded edge (0.9 × 0.5, top at 0.74), an apron,
## four tapered legs, a lower shelf with a folded newspaper on it.
static func table(k: PartKit) -> void:
	var wood := Color(0.36, 0.24, 0.15)
	k.blob("wood", wood, Vector3(0, 0.72, 0), Vector3(0.45, 0.02, 0.25), Basis(), 0.12)            # top
	k.box("wood", wood.darkened(0.15), Vector3(0, 0.675, 0), Vector3(0.82, 0.07, 0.42))            # apron
	for sx: float in [-0.4, 0.4]:
		for sz: float in [-0.2, 0.2]:
			k.lathe("wood", wood.darkened(0.1), Vector3(sx, 0.0, sz), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0),
				Vector2(0.016, 0.0), Vector2(0.019, 0.35), Vector2(0.023, 0.64), Vector2(0.0, 0.7)]), 8)
	k.box("wood", wood.darkened(0.05), Vector3(0, 0.18, 0), Vector3(0.8, 0.018, 0.38))              # shelf
	k.box("fabric", Color(0.8, 0.78, 0.72), Vector3(0.12, 0.196, 0.02), Vector3(0.3, 0.014, 0.22), Basis(Vector3.UP, 0.2))   # newspaper
	for i in 6:
		k.box("fabric", Color(0.35, 0.35, 0.35), Vector3(0.05 + i * 0.025, 0.2035, 0.0), Vector3(0.012, 0.001, 0.15), Basis(Vector3.UP, 0.2))


## D-1348: the blue tin trunk (the stash box): painted steel (0.8 × 0.45, lid top at 0.43) with pressed ribs round it,
## a lid with a lip, brass corner caps, a hasp with a padlock at the front (+Z), side handles, paint chipped at the
## edges.
static func trunk(k: PartKit) -> void:
	var blue := Color(0.12, 0.3, 0.55)
	var brass := Color(0.72, 0.6, 0.32)
	k.box("paint", blue, Vector3(0, 0.19, 0), Vector3(0.8, 0.36, 0.45))                            # box
	k.box("paint", blue.darkened(0.08), Vector3(0, 0.405, 0), Vector3(0.82, 0.05, 0.47))           # lid
	for y: float in [0.08, 0.3]:   # pressed ribs
		k.box("paint", blue.lightened(0.08), Vector3(0, y, 0), Vector3(0.805, 0.02, 0.455))
	for sx: float in [-0.405, 0.405]:
		for sz: float in [-0.23, 0.23]:
			for y: float in [0.02, 0.405]:
				k.box("metal_bright", brass, Vector3(sx, y, sz), Vector3(0.025, 0.05, 0.025))   # corner caps
		k.tube("metal", Color(0.3, 0.3, 0.32), PackedVector3Array([Vector3(sx * 1.03, 0.26, -0.07), Vector3(sx * 1.07, 0.24, -0.06),
			Vector3(sx * 1.07, 0.24, 0.06), Vector3(sx * 1.03, 0.26, 0.07)]), 0.006, 6)     # side handle
	k.box("metal_bright", brass, Vector3(0, 0.36, 0.232), Vector3(0.05, 0.09, 0.006))               # hasp
	k.blob("metal", Color(0.35, 0.35, 0.37), Vector3(0, 0.27, 0.245), Vector3(0.022, 0.026, 0.01), Basis(), 0.4)   # padlock body
	k.tube("chrome", Color(0.8, 0.8, 0.82), PackedVector3Array([Vector3(-0.012, 0.29, 0.245), Vector3(-0.012, 0.32, 0.245),
		Vector3(0.012, 0.32, 0.245), Vector3(0.012, 0.29, 0.245)]), 0.003, 5)                   # shackle
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for i in 9:   # chips where the paint has come off the edges
		var x := rng.randf_range(-0.38, 0.38)
		k.box("metal", Color(0.4, 0.4, 0.42), Vector3(x, 0.43, 0.2351 * (1.0 if i % 2 == 0 else -1.0)), Vector3(rng.randf_range(0.01, 0.03), 0.004, 0.002))


## D-1349: the room door on the wall at x = 0, front toward +X, 0.9 m wide (z ±0.45): a painted wooden frame, a leaf
## with four raised panels, three hinges on the far side, a brass latch handle and a tower bolt, a bit of paint worn
## round the handle, a sticker on the top panel, and the stairwell light leaking along the bottom.
static func door(k: PartKit) -> void:
	var paint := Color(0.17, 0.11, 0.19)
	var frame := Color(0.2, 0.14, 0.11)
	var brass := Color(0.72, 0.6, 0.32)
	for z: float in [-0.5, 0.5]:   # frame jambs
		k.box("paint", frame, Vector3(0.03, 1.06, z), Vector3(0.05, 2.12, 0.08))
	k.box("paint", frame, Vector3(0.03, 2.1, 0), Vector3(0.05, 0.08, 1.08))   # head
	k.box("paint", paint, Vector3(0.025, 1.025, 0), Vector3(0.04, 2.03, 0.9))   # leaf
	# raised panels: two tall at the bottom, two short at the top
	for row: Array in [[0.55, 0.78], [1.55, 0.62]]:
		for z: float in [-0.2, 0.2]:
			k.blob("paint", paint.lightened(0.05), Vector3(0.047, float(row[0]), z), Vector3(0.006, float(row[1]) * 0.5, 0.15), Basis(), 0.15)
			k.box("paint", paint.darkened(0.25), Vector3(0.046, float(row[0]), z), Vector3(0.004, float(row[1]) + 0.03, 0.33))   # shadow line
	k.box("paint", paint, Vector3(0.048, 1.06, 0), Vector3(0.006, 0.12, 0.82))   # lock rail
	for y: float in [0.25, 1.05, 1.8]:   # hinges on the +z side
		k.box("metal_dark", Color(0.25, 0.25, 0.26), Vector3(0.05, y, 0.44), Vector3(0.006, 0.1, 0.05))
		k.cyl("metal_dark", Color(0.25, 0.25, 0.26), Vector3(0.055, y - 0.05, 0.455), Vector3(0.055, y + 0.05, 0.455), 0.008, -1.0, 6)
	# latch handle on the -z side, paint worn round it
	k.box("paint", paint.lightened(0.18), Vector3(0.0465, 1.0, -0.35), Vector3(0.002, 0.2, 0.1))
	k.box("metal_bright", brass, Vector3(0.052, 1.0, -0.35), Vector3(0.006, 0.16, 0.035))
	k.tube("metal_bright", brass, PackedVector3Array([Vector3(0.055, 1.03, -0.35), Vector3(0.09, 1.03, -0.35), Vector3(0.09, 1.03, -0.27)]), 0.008, 6)
	k.blob("metal_dark", Color(0.08, 0.08, 0.08), Vector3(0.055, 0.96, -0.35), Vector3(0.002, 0.011, 0.005), Basis(), 0.5)   # keyhole
	# tower bolt near the top
	k.box("metal_bright", Color(0.75, 0.75, 0.76), Vector3(0.05, 1.92, -0.32), Vector3(0.006, 0.03, 0.16))
	k.cyl("chrome", Color(0.8, 0.8, 0.82), Vector3(0.058, 1.92, -0.4), Vector3(0.058, 1.92, -0.25), 0.007, -1.0, 6)
	k.cyl("chrome", Color(0.8, 0.8, 0.82), Vector3(0.058, 1.92, -0.3), Vector3(0.075, 1.92, -0.3), 0.004, -1.0, 5)
	k.box("metal_bright", Color(0.75, 0.75, 0.76), Vector3(0.05, 1.92, -0.47), Vector3(0.01, 0.03, 0.03))   # keeper on the frame
	# a faded round sticker on the top panel
	k.lathe("paint_matte", Color(0.82, 0.62, 0.2), Vector3(0.0515, 1.62, 0.2), Vector3.RIGHT, PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.001), Vector2(0, 0.001)]), 14)
	k.lathe("paint_matte", Color(0.7, 0.18, 0.12), Vector3(0.0525, 1.62, 0.2), Vector3.RIGHT, PackedVector2Array([Vector2(0, 0), Vector2(0.025, 0), Vector2(0.025, 0.001), Vector2(0, 0.001)]), 12)
	k.box("metal", Color(0.08, 0.07, 0.07), Vector3(0.0, 0.004, 0), Vector3(0.05, 0.008, 0.9))   # threshold


## D-1349: a hanging wall calendar on the wall at x = 0, front toward +X: a nail and string, a wire spiral along
## the top, a picture page (hills, a lake and a sky), and the month page with a red header, seven columns of
## dates with Sundays in red and a few dates ringed in pen. Lower corner curls off the wall.
static func calendar(k: PartKit) -> void:
	var paper := Color(0.92, 0.89, 0.82)
	k.cyl("metal", Color(0.35, 0.35, 0.36), Vector3(0.0, 2.1, 0), Vector3(0.025, 2.1, 0), 0.003, -1.0, 5)   # nail
	k.tube("fabric", Color(0.75, 0.7, 0.6), PackedVector3Array([Vector3(0.02, 2.09, 0), Vector3(0.015, 2.02, -0.1)]), 0.0015, 4, false)
	k.tube("fabric", Color(0.75, 0.7, 0.6), PackedVector3Array([Vector3(0.02, 2.09, 0), Vector3(0.015, 2.02, 0.1)]), 0.0015, 4, false)
	k.box("paint_matte", paper, Vector3(0.012, 1.75, 0), Vector3(0.004, 0.54, 0.36))   # backing sheet
	for i in 14:   # spiral binding
		k.torus("chrome", Color(0.7, 0.7, 0.72), Vector3(0.016, 2.015, -0.15 + i * 0.023), Vector3(0, 0, 1), 0.008, 0.0012, 8, 4)
	# picture: sky, far hills, near hills, a lake
	k.box("paint_matte", Color(0.55, 0.68, 0.82), Vector3(0.0145, 1.94, 0), Vector3(0.001, 0.11, 0.33))
	k.box("paint_matte", Color(0.35, 0.45, 0.5), Vector3(0.015, 1.9, -0.06), Vector3(0.001, 0.05, 0.2), Basis(Vector3.RIGHT, 0.25))
	k.box("paint_matte", Color(0.25, 0.4, 0.22), Vector3(0.0155, 1.88, 0.07), Vector3(0.001, 0.05, 0.22), Basis(Vector3.RIGHT, -0.2))
	k.box("paint_matte", Color(0.3, 0.5, 0.62), Vector3(0.0158, 1.86, 0), Vector3(0.001, 0.02, 0.33))
	# month page
	k.box("paint_matte", Color(0.72, 0.16, 0.12), Vector3(0.0145, 1.81, 0), Vector3(0.001, 0.04, 0.33))   # header
	for i in 5:
		k.box("paint_matte", Color(0.95, 0.92, 0.85), Vector3(0.0155, 1.81, -0.06 + i * 0.03), Vector3(0.001, 0.012, 0.02))   # month name
	for r in 5:
		for c in 7:
			var col := Color(0.7, 0.15, 0.12) if c == 0 else Color(0.15, 0.15, 0.16)
			k.box("paint_matte", col, Vector3(0.0145, 1.76 - r * 0.05, -0.135 + c * 0.045), Vector3(0.001, 0.016, 0.018))
	for d: Vector2i in [Vector2i(1, 3), Vector2i(3, 5), Vector2i(4, 2)]:   # dates ringed in blue pen
		k.torus("paint_matte", Color(0.1, 0.2, 0.6), Vector3(0.0155, 1.76 - d.x * 0.05, -0.135 + d.y * 0.045), Vector3.RIGHT, 0.017, 0.0012, 12, 3)
	# the lower corner curls away from the wall
	k.box("paint_matte", paper.darkened(0.08), Vector3(0.03, 1.5, 0.15), Vector3(0.003, 0.05, 0.06), Basis(Vector3.UP, 0.5) * Basis(Vector3.FORWARD, 0.2))


## D-1350: what stands on the table (origin on the table top, centre of it): a three-tier steel tiffin carrier with its
## side clamp and handle, a steel tumbler, and a table lamp (weighted base, switch, stem, bulb holder and the shade's wire rim;
## the lit cloth shade itself is added by the room).
static func table_things(k: PartKit) -> void:
	var steel := Color(0.78, 0.8, 0.82)
	for i in 3:   # tiffin tiers, each with a rolled rim
		var y0 := i * 0.085
		k.lathe("cast", steel, Vector3(0.25, y0, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.068, 0.0),
			Vector2(0.075, 0.01), Vector2(0.075, 0.07), Vector2(0.079, 0.078), Vector2(0.074, 0.082), Vector2(0.0, 0.082)]), 18)
	k.lathe("cast", steel, Vector3(0.25, 0.255, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.077, 0.0),
		Vector2(0.06, 0.02), Vector2(0.0, 0.025)]), 18)   # domed lid
	for sz: float in [-1.0, 1.0]:   # the carrier's side bars and clamp
		k.box("cast", steel.darkened(0.1), Vector3(0.25, 0.15, sz * 0.082), Vector3(0.016, 0.3, 0.004))
	k.tube("cast", steel.darkened(0.1), PackedVector3Array([Vector3(0.25, 0.3, -0.082), Vector3(0.25, 0.34, -0.05),
		Vector3(0.25, 0.345, 0.0), Vector3(0.25, 0.34, 0.05), Vector3(0.25, 0.3, 0.082)]), 0.004, 6)
	k.cyl("polymer", Color(0.1, 0.1, 0.1), Vector3(0.25, 0.343, -0.03), Vector3(0.25, 0.343, 0.03), 0.009, -1.0, 8)   # handle grip
	k.lathe("cast", steel, Vector3(0.07, 0.0, 0.1), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0),
		Vector2(0.036, 0.1), Vector2(0.034, 0.1), Vector2(0.028, 0.004), Vector2(0.0, 0.004)]), 16, 0.0, false)   # tumbler
	# lamp, centred 0.25 m left of the table centre
	var black := Color(0.08, 0.08, 0.08)
	k.lathe("paint", black, Vector3(-0.25, 0.0, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.065, 0.0),
		Vector2(0.065, 0.012), Vector2(0.045, 0.028), Vector2(0.012, 0.032), Vector2(0.0, 0.032)]), 18)
	k.box("polymer", Color(0.6, 0.58, 0.5), Vector3(-0.25, 0.022, 0.045), Vector3(0.018, 0.008, 0.012))   # switch
	k.cyl("metal_bright", Color(0.72, 0.6, 0.32), Vector3(-0.25, 0.03, 0), Vector3(-0.25, 0.3, 0), 0.007, -1.0, 8)
	k.cyl("metal_dark", Color(0.2, 0.2, 0.2), Vector3(-0.25, 0.28, 0), Vector3(-0.25, 0.33, 0), 0.016, -1.0, 10)   # bulb holder
	k.torus("metal_dark", Color(0.3, 0.25, 0.2), Vector3(-0.25, 0.29, 0), Vector3.UP, 0.082, 0.002, 24, 4)
	k.tube("rubber", black, PackedVector3Array([Vector3(-0.25, 0.01, -0.06), Vector3(-0.27, 0.0, -0.15), Vector3(-0.35, 0.0, -0.2),
		Vector3(-0.42, -0.02, -0.25)]), 0.003, 5, false)   # flex over the back edge


## D-1350: the ceiling fan, built round the spinning node (motor at the origin): a cream motor housing with a trim
## band, three blade irons and long pitched blades with rounded tips, plus a cap under the motor.
static func ceiling_fan(k: PartKit) -> void:
	var cream := Color(0.66, 0.62, 0.54)
	k.lathe("paint", cream, Vector3(0, -0.07, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0),
		Vector2(0.1, 0.03), Vector2(0.11, 0.06), Vector2(0.1, 0.1), Vector2(0.06, 0.13), Vector2(0.025, 0.14), Vector2(0.0, 0.14)]), 20)
	k.torus("metal_bright", Color(0.7, 0.6, 0.38), Vector3(0, -0.01, 0), Vector3.UP, 0.111, 0.005, 24, 5)   # trim band
	k.lathe("paint", cream.darkened(0.1), Vector3(0, -0.1, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.005),
		Vector2(0.04, 0.03), Vector2(0.0, 0.03)]), 14)   # bottom cap
	for i in 3:
		var a := i * TAU / 3.0
		var dir := Vector3(cos(a), 0, -sin(a))
		k.push(Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)).orthonormalized(), Vector3.ZERO))
		k.box("metal", Color(0.5, 0.48, 0.45), Vector3(0.15, -0.03, 0), Vector3(0.12, 0.008, 0.03))   # blade iron
		k.bolt(Vector3(0.2, -0.025, 0.008), Vector3.UP, 0.004)
		k.bolt(Vector3(0.2, -0.025, -0.008), Vector3.UP, 0.004)
		k.push(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0.0, -0.036, 0)))   # blade pitch
		k.box("paint", cream, Vector3(0.48, 0.0, 0), Vector3(0.56, 0.006, 0.11))
		k.blob("paint", cream, Vector3(0.76, 0.0, 0), Vector3(0.025, 0.003, 0.055), Basis(), 0.5)   # rounded tip
		k.pop()
		k.pop()


## D-1350: the tube light on the back wall above the window (origin on the wall surface at the ceiling): a steel
## batten with end caps and a starter, a brown wire running up to the ceiling. The glowing tube is added by the room.
static func tube_batten(k: PartKit) -> void:
	var white := Color(0.85, 0.85, 0.82)
	k.box("paint", white, Vector3(0, -0.18, 0.04), Vector3(1.2, 0.05, 0.045))
	for sx: float in [-0.585, 0.585]:
		k.box("polymer", white.darkened(0.15), Vector3(sx, -0.18, 0.08), Vector3(0.03, 0.06, 0.05))   # lamp holders
	k.cyl("polymer", Color(0.75, 0.75, 0.7), Vector3(0.45, -0.155, 0.04), Vector3(0.45, -0.155, 0.075), 0.012, -1.0, 8)   # starter
	k.tube("rubber", Color(0.3, 0.2, 0.15), PackedVector3Array([Vector3(-0.6, -0.16, 0.02), Vector3(-0.66, -0.12, 0.012),
		Vector3(-0.66, 0.0, 0.012)]), 0.003, 5, false)


## D-1350: the wall clock on the right wall (origin on the wall surface, face toward -X): a dark plastic rim, a cream
## face with hour marks (the 12/3/6/9 marks heavier), a centre boss and a red second hand stopped at the 6.
static func wall_clock(k: PartKit) -> void:
	k.lathe("plastic_gloss", Color(0.15, 0.13, 0.12), Vector3.ZERO, Vector3.LEFT, PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.165, 0.0), Vector2(0.17, 0.02), Vector2(0.165, 0.035), Vector2(0.15, 0.035), Vector2(0.148, 0.022), Vector2(0.0, 0.022)]), 32)
	k.lathe("paint_matte", Color(0.92, 0.9, 0.84), Vector3(-0.023, 0, 0), Vector3.LEFT, PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.148, 0.0)]), 32)
	for i in 12:
		var a := i * TAU / 12.0
		var heavy := i % 3 == 0
		var p := Vector3(-0.0235, cos(a) * 0.125, sin(a) * 0.125)
		k.box("paint_matte", Color(0.08, 0.08, 0.08), p, Vector3(0.001, 0.024 if heavy else 0.014, 0.007 if heavy else 0.004),
			Basis(Vector3.RIGHT, -a))
	k.cyl("metal_dark", Color(0.1, 0.1, 0.1), Vector3(-0.023, 0, 0), Vector3(-0.04, 0, 0), 0.007, -1.0, 8)
	k.box("paint_matte", Color(0.75, 0.1, 0.08), Vector3(-0.039, -0.06, 0), Vector3(0.001, 0.13, 0.0025))   # second hand


## D-1351: the fan's downrod (origin on the ceiling): a cup-shaped canopy over the hook, a painted rod down to the
## motor (which hangs 0.35 m below the ceiling) and the shackle pin through the top.
static func fan_rod(k: PartKit) -> void:
	var cream := Color(0.66, 0.62, 0.54)
	k.lathe("paint", cream, Vector3.ZERO, Vector3.DOWN, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.065, 0.0),
		Vector2(0.06, 0.03), Vector2(0.03, 0.07), Vector2(0.0, 0.07)]), 18)
	k.cyl("paint", cream, Vector3(0, -0.06, 0), Vector3(0, -0.27, 0), 0.0125, -1.0, 10)
	k.cyl("metal_dark", Color(0.25, 0.25, 0.25), Vector3(-0.02, -0.09, 0), Vector3(0.02, -0.09, 0), 0.003, -1.0, 5)
	k.lathe("paint", cream.darkened(0.1), Vector3(0, -0.24, 0), Vector3.DOWN, PackedVector2Array([Vector2(0.015, 0.0), Vector2(0.03, 0.04),
		Vector2(0.03, 0.045), Vector2(0.0, 0.045)]), 14)   # collar onto the motor


## D-1351: the window (origin at its centre on the wall surface, room toward +Z, opening `win`): a green-painted
## wooden frame with a rebate and a centre mullion, a concrete sill inside with a chipped edge, an iron grille of
## round bars through two flat rails (paint flaking to rust at the joints).
static func window_frame(k: PartKit, win: Vector2) -> void:
	var green := Color(0.16, 0.32, 0.24)
	var w := win.x / 2.0
	var h := win.y / 2.0
	for sx: float in [-1.0, 1.0]:
		k.box("paint", green, Vector3(sx * (w - 0.03), 0, -0.02), Vector3(0.07, win.y, 0.1))         # jambs
		k.box("paint", green.lightened(0.05), Vector3(sx * (w - 0.005), 0, 0.035), Vector3(0.03, win.y + 0.06, 0.012))   # architrave
		k.box("paint", green, Vector3(0, sx * (h - 0.03), -0.02), Vector3(win.x, 0.07, 0.1))        # head/sill frame
	k.box("paint", green.lightened(0.05), Vector3(0, h - 0.005, 0.035), Vector3(win.x + 0.06, 0.03, 0.012))
	k.box("paint", green, Vector3(0, 0, -0.035), Vector3(0.05, win.y - 0.1, 0.06))                    # mullion
	k.box("paint", green.darkened(0.2), Vector3(0, 0.1, -0.06), Vector3(win.x - 0.1, 0.035, 0.03))      # glazing bar
	k.box("raw", Color(0.5, 0.5, 0.47), Vector3(0, -h - 0.02, 0.04), Vector3(win.x + 0.14, 0.04, 0.12))   # sill
	k.box("raw", Color(0.4, 0.4, 0.38), Vector3(0.3, -h - 0.035, 0.098), Vector3(0.08, 0.012, 0.008))    # chipped edge
	var iron := Color(0.1, 0.1, 0.1)
	var rust := Color(0.32, 0.16, 0.08)
	for y: float in [-h * 0.55, h * 0.55]:
		k.box("metal_dark", iron, Vector3(0, y, 0.03), Vector3(win.x - 0.06, 0.03, 0.008))         # flat rails
	for i in 5:
		var x := -0.48 + i * 0.24
		k.cyl("metal_dark", iron, Vector3(x, -h + 0.03, 0.03), Vector3(x, h - 0.03, 0.03), 0.008, -1.0, 8)
		for y: float in [-h * 0.55, h * 0.55]:
			k.blob("cast", rust, Vector3(x, y, 0.035), Vector3(0.009, 0.011, 0.003), Basis(), 0.5)


## D-1351: a peg on the wall at x = 0 (room toward +X) with a shirt on a hanger and a towel thrown over it.
static func clothes_hook(k: PartKit) -> void:
	k.cyl("wood", Color(0.3, 0.2, 0.13), Vector3(0.0, 1.85, 0), Vector3(0.07, 1.87, 0), 0.012, -1.0, 8)   # peg
	k.tube("chrome", Color(0.7, 0.7, 0.72), PackedVector3Array([Vector3(0.06, 1.86, 0), Vector3(0.05, 1.89, 0),
		Vector3(0.05, 1.82, 0.0)]), 0.002, 5, false)
	k.tube("plastic_gloss", Color(0.6, 0.5, 0.35), PackedVector3Array([Vector3(0.05, 1.79, -0.2), Vector3(0.05, 1.82, 0.0),
		Vector3(0.05, 1.79, 0.2)]), 0.006, 6)   # hanger
	var shirt := Color(0.32, 0.36, 0.24)
	k.blob("cloth", shirt, Vector3(0.055, 1.5, 0.0), Vector3(0.03, 0.3, 0.2), Basis(), 0.25)            # body
	k.blob("cloth", shirt.darkened(0.08), Vector3(0.06, 1.74, 0.0), Vector3(0.028, 0.05, 0.07), Basis(), 0.4)   # collar
	for sz: float in [-1.0, 1.0]:
		k.blob("cloth", shirt.darkened(0.05), Vector3(0.06, 1.55, sz * 0.21), Vector3(0.025, 0.2, 0.045), Basis(Vector3.RIGHT, sz * 0.12), 0.3)   # sleeves
	for i in 5:
		k.lathe("plastic_gloss", Color(0.85, 0.82, 0.75), Vector3(0.087, 1.66 - i * 0.08, 0.0), Vector3.RIGHT, PackedVector2Array([Vector2(0, 0), Vector2(0.005, 0), Vector2(0.005, 0.002), Vector2(0, 0.002)]), 8)   # buttons
	k.box("cloth", shirt.darkened(0.15), Vector3(0.085, 1.5, 0.0), Vector3(0.002, 0.56, 0.008))   # placket
	var towel := Color(0.75, 0.35, 0.28)
	k.blob("cloth", towel, Vector3(0.09, 1.55, 0.08), Vector3(0.018, 0.28, 0.1), Basis(Vector3.RIGHT, 0.06), 0.2)
	for i in 3:
		k.box("cloth", Color(0.9, 0.85, 0.75), Vector3(0.108, 1.38 + i * 0.03, 0.08), Vector3(0.002, 0.01, 0.19))   # woven stripes


## D-1351: a pair of blue rubber chappals by the door (origin between them on the floor): thick soles worn down at
## the heel, a lighter footbed, and V straps.
static func chappals(k: PartKit) -> void:
	for i in 2:
		var off := Vector3(-0.07 + i * 0.14, 0, 0.02 * i)
		var yaw := Basis(Vector3.UP, -0.1 + i * 0.25)
		k.push(Transform3D(yaw, off))
		k.blob("rubber", Color(0.12, 0.2, 0.45), Vector3(0, 0.008, 0), Vector3(0.048, 0.008, 0.13), Basis(), 0.25)   # sole
		k.blob("rubber", Color(0.85, 0.85, 0.82), Vector3(0, 0.0165, 0), Vector3(0.044, 0.0015, 0.125), Basis(), 0.25)   # footbed
		k.tube("rubber", Color(0.12, 0.2, 0.45), PackedVector3Array([Vector3(-0.042, 0.017, 0.02), Vector3(-0.03, 0.045, -0.03),
			Vector3(0.0, 0.03, -0.075)]), 0.006, 6)
		k.tube("rubber", Color(0.12, 0.2, 0.45), PackedVector3Array([Vector3(0.042, 0.017, 0.02), Vector3(0.03, 0.045, -0.03),
			Vector3(0.0, 0.03, -0.075)]), 0.006, 6)
		k.pop()


## D-1352: the lane's tea stall (origin on the ground at the counter's centre, customers on +Z): a plank counter
## with a steel top, a kerosene stove with a dented aluminium kettle and a milk pan, glass jars of rusk, a stack of
## small tea glasses on a tray, a blue tarp awning sagging between bamboo poles, the bulb's flex and holder, and a
## plank bench on bricks in front.
static func chai_stall(k: PartKit) -> void:
	var wood := Color(0.4, 0.27, 0.16)
	var steel := Color(0.7, 0.71, 0.72)
	var alu := Color(0.68, 0.68, 0.66)
	for i in 6:   # front planks, each a slightly different shade
		k.box("wood", wood.darkened(0.05 * (i % 3)), Vector3(-0.92 + i * 0.368, 0.47, 0.34), Vector3(0.36, 0.94, 0.025))
	k.box("wood", wood.darkened(0.2), Vector3(0, 0.47, 0), Vector3(2.2, 0.94, 0.66))       # carcass
	k.box("cast", steel, Vector3(0, 0.955, 0.0), Vector3(2.24, 0.03, 0.74))                  # steel top
	k.box("wood", wood.darkened(0.3), Vector3(0, 0.05, 0.33), Vector3(2.2, 0.1, 0.03))       # kick board
	# stove and kettle
	k.cyl("metal_dark", Color(0.15, 0.15, 0.15), Vector3(0.4, 0.97, 0), Vector3(0.4, 1.06, 0), 0.11, -1.0, 14)
	k.torus("metal_dark", Color(0.2, 0.2, 0.2), Vector3(0.4, 1.07, 0), Vector3.UP, 0.09, 0.008, 16, 5)   # pan support
	k.lathe("cast", alu, Vector3(0.4, 1.075, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0),
		Vector2(0.125, 0.06), Vector2(0.12, 0.16), Vector2(0.07, 0.22), Vector2(0.03, 0.235), Vector2(0.0, 0.24)]), 18)
	k.tube("cast", alu, PackedVector3Array([Vector3(0.5, 1.13, 0.05), Vector3(0.56, 1.2, 0.08), Vector3(0.6, 1.26, 0.1)]),
		[0.022, 0.014, 0.008], 8)   # spout
	k.tube("cast", alu.darkened(0.2), PackedVector3Array([Vector3(0.3, 1.27, 0), Vector3(0.4, 1.36, 0), Vector3(0.5, 1.27, 0)]), 0.006, 6)
	k.blob("cast", alu.darkened(0.1), Vector3(0.33, 1.16, 0.11), Vector3(0.02, 0.03, 0.01), Basis(), 0.5)   # dent
	k.lathe("cast", alu, Vector3(0.75, 0.97, -0.05), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0),
		Vector2(0.1, 0.09), Vector2(0.095, 0.09), Vector2(0.085, 0.004), Vector2(0.0, 0.004)]), 16, 0.0, false)   # milk pan
	k.cyl("wood", wood.darkened(0.3), Vector3(0.84, 1.03, -0.05), Vector3(1.0, 1.05, -0.05), 0.01, -1.0, 6)
	# rusk jars with lids
	for i in 3:
		var x := -0.85 + i * 0.2
		k.lathe("plastic_gloss", Color(0.78, 0.82, 0.8), Vector3(x, 0.97, -0.15), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0),
			Vector2(0.075, 0.0), Vector2(0.08, 0.18), Vector2(0.05, 0.21), Vector2(0.0, 0.21)]), 14)
		k.box("raw", Color(0.75, 0.55, 0.3), Vector3(x, 1.05, -0.15), Vector3(0.1, 0.12, 0.1))   # rusk inside
		k.lathe("plastic_gloss", [Color(0.8, 0.2, 0.15), Color(0.2, 0.5, 0.25), Color(0.9, 0.7, 0.2)][i], Vector3(x, 1.18, -0.15),
			Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.055, 0.03), Vector2(0.0, 0.03)]), 12)
	# tray of small glasses
	k.box("cast", steel, Vector3(-0.15, 0.975, 0.18), Vector3(0.36, 0.012, 0.24))
	for i in 8:
		var gx := -0.28 + (i % 4) * 0.085
		var gz := 0.13 + (i / 4) * 0.09
		k.lathe("plastic_gloss", Color(0.82, 0.85, 0.82), Vector3(gx, 0.98, gz), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0),
			Vector2(0.022, 0.0), Vector2(0.028, 0.085), Vector2(0.026, 0.085), Vector2(0.02, 0.004), Vector2(0.0, 0.004)]), 10, 0.0, false)
	# bamboo poles and a sagging tarp
	var bamboo := Color(0.55, 0.45, 0.28)
	for sx: float in [-1.15, 1.15]:
		for sz: float in [-0.4, 0.75]:
			k.cyl("wood", bamboo, Vector3(sx, 0.0, sz), Vector3(sx, 2.3 if sz < 0.0 else 2.15, sz), 0.03, -1.0, 8)
			for y: float in [0.6, 1.3, 1.9]:
				k.torus("wood", bamboo.darkened(0.2), Vector3(sx, y, sz), Vector3.UP, 0.031, 0.006, 8, 4)   # knots
	var rows := []
	for zi in 5:
		var z := -0.5 + zi * 0.33
		var row := []
		for xi in 9:
			var x := -1.25 + xi * 0.3125
			var sag := 0.09 * sin(PI * xi / 8.0) * sin(PI * zi / 4.0)
			row.append(Vector3(x, 2.32 - (z + 0.5) * 0.12 - sag, z))
		rows.append(row)
	_sheet(k, "cloth", Color(0.12, 0.3, 0.55), rows)
	k.tube("rubber", Color(0.1, 0.1, 0.1), PackedVector3Array([Vector3(0.0, 2.22, 0.2), Vector3(0.0, 2.12, 0.2)]), 0.004, 5, false)
	k.cyl("polymer", Color(0.15, 0.15, 0.15), Vector3(0.0, 2.08, 0.2), Vector3(0.0, 2.12, 0.2), 0.016, -1.0, 8)
	# bench on bricks in front
	for sx: float in [-0.7, 0.3]:
		for j in 2:
			k.box("raw", Color(0.5, 0.25, 0.18), Vector3(sx, 0.04 + j * 0.08, 1.0), Vector3(0.22, 0.075, 0.11))
	k.box("wood", wood.lightened(0.05), Vector3(-0.2, 0.2, 1.0), Vector3(1.4, 0.04, 0.24))


## A double-sided sheet through rows of points (rows × columns), for cloth like the stall's tarp (D-1352).
static func _sheet(k: PartKit, bucket: String, col: Color, rows: Array) -> void:
	k.grid(bucket, col, rows, false, false, func(_m: Vector3) -> Vector3: return Vector3.UP)
	k.grid(bucket, col.darkened(0.25), rows, false, false, func(_m: Vector3) -> Vector3: return Vector3.DOWN)


## D-1352: the lane's dressing (origin at the lane's centre): open drains along both walls with stone edges and
## slabs across them, overhead cables sagging from wall to wall with a junction box, and a few bricks and a crate.
static func lane_dressing(k: PartKit) -> void:
	var stone := Color(0.42, 0.41, 0.38)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 3.6
		k.box("raw", stone, Vector3(x - sx * 0.2, 0.04, 0), Vector3(0.1, 0.1, 14.0))             # kerb stone
		k.box("raw", Color(0.06, 0.07, 0.06), Vector3(x, -0.02, 0), Vector3(0.3, 0.02, 14.0))      # dark water in the drain
		for z: float in [-5.5, -1.0, 3.5]:
			k.box("raw", stone.darkened(0.1), Vector3(x, 0.02, z), Vector3(0.5, 0.05, 0.6))          # slab over it
	var cable := Color(0.05, 0.05, 0.05)
	for i in 4:
		var z := -6.0 + i * 3.2
		var pts := PackedVector3Array()
		for j in 9:
			var t := j / 8.0
			pts.append(Vector3(lerpf(-3.85, 3.85, t), 5.2 - 0.12 * i - 0.5 * sin(PI * t), z + 0.4 * t))
		k.tube("rubber", cable, pts, 0.008, 5, false)
	k.box("polymer", Color(0.4, 0.4, 0.38), Vector3(-3.78, 4.6, -2.6), Vector3(0.12, 0.3, 0.22))   # junction box
	for j in 5:
		k.box("raw", Color(0.5, 0.25, 0.18), Vector3(3.2 + (j % 2) * 0.05, 0.04 + j * 0.075, 1.8), Vector3(0.22, 0.07, 0.11), Basis(Vector3.UP, j * 0.3))
	k.box("wood", Color(0.5, 0.4, 0.25), Vector3(3.1, 0.2, 2.6), Vector3(0.5, 0.4, 0.4), Basis(Vector3.UP, 0.3))   # crate


## The phone on the bed with its charger (D-1452; origin on the mattress under the phone, the phone's long side
## along z): a rounded black slab with a thin bezel lip, a camera bump showing at the edge, side buttons and the USB
## socket, and the cable running out of it across the sheet, over the bed's edge and down towards the wall socket.
static func phone(k: PartKit) -> void:
	k.blob("plastic_gloss", Color(0.05, 0.05, 0.06), Vector3(0, 0.006, 0), Vector3(0.0375, 0.006, 0.0775), Basis.IDENTITY, 0.18)
	k.box("metal", Color(0.2, 0.2, 0.22), Vector3(0, 0.0115, 0), Vector3(0.07, 0.001, 0.148))   # bezel lip
	k.box("metal", Color(0.25, 0.25, 0.27), Vector3(0.0378, 0.007, -0.03), Vector3(0.002, 0.003, 0.03))   # volume
	k.box("metal", Color(0.25, 0.25, 0.27), Vector3(0.0378, 0.007, 0.01), Vector3(0.002, 0.003, 0.015))   # power
	k.box("plastic_gloss", Color(0.02, 0.02, 0.02), Vector3(0, 0.006, 0.0778), Vector3(0.01, 0.003, 0.002))   # socket
	var white := Color(0.88, 0.88, 0.86)
	k.box("plastic_gloss", white, Vector3(0, 0.006, 0.086), Vector3(0.011, 0.006, 0.016))   # the plug
	k.tube("rubber", white, PackedVector3Array([Vector3(0, 0.005, 0.094), Vector3(0.01, 0.004, 0.16), Vector3(0.14, 0.004, 0.2),
		Vector3(0.36, 0.004, 0.14), Vector3(0.52, 0.004, 0.1), Vector3(0.6, -0.005, 0.09), Vector3(0.635, -0.06, 0.09),
		Vector3(0.645, -0.25, 0.1), Vector3(0.66, -0.445, 0.14)]), 0.0022, 6)
