class_name IntroScene
extends Node3D
## The first launch, "3:17" (DR-001 call + window, DR-003 run + reveal + title; L-10a). Text-authored stand-in art:
## the beats, choices, seeded details and progress are real; the look gets better with the realism work.
##   CALL (≤16 s) → VOICE (6 s) → WINDOW (12 s, look around) → BLACKOUT (8 s) → RUN (playable) → REVEAL (8 s) → TITLE
## Skip (top corner, from the first second) jumps to the title. Later launches get the 5-second version: rooftop,
## clock tower, title, button — usable at once. Settings → Replay intro sets `replay` for the full version again.
## ENTER THE NIGHT saves "title", tells the server (intro_progress_set) when signed in, and opens the lobby, where
## the age check and terms come first (DR-004, already built). Offline it all still works.

enum Beat { CALL, VOICE, WINDOW, BLACKOUT, RUN, REVEAL, TITLE }
const BEAT_IDS := ["call", "voice", "window", "blackout", "run", "reveal", "title"]
const LENGTH := [16.0, 6.0, 12.0, 8.0, 1.0e9, 8.0, 1.0e9]
const ESCALATE_S := 8.0              ## the ringing grows (DR-001 AC4)
const RING_EVERY_S := 1.4
const IDLE_GLOW_S := 4.0             ## DR-003 AC3
const IDLE_GUIDE_S := 8.0
const GYRO_DEAD_ZONE := 0.05         ## rad/s (DR-001 AC6)
const NOTICE_S := 1.0                ## looking at the window number this long = noticed (AC8)
const TOWER_LINE_S := 2.0
const ROOM_Y := 9.0                  ## the chawl room is on the third floor
const ROOF_Y := 13.0
const ROOF_EDGE_Z := 19.0
const EYE := Vector3(0, ROOM_Y + 1.6, -1.1)
const TOWER_TOP := Vector3(-18, 42, -95)
const LOBBY := "res://game/scenes/boot/boot.tscn"

static var replay := false           ## Settings → Replay intro
static var shown_this_run := false   ## the lobby opens the intro once per app start

var full := true
var beat := Beat.CALL
var beat_t := 0.0
var seed_hex := ""
var info := {}
var answered := false
var declines := 0
var noticed := false
var suv_seen := false
var lightning := false
var tower_line := false
var with_backend := true             ## tests: false
var api = SocialApi.new()
var yaw := 0.0
var pitch := 0.0
var player: PlayerBody
var controller: LocalInput
var touch: TouchControls
var caption := ""

var _ui: CanvasLayer
var _call: Control
var _call_bg: ColorRect
var _caller: CallerRing
var _slider: HSlider
var _caption_label: Label
var _skip: Button
var _title: Control
var _title_col: VBoxContainer
var _royal: RoyalBackdrop
var _theme: AudioStreamPlayer
var _cam: Camera3D
var _flash: DirectionalLight3D
var _blocks: Array[ShaderMaterial] = []
var _lamps: Array = []
var _env: Environment
var _road: ShaderMaterial
var _roof: ShaderMaterial
var _glass: ShaderMaterial
var _skyline: ShaderMaterial
var _tube_mat: StandardMaterial3D
var _tower_light: OmniLight3D
var _neon: Label3D
var _neon_light: OmniLight3D
var _neon_block := -1
var _fan: Node3D
var _rain_fx: GPUParticles3D
var _flash_v := 0.0
var _next_strike := 2.5
var reduced := false                 ## Settings → Reduced motion and flashes
var _frame_label: Label3D
var _suv: Node3D
var _suv_light: SpotLight3D
var _tube: OmniLight3D
var _footprints: Array[Node3D] = []
var _rig: CameraRig
var _ring_t := 0.0
var _look_frame := 0.0
var _look_tower := 0.0
var _idle := 0.0
var _last_pos := Vector3.INF
var _reveal_from := Transform3D()
var _audio: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _ring: AudioStreamWAV


func _ready() -> void:
	shown_this_run = true
	reduced = Settings.reduced_motion()
	full = replay or IntroSeed.should_play_full()
	replay = false
	seed_hex = IntroSeed.local_seed()
	info = IntroSeed.details(seed_hex)
	_build_world()
	_build_ui()
	_audio = AudioStreamPlayer.new()
	add_child(_audio)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)
	_rain = AudioStreamPlayer.new()
	_rain.stream = SoundBank.rain_loop
	_rain.volume_db = -8.0
	add_child(_rain)
	_rain.play()
	_ring = SoundBank._make(0.5, func(t: float) -> float: return (sin(TAU * 440.0 * t) + sin(TAU * 480.0 * t)) * 0.18 * minf(1.0, (0.5 - t) * 20.0))
	if with_backend:
		_bootstrap.call_deferred()
	print("AFTERHOURS intro: %s" % ("full" if full else "short"))
	if full:
		goto(Beat.CALL)
	else:
		goto(Beat.TITLE)


# ---------------------------------------------------------------- beats

func goto(b: Beat) -> void:
	beat = b
	beat_t = 0.0
	_call.visible = b == Beat.CALL
	_title.visible = b == Beat.TITLE
	_skip.visible = full and b < Beat.TITLE
	match b:
		Beat.VOICE:
			var line := VoiceLines.stream("intro_caller_1") if answered else null
			if line:
				_voice.stream = line
				_voice.bus = VoiceLines.phone_bus()
				_voice.play()
			_say(UiKit.t("Suno… don't hang up. The clock stopped at 3:17. They're looking for you. Look outside.") if answered
				else UiKit.t("(The phone stops ringing. Outside, the city is waiting.)"))
		Beat.WINDOW:
			_cam.current = true
			_say(UiKit.t("Look outside. Tilt the phone or drag to look around."))
		Beat.BLACKOUT:
			_say("")
			strike()                                  # the storm takes the power
			_suv.visible = true
		Beat.RUN:
			_say(UiKit.t("Move."))
			_spawn_player()
		Beat.REVEAL:
			_say("")
			_reveal_from = _cam.global_transform
			if player:
				_reveal_from = Transform3D(Basis.looking_at(-player.global_transform.basis.z), player.global_position + Vector3(0, 1.6, 0))
				_reveal_from = _reveal_from.translated(player.global_transform.basis.z * 2.6 + Vector3(0, 0.4, 0))
			if touch:
				touch.enabled = false
				touch.release_all()
				touch.visible = false
			_cam.current = true
		Beat.TITLE:
			_say("")
			_place_title_camera()
			_show_royal()
			if touch:
				touch.visible = false
				touch.enabled = false
			if full:
				IntroSeed.save_progress({"beat": "title"})


func _process(delta: float) -> void:
	beat_t += delta
	match beat:
		Beat.CALL: _tick_call(delta)
		Beat.WINDOW: _tick_window(delta)
		Beat.BLACKOUT: _tick_blackout()
		Beat.RUN: _tick_run(delta)
		Beat.REVEAL: _tick_reveal()
	if beat_t >= LENGTH[beat] and beat < Beat.TITLE:
		_next()
	_tick_atmosphere(delta)


func _next() -> void:
	match beat:
		Beat.CALL: goto(Beat.VOICE)                    # 16 s without a touch: it plays on as a film (AC4)
		Beat.VOICE: goto(Beat.WINDOW)
		Beat.WINDOW: goto(Beat.BLACKOUT)
		Beat.BLACKOUT: goto(Beat.RUN)
		Beat.REVEAL: goto(Beat.TITLE)


# ---------------------------------------------------------------- CALL (DR-001 steps 1–2)

func _tick_call(delta: float) -> void:
	_ring_t -= delta
	var loud := beat_t >= ESCALATE_S
	if _ring_t <= 0.0:
		_ring_t = RING_EVERY_S * (0.7 if loud else 1.0)
		_audio.stream = _ring
		_audio.volume_db = 0.0 if loud else -8.0
		_audio.play()
		Haptics.buzz(500 if loud else 350, 0.8 if loud else 0.5)
	# The screen pulses with the ring; with Haptics off this is the visual stand-in for the vibration (AC10).
	var pulse := (sin(beat_t * TAU / RING_EVERY_S) * 0.5 + 0.5) * (0.22 if loud else 0.1)
	(_call_bg.material as ShaderMaterial).set_shader_parameter("pulse", pulse * 4.0)
	_caller.beat = fmod(beat_t, RING_EVERY_S) / RING_EVERY_S


func answer() -> void:
	if beat != Beat.CALL:
		return
	answered = true
	IntroSeed.save_progress({"beat": "voice", "answered": true})
	goto(Beat.VOICE)


func decline() -> void:
	if beat != Beat.CALL:
		return
	declines += 1
	if declines >= 2:   # AC3: nobody escapes the mystery
		_say(UiKit.t("Fine. Look outside anyway."))
		IntroSeed.save_progress({"beat": "window", "answered": false})
		goto(Beat.WINDOW)
		_say(UiKit.t("Fine. Look outside anyway."))
	else:
		beat_t = 0.0
		_ring_t = 0.4     # it rings once more


# ---------------------------------------------------------------- WINDOW (DR-001 step 4)

