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
var _slider: HSlider
var _caption_label: Label
var _skip: Button
var _title: Control
var _cam: Camera3D
var _flash: DirectionalLight3D
var _blocks: Array[StandardMaterial3D] = []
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
var _rain: AudioStreamPlayer
var _ring: AudioStreamWAV


func _ready() -> void:
	shown_this_run = true
	full = replay or IntroSeed.should_play_full()
	replay = false
	seed_hex = IntroSeed.local_seed()
	info = IntroSeed.details(seed_hex)
	_build_world()
	_build_ui()
	_audio = AudioStreamPlayer.new()
	add_child(_audio)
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
			_say(UiKit.t("Suno… don't hang up. The clock stopped at 3:17. They're looking for you. Look outside.") if answered
				else UiKit.t("(The phone stops ringing. Outside, the city is waiting.)"))
		Beat.WINDOW:
			_cam.current = true
			_say(UiKit.t("Look outside. Tilt the phone or drag to look around."))
		Beat.BLACKOUT:
			_say("")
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
	_tube.light_energy = 0.6 + (0.5 if fmod(Time.get_ticks_msec() * 0.001, 3.7) > 0.12 else -0.5)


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
	_call_bg.color = Color(0.03, 0.04, 0.07).lerp(Color("3dd6ff"), pulse)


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
		_flash.light_energy = 6.0
		_audio.stream = SoundBank.thunder
		_audio.play()
	_flash.light_energy = move_toward(_flash.light_energy, 0.0, delta * 20.0)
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
			var m := _blocks[int(order[i])]
			m.emission_energy_multiplier = 0.0
	_suv.position.z = lerpf(-30.0, -13.0, clampf(beat_t / 3.0, 0.0, 1.0))
	_suv_light.rotation.x = lerpf(-0.2, 0.55, clampf((beat_t - 3.0) / 3.0, 0.0, 1.0))   # the beam sweeps up to the window