func look(d_yaw: float, d_pitch: float) -> void:
	yaw = clampf(yaw + d_yaw, -1.2, 1.2)
	pitch = clampf(pitch + d_pitch, -1.0, 0.9)
	_cam.transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), EYE)


func look_dir() -> Vector3:
	return -_cam.global_transform.basis.z


func _tick_window(delta: float) -> void:
	var g := Input.get_gyroscope()
	if Vector2(g.x, g.y).length() > GYRO_DEAD_ZONE:
		var l := LocalInput.gyro_to_look(g, delta, 0.8, false)
		look(l.x, l.y)
	if pitch < -0.55 and not suv_seen:          # looking down: the SUV, early (AC7)
		suv_seen = true
		_suv.visible = true
	if pitch > 0.5 and not lightning:           # looking up: lightning shows the clock tower (AC7)
		lightning = true
		strike()
	var eye := _cam.global_position
	if look_dir().angle_to(_frame_label.global_position - eye) < deg_to_rad(9.0):
		_look_frame += delta
		if _look_frame >= NOTICE_S and not noticed:
			noticed = true
			IntroSeed.save_progress({"noticed_number": true})
	else:
		_look_frame = 0.0
	if look_dir().angle_to(TOWER_TOP - eye) < deg_to_rad(6.0):
		_look_tower += delta
		if _look_tower >= TOWER_LINE_S and not tower_line:
			tower_line = true
			_say(UiKit.t("Still 3:17. Always 3:17."))
	else:
		_look_tower = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if beat != Beat.WINDOW:
		return
	var rel := Vector2.ZERO
	if event is InputEventScreenDrag:
		rel = (event as InputEventScreenDrag).relative
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask != 0:
		rel = (event as InputEventMouseMotion).relative
	if rel != Vector2.ZERO:
		var k := 2.2 / maxf(get_viewport().get_visible_rect().size.y, 1.0)
		look(-rel.x * k, -rel.y * k)


# ---------------------------------------------------------------- BLACKOUT (DR-001 step 5)

## Block i (in the seeded order) goes dark at 1 s + i × 0.6 s; the clock tower stays lit.
static func block_dark_at(order_index: int) -> float:
	return 1.0 + order_index * 0.6


func _tick_blackout() -> void:
	var order: Array = info.blackout
	for i in order.size():
		if beat_t >= block_dark_at(i):
			_block_dark(int(order[i]))
	if blocks_dark() == IntroSeed.BLOCKS:
		_skyline.set_shader_parameter("lit_energy", 0.0)
	_suv.position.z = lerpf(-30.0, -13.0, clampf(beat_t / 3.0, 0.0, 1.0))
	_suv_light.rotation.x = lerpf(-0.2, 0.55, clampf((beat_t - 3.0) / 3.0, 0.0, 1.0))   # the beam sweeps up to the window


func blocks_dark() -> int:
	return _blocks.filter(func(m: ShaderMaterial) -> bool: return float(m.get_shader_parameter("lit_energy")) == 0.0).size()


## One block loses power: its windows, its street lamps and, for block 3, the neon sign.
func _block_dark(i: int) -> void:
	_blocks[i].set_shader_parameter("lit_energy", 0.0)
	for l: Dictionary in _lamps:
		if int(l.block) == i:
			NightKit.lamp_on(l, false)
	if i == _neon_block and _neon:
		_neon.visible = false
		_neon_light.visible = false


func lamps_on() -> int:
	return _lamps.filter(func(l: Dictionary) -> bool: return float(l.energy) > 0.0).size()


# ---------------------------------------------------------------- RUN (DR-003 step 1)

func _spawn_player() -> void:
	player = preload("res://game/actors/player.tscn").instantiate()
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	add_child(player)
	player.global_position = Vector3(0, ROOM_Y + 0.05, -0.6)
	player.rotation.y = PI                            # turned from the window towards the door
	player.reset_physics_interpolation()
	_rig = preload("res://game/camera/camera_rig.tscn").instantiate()
	add_child(_rig)
	_rig.target = player
	_rig.set_view(CameraRig.View.FPP)
	controller = LocalInput.new()
	controller.body = player
	controller.rig = _rig
	controller.yaw = PI
	add_child(controller)
	touch = TouchControls.new()
	_ui.add_child(touch)
	controller.connect_touch(touch)
	_last_pos = player.global_position


## Where the run goes next from `pos`: the door, the top of the stairs, then the roof edge.
static func next_waypoint(pos: Vector3) -> Vector3:
	if pos.z < 2.2 and pos.y < ROOM_Y + 1.0:
		return Vector3(0, ROOM_Y, 2.6)
	if pos.y < ROOF_Y - 0.3:
		return Vector3(0, ROOF_Y, 11.0)
	return Vector3(0, ROOF_Y, ROOF_EDGE_Z + 0.5)


func _tick_run(delta: float) -> void:
	if player == null:
		return
	var p := player.global_position
	if _last_pos.distance_to(p) > 0.05:
		_idle = 0.0
		_last_pos = p
	else:
		_idle += delta
	for f in _footprints:
		f.visible = _idle >= IDLE_GLOW_S
	if _idle >= IDLE_GUIDE_S and reduced and caption == UiKit.t("Move."):
		_say(UiKit.t("Follow the footprints."))       # reduced motion: the camera never turns by itself
	if _idle >= IDLE_GUIDE_S and not reduced:         # the camera turns towards the way (AC3)
		var to := next_waypoint(p) - p
		controller.yaw = lerp_angle(controller.yaw, atan2(-to.x, -to.z), clampf(delta * 2.0, 0.0, 1.0))
	if p.y < ROOM_Y - 3.0:                            # can't fail (AC2): back on the path
		player.global_position = Vector3(0, ROOM_Y + 0.05, 1.5)
	if p.y > ROOF_Y - 0.5 and p.z >= ROOF_EDGE_Z:
		IntroSeed.save_progress({"beat": "reveal"})
		goto(Beat.REVEAL)


# ---------------------------------------------------------------- REVEAL + TITLE (DR-003 steps 2–3)

func _tick_reveal() -> void:
	var k := clampf(beat_t / LENGTH[Beat.REVEAL], 0.0, 1.0)
	if reduced:
		k = 1.0                                       # a cut to the wide shot instead of a camera swing
	var behind := _reveal_from
	var wide := Transform3D(Basis.looking_at(TOWER_TOP - Vector3(0, 60, 70)), Vector3(0, 60, 70))
	_cam.global_transform = behind.interpolate_with(wide, k * k * (3.0 - 2.0 * k))


func _place_title_camera() -> void:
	var at := Vector3(2.5, ROOF_Y + 1.7, ROOF_EDGE_Z - 1.0)
	_cam.global_transform = Transform3D(Basis.looking_at(TOWER_TOP - at), at)
	_cam.current = true


func skip() -> void:
	var at: String = BEAT_IDS[beat]
	IntroSeed.save_progress({"skipped_at": at})
	goto(Beat.TITLE)


func enter_night() -> void:
	if full:
		IntroSeed.save_progress({"beat": "title"})
	if with_backend:
		_sync()
	get_tree().change_scene_to_file.call_deferred(LOBBY)


# ---------------------------------------------------------------- server (DR-002)

func _bootstrap() -> void:
	if not BackendService.is_configured() or BackendService.session_token == "":
		return
	var r: Dictionary = await api.intro_bootstrap(IntroSeed.device_profile(), seed_hex)
	if r.ok and str(r.data.get("seed", "")) != "":
		IntroSeed.adopt_server_seed(str(r.data.seed))


func _sync() -> void:
	if not BackendService.is_configured() or BackendService.session_token == "":
		return
	await api.intro_progress_set(IntroSeed.server_payload())


# ---------------------------------------------------------------- building

func _say(text: String) -> void:
	caption = text
	if _caption_label:
		_caption_label.text = text


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	_call = Control.new()
	_call.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_call)
	_call_bg = ColorRect.new()                     # D-1556: the wet window over the city, lit by each ring
	_call_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://game/art/shaders/wet_window.gdshader")
	_call_bg.material = glass
	_call_bg.resized.connect(func() -> void: glass.set_shader_parameter("aspect", _call_bg.size.x / maxf(_call_bg.size.y, 1.0)))
	_call.add_child(_call_bg)
	_caller = CallerRing.new()
	_caller.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_call.add_child(_caller)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	col.custom_minimum_size = Vector2(560, 0)
	col.position = Vector2(-280, -28)
	col.add_theme_constant_override("separation", 8)
	_call.add_child(col)
	for l: Array in [["Unknown number — Kalapur", 38, UiKit.TEXT], ["Incoming call…", 21, Color(0.86, 0.88, 0.95, 0.75)]]:
		var tl := UiKit.label(l[0], l[1], l[2])
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(tl)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	col.add_child(gap)
	_slider = HSlider.new()
	_slider.custom_minimum_size = Vector2(560, 88)
	_slider.max_value = 100.0
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(1, 1, 1, 0.10)
	pill.border_color = Color(1, 1, 1, 0.16)
	pill.set_border_width_all(1)
	pill.set_corner_radius_all(44)
	pill.content_margin_top = 44
	pill.content_margin_bottom = 44
	_slider.add_theme_stylebox_override("slider", pill)
	for st: String in ["grabber_area", "grabber_area_highlight"]:
		_slider.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var knob := CallerRing.knob()
	for ic: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_slider.add_theme_icon_override(ic, knob)
	_slider.value_changed.connect(func(v: float) -> void:
		if v >= 90.0:
			answer())
	_slider.drag_ended.connect(func(_changed: bool) -> void:
		if beat == Beat.CALL:
			_slider.value = 0.0)
	var hint := UiKit.label("Swipe to answer  →", 22, Color(0.92, 1.0, 0.94, 0.85))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slider.add_child(hint)
	col.add_child(_slider)
	var dec := UiKit.button("Decline", 20, decline)
	var red := StyleBoxFlat.new()
	red.bg_color = Color(0.72, 0.1, 0.12, 0.9)
	red.set_corner_radius_all(32)
	for st: String in ["normal", "hover", "pressed"]:
		dec.add_theme_stylebox_override(st, red)
	dec.custom_minimum_size = Vector2(200, 64)
	dec.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(dec)
	_caption_label = UiKit.label("", 26, UiKit.TEXT)
	_caption_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.custom_minimum_size = Vector2(1000, 0)
	_caption_label.position = Vector2(-500, -150)
	_ui.add_child(_caption_label)
	_skip = UiKit.button("Skip", 18, skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip.position = Vector2(-150, 16)
	_skip.custom_minimum_size = Vector2(120, 56)
	_ui.add_child(_skip)
	_title = Control.new()
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_title)
	var tcol := VBoxContainer.new()                            # D-1556: the crest and name on the left, the hero on the right
	tcol.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	tcol.offset_left = 64
	tcol.grow_vertical = Control.GROW_DIRECTION_BOTH
	tcol.add_theme_constant_override("separation", 22)
	_title.add_child(tcol)
	_title_col = tcol
	var mark := RoyalWordmark.new()
	mark.letter_h = 78.0
	mark.crest = true
	tcol.add_child(mark)
	var line := UiKit.label("The city only lives at night. Tonight, it's looking for you.", 23, Color("fbeccb"))
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.04, 0.8))
	line.add_theme_constant_override("outline_size", 6)
	tcol.add_child(line)
	var enter := UiKit.button("ENTER THE NIGHT", 30, enter_night)
	RoyalUi.dress_gold(enter, 32)
	enter.custom_minimum_size = Vector2(440, 92)               # ≥ 56 dp, one thumb (DR-003 AC6)
	enter.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tcol.add_child(enter)