func blocks_dark() -> int:
	return _blocks.filter(func(m: StandardMaterial3D) -> bool: return m.emission_energy_multiplier == 0.0).size()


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
	if _idle >= IDLE_GUIDE_S:                         # the camera turns towards the way (AC3)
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
	_call_bg = ColorRect.new()
	_call_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_call_bg.color = Color(0.03, 0.04, 0.07)
	_call.add_child(_call_bg)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	col.custom_minimum_size = Vector2(560, 0)
	col.position = Vector2(-280, -220)
	col.add_theme_constant_override("separation", 18)
	_call.add_child(col)
	col.add_child(UiKit.label("Unknown number — Kalapur", 34, UiKit.TEXT))
	col.add_child(UiKit.label("Incoming call…", 22, UiKit.MUTED))
	col.add_child(UiKit.label("Swipe to answer  →", 22, UiKit.OK))
	_slider = HSlider.new()
	_slider.custom_minimum_size = Vector2(560, 90)
	_slider.max_value = 100.0
	_slider.value_changed.connect(func(v: float) -> void:
		if v >= 90.0:
			answer())
	_slider.drag_ended.connect(func(_changed: bool) -> void:
		if beat == Beat.CALL:
			_slider.value = 0.0)
	col.add_child(_slider)
	var dec := UiKit.button("Decline", 22, decline)
	dec.custom_minimum_size = Vector2(0, 72)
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
	var tcol := VBoxContainer.new()
	tcol.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	tcol.custom_minimum_size = Vector2(760, 0)
	tcol.position = Vector2(-380, -120)
	tcol.add_theme_constant_override("separation", 20)
	_title.add_child(tcol)
	var name_label := UiKit.label("AFTERHOURS", 72, UiKit.NEON)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tcol.add_child(name_label)
	var line := UiKit.label("The city only lives at night. Tonight, it's looking for you.", 24, UiKit.TEXT)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tcol.add_child(line)
	var enter := UiKit.button("ENTER THE NIGHT", 30, enter_night)
	enter.custom_minimum_size = Vector2(0, 88)                 # ≥ 56 dp, one thumb (DR-003 AC6)
	tcol.add_child(enter)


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
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("070a12")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("39425e")
	env.environment.ambient_light_energy = 0.5
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color("1a2030")
	env.environment.fog_density = 0.006
	add_child(env)
	_flash = DirectionalLight3D.new()
	_flash.rotation_degrees = Vector3(-60, 20, 0)
	_flash.light_energy = 0.0
	add_child(_flash)
	var wall := _mat(Color("5d6a73"))
	var concrete := _mat(Color("3b3f45"))
	# The chawl room (4 × 4 m) with the window in the -Z wall and the door in the +Z wall.
	_box(Vector3(0, ROOM_Y - 0.1, 0), Vector3(4.4, 0.2, 4.4), concrete)
	_box(Vector3(0, ROOM_Y + 3.1, 0), Vector3(4.4, 0.2, 4.4), wall)
	_box(Vector3(-2.1, ROOM_Y + 1.5, 0), Vector3(0.2, 3.0, 4.4), wall)
	_box(Vector3(2.1, ROOM_Y + 1.5, 0), Vector3(0.2, 3.0, 4.4), wall)
	_box(Vector3(-1.45, ROOM_Y + 1.5, -2.1), Vector3(1.3, 3.0, 0.2), wall)      # window wall, left
	_box(Vector3(1.45, ROOM_Y + 1.5, -2.1), Vector3(1.3, 3.0, 0.2), wall)       # right
	_box(Vector3(0, ROOM_Y + 0.45, -2.1), Vector3(1.6, 0.9, 0.2), wall)         # sill
	_box(Vector3(0, ROOM_Y + 2.6, -2.1), Vector3(1.6, 0.8, 0.2), wall)          # lintel
	_box(Vector3(0, ROOM_Y + 1.5, -2.1), Vector3(1.6, 3.0, 0.2), null, true, false)   # glass: can't climb out (AC2)
	var frame := _mat(Color("6b4a2e"))
	_box(Vector3(-0.78, ROOM_Y + 1.5, -2.0), Vector3(0.06, 1.3, 0.08), frame, false)
	_box(Vector3(0.78, ROOM_Y + 1.5, -2.0), Vector3(0.06, 1.3, 0.08), frame, false)
	_box(Vector3(0, ROOM_Y + 0.92, -2.0), Vector3(1.6, 0.06, 0.12), frame, false)
	_frame_label = Label3D.new()                                                 # the scratched number (AC8)
	_frame_label.text = str(info.window)
	_frame_label.font_size = 48
	_frame_label.pixel_size = 0.0016
	_frame_label.modulate = Color("d9c7a8")
	_frame_label.position = Vector3(-0.5, ROOM_Y + 0.955, -1.93)
	_frame_label.rotation.x = -PI / 2.0 + 0.25
	add_child(_frame_label)
	_box(Vector3(0.45, ROOM_Y + 1.0, -1.95), Vector3(0.07, 0.12, 0.07), _mat(Color("b8bcc2")), false)   # steel tumbler
	_box(Vector3(-1.45, ROOM_Y + 1.5, 2.1), Vector3(1.3, 3.0, 0.2), wall)       # door wall, left
	_box(Vector3(1.45, ROOM_Y + 1.5, 2.1), Vector3(1.3, 3.0, 0.2), wall)        # right
	_box(Vector3(0, ROOM_Y + 2.6, 2.1), Vector3(1.6, 0.8, 0.2), wall)
	_box(Vector3(0, ROOM_Y + 2.9, 0), Vector3(1.2, 0.04, 0.14), _mat(Color("2b2b2b")), false)   # ceiling fan
	_tube = OmniLight3D.new()
	_tube.position = Vector3(0, ROOM_Y + 2.7, -0.5)
	_tube.light_color = Color("e8f4ff")
	_tube.omni_range = 6.0
	add_child(_tube)
	# Stairs up to the roof (a ramp with walls: nobody falls or gets lost, DR-003 AC2) and the roof with a parapet.
	var ramp := _box(Vector3(0, (ROOM_Y + ROOF_Y) / 2.0 - 0.1, 6.5), Vector3(1.6, 0.2, 9.0), concrete)
	ramp.rotation.x = -atan2(ROOF_Y - ROOM_Y, 8.0)
	_box(Vector3(-1.0, ROOF_Y - 1.0, 6.5), Vector3(0.2, 8.0, 9.0), wall)
	_box(Vector3(1.0, ROOF_Y - 1.0, 6.5), Vector3(0.2, 8.0, 9.0), wall)
	_box(Vector3(0, ROOF_Y - 0.1, 16.0), Vector3(12.0, 0.2, 10.0), concrete)
	_box(Vector3(0, ROOF_Y + 0.55, 21.1), Vector3(12.0, 1.1, 0.2), concrete)
	_box(Vector3(-6.1, ROOF_Y + 0.55, 16.0), Vector3(0.2, 1.1, 10.0), concrete)
	_box(Vector3(6.1, ROOF_Y + 0.55, 16.0), Vector3(0.2, 1.1, 10.0), concrete)
	_box(Vector3(0, ROOF_Y + 1.5, 21.3), Vector3(12.0, 3.0, 0.2), null, true, false)
	for i in 6:                                                                  # wet footprints (idle help)
		var z := -0.2 + i * 1.0 if i < 3 else 4.0 + (i - 3) * 4.0
		var y := ROOM_Y + 0.02 if i < 3 else ROOM_Y + (z - 2.5) / 8.0 * (ROOF_Y - ROOM_Y) + 0.05
		var fp := _box(Vector3(0.15 if i % 2 else -0.15, y, z), Vector3(0.12, 0.01, 0.26), _mat(Color("3dd6ff"), 2.0), false)
		fp.visible = false
		_footprints.append(fp)
	# The city outside: blocks with lit windows, the street, the clock tower (always lit), a train and the SUV.
	var rng := RandomNumberGenerator.new()
	rng.seed = IntroSeed.seed_number(seed_hex)
	for i in IntroSeed.BLOCKS:
		var m := _mat(Color("191c24"))
		m.emission_enabled = true
		m.emission = Color("ffb35c").lerp(Color("3dd6ff"), rng.randf() * 0.4)
		m.emission_energy_multiplier = 0.22
		_blocks.append(m)
		var x := -40.0 + i * 11.0
		var h := rng.randf_range(10.0, 26.0)
		_box(Vector3(x, h / 2.0, rng.randf_range(-45.0, -30.0)), Vector3(8.0, h, 8.0), m, false)
	_box(Vector3(0, -0.1, -15.0), Vector3(120.0, 0.2, 14.0), _mat(Color("1d2026")), false)
	_box(Vector3(TOWER_TOP.x, 20.0, TOWER_TOP.z), Vector3(6.0, 40.0, 6.0), _mat(Color("2a2c33")), false)
	_box(TOWER_TOP, Vector3(7.0, 7.0, 0.4), _mat(Color("fff1c8"), 3.0), false)
	var clock := Label3D.new()
	clock.text = "3:17"
	clock.font_size = 256
	clock.pixel_size = 0.018
	clock.modulate = Color("2a2c33")
	clock.position = TOWER_TOP + Vector3(0, 0, 0.3)
	add_child(clock)
	var board := Label3D.new()
	board.text = str(info.train)
	board.font_size = 64
	board.pixel_size = 0.03
	board.modulate = Color("ffb35c")
	board.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	board.position = Vector3(18, 4, -22)
	add_child(board)
	_suv = _box(Vector3(3, 0.8, -30), Vector3(1.9, 1.6, 4.6), _mat(info.suv), false)
	_suv.visible = false
	_suv_light = SpotLight3D.new()
	_suv_light.position = Vector3(0, 0.4, -2.4)
	_suv_light.rotation.y = PI
	_suv_light.light_energy = 4.0
	_suv_light.spot_range = 40.0
	_suv.add_child(_suv_light)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	add_child(_cam)
	look(0.0, 0.0)
	_cam.current = true