## D-1556: the title opens on the Royal Terrace; the street scene behind it stops drawing.
func _show_royal() -> void:
	if _royal:
		return
	_royal = RoyalBackdrop.new()
	_royal.entry = true
	_title.add_child(_royal)
	_title.move_child(_royal, 0)
	var shade := TextureRect.new()                             # a soft dark side for the letters
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.01, 0.05, 0.72))
	g.set_color(1, Color(0.05, 0.01, 0.05, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0.62, 0.0)
	shade.texture = gt
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(shade)
	_title.move_child(shade, 1)
	get_viewport().disable_3d = true
	_rain.stop()
	_theme = AudioStreamPlayer.new()
	_theme.stream = preload("res://game/audio/royal_theme.ogg")
	_theme.volume_db = -4.0
	add_child(_theme)
	_theme.play()
	if not reduced:
		for i in _title_col.get_child_count():                 # the name comes in as the camera settles; the button is live at once
			var c := _title_col.get_child(i) as Control
			c.modulate.a = 0.0
			create_tween().tween_property(c, "modulate:a", 1.0, 0.9).set_delay(1.4 + i * 0.55)


func _exit_tree() -> void:
	if _royal:
		get_viewport().disable_3d = false


func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.35
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


func _box(pos: Vector3, size: Vector3, m: Material, solid := true, shown := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.position = pos
	if shown:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = size
		mi.mesh = b
		mi.material_override = m
		root.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		root.add_child(cs)
	add_child(root)
	return root


func _build_world() -> void:
	var prof: Dictionary = Graphics.profile()
	var we := WorldEnvironment.new()
	_env = NightKit.environment("heavy rain", prof)
	# A readable night on a phone (D-1369), a step under the match maps (Greybox.NIGHT_AMBIENT) so the blackout
	# beat still has somewhere darker to go when the city's lights die.
	_env.ambient_light_energy = Greybox.NIGHT_AMBIENT * 0.8
	_env.tonemap_exposure = 1.55
	we.environment = _env
	add_child(we)
	_flash = DirectionalLight3D.new()                       # lightning
	_flash.rotation_degrees = Vector3(-60, 20, 0)
	_flash.light_color = Color("dfe7ff")
	_flash.light_energy = 0.0
	add_child(_flash)
	var moon := DirectionalLight3D.new()                    # moonlight through cloud, so silhouettes read (Ch 11)
	moon.light_color = Color(0.62, 0.7, 0.9)
	moon.light_energy = 0.06
	moon.rotation_degrees = Vector3(-38, 35, 0)
	moon.shadow_enabled = bool(prof.get("shadows", false))
	add_child(moon)
	_build_room()
	_build_house()
	_build_street()
	_build_city()
	_build_tower()
	_build_suv()
	_build_rain(prof)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	add_child(_cam)
	look(0.0, 0.0)
	_cam.current = true
	_update_road()


## The chawl room (4 × 4 m), third floor: window in the -Z wall, door in the +Z wall.
func _build_room() -> void:
	var wall := NightKit.plaster(Color(0.33, 0.50, 0.49), ROOM_Y)
	var ceiling := NightKit.plaster(Color(0.78, 0.77, 0.72), ROOM_Y, 0.15)
	var floor_m := NightKit.polished_floor(Color(0.22, 0.095, 0.07))    # red-oxide floor (D-1370)
	_box(Vector3(0, ROOM_Y - 0.1, 0), Vector3(4.4, 0.2, 4.4), floor_m)
	_box(Vector3(0, ROOM_Y + 3.1, 0), Vector3(4.4, 0.2, 4.4), ceiling)
	_box(Vector3(-2.1, ROOM_Y + 1.5, 0), Vector3(0.2, 3.0, 4.4), wall)
	_box(Vector3(2.1, ROOM_Y + 1.5, 0), Vector3(0.2, 3.0, 4.4), wall)
	_box(Vector3(-1.45, ROOM_Y + 1.5, -2.1), Vector3(1.3, 3.0, 0.2), wall)      # window wall, left
	_box(Vector3(1.45, ROOM_Y + 1.5, -2.1), Vector3(1.3, 3.0, 0.2), wall)       # right
	_box(Vector3(0, ROOM_Y + 0.45, -2.1), Vector3(1.6, 0.9, 0.2), wall)         # sill
	_box(Vector3(0, ROOM_Y + 2.6, -2.1), Vector3(1.6, 0.8, 0.2), wall)          # lintel
	_box(Vector3(0, ROOM_Y + 1.5, -2.1), Vector3(1.6, 3.0, 0.2), null, true, false)   # glass: can't climb out (AC2)
	_glass = NightKit.rain_glass()
	var pane := QuadMesh.new()
	pane.size = Vector2(1.56, 1.3)
	NightKit.mesh(self, pane, _glass, Vector3(0, ROOM_Y + 1.55, -2.04))
	# D-1370: the same room as the hideout (it is the player's), so the same window: frame, mullion, sill, grille.
	_kit("intro_window", Vector3(0, ROOM_Y + 1.55, -2.0), 0.0, func(k: PartKit) -> void: HideoutRoom.window_frame(k, Vector2(1.6, 1.3)))
	_frame_label = Label3D.new()                                                 # the scratched number (AC8)
	_frame_label.text = str(info.window)
	_frame_label.font_size = 48
	_frame_label.pixel_size = 0.0016
	_frame_label.modulate = Color("d9c7a8")
	_frame_label.position = Vector3(-0.5, ROOM_Y + 0.955, -1.93)
	_frame_label.rotation.x = -PI / 2.0 + 0.25
	add_child(_frame_label)
	_kit("intro_tumbler", Vector3(0.45, ROOM_Y + 0.9, -1.93), 0.0, steel_tumbler)
	_box(Vector3(-1.45, ROOM_Y + 1.5, 2.1), Vector3(1.3, 3.0, 0.2), wall)       # door wall, left
	_box(Vector3(1.45, ROOM_Y + 1.5, 2.1), Vector3(1.3, 3.0, 0.2), wall)        # right
	_box(Vector3(0, ROOM_Y + 2.6, 2.1), Vector3(1.6, 0.8, 0.2), wall)
	# Furniture (D-1370): the hideout's cot, almirah, chappals and clothes peg, and a bucket with a mug.
	_kit("intro_cot", Vector3(-1.5, ROOM_Y, 0.3), 0.0, HideoutRoom.cot)
	_kit("intro_almirah", Vector3(1.72, ROOM_Y, 1.3), PI, HideoutRoom.almirah)
	_kit("intro_bucket", Vector3(1.4, ROOM_Y, -1.5), 0.4, bucket)
	_kit("intro_chappals", Vector3(0.45, ROOM_Y, 1.55), 2.6, HideoutRoom.chappals)
	_kit("intro_clothes", Vector3(-2.0, ROOM_Y, 1.55), 0.0, HideoutRoom.clothes_hook)
	# A tube light on the back wall that flickers, and a slow ceiling fan.
	_tube_mat = NightKit.glow_mat(Color("e8f4ff"), 4.0)
	_kit("intro_tube", Vector3(0, ROOM_Y + 3.0, 2.0), PI, HideoutRoom.tube_batten)
	_box(Vector3(0, ROOM_Y + 2.795, 1.925), Vector3(1.12, 0.026, 0.026), _tube_mat, false)
	_tube = OmniLight3D.new()
	_tube.position = Vector3(0, ROOM_Y + 2.45, 1.7)
	_tube.light_color = Color("e8f4ff")
	_tube.omni_range = 6.0
	_tube.shadow_enabled = bool(Graphics.profile().get("shadows", false))
	add_child(_tube)
	_fan = Node3D.new()
	_fan.position = Vector3(0, ROOM_Y + 2.65, 0)
	add_child(_fan)
	var fk := PartKit.new()
	if not PartKit.cached("intro_fan"):
		HideoutRoom.ceiling_fan(fk)
	fk.commit(_fan, "Look", 30.0, "intro_fan")
	_kit("intro_fan_rod", Vector3(0, ROOM_Y + 3.0, 0), 0.0, HideoutRoom.fan_rod)
	for i in 6:                                                                  # wet footprints (idle help)
		var z := -0.2 + i * 1.0 if i < 3 else 4.0 + (i - 3) * 4.0
		var y := ROOM_Y + 0.02 if i < 3 else ROOM_Y + (z - 2.5) / 8.0 * (ROOF_Y - ROOM_Y) + 0.05
		var fp := _box(Vector3(0.15 if i % 2 else -0.15, y, z), Vector3(0.12, 0.01, 0.26), NightKit.glow_mat(Color("3dd6ff"), 2.0), false)
		fp.visible = false
		_footprints.append(fp)


## A PartKit look at `at`, turned `yaw` about Y, built once per key (D-1370).
func _kit(key: String, at: Vector3, yaw: float, build: Callable, far := 30.0) -> void:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", far, key)


## The wires strung across the street (D-1469), in world space: three runs from the building to poles down the
## road, each a loose bundle of three to five cables (power, cable TV, phone) that sag by different amounts, with
## a spare coil hanging off one, a junction box on another, and tie wraps where the bundle is bound.
static func street_cables(k: PartKit, room_y: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	for w in 3:
		var a := Vector3(-14.0 + w * 9.0, room_y - 1.0 + w * 0.6, -2.4)
		var b := Vector3(-10.0 + w * 11.0, 11.0 + w, -31.0)
		var side := (b - a).cross(Vector3.UP).normalized()
		var n := 3 + w
		for c in n:
			var off := side * (c - n * 0.5) * 0.04 + Vector3(0, rng.randf_range(-0.03, 0.03), 0)
			var sag := 2.2 + rng.randf_range(-0.15, 0.35)
			var path := PackedVector3Array()
			for i in 25:
				var t := i / 24.0
				path.append(a.lerp(b, t) + off * (0.4 + sin(t * PI) * 1.6) - Vector3(0, sin(t * PI) * sag, 0))
			var r := 0.011 if c == 0 else rng.randf_range(0.005, 0.008)
			k.tube("rubber", Color(0.04, 0.04, 0.045) if c % 3 != 2 else Color(0.09, 0.09, 0.1), path, r, 5, false)
		for t: float in [0.2, 0.5, 0.8]:                                  # tie wraps round the bundle
			var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 2.25, 0)
			k.torus("rubber", Color(0.06, 0.06, 0.06), p, (b - a).normalized(), 0.045, 0.006, 8)
		if w == 1:                                                         # a spare coil hanging off the bundle
			var p := a.lerp(b, 0.62) - Vector3(0, sin(0.62 * PI) * 2.25 + 0.35, 0)
			for j in 3:
				k.torus("rubber", Color(0.05, 0.05, 0.05), p + Vector3(0, j * 0.02, 0), side, 0.28 + j * 0.02, 0.007, 14)
			k.cyl("rubber", Color(0.05, 0.05, 0.05), p + Vector3(0, 0.3, 0), p + Vector3(0, 0.38, 0), 0.007, -1.0, 4)
		if w == 2:                                                         # a junction box on the bundle
			var p := a.lerp(b, 0.3) - Vector3(0, sin(0.3 * PI) * 2.25 + 0.05, 0)
			k.box("polymer", Color(0.42, 0.42, 0.4), p, Vector3(0.16, 0.22, 0.09), Basis(Vector3.UP, atan2(side.x, side.z)))


## The board a neon sign's tubes are fixed to (D-1469; origin at the letters' middle, +z out): a black-painted
## aluminium sheet with a folded edge, held 0.15 m off the wall on four steel stand-offs, the transformer box under
## one end with its cable into the wall, and the tube clips as small studs along the board.
static func neon_board(k: PartKit, w: float, h: float) -> void:
	var black := Color(0.04, 0.04, 0.045)
	k.box("paint", black, Vector3(0, 0, -0.06), Vector3(w, h, 0.02))
	for s: float in [-1.0, 1.0]:
		k.box("paint", black, Vector3(0, s * h * 0.5, -0.04), Vector3(w, 0.02, 0.06))
		k.box("paint", black, Vector3(s * w * 0.5, 0, -0.04), Vector3(0.02, h, 0.06))
		for sy: float in [-1.0, 1.0]:
			k.cyl("metal", Color(0.4, 0.4, 0.4), Vector3(s * (w * 0.5 - 0.3), sy * (h * 0.5 - 0.2), -0.07),
				Vector3(s * (w * 0.5 - 0.3), sy * (h * 0.5 - 0.2), -0.22), 0.025, -1.0, 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	for i in 28:
		k.box("polymer", Color(0.6, 0.6, 0.58), Vector3(rng.randf_range(-w * 0.45, w * 0.45), rng.randf_range(-h * 0.35, h * 0.35), -0.045),
			Vector3(0.03, 0.03, 0.03))
	var tx := Vector3(w * 0.5 - 0.5, -h * 0.5 - 0.25, -0.12)
	k.box("paint", Color(0.3, 0.3, 0.3), tx, Vector3(0.4, 0.22, 0.16))
	k.cyl("rubber", black, tx + Vector3(0.0, 0.11, 0.0), Vector3(tx.x, -h * 0.5 + 0.05, -0.12), 0.012, -1.0, 5)
	k.tube("rubber", black, PackedVector3Array([tx + Vector3(0.2, 0, 0), tx + Vector3(0.35, -0.1, 0), tx + Vector3(0.4, -0.15, -0.1)]), 0.012, 5, false)


## A steel tumbler on the sill (origin under it): rolled rim, a bead near the foot, brushed steel.
static func steel_tumbler(k: PartKit) -> void:
	k.lathe("cast", Color(0.62, 0.63, 0.64), Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.026, 0.0), Vector2(0.028, 0.006), Vector2(0.027, 0.012), Vector2(0.034, 0.11), Vector2(0.036, 0.114),
		Vector2(0.033, 0.112), Vector2(0.026, 0.008), Vector2(0.0, 0.008)]), 20)


## A plastic bucket with a steel handle and a mug hooked on the rim (origin under the bucket).
static func bucket(k: PartKit) -> void:
	var blue := Color(0.1, 0.25, 0.45)
	k.lathe("polymer", blue, Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.01), Vector2(0.115, 0.0),
		Vector2(0.125, 0.01), Vector2(0.16, 0.3), Vector2(0.172, 0.305), Vector2(0.17, 0.318), Vector2(0.155, 0.31),
		Vector2(0.118, 0.025), Vector2(0.0, 0.03)]), 24)
	k.torus("polymer", blue.darkened(0.15), Vector3(0, 0.25, 0), Vector3.UP, 0.153, 0.004, 24, 4)   # moulded ring
	var h := PackedVector3Array()
	for i in 13:
		var a := PI * i / 12.0
		h.append(Vector3(cos(a) * 0.168, 0.29 + sin(a) * 0.13, 0.0))
	k.tube("metal", Color(0.55, 0.55, 0.55), h, 0.003, 5, false)
	var m := Vector3(0.0, 0.2, 0.17)   # the mug hanging on the rim
	k.lathe("polymer", Color(0.75, 0.2, 0.15), m, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0),
		Vector2(0.05, 0.1), Vector2(0.046, 0.1), Vector2(0.041, 0.006), Vector2(0.0, 0.006)]), 16)
	k.tube("polymer", Color(0.75, 0.2, 0.15), PackedVector3Array([m + Vector3(0, 0.09, -0.04), m + Vector3(0, 0.13, -0.06),
		m + Vector3(0, 0.12, -0.02)]), 0.009, 6, false)


## The rest of the chawl: the floors below, the stairs up and the roof with its parapet.
func _build_house() -> void:
	var outside := NightKit.brick(Color(0.42, 0.38, 0.33), 0.3)
	var concrete := NightKit.concrete(Color(0.24, 0.24, 0.25))
	var stair_wall := NightKit.plaster(Color(0.55, 0.52, 0.45), ROOM_Y, 0.5)
	_box(Vector3(0, (ROOM_Y - 0.2) / 2.0, 4.3), Vector3(12.0, ROOM_Y - 0.2, 13.2), outside, false)
	_box(Vector3(0, (ROOF_Y - 0.2) / 2.0, 16.1), Vector3(12.0, ROOF_Y - 0.2, 10.2), outside, false)
	_box(Vector3(-4.1, ROOM_Y + 1.8, 4.3), Vector3(3.8, 4.0, 13.2), outside, false)
	_box(Vector3(4.1, ROOM_Y + 1.8, 4.3), Vector3(3.8, 4.0, 13.2), outside, false)
	var ramp := _box(Vector3(0, (ROOM_Y + ROOF_Y) / 2.0 - 0.1, 6.5), Vector3(1.6, 0.2, 9.0), concrete, true, false)
	ramp.rotation.x = -atan2(ROOF_Y - ROOM_Y, 8.0)   # walked on as a ramp, drawn as real steps (D-1396)
	_kit("intro_stair", Vector3.ZERO, 0.0, stair_details, 40.0)
	_box(Vector3(-1.0, ROOF_Y - 1.0, 6.5), Vector3(0.2, 8.0, 9.0), stair_wall)
	_box(Vector3(1.0, ROOF_Y - 1.0, 6.5), Vector3(0.2, 8.0, 9.0), stair_wall)
	# D-1534: the stair head on the roof is a little room: a cast slab over its walls, a drip edge proud of them, and
	# a lintel over the doorway out to the roof (the two walls stood open to the sky, pale fins in the title shot).
	_box(Vector3(0, ROOF_Y + 3.08, 6.5), Vector3(2.5, 0.16, 9.3), concrete, false)
	_box(Vector3(0, ROOF_Y + 2.55, 10.92), Vector3(2.2, 0.9, 0.16), stair_wall, false)
	var roof := NightKit.wet_road(0.42)                                           # the roof is soaked too
	roof.set_shader_parameter("base_color", Color(0.09, 0.09, 0.095))
	_roof = roof
	_box(Vector3(0, ROOF_Y - 0.1, 16.0), Vector3(12.0, 0.2, 10.0), roof)
	_box(Vector3(0, ROOF_Y + 0.55, 21.1), Vector3(12.0, 1.1, 0.2), concrete)
	_box(Vector3(-6.1, ROOF_Y + 0.55, 16.0), Vector3(0.2, 1.1, 10.0), concrete)
	_box(Vector3(6.1, ROOF_Y + 0.55, 16.0), Vector3(0.2, 1.1, 10.0), concrete)
	_box(Vector3(0, ROOF_Y + 1.5, 21.3), Vector3(12.0, 3.0, 0.2), null, true, false)
	_kit("intro_roof", Vector3.ZERO, 0.0, roof_details, 60.0)                  # coping, drains, stains (D-1396)
	for z in [13.0, 14.8]:                                                       # moulded water tanks on the roof
		_kit("intro_roof_tank", Vector3(-4.2, ROOF_Y, z), 0.3 * z, func(k: PartKit) -> void: FixtureParts.build(k, "roof_tank"), 60.0)


const STAIR_Z0 := 2.47                    ## where the flight to the roof starts (foot of the ramp)
const STAIR_RUN := 8.06
const STAIR_N := 22


## The flight up to the roof, drawn over the walking ramp (D-1396): cast concrete steps with chipped nosings worn pale
## in the middle, a skirting of grime along both walls, a steel pipe handrail on wall brackets and a bare bulb on its
## batten at the top landing.
static func stair_details(k: PartKit) -> void:
	var rise := (ROOF_Y - ROOM_Y) / STAIR_N
	var tread := STAIR_RUN / STAIR_N
	var conc := Color(0.15, 0.146, 0.14)
	for i in STAIR_N:
		var z0 := STAIR_Z0 + i * tread
		var top := ROOM_Y + (i + 1) * rise
		var c := conc.darkened(0.06 * float(i % 3))
		k.box("paint_matte", c, Vector3(0, top - (rise + 0.3) / 2.0, z0 + tread / 2.0), Vector3(1.8, rise + 0.3, tread))
		k.box("paint_matte", c.lightened(0.08), Vector3(0, top + 0.003, z0 + 0.06), Vector3(0.7, 0.006, 0.12))     # worn path
		k.box("paint_matte", c.darkened(0.25), Vector3(0, top - 0.012, z0 - 0.004), Vector3(1.8, 0.022, 0.012))    # nosing edge
		if i % 5 == 2:   # a chip out of the nosing
			k.box("paint_matte", c.darkened(0.45), Vector3(0.35 - 0.3 * float(i % 2), top - 0.03, z0 + 0.002),
				Vector3(0.09, 0.05, 0.012))
		for sx in [-1.0, 1.0]:   # grime along the walls
			k.box("paint_matte", Color(0.12, 0.11, 0.1), Vector3(sx * 0.895, top + 0.03, z0 + tread / 2.0), Vector3(0.006, 0.06, tread))
	# The landing at the head of the flight, out to the roof slab.
	k.box("paint_matte", conc, Vector3(0, ROOF_Y - 0.2, (STAIR_Z0 + STAIR_RUN + 11.05) / 2.0), Vector3(1.8, 0.4, 11.05 - STAIR_Z0 - STAIR_RUN))
	# Handrail on the left wall: steel pipe, painted, on brackets every ~2 m, bent level at both ends.
	var rail := Color(0.32, 0.36, 0.3)
	var h := 0.88
	var path := PackedVector3Array([Vector3(-0.78, ROOM_Y + h, STAIR_Z0 - 0.3), Vector3(-0.78, ROOM_Y + h, STAIR_Z0),
		Vector3(-0.78, ROOF_Y + h, STAIR_Z0 + STAIR_RUN), Vector3(-0.78, ROOF_Y + h, STAIR_Z0 + STAIR_RUN + 0.3)])
	k.tube("paint", rail, path, 0.022, 10, true)
	for j in 5:
		var t := (j + 0.5) / 5.0
		var p := Vector3(-0.78, ROOM_Y + h + t * (ROOF_Y - ROOM_Y), STAIR_Z0 + t * STAIR_RUN)
		k.cyl("paint", rail.darkened(0.2), p + Vector3(0, -0.05, 0), Vector3(-0.9, p.y - 0.05, p.z), 0.008, -1.0, 6)
		k.cyl("paint", rail.darkened(0.2), Vector3(-0.895, p.y - 0.05, p.z), Vector3(-0.9, p.y - 0.05, p.z), 0.035, -1.0, 10)
		k.box("paint", rail.darkened(0.2), p + Vector3(0, -0.035, 0), Vector3(0.05, 0.02, 0.05))
	# Bare bulb on a batten over the top landing.
	var top_z := STAIR_Z0 + STAIR_RUN - 0.4
	k.box("paint_matte", Color(0.5, 0.47, 0.4), Vector3(0.88, ROOF_Y + 2.1, top_z), Vector3(0.04, 0.1, 0.22))
	k.cyl("plastic_gloss", Color(0.85, 0.82, 0.75), Vector3(0.86, ROOF_Y + 2.1, top_z), Vector3(0.7, ROOF_Y + 2.1, top_z), 0.025, -1.0, 10)
	k.lathe("glass", Color(1.0, 0.85, 0.55), Vector3(0.68, ROOF_Y + 2.1, top_z), Vector3.UP, PackedVector2Array([Vector2(0.0, -0.1),
		Vector2(0.03, -0.09), Vector2(0.032, -0.06), Vector2(0.015, -0.03), Vector2(0.014, 0.0)]), 12)
	# The electric line to it, clipped up the wall.
	k.tube("plastic_gloss", Color(0.85, 0.85, 0.82), PackedVector3Array([Vector3(0.895, ROOF_Y + 2.1, top_z - 0.11),
		Vector3(0.895, ROOF_Y + 2.1, top_z - 1.5), Vector3(0.895, ROOF_Y + 2.6, top_z - 1.7)]), 0.006, 5, false)


## The roof: a cast coping along the parapets (with a drip under its lip), soot streaks run down from it, drain
## spouts through the far parapet with their stains, a TV dish and a coil of hose by the tanks (D-1396).
static func roof_details(k: PartKit) -> void:
	var cope := Color(0.36, 0.35, 0.33)
	var walls := [[Vector3(0, ROOF_Y + 1.1, 21.1), Vector3(12.4, 0.07, 0.34)],
		[Vector3(-6.1, ROOF_Y + 1.1, 16.0), Vector3(0.34, 0.07, 10.0)], [Vector3(6.1, ROOF_Y + 1.1, 16.0), Vector3(0.34, 0.07, 10.0)]]
	for w in walls:
		k.box("paint_matte", cope, w[0] + Vector3(0, 0.035, 0), w[1])
		var sz: Vector3 = w[1]
		k.box("paint_matte", cope.darkened(0.35), w[0] + Vector3(0, -0.006, 0), Vector3(sz.x - 0.02, 0.012, sz.z - 0.02))   # drip shadow
	# Streaks of soot down the inside faces under the coping, and a damp band along the foot.
	for i in 14:
		var x := -5.6 + i * 0.83 + 0.2 * sin(i * 2.3)
		var l := 0.3 + 0.25 * absf(sin(i * 1.7))
		k.box("paint_matte", Color(0.1, 0.1, 0.1), Vector3(x, ROOF_Y + 1.1 - l / 2.0, 20.997), Vector3(0.05 + 0.03 * (i % 2), l, 0.004))
	for sx in [-1.0, 1.0]:
		for i in 9:
			var z := 11.6 + i * 1.08 + 0.15 * sin(i * 1.3 + sx)
			var l := 0.25 + 0.3 * absf(sin(i * 2.1 + sx))
			k.box("paint_matte", Color(0.1, 0.1, 0.1), Vector3(sx * 5.997, ROOF_Y + 1.1 - l / 2.0, z), Vector3(0.004, l, 0.06))
		k.box("paint_matte", Color(0.08, 0.085, 0.08), Vector3(sx * 5.995, ROOF_Y + 0.08, 16.0), Vector3(0.006, 0.16, 10.0))
	k.box("paint_matte", Color(0.08, 0.085, 0.08), Vector3(0, ROOF_Y + 0.08, 20.995), Vector3(11.8, 0.16, 0.006))
	# Drain spouts through the far parapet: a dark slot inside, a PVC pipe stub outside with a green-black stain below.
	for x in [-3.5, 3.5]:
		k.box("paint_matte", Color(0.03, 0.03, 0.03), Vector3(x, ROOF_Y + 0.07, 20.995), Vector3(0.22, 0.12, 0.01))
		k.cyl("plastic_gloss", Color(0.5, 0.5, 0.48), Vector3(x, ROOF_Y + 0.07, 21.2), Vector3(x, ROOF_Y + 0.04, 21.5), 0.05, -1.0, 10)
		k.box("paint_matte", Color(0.08, 0.1, 0.08), Vector3(x, ROOF_Y - 0.9, 21.203), Vector3(0.2, 1.8, 0.004))
	# A TV dish on a bracket on the right parapet, its cable down to the stair head.
	var d := Vector3(5.8, ROOF_Y + 1.55, 13.0)
	k.box("metal", Color(0.6, 0.6, 0.58), Vector3(5.96, ROOF_Y + 0.9, 13.0), Vector3(0.03, 0.5, 0.06))
	k.cyl("paint", Color(0.7, 0.7, 0.68), Vector3(5.96, ROOF_Y + 1.1, 13.0), d, 0.02, -1.0, 8)
	k.lathe("paint", Color(0.82, 0.82, 0.8), d, Vector3(-0.6, 0.35, 0.3).normalized(), PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.15, 0.015), Vector2(0.28, 0.06), Vector2(0.3, 0.075)]), 20)
	var lnb := d + Vector3(-0.6, 0.35, 0.3).normalized() * 0.4
	k.cyl("paint", Color(0.7, 0.7, 0.68), d + Vector3(-0.6, 0.35, 0.3).normalized() * 0.05 + Vector3(0, -0.25, 0), lnb, 0.008, -1.0, 6)
	k.cyl("polymer", Color(0.15, 0.15, 0.15), lnb, lnb + Vector3(0.06, -0.03, -0.03), 0.025, -1.0, 8)
	k.tube("polymer", Color(0.06, 0.06, 0.06), PackedVector3Array([d, Vector3(5.98, ROOF_Y + 1.1, 12.6),
		Vector3(5.98, ROOF_Y + 0.05, 12.0), Vector3(1.2, ROOF_Y + 0.02, 11.4)]), 0.004, 4, false)
	# A coil of green garden hose by the tanks.
	for r in [0.26, 0.23, 0.2]:
		k.torus("polymer", Color(0.12, 0.3, 0.14), Vector3(-2.9, ROOF_Y + 0.02 + (0.26 - r) * 0.2, 15.9), Vector3.UP, r, 0.016, 18, 6)


## The street: wet road with puddles, pavement, sodium lamps, sagging cables.
func _build_street() -> void:
	_road = NightKit.wet_road(0.48)
	var road := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(140.0, 22.0)
	road.mesh = pm
	road.material_override = _road
	road.position = Vector3(0, 0, -15.0)
	add_child(road)
	var pave := NightKit.concrete(Color(0.22, 0.22, 0.23))
	_box(Vector3(0, 0.08, -3.3), Vector3(140.0, 0.16, 2.2), pave, false)
	_box(Vector3(0, 0.08, -26.8), Vector3(140.0, 0.16, 1.6), pave, false)
	for i in 6:
		var x := -30.0 + i * 12.0
		var lamp := NightKit.street_lamp(self, Vector3(x, 0.16, -26.6), NightKit.SODIUM, 7.0, 1.0, 0.7)
		lamp["block"] = _nearest_block(x)
		_lamps.append(lamp)
	# Cables that sag across the street (D-1469): round wires in loose bundles, one mesh for all of them.
	_kit("intro_street_cables", Vector3.ZERO, 0.0, func(k: PartKit) -> void: street_cables(k, ROOM_Y), 90.0)


static func _nearest_block(x: float) -> int:
	return clampi(roundi((x + 40.0) / 11.0), 0, IntroSeed.BLOCKS - 1)


## The blocks across the street (they go dark in the seeded order), a neon sign, and the skyline behind.
func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = IntroSeed.seed_number(seed_hex)
	var tones := [Color(0.40, 0.18, 0.12), Color(0.46, 0.42, 0.36), Color(0.30, 0.33, 0.35), Color(0.52, 0.40, 0.28)]
	var galleries: Array[Transform3D] = []
	var roofs: Array = []
	for i in IntroSeed.BLOCKS:
		var m := NightKit.brick(tones[rng.randi() % tones.size()], rng.randf_range(0.3, 0.5))
		m.set_shader_parameter("lit_color", Color("ffb35c").lerp(Color("cfe6ff"), rng.randf() * 0.5))
		_blocks.append(m)
		var x := -40.0 + i * 11.0
		var h := rng.randf_range(12.0, 27.0)
		var z := rng.randf_range(-45.0, -36.0)
		m.set_shader_parameter("top", h - 1.0)
		_box(Vector3(x, h / 2.0, z), Vector3(9.0, h, 8.0), m, false)
		roofs.append([x, h, z, rng.randf_range(-2.5, 2.5), rng.randi()])
		_box(Vector3(x - 2.0, h + 1.3, z - 1.5), Vector3(3.0, 2.6, 3.0), m, false)     # stair room on the roof
		for f in range(1, int(h / 3.0)):                                                # chawl galleries, floor by floor
			galleries.append(Transform3D(Basis(), Vector3(x, f * 3.0 - 0.1, z + 4.45)))
		if i == 3:                                                               # a neon sign that dies with its block
			_neon_block = i
			_neon = Label3D.new()
			_neon.text = "CHAI 24×7"
			_neon.font_size = 96
			_neon.pixel_size = 0.02
			_neon.shaded = false
			_neon.modulate = Color(2.6, 0.45, 1.25)   # hot pink, not blown out to white
			_neon.outline_size = 0
			_neon.position = Vector3(x, 6.0, z + 4.05)
			add_child(_neon)
			# The tubes are bent onto a black board held off the wall on brackets, with its transformer (D-1469).
			var font: Font = _neon.font if _neon.font else ThemeDB.fallback_font
			var tw := font.get_string_size(_neon.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _neon.font_size).x * _neon.pixel_size
			var th := float(_neon.font_size) * _neon.pixel_size * 0.75
			_kit("intro_neon_board", _neon.position, 0.0, func(k: PartKit) -> void: neon_board(k, tw + 0.6, th + 0.4), 90.0)
			_neon_light = OmniLight3D.new()
			_neon_light.light_color = Color(1.0, 0.3, 0.6)
			_neon_light.light_energy = 1.5
			_neon_light.omni_range = 10.0
			_neon_light.position = _neon.position + Vector3(0, 0, 1.2)
			add_child(_neon_light)
	# D-1372: roof clutter and gallery railings, one cached mesh for this player's seeded skyline.
	_kit("intro_city_" + seed_hex, Vector3.ZERO, 0.0, func(k: PartKit) -> void: city_dressing(k, roofs, galleries), 400.0)
	var slab := BoxMesh.new()                                    # one draw call for every gallery slab and railing
	slab.size = Vector3(9.2, 0.18, 0.9)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = slab
	mm.instance_count = galleries.size()
	for k in galleries.size():
		mm.set_instance_transform(k, galleries[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = NightKit.concrete(Color(0.3, 0.29, 0.28))
	add_child(mmi)
	_skyline = NightKit.brick(Color(0.3, 0.3, 0.32), 0.28)
	for i in 12:
		var h := rng.randf_range(24.0, 64.0)
		var x := -70.0 + i * 13.0 + rng.randf_range(-3.0, 3.0)
		_box(Vector3(x, h / 2.0, rng.randf_range(-150.0, -115.0)), Vector3(11.0, h, 10.0), _skyline, false)
	var board := Label3D.new()
	board.text = str(info.train)
	board.font_size = 64
	board.pixel_size = 0.012
	board.shaded = false
	board.modulate = Color(2.2, 1.2, 0.5)
	board.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	board.position = Vector3(18, 4, -22)
	add_child(board)


## D-1372: the skyline's roofs and galleries. Each roof ([x, height, z, tank offset, seed]; the block is 9 x 8 m) gets
## a parapet with a coping, a ribbed black plastic water tank on a steel stand, and by its seed a dish antenna or a
## clothes line with washing. Each gallery slab gets an iron railing (top and mid rails, bars every 0.46 m).
static func city_dressing(k: PartKit, roofs: Array, galleries: Array) -> void:
	var parapet := Color(0.3, 0.29, 0.27)
	var tank := Color(0.03, 0.03, 0.035)
	var steel := Color(0.12, 0.12, 0.12)
	for r: Array in roofs:
		var c := Vector3(r[0], r[1], r[2])
		var rng := RandomNumberGenerator.new()
		rng.seed = int(r[4])
		for side: Vector4 in [Vector4(0, 4.0, 9.0, 0.2), Vector4(0, -4.0, 9.0, 0.2), Vector4(4.5, 0, 0.2, 8.0), Vector4(-4.5, 0, 0.2, 8.0)]:
			var at := c + Vector3(side.x - signf(side.x) * 0.1, 0.45, side.y - signf(side.y) * 0.1)
			k.box("paint_matte", parapet, at, Vector3(side.z, 0.9, side.w))
			k.box("paint_matte", parapet.lightened(0.15), at + Vector3(0, 0.47, 0), Vector3(side.z + 0.06, 0.05, side.w + 0.06))
		var t := c + Vector3(float(r[3]), 0.0, 1.0)
		for sx: float in [-0.55, 0.55]:   # the stand
			for sz: float in [-0.55, 0.55]:
				k.box("metal_dark", steel, t + Vector3(sx, 0.3, sz), Vector3(0.06, 0.6, 0.06))
		k.box("metal_dark", steel, t + Vector3(0, 0.62, 0), Vector3(1.3, 0.05, 1.3))
		k.lathe("polymer", tank, t + Vector3(0, 0.65, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.72, 0.0),
			Vector2(0.76, 0.1), Vector2(0.74, 0.3), Vector2(0.78, 0.36), Vector2(0.74, 0.42), Vector2(0.75, 0.68),
			Vector2(0.79, 0.74), Vector2(0.75, 0.8), Vector2(0.75, 1.05), Vector2(0.79, 1.11), Vector2(0.74, 1.17),
			Vector2(0.66, 1.3), Vector2(0.32, 1.38), Vector2(0.3, 1.44), Vector2(0.0, 1.45)]), 18)
		k.tube("polymer", Color(0.35, 0.35, 0.33), PackedVector3Array([t + Vector3(0.7, 0.75, 0), t + Vector3(0.9, 0.7, 0),
			t + Vector3(0.9, 0.0, 0)]), 0.025, 6, false)   # the outlet pipe down to the roof
		if rng.randf() < 0.5:   # a dish antenna on the parapet
			var d := c + Vector3(rng.randf_range(-3.5, 3.5), 0.95, 3.85)
			k.cyl("metal_dark", steel, d, d + Vector3(0, 0.5, 0), 0.025, -1.0, 6)
			k.blob("paint", Color(0.75, 0.75, 0.72), d + Vector3(0, 0.75, 0.05), Vector3(0.32, 0.32, 0.05),
				Basis(Vector3.RIGHT, -0.5), 0.8, 12, 4)
		else:   # a clothes line across the roof with washing
			var a := c + Vector3(-3.6, 0.0, -2.8)
			var b := c + Vector3(1.2, 0.0, -2.8)
			for p: Vector3 in [a, b]:
				k.cyl("metal_dark", steel, p, p + Vector3(0, 1.8, 0), 0.025, -1.0, 6)
			k.cyl("rubber", Color(0.2, 0.2, 0.2), a + Vector3(0, 1.75, 0), b + Vector3(0, 1.75, 0), 0.006, -1.0, 4, false)
			for j in 6:
				var cloth := Color.from_hsv(rng.randf(), rng.randf_range(0.3, 0.7), rng.randf_range(0.35, 0.7))
				var w := rng.randf_range(0.35, 0.8)
				k.box("cloth", cloth, a.lerp(b, (j + 0.5) / 6.0) + Vector3(0, 1.75 - 0.35, 0), Vector3(w, 0.7, 0.02))
	for g: Transform3D in galleries:
		var e := g.origin + Vector3(0, 0.09, 0.42)
		k.box("metal_dark", steel, e + Vector3(0, 0.95, 0), Vector3(9.2, 0.05, 0.05))
		k.box("metal_dark", steel, e + Vector3(0, 0.5, 0), Vector3(9.2, 0.03, 0.03))
		for j in 21:
			k.box("metal_dark", steel, e + Vector3(-4.6 + j * 0.46, 0.475, 0), Vector3(0.025, 0.95, 0.025))


## The dial's ironwork over the lit face (D-1447): a 3 m tower dial stopped at 3:17 (ClockDial).
static func clock_face(k: PartKit) -> void:
	ClockDial.build(k, 3.0 + 17.0 / 60.0, 17.0)


## The clock tower, the one thing that stays lit. Its hands are stuck at 3:17.
func _build_tower() -> void:
	var stone := NightKit.brick(Color(0.55, 0.47, 0.36), 0.0, false)
	stone.set_shader_parameter("brick_size", Vector2(0.6, 0.3))
	_box(Vector3(TOWER_TOP.x, 20.0, TOWER_TOP.z), Vector3(7.0, 40.0, 7.0), stone, false)
	_box(Vector3(TOWER_TOP.x, 46.0, TOWER_TOP.z), Vector3(7.6, 0.6, 7.6), stone, false)
	_kit("intro_tower", Vector3(TOWER_TOP.x, 0, TOWER_TOP.z), 0.0, tower_details, 400.0)   # D-1371
	var face := CylinderMesh.new()
	face.top_radius = 3.0
	face.bottom_radius = 3.0
	face.height = 0.3
	face.radial_segments = 40
	NightKit.mesh(self, face, NightKit.glow_mat(Color("fff1c8"), 1.1), TOWER_TOP + Vector3(0, 0, 3.4), Vector3(PI / 2.0, 0, 0))
	var front := TOWER_TOP + Vector3(0, 0, 3.55)
	# D-1447: an iron tower dial: bezel, chapter rings, minute ticks, Roman numerals and spade hands at 3:17.
	_kit("intro_clock", front, 0.0, clock_face, 400.0)
	_tower_light = OmniLight3D.new()
	_tower_light.light_color = Color("fff1c8")
	_tower_light.light_energy = 2.0
	_tower_light.omni_range = 14.0
	_tower_light.position = TOWER_TOP + Vector3(0, 0, 5.0)
	add_child(_tower_light)
	var h2 := NightKit.halo(Color("fff1c8"), 6.0, 0.25)
	h2.position = TOWER_TOP + Vector3(0, 0, 4.0)
	add_child(h2)


## D-1371: what makes the shaft a city clock tower (origin at its foot, shaft 7 m square to 40 m, clock face on
## +z at 42 m): corner buttresses, string courses at each stage, pairs of pointed lancet windows on every face, a
## stone ring round the clock, a balustraded gallery at 46 m, an eight-sided open belfry, an eight-sided spire with
## a pinnacle at each corner and an iron finial. Buff sandstone, darker in the recesses.
static func tower_details(k: PartKit) -> void:
	var sand := Color(0.5, 0.42, 0.31)
	var light := Color(0.58, 0.5, 0.38)
	var recess := Color(0.04, 0.035, 0.03)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("paint_matte", sand, Vector3(sx * 3.45, 20.0, sz * 3.45), Vector3(0.9, 40.0, 0.9))
			k.box("paint_matte", light, Vector3(sx * 3.45, 40.4, sz * 3.45), Vector3(1.1, 0.8, 1.1))
	k.box("paint_matte", sand.darkened(0.1), Vector3(0, 0.6, 0), Vector3(8.4, 1.2, 8.4))   # plinth
	for y: float in [8.0, 16.0, 24.0, 32.0]:
		k.box("paint_matte", light, Vector3(0, y, 0), Vector3(7.5, 0.35, 7.5))
	for f in 4:   # each face: lancet windows at three stages, and the clock's stone ring on the front
		k.push(Transform3D(Basis(Vector3.UP, f * PI * 0.5), Vector3.ZERO))
		for y: float in [10.5, 18.5, 26.5]:
			for x: float in [-1.0, 1.0]:
				var c := Vector3(x, y, 3.52)
				k.box("paint_matte", recess, c, Vector3(0.75, 3.0, 0.04))
				k.push(Transform3D(Basis(Vector3.BACK, PI * 0.25), c + Vector3(0, 1.5, 0)))
				k.box("paint_matte", recess, Vector3.ZERO, Vector3(0.53, 0.53, 0.04))
				k.pop()
				k.box("paint_matte", light, c + Vector3(0, -1.6, 0.06), Vector3(1.0, 0.18, 0.18))   # sill
				for sx: float in [-1.0, 1.0]:
					k.box("paint_matte", light, c + Vector3(sx * 0.45, 0, 0.05), Vector3(0.14, 3.0, 0.12))
		if f != 0:
			k.cyl("paint_matte", recess, Vector3(0, 42.0, 3.5), Vector3(0, 42.0, 3.56), 2.9, -1.0, 32)   # blind dials
		k.torus("paint_matte", light, Vector3(0, 42.0, 3.62), Vector3(0, 0, 1), 3.15, 0.22, 40, 6)
		k.box("paint_matte", light, Vector3(0, 45.4, 3.6), Vector3(7.0, 0.4, 0.3))   # a hood over the dial
		k.pop()
	# the gallery: posts and a rail round the 7.6 m ledge
	for f in 4:
		k.push(Transform3D(Basis(Vector3.UP, f * PI * 0.5), Vector3.ZERO))
		for i in 15:
			k.box("paint_matte", light, Vector3(-3.5 + i * 0.5, 46.75, 3.65), Vector3(0.12, 0.9, 0.12))
		k.box("paint_matte", light, Vector3(0, 47.25, 3.65), Vector3(7.5, 0.14, 0.22))
		k.pop()
	# the belfry: eight piers round an open lantern, a cornice, the spire with corner pinnacles, the finial
	for i in 8:
		var a := i * TAU / 8.0 + TAU / 16.0
		k.box("paint_matte", sand, Vector3(cos(a) * 2.4, 48.3, sin(a) * 2.4), Vector3(0.55, 3.4, 0.55))
	k.cyl("paint_matte", recess, Vector3(0, 46.6, 0), Vector3(0, 50.0, 0), 2.1, -1.0, 8)
	k.cyl("paint_matte", light, Vector3(0, 50.0, 0), Vector3(0, 50.5, 0), 2.85, 2.85, 8)
	k.cyl("paint_matte", sand.darkened(0.15), Vector3(0, 50.5, 0), Vector3(0, 60.0, 0), 2.6, 0.05, 8)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * 3.45, 46.3, sz * 3.45)
			k.box("paint_matte", light, c + Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.7))
			k.cyl("paint_matte", sand.darkened(0.15), c + Vector3(0, 1.2, 0), c + Vector3(0, 4.0, 0), 0.38, 0.02, 8)
	k.cyl("metal_dark", Color(0.12, 0.12, 0.12), Vector3(0, 59.8, 0), Vector3(0, 62.0, 0), 0.06, -1.0, 6)
	k.blob("metal_dark", Color(0.12, 0.12, 0.12), Vector3(0, 61.0, 0), Vector3(0.22, 0.22, 0.22), Basis.IDENTITY, 1.0, 8, 6)



## The black SUV that stops below the window, headlights cutting through the rain.
func _build_suv() -> void:
	_suv = Node3D.new()
	_suv.position = Vector3(3, 0, -30)
	add_child(_suv)
	# D-1369: the Garuda SUV, built part by part like the drivable cars, in this player's seeded colour, lamps lit.
	# Its own head-lamp spots stay off: the intro's one animated beam below does the lighting.
	var d := (load("res://game/data/vehicles/garuda.tres") as VehicleData).duplicate() as VehicleData
	d.paint = info.suv
	var look := VehicleLook.build(d)
	look.rotation.y = PI   # the car models face -z; this one drives towards +z
	_suv.add_child(look)
	look.set_engine(true)
	for beam_light in look._beams:
		beam_light.visible = false
	_suv_light = SpotLight3D.new()
	_suv_light.position = Vector3(0, 0.95, 2.4)
	_suv_light.light_energy = 6.0
	_suv_light.light_color = Color("eaf1ff")
	_suv_light.spot_range = 45.0
	_suv_light.spot_angle = 28.0
	_suv_light.rotation.y = PI
	_suv.add_child(_suv_light)
	var beam := NightKit.shaft(Color("eaf1ff"), 14.0, 3.2, 0.05)
	beam.rotation.x = -PI / 2.0
	beam.position = Vector3(0, 0.95, 2.4 + 7.0)
	_suv.add_child(beam)
	_suv.rotation.y = 0.0
	_suv.visible = false


## Rain falls around the house and street, but not inside the room or the stairwell (Ch 15.2 indoor occlusion).
func _build_rain(prof: Dictionary) -> void:
	var rain := GPUParticles3D.new()
	rain.amount = clampi(int(prof.get("rain", 700)) * 2, 400, 4000)
	rain.lifetime = 1.6
	rain.visibility_aabb = AABB(Vector3(-24, -32, -30), Vector3(48, 40, 60))
	rain.position = Vector3(0, ROOF_Y + 10.0, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 0.5, 26)
	pm.direction = Vector3(0.12, -1, 0.05)                # a little wind (Ch 15.4)
	pm.spread = 2.0
	pm.initial_velocity_min = 15.0
	pm.initial_velocity_max = 18.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	rain.process_material = pm
	rain.collision_base_size = 0.02
	var streak := QuadMesh.new()
	streak.size = Vector2(0.01, 0.45)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX   # lit only where lamps light it (Ch 15.1)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.85, 0.9, 1.0, 0.45)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.emission_enabled = true
	m.emission = Color(0.05, 0.06, 0.08)
	streak.material = m
	rain.draw_pass_1 = streak
	add_child(rain)
	var roof_block := GPUParticlesCollisionBox3D.new()       # the house below the roof keeps rain out
	roof_block.size = Vector3(12.4, ROOF_Y, 23.6)
	roof_block.position = Vector3(0, ROOF_Y / 2.0 - 0.1, 9.4)
	add_child(roof_block)
	var street_block := GPUParticlesCollisionBox3D.new()     # drops end at the road
	street_block.size = Vector3(60.0, 1.0, 60.0)
	street_block.position = Vector3(0, -0.5, -10.0)
	add_child(street_block)
	_rain_fx = rain


# ---------------------------------------------------------------- living world

## Road streaks follow every light that is on (Ch 13.3).
func _update_road() -> void:
	var lights: Array = []
	for l: Dictionary in _lamps:
		lights.append({"pos": l.pos, "color": l.color, "energy": float(l.energy) * 1.6})
	if _suv and _suv.visible:
		for side in [-0.7, 0.7]:
			lights.append({"pos": _suv.to_global(Vector3(side, 0.95, 2.4)), "color": Color("eaf1ff"), "energy": 2.5})
	if _neon and _neon.visible:
		lights.append({"pos": _neon.global_position, "color": Color(1.0, 0.3, 0.6), "energy": 1.2})
	lights.append({"pos": TOWER_TOP, "color": Color("fff1c8"), "energy": 0.6})
	NightKit.set_road_lights(_road, lights)
	NightKit.set_road_lights(_roof, lights)


## Lightning: bright and sharp normally; with reduced motion and flashes, a gentle brightening.
func strike() -> void:
	_flash_v = 0.35 if reduced else 1.0
	_audio.stream = SoundBank.thunder
	_audio.play()


func _tick_atmosphere(delta: float) -> void:
	if beat >= Beat.REVEAL and not reduced:         # the storm keeps lighting the dark city for the title
		_next_strike -= delta
		if _next_strike <= 0.0:
			_next_strike = randf_range(7.0, 12.0)
			strike()
	var decay := 1.5 if reduced else 5.0
	_flash_v = move_toward(_flash_v, 0.0, delta * decay)
	var strobe := 1.0 if reduced or _flash_v > 0.6 or (_flash_v > 0.15 and _flash_v < 0.35) else 0.25
	_flash.light_energy = _flash_v * 6.0 * strobe
	var lit := 1.0 - float(blocks_dark()) / IntroSeed.BLOCKS * 0.85
	NightKit.set_sky(_env, lit, _flash_v * strobe)
	_glass.set_shader_parameter("flash", _flash_v * strobe)
	var cam := get_viewport().get_camera_3d()
	if cam:                                       # the glass only needs drops on the inside view
		_glass.set_shader_parameter("rain", 1.0)
	if reduced:
		_tube.light_energy = 0.9
	else:
		var on := fmod(Time.get_ticks_msec() * 0.001, 3.7) > 0.12
		_tube.light_energy = 1.1 if on else 0.1
	_tube_mat.emission_energy_multiplier = _tube.light_energy * 4.0
	_fan.rotation.y += delta * 2.4
	_update_road()
