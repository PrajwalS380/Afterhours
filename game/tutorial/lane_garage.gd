class_name LaneGarage
extends Node3D
## First night, step 3 (DR-007): the wet lane and the garage. The player learns to move, sneak, vault, slide,
## sprint, pick up, shoot, reload and use cover by doing it inside the story. No tutorial screens: a hint only ever
## appears as a glowing ring on the control itself, once, and only if the player didn't use it in time (AC3).
##
## One scene holds both sets (D-1035): the lane runs straight into the garage, so there is no loading cut.
## Movement is only ever PlayerBody.apply_command() (T-19, AC1); enemies are normal BotBrain bots (AC2).

signal beat(id: String)                ## story beats, in order (tests and the sim listen)
signal finished_scene

const PlayerScene := preload("res://game/actors/player.tscn")
const RigScene := preload("res://game/camera/camera_rig.tscn")
const PISTOL := "res://game/data/weapons/vesper9.tres"   ## fictional sidearm (AC10)
const NEXT := "res://game/tutorial/docks_night.tscn"      ## DR-009: Meera, the container yard, the last boat

# Layout along the lane (the player walks towards -Z).
const START := Vector3(0.0, 0.0, 2.0)
const LIGHT_ZONE := Vector2(-13.0, -25.0)       ## z range the searchlight sweeps
const CART := Vector3(1.35, 0.0, -20.0)        ## leaves a 1.1 m gap to the wall to hide in
const WALL_Z := -29.0                           ## broken wall: vault it
const WALL_HEIGHT := 1.0
const SHUTTER_Z := -36.0                        ## half-open shutter: slide under it
const SHUTTER_GAP := 1.3                        ## standing is 1.8 m, crouching 1.2 m
const ROAD := Vector2(-41.0, -53.0)             ## main road z range: sprint between headlights
const GARAGE_Z := -56.0                         ## garage front (lane_done checkpoint)
const GARAGE_BACK := -78.0
const CAR_COVER := Vector3(0.0, 0.0, -67.0)
const STASH := Vector3(4.6, 0.0, -75.2)
const EXIT := Vector3(-4.0, 0.0, -77.4)
const SEEN_RADIUS := 2.5
const FOLLOW_S := 3.0
const CAUGHT_GRACE_S := 4.0                     ## after a catch, the light needs a moment to find you again
const MAX_CATCHES := 3                          ## then the jeep drives off: nobody gets stuck here (AC4)
const NEAR_SHOT_M := 2.5

enum Beat { LANE, LIGHT, VAULT, SHUTTER, ROAD, GARAGE, STASH, FIGHT, CLEAR, DONE }

var tuning: TutorTuning = preload("res://game/tutorial/tutor_tuning.tres")
var tutor: AdaptiveTutor
var api = SocialApi.new()
var with_backend := true               ## tests: false (no server calls, no scene change)
var reduced := false
var stage: Beat = Beat.LANE
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var hints: HintOverlay
var brains: Array[BotBrain] = []
var enemies: Array[PlayerBody] = []
var params := {}
var caption := ""
var short_path := false
var forced_reload := false             ## AC5: the gun ran dry and the player reloaded
var near_shots := 0
var downs_saved := 0
var meera_early := false
var game_over_shown := false           ## must stay false (AC6)
var times := {}                        ## beat name → seconds since start
var clock := 0.0

var _layer: CanvasLayer
var _caption: Label
var cue: Cue
var way: WayLight                      ## arrows of light on the ground towards where to go (D-1615)
var _caption_left := 0.0
var _fade: ColorRect
var _env: Environment
var _road_mat: ShaderMaterial
var _lamps: Array = []
var _search: SpotLight3D
var _search_shaft: MeshInstance3D
var _search_z := -19.0
var _search_t := 0.0
var _follow_left := 0.0
var _hide_pending := false
var _grace_left := 0.0
var _jeep_gone := false
var _footprints: Array[MeshInstance3D] = []
var _shutter: Node3D
var _cars: Array[Node3D] = []
var _car_t := 0.0
var _dog: Node3D
var _dog_gone := false
var _cover_glow: MeshInstance3D
var _back_door: Node3D
var _stash_panel: MeshInstance3D
var _vault_from := -1.0
var _fight_t := 0.0
var _last_player_shot := 0.0
var _flanked := false
var _had_weapon := false
var _forced_dry := false
var _tube: OmniLight3D
var _audio: CombatAudio
var _weather: Weather


func _ready() -> void:
	process_physics_priority = -10        # the light aim assist runs before LocalInput builds the command
	reduced = Settings.reduced_motion()
	tutor = AdaptiveTutor.new(tuning)
	params = tutor.params()
	_build_environment()
	_build_lane()
	_build_road()
	_build_garage()
	_spawn_player()
	_build_ui()
	if is_inside_tree() and not Engine.is_editor_hint():
		var fx := SceneFx.install(self, rig, player, [player])
		_audio = fx.get("audio")
		_weather = fx.get("weather")
		if _weather:
			_weather.lit_streaks = true
	if TutorialProgress.has("lane_done"):      # AC9: a crash resumes at the last checkpoint
		_resume_at_garage()
	else:
		_say(tr("Docks by 4 AM"), 4.0, ["clock", "boat"])
		Haptics.buzz(120, 0.5)
		_mark("lane")


## Where everything starts after a crash past the lane: the garage door.
func _resume_at_garage() -> void:
	player.global_position = Vector3(0, 0, GARAGE_Z - 1.5)
	player.reset_physics_interpolation()
	for f in _footprints:
		f.visible = false
	_enter_garage()


# ---------------------------------------------------------------- tick

func _physics_process(dt: float) -> void:
	if player == null:
		return
	clock += dt
	_watch_controls()
	_tick_tutor(dt)
	_tick_search(dt)
	_tick_cars(dt)
	_tick_dog(dt)
	_tick_footprints()
	_tick_stage(dt)
	if way:
		way.goal = way_goal()
	if _weather and rig:
		_weather.indoors = in_garage(rig.global_position)
	if stage == Beat.FIGHT:
		_tick_fight(dt)
		_assist(dt)
	if _caption_left > 0.0:
		_caption_left -= dt
		if _caption_left <= 0.0 and _caption:
			_caption.text = ""
			caption = ""


func _tick_stage(_dt: float) -> void:
	var z := player.global_position.z
	match stage:
		Beat.LANE:
			if z < LIGHT_ZONE.x:
				stage = Beat.LIGHT
				_mark("light")
				hints.need("crouch")
		Beat.LIGHT:
			if z < LIGHT_ZONE.y:
				stage = Beat.VAULT
				_vault_from = clock
				_mark("vault")
				hints.need("jump")
		Beat.VAULT:
			if z < WALL_Z - 0.6:
				tutor.vault_s = clock - _vault_from
				hints.used("jump")
				stage = Beat.SHUTTER
				_mark("shutter")
				params = tutor.params()
				short_path = bool(params.short_path)
				if short_path:            # AC8: skilled players get the shorter way through
					_raise_shutter()
				else:
					hints.need("crouch")
				hints.max_hints = int(params.hints)
		Beat.SHUTTER:
			if z < SHUTTER_Z - 0.8:
				stage = Beat.ROAD
				_mark("road")
				_say(tr("Run"), 2.5, ["car", "run"], true)
				hints.need("sprint")
		Beat.ROAD:
			if z < GARAGE_Z:
				_enter_garage()
		Beat.GARAGE:
			if player.current_weapon() != null:
				_on_armed()
		Beat.STASH:
			pass
		Beat.CLEAR:
			if player.global_position.distance_to(EXIT) < 1.6:
				finish()


## Where the light on the ground leads right now (INF: nowhere, you are busy).
func way_goal() -> Vector3:
	match stage:
		Beat.LANE, Beat.LIGHT:
			if _follow_left > 0.0 and _hide_pending:
				return CART + Vector3(0.75, 0, 0)       # behind the cart
			return Vector3(0, 0, LIGHT_ZONE.y - 1.0)
		Beat.VAULT:
			return Vector3(0, 0, WALL_Z - 1.4)
		Beat.SHUTTER:
			return Vector3(0, 0, SHUTTER_Z - 1.6)
		Beat.ROAD:
			return Vector3(0, 0, GARAGE_Z - 1.0)
		Beat.GARAGE:
			return STASH
		Beat.CLEAR:
			return EXIT
	return Vector3.INF


func _watch_controls() -> void:
	if player.stance == PlayerBody.Stance.CROUCH or player.is_sliding():
		hints.used("crouch")
	if player.is_mantling():
		hints.used("jump")
	if player.is_sprinting:
		hints.used("sprint")
	var w := player.current_weapon()
	if w and w.reload_left > 0.0:
		hints.used("reload")
		if _forced_dry:
			forced_reload = true
	if w and stage == Beat.FIGHT and w.ammo == 0 and w.reload_left <= 0.0:
		hints.need("reload")


func _tick_tutor(dt: float) -> void:
	if stage < Beat.FIGHT and stage != Beat.GARAGE and player.horizontal_speed() < 0.2:
		tutor.idle_s += dt
	if stage == Beat.FIGHT and clock - _last_player_shot > 1.0:
		tutor.idle_s += dt * 0.25


# ---------------------------------------------------------------- the searchlight (AC4)

## Is the player in the beam right now? Crouching under it keeps you hidden.
static func seen_by_light(pos: Vector3, crouched: bool, beam_z: float) -> bool:
	if crouched or hidden_by_cart(pos):
		return false
	if pos.z > LIGHT_ZONE.x + 1.0 or pos.z < LIGHT_ZONE.y - 1.0:
		return false
	return absf(pos.z - beam_z) < SEEN_RADIUS


## Under the garage roof (the rain stops; it keeps drumming on the shutter outside).
static func in_garage(pos: Vector3) -> bool:
	return pos.z < GARAGE_Z - 0.2 and pos.z > GARAGE_BACK and absf(pos.x) < 6.0


## Behind the cart (between it and the wall), out of the beam's line.
static func hidden_by_cart(pos: Vector3) -> bool:
	return pos.x > CART.x + 0.3 and absf(pos.z - CART.z) < 1.6


func _tick_search(dt: float) -> void:
	_search_t += dt * (0.35 if reduced else 0.55)
	var sweep_z := lerpf(LIGHT_ZONE.x - 1.0, LIGHT_ZONE.y + 1.0, 0.5 + 0.5 * sin(_search_t))
	var crouched := player.stance != PlayerBody.Stance.STAND
	if _follow_left > 0.0:
		_follow_left -= dt
		_search_z = lerpf(_search_z, player.global_position.z, minf(1.0, dt * 4.0))
		if hidden_by_cart(player.global_position) or crouched:
			_hide_pending = false
		if _follow_left <= 0.0:
			if _hide_pending:
				_say(tr("Keep low"), 2.0, ["eye", "crouch"])
			_hide_pending = false
	else:
		_grace_left -= dt
		_search_z = lerpf(_search_z, sweep_z, minf(1.0, dt * 2.0))
		if not _jeep_gone and _grace_left <= 0.0 and stage in [Beat.LIGHT, Beat.LANE] \
				and seen_by_light(player.global_position, crouched, _search_z):
			_caught()
	if _search:
		var target := Vector3(2.9, 0.0, _search_z)
		_search.look_at(target, Vector3.UP)
		if _search_shaft:
			var dir := (target - _search.global_position)
			_search_shaft.global_position = _search.global_position + dir * 0.5
			_search_shaft.look_at(target, Vector3.UP)
			_search_shaft.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
			_search_shaft.scale = Vector3(1, dir.length() / 10.0, 1)


## Seen: a whistle, the light sticks to you for 3 s, the player ducks behind the cart. Never a fail (AC4).
func _caught() -> void:
	tutor.seen += 1
	_follow_left = FOLLOW_S
	_grace_left = FOLLOW_S + CAUGHT_GRACE_S
	if tutor.seen >= MAX_CATCHES:
		_jeep_gone = true
		_say(tr("Go now"), 2.5, ["ok", "run"])
		get_tree().create_timer(FOLLOW_S).timeout.connect(func() -> void:
			if is_instance_valid(_search):
				_search.visible = false
				_search_shaft.visible = false)
		beat.emit("seen")
		return
	_hide_pending = true
	_say(tr("Hide!"), FOLLOW_S, ["eye", "hide"], true)
	Haptics.buzz(60, 0.4)
	beat.emit("seen")


# ---------------------------------------------------------------- the garage fight (AC2, AC5, AC6)

func _enter_garage() -> void:
	stage = Beat.GARAGE
	params = tutor.params()
	_set_hint_cap()
	_mark("garage")
	TutorialProgress.report(api if with_backend else null, "lane_done", tutor.summary())
	_say(tr("Find the gun"), 3.5, ["search", "gun"])
	hints.need("interact")


func _on_armed() -> void:
	stage = Beat.STASH
	hints.used("interact")
	_had_weapon = true
	var w := player.current_weapon()
	w.ammo = mini(w.ammo, 3)         # AC5: the first fight runs the gun dry on purpose
	_forced_dry = true
	player.inventory.vest_level = maxi(player.inventory.vest_level, int(params.vest))
	_mark("armed")
	_say(tr("They're here"), 2.5, ["enemy"], true)
	get_tree().create_timer(2.5).timeout.connect(_start_fight)


func _start_fight() -> void:
	if stage != Beat.STASH:
		return
	stage = Beat.FIGHT
	_fight_t = 0.0
	_last_player_shot = clock
	params = tutor.params()
	_set_hint_cap()
	var count := clampi(int(params.enemies), 1, 3)
	for i in count:
		_spawn_enemy(i, float(params.difficulty))
	hints.need("fire")
	_mark("fight")


func _spawn_enemy(i: int, difficulty: float) -> void:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = ["Shetty", "Babu", "Kaalia"][i]
	b.team = 1
	b.shooter_id = 50 + i
	b.is_bot = true
	add_child(b)
	b.global_position = Vector3(-2.5 + i * 2.5, 0.0, GARAGE_Z - 1.0)
	b.rotation.y = 0.0
	b.reset_physics_interpolation()
	b.set_visor_color(Color(0.9, 0.35, 0.2))
	b.give_weapon(load(PISTOL))
	b.inventory.infinite_ammo = true
	b.shot_fired.connect(_on_enemy_shot)
	b.died.connect(func(_by: Node) -> void: _check_clear())
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.reaction_bonus = tuning.reaction_bonus
	brain.view_range = 30.0
	brain.waypoints.assign([CAR_COVER + Vector3(-3, 0, 2), CAR_COVER + Vector3(3, 0, 2)])
	add_child(brain)
	brain.setup(b, 4100 + i * 31)
	brain.target = player
	brains.append(brain)
	enemies.append(b)
	if _audio:
		_audio.watch([b])          # sound indicators work in the garage fight (AC12)


## A bot's bullet landed: if it was close, that's when the cover hint is worth showing (AC5).
func _on_enemy_shot(result: Dictionary) -> void:
	var at: Vector3 = result.get("position", Vector3.INF)
	if at == Vector3.INF or player == null:
		return
	if at.distance_to(player.global_position + Vector3(0, 1.0, 0)) < NEAR_SHOT_M:
		near_shots += 1
		if near_shots == 1:
			_show_cover()


func _show_cover() -> void:
	hints.need("cover")
	if _cover_glow:
		_cover_glow.visible = true
		get_tree().create_timer(5.0).timeout.connect(func() -> void:
			if is_instance_valid(_cover_glow):
				_cover_glow.visible = false)


## Went down in the tutorial: no game over (AC6). 30% health, Meera's voice, the bots back off for 5 s.
func _on_saved(_by: Node) -> void:
	downs_saved += 1
	tutor.downs += 1
	_say(tr("Meera: \"Get up. Now.\""), 3.0)
	_play_voice("tut_meera_get_up")
	Haptics.buzz(200, 0.8)
	for brain in brains:
		brain.hold_fire_left = tuning.back_off_s
	params = tutor.params()
	_set_hint_cap()


## Hint budget follows the tutor (struggling players get more, skilled fewer), never below what was already shown.
func _set_hint_cap() -> void:
	hints.max_hints = maxi(hints.shown.size(), int(params.hints))


func _tick_fight(dt: float) -> void:
	_fight_t += dt
	if not _flanked and clock - _last_player_shot > tuning.flank_after_s:
		_flanked = true                    # hesitating behind cover: they come round the sides
		for i in brains.size():
			if is_instance_valid(brains[i]):
				brains[i].order_move(CAR_COVER + Vector3(-3.5 if i % 2 == 0 else 3.5, 0, -2.5), 15.0)
	if _fight_t > tuning.meera_after_s:
		meera_early = true                 # nobody stays stuck: Meera's people arrive and the men run
		_say(tr("They run"), 2.5, ["car", "ok"])
		for b in enemies:
			if is_instance_valid(b):
				b.queue_free()
		for brain in brains:
			if is_instance_valid(brain):
				brain.queue_free()
		enemies.clear()
		brains.clear()
		_clear()


func _check_clear() -> void:
	for b in enemies:
		if is_instance_valid(b) and b.is_alive():
			return
	_clear()


func _clear() -> void:
	if stage != Beat.FIGHT:
		return
	stage = Beat.CLEAR
	_mark("clear")
	hints.pending.clear()
	if _back_door:
		var tw := create_tween()
		tw.tween_property(_back_door, "position:y", 2.6, 0.8)
	_say(tr("Out the back"), 3.0, ["door", "boat"])
	Haptics.buzz(80, 0.4)


## Light aim assist (D-200: this offline fight only, never with other players): when a bot is inside a small cone
## round the crosshair, the aim drifts slowly towards its chest. It never snaps and never pulls past the target.
static func assist_step(yaw: float, pitch: float, eye: Vector3, target: Vector3, cone_deg: float, rate_deg_s: float,
		dt: float) -> Vector2:
	var to := target - eye
	if to.length() < 0.5:
		return Vector2(yaw, pitch)
	var want_yaw := atan2(-to.x, -to.z)
	var want_pitch := atan2(to.y, Vector2(to.x, to.z).length())
	var dy := wrapf(want_yaw - yaw, -PI, PI)
	var dp := want_pitch - pitch
	if Vector2(dy, dp).length() > deg_to_rad(cone_deg):
		return Vector2(yaw, pitch)
	var step := deg_to_rad(rate_deg_s) * dt
	return Vector2(yaw + clampf(dy, -step, step), pitch + clampf(dp, -step, step))


func _assist(dt: float) -> void:
	if controller == null or not player.is_alive():
		return
	var best: PlayerBody = null
	var best_d := INF
	for b in enemies:
		if is_instance_valid(b) and b.is_alive():
			var d := b.global_position.distance_to(player.global_position)
			if d < best_d:
				best_d = d
				best = b
	if best == null:
		return
	var a := assist_step(controller.yaw, controller.pitch, player.eye_position(),
		best.global_position + Vector3(0, 1.3, 0), tuning.assist_cone_deg, tuning.assist_rate_deg_s, dt)
	controller.yaw = a.x
	controller.pitch = a.y


# ---------------------------------------------------------------- beats, captions, finish

func _mark(id: String) -> void:
	times[id] = snappedf(clock, 0.1)
	beat.emit(id)


## `icons`: shown big instead of the words (D-1615); the words stay for screen readers and "Words under icons".
func _say(text: String, seconds: float, icons: Array = [], danger := false) -> void:
	caption = text
	_caption_left = seconds
	if cue:
		if icons.is_empty():
			cue.clear()
		else:
			cue.show_icons(icons, seconds, text, danger)
	if _caption:
		_caption.text = text if icons.is_empty() else ""


func _play_voice(id: String) -> void:
	var s := VoiceLines.stream(id)
	if s == null or not is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = VoiceLines.phone_bus()
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func finish() -> void:
	if stage == Beat.DONE:
		return
	stage = Beat.DONE
	_mark("done")
	var data := tutor.summary()
	data["seconds"] = roundi(clock)
	data["short_path"] = short_path
	data["meera_early"] = meera_early
	TutorialProgress.report(api if with_backend else null, "garage_done", data)
	finished_scene.emit()
	if with_backend:
		get_tree().change_scene_to_file.call_deferred(NEXT)


# ---------------------------------------------------------------- player + UI

func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	player.display_name = "You"
	player.tutorial_safety = true          # AC6
	player.safety_health = tuning.recover_health
	add_child(player)
	player.global_position = START
	player.reset_physics_interpolation()
	player.saved_from_down.connect(_on_saved)
	player.damaged.connect(func(amount: float, _from: Node) -> void: tutor.damage += amount)
	player.shot_fired.connect(func(r: Dictionary) -> void:
		_last_player_shot = clock
		_flanked = false
		hints.used("fire")
		tutor.on_shot(str(r.get("zone", "")) != ""))

	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player

	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	add_child(controller)


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	hud = CombatHud.new()
	_layer.add_child(hud)
	hud.attach(player, rig)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.confirm_menu = false   # MENU does nothing on the first night (D-1331)
	touch.menu_pressed.connect(func() -> void: pass)    # no quitting the first night from the HUD menu
	touch.view_pressed.connect(func() -> void: rig.toggle_view())

	hints = HintOverlay.new()
	hints.touch = touch
	hints.wait_s = tuning.hint_wait_s
	hints.max_hints = int(params.hints)
	hints.reduced = reduced
	_layer.add_child(hints)
	cue = Cue.on(_layer)
	way = WayLight.new()
	way.walker = player
	add_child(way)

	_caption = Label.new()
	_caption.anchor_left = 0.0
	_caption.anchor_right = 1.0
	_caption.anchor_top = 0.08
	_caption.anchor_bottom = 0.08
	_caption.offset_left = 220.0
	_caption.offset_right = -220.0
	_caption.offset_bottom = 60.0
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 26)
	_caption.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_caption.add_theme_constant_override("outline_size", 6)
	_layer.add_child(_caption)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	if is_inside_tree():
		create_tween().tween_property(_fade, "color:a", 0.0, 0.2 if reduced else 1.2)


# ---------------------------------------------------------------- world: helpers

func _solid(node_name: String, pos: Vector3, size: Vector3, mat: Material, rot_deg := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.rotation_degrees = rot_deg
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)
	return body


func _deco(m: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return NightKit.mesh(self, m, mat, pos, rot)


func _box_mesh(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


# ---------------------------------------------------------------- world: environment and lane

func _build_environment() -> void:
	var prof: Dictionary = Graphics.profile()
	_env = NightKit.environment("steady rain", prof)
	# Same night floor as the match maps (D-1359): readable faces and props, still night.
	_env.ambient_light_energy = Greybox.NIGHT_AMBIENT
	_env.tonemap_exposure = 1.7
	_env.adjustment_contrast = 1.0   # D-1551: keeps detail in the dark parts
	NightKit.set_sky(_env, 1.0, 0.0)
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)


func _build_lane() -> void:
	# Ground: one wet surface for the whole walk (puddles, rain rings, lamp streaks).
	_road_mat = NightKit.wet_road(0.6)
	_solid("ground", Vector3(0, -0.5, -38), Vector3(60, 1, 90), _road_mat)
	var kerb := NightKit.concrete(Color(0.34, 0.33, 0.31))
	var brick := NightKit.brick(Color(0.36, 0.2, 0.15), 0.25)
	var plaster := NightKit.plaster(Color(0.52, 0.6, 0.56), 0.0, 0.5)
	# Lane walls: chawl backs on the left, brick godown on the right, with a gap for the main road.
	_solid("lane_wall_l", Vector3(-3.2, 4.0, -19.5), Vector3(0.4, 8.0, 43.0), plaster)
	_solid("lane_wall_r", Vector3(3.2, 3.0, -19.5), Vector3(0.4, 6.0, 43.0), brick)
	_solid("lane_end_back", Vector3(0, 4.0, 3.4), Vector3(6.8, 8.0, 0.4), plaster)
	_solid("gutter_l", Vector3(-2.75, 0.06, -19.5), Vector3(0.5, 0.12, 43.0), kerb)
	_solid("gutter_r", Vector3(2.75, 0.06, -19.5), Vector3(0.5, 0.12, 43.0), kerb)
	# Pipes and cables: the clutter that makes a Kalapur lane read as real.
	_build_chawl_backs()
	_prop("cables", Vector3.ZERO, 0.0, lane_cables)
	# Two sodium lamps and a tube light over a doorway.
	_lamps.append(NightKit.street_lamp(self, Vector3(2.9, 0, -6.0), NightKit.SODIUM, 5.5, -1.0, 0.7))
	_lamps.append(NightKit.street_lamp(self, Vector3(-2.9, 0, -32.0), NightKit.SODIUM, 5.5, 1.0, 0.7))
	var tube := OmniLight3D.new()
	tube.light_color = Color(0.75, 0.95, 0.85)
	tube.light_energy = 0.9
	tube.omni_range = 6.0
	tube.position = Vector3(-2.6, 2.6, -11.0)
	add_child(tube)
	_deco(_box_mesh(Vector3(0.034, 0.034, 1.12)), NightKit.glow_mat(Color(0.75, 0.95, 0.85), 4.0), Vector3(-2.94, 2.725, -11.0))
	_prop("tube_batten", Vector3(-3.0, 2.88, -11.0), PI * 0.5, HideoutRoom.tube_batten)
	_prop("chawl_door", Vector3(-3.0, 0.12, -11.0), PI * 0.5, chawl_door)
	_prop("meter_board", Vector3(-3.0, 1.55, -12.3), PI * 0.5, meter_board)
	_fill_lane()
	NightKit.set_road_lights(_road_mat, _lamps)

	_build_footprints()
	_build_searchlight()
	_build_cart()
	_build_wall_and_shutter()
	_build_dog()


## The godown side of the lane and what people leave out (D-1575): goods doors with a lamp over each, monsoon
## tarpaulins overhead, a bicycle and sacks against the walls. All of it hugs the walls: the walk and the hiding
## places are as they were.
func _fill_lane() -> void:
	var at := 0
	for z: float in [-10.6, -26.8]:
		_prop("goods_door_%d" % at, Vector3(3.0, 0.12, z), -PI * 0.5, GarageParts.goods_door.bind(["7", "9"][at]))
		at += 1
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.78, 0.48)
		lamp.light_energy = 1.7
		lamp.omni_range = 5.5
		lamp.position = Vector3(2.4, 3.1, z)
		add_child(lamp)
	_prop("tarp_a", Vector3(0, 4.7, -7.6), 0.0, GarageParts.tarp.bind(6.0, Color(0.05, 0.16, 0.36)))
	_prop("tarp_b", Vector3(0, 5.0, -29.6), 0.0, GarageParts.tarp.bind(6.0, Color(0.36, 0.26, 0.06)))
	_prop("bicycle", Vector3(-3.0, 0.12, -7.6), PI * 0.5, GarageParts.bicycle)
	_hide_look(_solid("bicycle_box", Vector3(-2.78, 0.55, -7.6), Vector3(0.4, 0.9, 1.7), null))


## Fills the garage's walls (D-1575); each thing stands on a plain box. Nothing new in the middle, where the fight is.
func _fill_garage() -> void:
	for thing: Array in [["tyre_rack", Vector3(6.0, 0, -68.6), -PI * 0.5, GarageParts.tyre_rack, Vector3(2.5, 1.9, 0.7)],
			["parts_shelf", Vector3(-6.0, 0, -66.6), PI * 0.5, GarageParts.parts_shelf, Vector3(2.4, 2.2, 0.5)],
			["gas_trolley", Vector3(6.0, 0, -65.6), -PI * 0.5, GarageParts.gas_trolley, Vector3(0.7, 1.4, 0.45)],
			["tool_board", Vector3(-6.0, 1.95, -71.0), PI * 0.5, GarageParts.tool_board, Vector3.ZERO],
			["hoist", Vector3(0.2, 0, -76.6), 0.0, GarageParts.hoist, Vector3(1.0, 1.8, 1.5)]]:
		_prop("garage_" + thing[0], thing[1], thing[2], thing[3])
		var s: Vector3 = thing[4]
		if s != Vector3.ZERO:
			var out := Basis(Vector3.UP, thing[2]) * Vector3(0, 0, 0.1 if thing[0] == "hoist" else s.z * 0.5)
			_hide_look(_solid("garage_%s_box" % thing[0], thing[1] + out + Vector3(0, s.y * 0.5, 0), s, null, Vector3(0, rad_to_deg(thing[2]), 0)))
	_fit_out()
	# Walls painted blue to shoulder height with a cream line, as every workshop has, and steel beams under the slab.
	var dado := NightKit.plaster(Color(0.13, 0.25, 0.3), 0.0, -0.3)
	var line := NightKit.paint(Color(0.6, 0.55, 0.42), 0.6)
	var mid := (GARAGE_Z + GARAGE_BACK) / 2.0
	var depth := GARAGE_Z - GARAGE_BACK - 0.4
	for s: float in [-1.0, 1.0]:
		_deco(_box_mesh(Vector3(0.012, 1.4, depth)), dado, Vector3(s * 5.996, 0.7, mid))
		_deco(_box_mesh(Vector3(0.014, 0.05, depth)), line, Vector3(s * 5.996, 1.42, mid))
	_deco(_box_mesh(Vector3(9.0, 1.4, 0.012)), dado, Vector3(1.7, 0.7, GARAGE_BACK + 0.204))
	_deco(_box_mesh(Vector3(9.0, 0.05, 0.014)), line, Vector3(1.7, 1.42, GARAGE_BACK + 0.204))
	var steel := NightKit.paint(Color(0.2, 0.12, 0.08), 0.6, 0.4)
	for i in 5:
		for y: float in [4.68, 4.96]:
			_deco(_box_mesh(Vector3(12.0, 0.03, 0.2)), steel, Vector3(0, y, GARAGE_Z - 2.4 - i * 4.4))
		_deco(_box_mesh(Vector3(12.0, 0.26, 0.02)), steel, Vector3(0, 4.82, GARAGE_Z - 2.4 - i * 4.4))


## The rest of a working garage (D-1595): a car up on the lift, a tool chest, a compressor, tyres, the tin roof, floor
## paint, two more lamps, the wall clutter, and the front on the road with its name board. Only the lift's posts, the
## chest, the compressor and the tyre stack are solid, all of them against the walls.
func _fit_out() -> void:
	var lift := Vector3(4.55, 0, GARAGE_Z - 3.9)
	for s: float in [-1.0, 1.0]:
		_hide_look(_solid("lift_post", lift + Vector3(s * 1.3, 1.8, 0), Vector3(0.24, 3.6, 0.32), null))
	for thing: Array in [["tool_chest", Vector3(-6.0, 0, -63.4), PI * 0.5, GarageParts.tool_chest, Vector3(0.9, 1.35, 0.5)],
			["compressor", Vector3(-6.0, 0, -57.8), PI * 0.5, GarageParts.compressor, Vector3(1.3, 1.0, 0.55)],
			["tyres", Vector3(5.5, 0, -71.6), 0.0, BusinessParts.tyre_stack.bind(5), Vector3(0.7, 1.05, 0.7)]]:
		var s: Vector3 = thing[4]
		_prop("garage_" + thing[0], thing[1], thing[2], thing[3])
		var out := Basis(Vector3.UP, thing[2]) * Vector3(0, 0, 0.0 if thing[0] == "tyres" else s.z * 0.5)
		_hide_look(_solid("garage_%s_box" % thing[0], thing[1] + out + Vector3(0, s.y * 0.5, 0), s, null, Vector3(0, rad_to_deg(thing[2]), 0)))
	if DisplayServer.get_name() == "headless":
		return
	var mid := (GARAGE_Z + GARAGE_BACK) / 2.0
	var depth := GARAGE_Z - GARAGE_BACK
	_prop("garage_lift", lift, 0.0, GarageParts.car_lift)
	var up := MeshInstance3D.new()
	up.name = "CarOnLift"
	up.mesh = ParkedCars.mesh("car_saranga_silver")
	up.position = lift + Vector3(0, GarageParts.LIFT_H - 0.16, 0)
	add_child(up)
	_prop("garage_tin_roof", Vector3(0, 4.99, mid), 0.0, GarageParts.tin_roof.bind(12.0, depth))
	_prop("garage_floor_lines", Vector3(0, 0.02, mid), 0.0, GarageParts.floor_lines.bind(12.0, depth))
	_prop("garage_street_front", Vector3(0, 0, GARAGE_Z + 0.2), 0.0, GarageParts.front)
	var board := Label3D.new()
	board.name = "GarageName"
	board.text = "SAGAR MOTOR WORKS"
	board.font_size = 110
	board.pixel_size = 0.0052
	board.outline_size = 0
	board.modulate = Color(0.95, 0.78, 0.36)
	board.position = Vector3(0, 4.42, GARAGE_Z + 0.375)
	add_child(board)
	var put := [["clock", Vector3(-6.0, 0, -69.0), PI * 0.5], ["calendar", Vector3(-6.0, 0, -61.6), PI * 0.5], ["switch", Vector3(-6.0, 0, -59.2), PI * 0.5],
		["calendar", Vector3(6.0, 0, -73.0), -PI * 0.5], ["shelf", Vector3(6.0, 0, -63.6), -PI * 0.5]]
	for i in put.size():
		_prop("garage_wall_%s_%d" % [put[i][0], i], put[i][1], put[i][2], func(k: PartKit) -> void: RoomParts.build(k, put[i][0]))
	for at: Vector3 in [Vector3(-2.2, 4.5, GARAGE_Z - 5.0), Vector3(1.0, 4.5, GARAGE_BACK + 3.6)]:
		_prop("garage_tube", at + Vector3(0, 0.3, 0), 0.0, tube_fitting)
		var l := OmniLight3D.new()
		l.light_color = Color(0.86, 0.95, 0.9)
		l.light_energy = 1.7
		l.omni_range = 8.5
		l.position = at
		add_child(l)
	var sign := SpotLight3D.new()                                  # the swan-neck lamps, as one
	sign.light_color = Color(1.0, 0.8, 0.52)
	sign.light_energy = 5.0
	sign.spot_range = 7.0
	sign.spot_angle = 62.0
	add_child(sign)
	sign.look_at_from_position(Vector3(0, 5.3, GARAGE_Z + 1.9), Vector3(0, 3.0, GARAGE_Z), Vector3.UP)


## The chawl backs along the left of the lane (D-1397): a two-storey plaster face with concrete floor bands, blind
## windows with sills and sunshades (a flat grille over the ground-floor ones people walk past, an AC box under
## some upstairs), a door under the tube light, and rainwater pipes from the roof to the gutter. All from the city's
## building parts, merged into one mesh per surface.
func _build_chawl_backs() -> void:
	var b := BuildingParts.Batch.new()
	var basis := Basis(Vector3.UP, PI * 0.5)                       # +z out of the wall = +x into the lane
	var line := -3.0 - BuildingParts.FACE                           # the units' wall centre line
	var keep_clear := [WALL_Z, SHUTTER_Z, -32.0, -11.0]
	for y: float in [3.4, 7.94]:
		b.put("lane", "band", Transform3D(basis * Basis.from_scale(Vector3(43.0, 0.7 if y > 7.0 else 1.0, 1.0)), Vector3(line, y, -19.5)))
	var i := 0
	var z := -0.6
	while z > -40.5:
		var clear := true
		for c: float in keep_clear:
			if absf(z - c) < 1.4:
				clear = false
		if clear:
			for lv in 2:
				var at := Transform3D(basis, Vector3(line, 1.0 + lv * 3.6, z))
				b.put("lane", "win_blind", at)
				if lv == 0:
					b.put("lane", "win_grille", at)
				elif (i * 5 + 3) % 3 == 0:
					b.put("lane", "win_ac", at)
		i += 1
		z -= 3.3
	for pz: float in [-2.2, -15.4, -25.4, -40.0]:
		var base := Vector3(line, 0.12, pz)
		b.put("lane", "pipe_shoe", Transform3D(basis, base))
		var f := 0
		while f * 3.0 + 0.3 < 7.6:
			var seg_h := minf(3.0, 7.6 - (f * 3.0 + 0.3))
			b.put("lane", "pipe_seg", Transform3D(basis * Basis.from_scale(Vector3(1, seg_h / 3.0, 1)), base + Vector3(0, f * 3.0 + 0.3, 0)))
			f += 1
		b.put("lane", "pipe_top", Transform3D(basis, base + Vector3(0, 7.6, 0)))
	b.finish(self)


## Service cables strung across the lane between the two walls (D-1397): each sags between a porcelain insulator on
## an L-bracket at either end, some doubled, one with a drip loop down to a building's entry.
static func lane_cables(k: PartKit) -> void:
	var black := Color(0.04, 0.04, 0.04)
	for i in 6:
		var z := -4.0 - i * 6.6
		var a := Vector3(-3.0, 5.8 + 0.25 * float(i % 2), z)
		var b := Vector3(3.0, 5.4 + 0.2 * float(i % 3), z - 0.4 - 0.3 * float(i % 2))
		for strand in (2 if i % 3 == 0 else 1):
			var off := Vector3(0, -0.07 * strand, 0.05 * strand)
			var pts := PackedVector3Array()
			var sag := 0.35 + 0.1 * float(i % 3)
			for s in 9:
				var t := s / 8.0
				pts.append(a.lerp(b, t) + off + Vector3(0, -sag * 4.0 * t * (1.0 - t), 0))
			k.tube("rubber", black, pts, 0.008, 5, false)
		for e in [[a, 1.0], [b, -1.0]]:
			var p: Vector3 = e[0]
			var sx: float = e[1]
			k.box("metal_dark", Color(0.15, 0.14, 0.13), p + Vector3(sx * 0.06, 0.0, 0), Vector3(0.12, 0.025, 0.03))
			k.lathe("plastic_gloss", Color(0.75, 0.72, 0.65), p + Vector3(sx * 0.11, 0.012, 0), Vector3.UP, PackedVector2Array([
				Vector2(0.018, 0.0), Vector2(0.025, 0.02), Vector2(0.016, 0.035), Vector2(0.022, 0.05), Vector2(0.0, 0.06)]), 8)
	# The drip loop: one line drops down the left wall to the meter board.
	k.tube("rubber", black, PackedVector3Array([Vector3(-2.89, 5.8, -10.6), Vector3(-2.93, 4.4, -11.4), Vector3(-2.96, 3.2, -12.2),
		Vector3(-2.96, 2.15, -12.3)]), 0.009, 5, false)


## The chawl's back door under the tube light (D-1397), shut for the night, origin on the wall face at the gutter top,
## +z out: a teak frame proud of the plaster, two panelled leaves meeting at a beaded astragal, a steel hasp with a
## padlock, a doorbell, a worn stone step and a pair of chappals left out on it.
static func chawl_door(k: PartKit) -> void:
	var w := 1.5
	var h := 2.25
	var teak := Color(0.26, 0.13, 0.06)
	var leaf := Color(0.2, 0.32, 0.3)                  # the leaves painted green over the teak, chipped
	for sx: float in [-1.0, 1.0]:
		k.box("wood", teak, Vector3(sx * (w * 0.5 + 0.05), h * 0.5 + 0.08, 0.03), Vector3(0.1, h + 0.16, 0.08))
	k.box("wood", teak, Vector3(0, h + 0.13, 0.03), Vector3(w + 0.2, 0.1, 0.08))
	k.box("paint_matte", Color(0.4, 0.39, 0.36), Vector3(0, 0.04, 0.17), Vector3(w + 0.3, 0.08, 0.34))      # stone step
	k.box("paint_matte", Color(0.47, 0.46, 0.43), Vector3(0, 0.081, 0.2), Vector3(0.7, 0.004, 0.2))         # worn hollow
	for sx: float in [-1.0, 1.0]:
		var cx := sx * w * 0.25
		k.box("paint", leaf, Vector3(cx, h * 0.5 + 0.08, 0.015), Vector3(w * 0.5 - 0.01, h, 0.04))
		for py: float in [0.3, 0.72]:
			k.box("paint", leaf.darkened(0.25), Vector3(cx, 0.08 + h * py, 0.036), Vector3(w * 0.5 - 0.22, h * 0.34, 0.004))
			k.box("paint", leaf.lightened(0.08), Vector3(cx, 0.08 + h * py, 0.039), Vector3(w * 0.5 - 0.3, h * 0.28, 0.006))
		k.box("wood", teak, Vector3(cx + sx * 0.12, 0.5, 0.037), Vector3(0.14, 0.09, 0.004))    # paint chipped to the wood
	k.box("paint", leaf.darkened(0.15), Vector3(0, h * 0.5 + 0.08, 0.04), Vector3(0.04, h, 0.012))   # astragal
	var hasp := Vector3(0, 1.05, 0.05)
	k.box("metal_dark", Color(0.2, 0.2, 0.2), hasp + Vector3(-0.08, 0, 0), Vector3(0.16, 0.04, 0.008))
	k.torus("metal", Color(0.45, 0.45, 0.45), hasp + Vector3(0.03, 0, 0.012), Vector3(1, 0, 0), 0.018, 0.004, 10, 4)
	k.box("cast", Color(0.42, 0.36, 0.2), hasp + Vector3(0.03, -0.05, 0.02), Vector3(0.05, 0.05, 0.022))   # brass padlock
	for sx: float in [-1.0, 1.0]:   # chappals left on the step
		k.box("rubber", Color(0.12, 0.2, 0.45) if sx < 0 else Color(0.13, 0.21, 0.44), Vector3(0.35 + sx * 0.06, 0.09, 0.22 + sx * 0.02),
			Vector3(0.09, 0.012, 0.25), Basis(Vector3.UP, 0.25 + sx * 0.1))


## An electricity meter board on the chawl wall (D-1397), origin on the wall face, +z out: a varnished plank with four
## meters in grey boxes with dials, a row of black fuse carriers, the service cables looping in from above.
static func meter_board(k: PartKit) -> void:
	k.box("wood", Color(0.22, 0.12, 0.06), Vector3(0, 0, 0.012), Vector3(1.0, 0.75, 0.025))
	for i in 4:
		var x := -0.36 + i * 0.24
		k.box("plastic_gloss", Color(0.62, 0.62, 0.6), Vector3(x, 0.12, 0.07), Vector3(0.17, 0.26, 0.09))
		k.box("glass", Color(0.1, 0.12, 0.12, 0.5), Vector3(x, 0.16, 0.116), Vector3(0.12, 0.1, 0.004))
		k.box("paint_matte", Color(0.85, 0.85, 0.8), Vector3(x, 0.16, 0.113), Vector3(0.11, 0.09, 0.002))
		k.box("paint_matte", Color(0.06, 0.06, 0.06), Vector3(x, 0.15, 0.1145), Vector3(0.07, 0.018, 0.001))   # counter digits
		k.box("paint", Color(0.7, 0.1, 0.08), Vector3(x + 0.05, 0.06, 0.116), Vector3(0.012, 0.012, 0.004))   # pulse LED
		k.box("polymer", Color(0.08, 0.08, 0.08), Vector3(x, -0.2, 0.05), Vector3(0.09, 0.12, 0.055))           # fuse carrier
		k.box("polymer", Color(0.85, 0.2, 0.1), Vector3(x, -0.18, 0.08), Vector3(0.035, 0.02, 0.008))
		k.tube("rubber", Color(0.04, 0.04, 0.04), PackedVector3Array([Vector3(x, 0.25, 0.07), Vector3(x, 0.42, 0.06),
			Vector3(-0.05, 0.6, 0.04)]), 0.007, 5, false)


## Glowing wet footprints lead the way and fade once the player moves well.
func _build_footprints() -> void:
	var mat := NightKit.glow_mat(Color(0.5, 0.85, 1.0), 1.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.55
	var foot := _box_mesh(Vector3(0.11, 0.004, 0.26))
	var z := START.z - 1.2
	var i := 0
	while z > LIGHT_ZONE.x:
		var x := 0.14 if i % 2 == 0 else -0.14
		_footprints.append(_deco(foot, mat, Vector3(x - 0.3 * sin(z * 0.2), 0.005, z)))
		z -= 0.75
		i += 1


func _tick_footprints() -> void:
	var pz := player.global_position.z
	for f in _footprints:
		if f.visible and f.position.z > pz + 0.5:
			f.visible = false


func _build_searchlight() -> void:
	# A police jeep's roof light from the far end of the lane, sweeping the right wall.
	_search = SpotLight3D.new()
	_search.light_color = Color(0.85, 0.92, 1.0)
	_search.light_energy = 9.0
	_search.spot_range = 22.0
	_search.spot_angle = 9.0
	_search.spot_attenuation = 0.6
	_search.shadow_enabled = bool(Graphics.profile().get("shadows", false))
	_search.position = Vector3(-2.5, 6.8, -27.5)
	add_child(_search)
	_search_shaft = NightKit.shaft(Color(0.85, 0.92, 1.0), 10.0, 1.4, 0.22)
	add_child(_search_shaft)
	_deco(_box_mesh(Vector3(0.5, 0.3, 0.5)), NightKit.paint(Color(0.1, 0.1, 0.12), 0.4, 0.6), _search.position)


func _build_cart() -> void:
	# The cover the lesson teaches: a 1.0 x 1.3 x 2.0 m box to collide with, drawn as a loaded thela (D-1366).
	var body := _solid("cart", CART + Vector3(0, 0.65, 0), Vector3(1.0, 1.3, 2.0), NightKit.paint(Color(0.3, 0.2, 0.12), 0.8))
	for c in body.get_children():
		if c is MeshInstance3D:
			c.visible = false
	var n := Node3D.new()
	n.name = "CartLook"
	n.position = CART
	add_child(n)
	var k := PartKit.new()
	if not PartKit.cached("lane_covered_cart"):
		covered_cart(k)
	k.commit(n, "Look", 40.0, "lane_covered_cart")


## A vendor's handcart parked for the night (D-1366): plank bed on steel rails, two spoked cycle wheels, front legs
## and handles, loaded with crates and sacks under a blue tarpaulin tied down with yellow nylon rope. Long along z,
## 1.3 m to the top of the load (crouch cover).
static func covered_cart(k: PartKit) -> void:
	var bed := 0.78
	var hx := 0.45
	var hl := 0.85
	var steel := Color(0.12, 0.13, 0.12)
	var timber := Color(0.2, 0.11, 0.05)
	var old := Color(0.13, 0.085, 0.05)
	for i in 4:   # planks along z with gaps
		var x := -hx + 0.07 + i * (2.0 * hx - 0.14) / 3.0
		k.box("wood", timber.lerp(old, 0.5 * float(i % 2)), Vector3(x, bed, 0), Vector3(0.2, 0.035, 2.0 * hl))
	for sx: float in [-1.0, 1.0]:
		k.box("wood", old, Vector3(sx * (hx + 0.01), bed + 0.05, 0), Vector3(0.025, 0.07, 2.0 * hl + 0.04))
		k.box("metal_dark", steel, Vector3(sx * (hx - 0.04), bed - 0.04, 0), Vector3(0.04, 0.04, 2.0 * hl + 0.1))
	for z: float in [-0.6, 0.0, 0.6]:
		k.box("metal_dark", steel, Vector3(0, bed - 0.04, z), Vector3(2.0 * hx - 0.04, 0.035, 0.035))
	# axle and wheels outside the bed
	var wz := 0.1
	var wr := 0.33
	k.cyl("metal_dark", steel, Vector3(-hx - 0.08, wr, wz), Vector3(hx + 0.08, wr, wz), 0.015, -1.0, 8)
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * (hx + 0.06), wr, wz)
		k.cyl("metal_dark", steel, c + Vector3(-sx * 0.06, 0, 0), Vector3(sx * (hx - 0.04), bed - 0.06, wz), 0.014, -1.0, 6)
		k.torus("rubber", Color(0.03, 0.03, 0.03), c, Vector3(1, 0, 0), wr - 0.02, 0.022, 28, 8)
		k.torus("metal", Color(0.45, 0.46, 0.47), c, Vector3(1, 0, 0), wr - 0.05, 0.01, 28, 5)
		k.cyl("metal", Color(0.4, 0.4, 0.42), c + Vector3(-0.03, 0, 0), c + Vector3(0.03, 0, 0), 0.03, -1.0, 10)
		k.fine = true
		for j in 18:
			var a := TAU * j / 18.0
			var rim := c + Vector3((0.012 if j % 2 == 0 else -0.012), sin(a) * (wr - 0.055), cos(a) * (wr - 0.055))
			k.cyl("metal", Color(0.55, 0.55, 0.56), c + Vector3((0.025 if j % 2 == 0 else -0.025), 0, 0), rim, 0.0018, -1.0, 3, false)
		k.fine = false
	for sx: float in [-1.0, 1.0]:   # legs at the front (-z), handles out at the back (+z)
		k.cyl("metal_dark", steel, Vector3(sx * (hx - 0.06), bed - 0.05, -hl + 0.08), Vector3(sx * (hx - 0.02), 0.0, -hl + 0.04), 0.016, -1.0, 6)
		k.box("rubber", Color(0.04, 0.04, 0.04), Vector3(sx * (hx - 0.02), 0.01, -hl + 0.04), Vector3(0.05, 0.02, 0.05))
		k.cyl("metal_dark", steel, Vector3(sx * (hx - 0.04), bed - 0.04, hl - 0.1), Vector3(sx * (hx - 0.04), bed + 0.04, hl + 0.35), 0.016, -1.0, 6)
		k.cyl("rubber", Color(0.05, 0.05, 0.05), Vector3(sx * (hx - 0.04), bed + 0.03, hl + 0.22), Vector3(sx * (hx - 0.04), bed + 0.04, hl + 0.36), 0.02, -1.0, 8)
	# what shows under the tarp's hem: crate slats and a sack's corner
	for z: float in [-0.62, 0.05, 0.6]:
		for sx: float in [-1.0, 1.0]:
			for j in 3:
				k.box("wood", Color(0.3, 0.22, 0.12).darkened(0.1 * j), Vector3(sx * (hx - 0.05), bed + 0.07 + j * 0.045, z), Vector3(0.012, 0.03, 0.4))
	k.blob("fabric", Color(0.32, 0.25, 0.13), Vector3(0.2, bed + 0.1, 0.83), Vector3(0.18, 0.08, 0.06), Basis.IDENTITY, 0.7, 10, 6)
	# the tarp: an open hood over the load, lumpy where the goods are, pinched in under each rope, hem below the rim
	var tarp := Color(0.05, 0.14, 0.3)   # sun-faded tarpaulin blue
	var ropes := [-0.55, 0.0, 0.55]
	var rows: Array = []
	var nz := 18
	var nu := 14
	for j in nz + 1:
		var z := -hl - 0.02 + (2.0 * hl + 0.04) * j / nz
		var pinch := 0.0
		for r: float in ropes:
			pinch = maxf(pinch, exp(-pow((z - r) / 0.06, 2.0)))
		var row := PackedVector3Array()
		for i in nu + 1:
			var u := float(i) / nu
			var th := PI * (1.0 - u)
			var cs := cos(th)
			var sn := sin(th)
			var x := (hx + 0.03) * signf(cs) * pow(absf(cs), 0.45)
			var lump := 0.025 * sin(z * 8.0 + u * 5.0) * sn + 0.015 * sin(z * 19.0 - u * 11.0) * sn \
				+ 0.008 * sin(u * 37.0 + z * 4.0) * (1.0 - pinch)   # creases running down from the top
			var y := bed + 0.06 + (0.44 + lump) * pow(sn, 0.35)
			y -= (1.0 - pow(sn, 0.2)) * (0.05 + 0.05 * sin(z * 6.3 + u * 2.0))   # the hem hangs unevenly
			var sq := 1.0 - 0.03 * pinch
			row.append(Vector3(x * sq, bed + 0.06 + (y - bed - 0.06) * (1.0 - 0.025 * pinch), z))
		rows.append(row)
	k.grid("fabric", tarp, rows, false, false)
	k.grid("fabric", tarp.darkened(0.3), rows, false, true)   # its inside, seen under the hem
	for e: int in [0, nz]:   # the ends folded down over the load
		var ring := PackedVector3Array(rows[e])
		var mid := Vector3(0, bed + 0.3, (rows[e][0] as Vector3).z * 0.97)
		k.fan("fabric", tarp.darkened(0.08), ring, mid)
	# yellow nylon rope over the top at each pinch, down to the rails
	for r: float in ropes:
		var path := PackedVector3Array()
		for i in 15:
			var u := float(i) / 14.0
			var th := PI * (1.0 - u)
			var cs := cos(th)
			var sn := sin(th)
			var x := (hx + 0.045) * signf(cs) * pow(absf(cs), 0.45) * 0.97
			path.append(Vector3(x, bed + 0.06 + 0.435 * pow(sn, 0.35) * 0.975 + 0.01, r))
		path.insert(0, Vector3(-hx + 0.0, bed - 0.03, r))
		path.append(Vector3(hx, bed - 0.03, r))
		k.tube("fabric", Color(0.62, 0.48, 0.05), path, 0.007, 6)


func _build_wall_and_shutter() -> void:
	var brick := NightKit.brick(Color(0.4, 0.24, 0.18), 0.0, false)
	_solid("broken_wall", Vector3(0, WALL_HEIGHT / 2.0, WALL_Z), Vector3(5.6, WALL_HEIGHT, 0.4), brick)
	for i in 4:    # broken chunks on top so it reads as rubble, not a bench
		_deco(_box_mesh(Vector3(0.5, 0.25 + 0.1 * (i % 2), 0.38)), brick, Vector3(-2.2 + i * 1.5, WALL_HEIGHT + 0.12, WALL_Z),
			Vector3(0, 0, 8 - i * 5))
	# Shutter: rolled half-down, the bottom edge at 1.3 m.
	_shutter = Node3D.new()
	add_child(_shutter)
	var metal := NightKit.paint(Color(0.35, 0.37, 0.36), 0.35, 0.8)
	var top := _solid("shutter", Vector3(0, SHUTTER_GAP + 1.6, SHUTTER_Z), Vector3(5.6, 3.2, 0.12), metal)
	top.reparent(_shutter)
	for c in top.get_children():
		if c is MeshInstance3D:
			c.visible = false   # the box only collides; the look is the slatted shutter below (D-1367)
	var look := Node3D.new()
	look.name = "ShutterLook"
	look.position = Vector3(0, SHUTTER_GAP, SHUTTER_Z)
	_shutter.add_child(look)
	var k := PartKit.new()
	if not PartKit.cached("lane_rolling_shutter"):
		rolling_shutter(k)
	k.commit(look, "Look", 60.0, "lane_rolling_shutter")
	_solid("shutter_frame_top", Vector3(0, 5.0, SHUTTER_Z), Vector3(6.4, 0.6, 0.6), NightKit.concrete(Color(0.3, 0.3, 0.29)))
	var frame := Node3D.new()
	frame.name = "ShutterGuides"
	frame.position = Vector3(0, 0, SHUTTER_Z)
	add_child(frame)
	var g := PartKit.new()
	if not PartKit.cached("lane_shutter_guides"):
		shutter_guides(g)
	g.commit(frame, "Look", 60.0, "lane_shutter_guides")


## A shop's rolling shutter, 5.6 m wide and 3.2 m of it showing, its bottom edge at the origin (D-1367): curved
## galvanised slats locked into each other (each a flat face and a rounded rib), paint and rust differing slat by
## slat and creeping up from the bottom, a steel bottom bar with two pull handles and a padlocked hasp in the middle.
static func rolling_shutter(k: PartKit) -> void:
	var w := 5.56
	var pitch := 0.08
	var n := 40
	var rng := RandomNumberGenerator.new()
	rng.seed = 36
	for i in n:
		var y := 0.07 + i * pitch
		var rust := clampf(1.0 - y / 1.4, 0.0, 1.0) * rng.randf_range(0.3, 0.9)
		var col := Color(0.33, 0.35, 0.35).darkened(rng.randf_range(0.0, 0.15)).lerp(Color(0.32, 0.17, 0.08), rust)
		k.box("paint_matte", col, Vector3(0, y + pitch * 0.5, 0), Vector3(w, pitch - 0.024, 0.012))
		k.cyl("paint_matte", col.darkened(0.12), Vector3(-w * 0.5, y + pitch - 0.006, 0.006), Vector3(w * 0.5, y + pitch - 0.006, 0.006), 0.012, -1.0, 8)
	# the bottom bar: an angle iron, two pull handles, a hasp and padlock
	var bar := Color(0.16, 0.16, 0.16)
	k.box("metal_dark", bar, Vector3(0, 0.035, 0.0), Vector3(w + 0.02, 0.07, 0.03))
	k.box("metal_dark", bar, Vector3(0, 0.008, 0.03), Vector3(w + 0.02, 0.016, 0.06))
	for x: float in [-1.6, 1.6]:
		k.tube("metal", Color(0.4, 0.4, 0.4), PackedVector3Array([Vector3(x - 0.09, 0.05, 0.02), Vector3(x - 0.08, 0.05, 0.07),
			Vector3(x + 0.08, 0.05, 0.07), Vector3(x + 0.09, 0.05, 0.02)]), 0.009, 6)
	k.box("metal_dark", bar, Vector3(0, 0.07, 0.03), Vector3(0.05, 0.12, 0.012))
	k.box("cast", Color(0.42, 0.36, 0.2), Vector3(0, -0.04, 0.05), Vector3(0.06, 0.055, 0.025))   # brass padlock body
	k.torus("metal", Color(0.5, 0.5, 0.5), Vector3(0, 0.0, 0.05), Vector3(0, 0, 1), 0.02, 0.005, 12, 5)


## The two steel guide channels the shutter runs in, ground to the box at the top.
static func shutter_guides(k: PartKit) -> void:
	var col := Color(0.2, 0.21, 0.21)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 2.83
		k.box("metal_dark", col, Vector3(x, 2.35, -0.05), Vector3(0.08, 4.7, 0.025))
		k.box("metal_dark", col, Vector3(x, 2.35, 0.05), Vector3(0.08, 4.7, 0.025))
		k.box("metal_dark", col.darkened(0.2), Vector3(x + sx * 0.035, 2.35, 0), Vector3(0.012, 4.7, 0.12))
		for y: float in [0.6, 2.0, 3.4]:
			k.bolt(Vector3(x - sx * 0.02, y, 0.064), Vector3(0, 0, 1), 0.009, Color(0.3, 0.28, 0.25))


## Hides a collision box's own mesh: a modelled look stands in its place.
func _hide_look(body: Node) -> void:
	for c in body.get_children():
		if c is MeshInstance3D:
			c.visible = false


## A PartKit look at `at`, turned `yaw` radians, built once per key.
func _prop(key: String, at: Vector3, yaw: float, build: Callable) -> void:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	var k := PartKit.new()
	if not PartKit.cached("lane_" + key):
		build.call(k)
	k.commit(n, "Look", 40.0, "lane_" + key)


## The stash's loose panel (D-1451; origin at its middle, 1.0 × 1.2, against the wall at −z): a ribbed galvanised
## sheet hanging askew off its last screw, the other screw holes empty and rust-ringed, a dark gap behind its lower
## edge, and finger smudges where it has been lifted.
static func stash_panel(k: PartKit) -> void:
	var galv := Color(0.4, 0.41, 0.39)
	k.push(Transform3D(Basis(Vector3.BACK, deg_to_rad(6.0)), Vector3.ZERO))
	k.box("metal", galv, Vector3(0, 0, 0), Vector3(1.0, 1.2, 0.006))
	for i in 7:
		k.box("metal", galv.lightened(0.05), Vector3(-0.45 + i * 0.15, 0, 0.012), Vector3(0.04, 1.2, 0.018))
	k.cyl("metal_bright", Color(0.65, 0.65, 0.62), Vector3(-0.44, 0.54, 0.02), Vector3(-0.44, 0.54, 0.035), 0.009, -1.0, 6)   # the screw
	k.fine = true
	for p: Vector2 in [Vector2(0.44, 0.54), Vector2(-0.44, -0.54), Vector2(0.44, -0.54)]:
		k.cyl("metal_dark", Color(0.3, 0.18, 0.1), Vector3(p.x, p.y, 0.02), Vector3(p.x, p.y, 0.022), 0.012, -1.0, 8)
		k.cyl("metal_dark", Color(0.02, 0.02, 0.02), Vector3(p.x, p.y, 0.021), Vector3(p.x, p.y, 0.023), 0.004, -1.0, 6)
	for i in 3:
		k.box("paint_matte", galv.darkened(0.3), Vector3(0.38 - i * 0.04, -0.2 + i * 0.03, 0.022), Vector3(0.02, 0.05, 0.001))
	k.fine = false
	k.pop()
	k.box("metal_dark", Color(0.02, 0.02, 0.02), Vector3(0.35, -0.48, -0.02), Vector3(0.3, 0.18, 0.002))   # the gap behind


## The flickering tube's fitting over the car (D-1451; origin at the tube): a steel batten on two chains from the
## slab, the bare tube between its end caps, and the flex looping off to the wall.
static func tube_fitting(k: PartKit) -> void:
	k.custom_mats["tube"] = NightKit.glow_mat(Color(0.82, 0.95, 0.9), 5.0)
	k.box("paint", Color(0.85, 0.85, 0.82), Vector3(0, 0.05, 0), Vector3(1.26, 0.05, 0.1))
	k.cyl("tube", Color.WHITE, Vector3(-0.58, 0.0, 0), Vector3(0.58, 0.0, 0), 0.014, -1.0, 10)
	for sx: float in [-1.0, 1.0]:
		k.box("plastic_gloss", Color(0.9, 0.9, 0.88), Vector3(sx * 0.6, 0.01, 0), Vector3(0.04, 0.05, 0.05))
		for i in 6:   # the chain's links
			var y := 0.1 + i * 0.05
			k.torus("metal", Color(0.4, 0.4, 0.38), Vector3(sx * 0.5, y, 0), Vector3.RIGHT if i % 2 == 0 else Vector3.BACK, 0.014, 0.003, 8, 4)
	k.tube("rubber", Color(0.08, 0.08, 0.08), PackedVector3Array([Vector3(0.62, 0.05, 0), Vector3(0.8, -0.1, 0.1), Vector3(1.2, 0.0, 0.2),
		Vector3(1.8, 0.4, 0.2)]), 0.006, 6)


## A 200-litre steel drum (D-1368): 0.58 m across, 0.88 m tall, two rolling hoops, rolled chime rims, a recessed
## lid with two bungs; faded paint, scuffed bare at the rims, a little rust at the foot.
static func oil_drum(k: PartKit, paint: Color, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + seed_i
	var col := paint.lerp(Color(0.3, 0.3, 0.3), rng.randf_range(0.1, 0.3))
	var prof := PackedVector2Array([Vector2(0.27, 0.0), Vector2(0.288, 0.006), Vector2(0.29, 0.03), Vector2(0.287, 0.04),
		Vector2(0.287, 0.285), Vector2(0.297, 0.295), Vector2(0.297, 0.305), Vector2(0.287, 0.315), Vector2(0.287, 0.565),
		Vector2(0.297, 0.575), Vector2(0.297, 0.585), Vector2(0.287, 0.595), Vector2(0.287, 0.85), Vector2(0.29, 0.862),
		Vector2(0.288, 0.88), Vector2(0.275, 0.882), Vector2(0.272, 0.868)])
	k.lathe("paint_matte", col, Vector3.ZERO, Vector3.UP, prof, 24, 0.0, false)
	k.cyl("paint_matte", Color(0.02, 0.02, 0.02), Vector3(0, 0.0005, 0), Vector3(0, 0.001, 0), 0.32, -1.0, 24)   # contact shade
	k.cyl("paint_matte", col.darkened(0.1), Vector3(0, 0.866, 0), Vector3(0, 0.868, 0), 0.272, -1.0, 24)   # the lid
	for r in [Vector2(0.0, 0.884), Vector2(0.0, 0.035)]:   # bare steel where rims get knocked
		k.torus("metal", Color(0.36, 0.35, 0.33), Vector3(0, r.y, 0), Vector3.UP, 0.287, 0.004, 24, 4)
	k.cyl("metal", Color(0.4, 0.4, 0.4), Vector3(0.17, 0.866, 0.05), Vector3(0.17, 0.874, 0.05), 0.03, -1.0, 10)
	k.cyl("metal", Color(0.4, 0.4, 0.4), Vector3(-0.19, 0.866, -0.04), Vector3(-0.19, 0.872, -0.04), 0.019, -1.0, 8)
	for i in 5:   # rust weeping down in thin streaks from under each hoop
		var a := rng.randf() * TAU
		var y: float = [0.27, 0.55, 0.83][i % 3] - rng.randf_range(0.03, 0.06)
		k.blob("paint_matte", col.lerp(Color(0.14, 0.06, 0.025), 0.75), Vector3(cos(a) * 0.288, y, sin(a) * 0.288),
			Vector3(0.008 + rng.randf() * 0.006, 0.05 + rng.randf() * 0.04, 0.002), Basis(Vector3.UP, -a + PI * 0.5), 0.7, 6, 4)


## A garage workbench, 3 m along z (D-1368): a thick scarred plank top on angle-iron legs, a lower shelf with a
## toolbox, a bench vice at the near end, a hammer and spanners left out, a tin of grease.
static func workbench(k: PartKit) -> void:
	var steel := Color(0.14, 0.15, 0.15)
	var top := 0.9
	k.box("wood", Color(0.24, 0.15, 0.08), Vector3(0, top - 0.03, 0), Vector3(0.9, 0.06, 2.96))
	for i in 3:   # board joints across the top
		k.box("wood", Color(0.1, 0.06, 0.03), Vector3(-0.45 + 0.3 * (i + 1) - 0.002, top + 0.0005, 0), Vector3(0.004, 0.001, 2.96))
	k.blob("paint_matte", Color(0.05, 0.04, 0.03), Vector3(0.1, top + 0.001, 0.4), Vector3(0.2, 0.001, 0.16), Basis.IDENTITY, 0.8, 10, 3)   # oil stain
	for x: float in [-0.42, 0.42]:
		for z: float in [-1.42, 0.0, 1.42]:
			k.box("metal_dark", steel, Vector3(x, (top - 0.06) * 0.5, z), Vector3(0.04, top - 0.06, 0.04))
		k.box("metal_dark", steel, Vector3(x, top - 0.08, 0), Vector3(0.04, 0.04, 2.9))
		k.box("metal_dark", steel, Vector3(x, 0.2, 0), Vector3(0.04, 0.04, 2.9))
	k.box("wood", Color(0.2, 0.13, 0.07), Vector3(0, 0.23, 0), Vector3(0.84, 0.02, 2.84))
	k.box("paint", Color(0.5, 0.08, 0.06), Vector3(0.05, 0.33, -0.6), Vector3(0.36, 0.18, 0.5))   # toolbox
	k.box("metal", Color(0.4, 0.4, 0.4), Vector3(0.05, 0.43, -0.6), Vector3(0.04, 0.02, 0.24))
	# the vice at the +z end
	var v := Vector3(0.3, top, 1.25)
	k.box("cast", Color(0.15, 0.25, 0.4), v + Vector3(0, 0.05, 0), Vector3(0.14, 0.1, 0.18))
	k.box("cast", Color(0.15, 0.25, 0.4), v + Vector3(0.11, 0.08, 0), Vector3(0.08, 0.1, 0.16))
	k.cyl("metal", Color(0.55, 0.55, 0.55), v + Vector3(0.15, 0.08, 0), v + Vector3(0.32, 0.08, 0), 0.01, -1.0, 8)
	k.cyl("metal", Color(0.55, 0.55, 0.55), v + Vector3(0.3, 0.08, -0.1), v + Vector3(0.3, 0.08, 0.1), 0.006, -1.0, 6)
	# tools left out
	k.cyl("wood", Color(0.45, 0.3, 0.15), Vector3(-0.1, top + 0.015, -0.2), Vector3(-0.1, top + 0.015, 0.1), 0.014, -1.0, 8)
	k.box("metal_dark", Color(0.2, 0.2, 0.2), Vector3(-0.1, top + 0.02, -0.23), Vector3(0.1, 0.03, 0.03))
	for i in 3:
		k.box("metal", Color(0.6, 0.6, 0.6), Vector3(0.15 + i * 0.06, top + 0.004, -0.9 + i * 0.03), Vector3(0.022, 0.006, 0.18 + i * 0.03))
	k.cyl("paint", Color(0.7, 0.55, 0.1), Vector3(-0.25, top, 0.8), Vector3(-0.25, top + 0.08, 0.8), 0.06, -1.0, 14)


func _raise_shutter() -> void:
	var tw := create_tween()
	tw.tween_property(_shutter, "position:y", 1.2, 0.6)


func _build_dog() -> void:
	# A stray. Not a target: no collision, no hitbox; it runs off when you come close.
	_dog = Node3D.new()
	_dog.name = "Dog"
	_dog.position = Vector3(-1.6, 0, -4.5)
	add_child(_dog)
	var k := PartKit.new()
	if not PartKit.cached("lane_stray_dog"):
		stray_dog(k)
	k.commit(_dog, "Look", 40.0, "lane_stray_dog")


## An Indian street dog standing, head to -z (D-1366): lean tan body with a deep chest and a tucked waist, legs with
## real joints (elbow, wrist; stifle, hock), a wedge head with a darker muzzle, upright ears and the tail curled up
## over the back. About 0.5 m at the shoulder.
static func stray_dog(k: PartKit) -> void:
	var fur := Color(0.36, 0.24, 0.13)
	var pale := Color(0.5, 0.4, 0.27)
	var dark := Color(0.12, 0.08, 0.05)
	# the body, rump (+z) to chest (-z): hw, hh, squareness, lift
	var path := PackedVector3Array([Vector3(0, 0.45, 0.3), Vector3(0, 0.45, 0.2), Vector3(0, 0.44, 0.05),
		Vector3(0, 0.44, -0.1), Vector3(0, 0.43, -0.22), Vector3(0, 0.45, -0.29)])
	k.loft("fabric", fur, path, [Vector4(0.05, 0.05, 0.9, 0.0), Vector4(0.09, 0.1, 0.8, 0.0), Vector4(0.075, 0.075, 0.8, 0.03),
		Vector4(0.09, 0.12, 0.8, -0.01), Vector4(0.095, 0.13, 0.8, -0.02), Vector4(0.06, 0.08, 0.9, 0.0)], Vector3.RIGHT, 18)
	k.blob("fabric", pale, Vector3(0, 0.36, -0.2), Vector3(0.07, 0.05, 0.08), Basis.IDENTITY, 0.8, 10, 6)   # paler chest
	# neck and head
	k.tube("fabric", fur, PackedVector3Array([Vector3(0, 0.47, -0.24), Vector3(0, 0.56, -0.32), Vector3(0, 0.63, -0.37)]),
		[0.065, 0.055, 0.045], 10)
	k.blob("fabric", fur, Vector3(0, 0.66, -0.42), Vector3(0.06, 0.056, 0.07), Basis.IDENTITY, 0.75, 12, 8)
	var snout := Basis(Vector3.RIGHT, deg_to_rad(12.0))
	k.blob("fabric", fur.darkened(0.25), Vector3(0, 0.635, -0.5), Vector3(0.028, 0.027, 0.055), snout, 0.75, 10, 6)
	k.blob("fabric", dark, Vector3(0, 0.625, -0.52), Vector3(0.024, 0.016, 0.04), snout, 0.8, 8, 6)   # lower jaw, darker
	k.blob("plastic_gloss", Color(0.02, 0.02, 0.02), Vector3(0, 0.646, -0.553), Vector3(0.014, 0.011, 0.01), Basis.IDENTITY, 0.8, 8, 6)
	for sx: float in [-1.0, 1.0]:
		k.blob("plastic_gloss", Color(0.03, 0.02, 0.01), Vector3(sx * 0.03, 0.676, -0.468), Vector3(0.008, 0.007, 0.006), Basis.IDENTITY, 0.9, 6, 4)
		k.cyl("fabric", fur.darkened(0.15), Vector3(sx * 0.032, 0.695, -0.41), Vector3(sx * 0.045, 0.765, -0.395), 0.022, 0.003, 6)
	# legs: front (shoulder, elbow, wrist, paw) and hind (hip, stifle, hock, paw)
	for sx: float in [-1.0, 1.0]:
		k.tube("fabric", fur, PackedVector3Array([Vector3(sx * 0.06, 0.42, -0.2), Vector3(sx * 0.06, 0.27, -0.215),
			Vector3(sx * 0.055, 0.08, -0.2), Vector3(sx * 0.055, 0.03, -0.215)]), [0.042, 0.028, 0.019, 0.02], 10)
		k.blob("fabric", pale, Vector3(sx * 0.055, 0.016, -0.228), Vector3(0.022, 0.016, 0.03), Basis.IDENTITY, 0.7, 8, 5)
		k.tube("fabric", fur, PackedVector3Array([Vector3(sx * 0.065, 0.43, 0.2), Vector3(sx * 0.07, 0.28, 0.15),
			Vector3(sx * 0.065, 0.13, 0.25), Vector3(sx * 0.062, 0.03, 0.235)]), [0.056, 0.034, 0.02, 0.02], 10)
		k.blob("fabric", pale, Vector3(sx * 0.062, 0.016, 0.22), Vector3(0.022, 0.016, 0.03), Basis.IDENTITY, 0.7, 8, 5)
	# the tail, curled up over the rump
	k.tube("fabric", fur, PackedVector3Array([Vector3(0, 0.47, 0.3), Vector3(0, 0.56, 0.36), Vector3(0.01, 0.64, 0.34),
		Vector3(0.02, 0.65, 0.27), Vector3(0.025, 0.6, 0.24)]), [0.024, 0.022, 0.019, 0.015, 0.008], 8)


func _tick_dog(dt: float) -> void:
	if _dog == null:
		return
	if not _dog_gone and player.global_position.distance_to(_dog.position) < 3.0:
		_dog_gone = true
	if _dog_gone:
		_dog.position += Vector3(0.4, 0, -1).normalized() * 6.0 * dt
		_dog.rotation.y = atan2(-0.4, 1.0)
		if _dog.position.z < -12.0:
			_dog.queue_free()
			_dog = null


# ---------------------------------------------------------------- world: the main road

func _build_road() -> void:
	var asphalt := NightKit.concrete(Color(0.16, 0.16, 0.17))
	var mid := (ROAD.x + ROAD.y) / 2.0
	# Building fronts either side of the road so the lane mouth is a real gap.
	var brick := NightKit.brick(Color(0.3, 0.22, 0.2), 0.3)
	_solid("road_bldg_l", Vector3(-17.2, 6.0, -40.0), Vector3(28.0, 12.0, 2.0), brick)
	_solid("road_bldg_r", Vector3(17.2, 5.0, -40.0), Vector3(28.0, 10.0, 2.0), brick)
	_solid("road_far_l", Vector3(-17.0, 6.0, -55.0), Vector3(22.0, 12.0, 2.0), brick)
	_solid("road_far_r", Vector3(17.0, 5.0, -55.0), Vector3(22.0, 10.0, 2.0), brick)
	_solid("road_end_w", Vector3(-28.5, 3.0, mid), Vector3(1.0, 6.0, 14.0), asphalt)
	_solid("road_end_e", Vector3(28.5, 3.0, mid), Vector3(1.0, 6.0, 14.0), asphalt)
	var line := NightKit.glow_mat(Color(0.9, 0.85, 0.6), 0.25)
	for i in 10:
		_deco(_box_mesh(Vector3(1.4, 0.01, 0.12)), line, Vector3(-24.0 + i * 5.2, 0.006, mid))
	_lamps.append(NightKit.street_lamp(self, Vector3(-7.0, 0, ROAD.y + 0.8), NightKit.LED, 7.0, 1.0, 0.6))
	_lamps.append(NightKit.street_lamp(self, Vector3(8.0, 0, ROAD.y + 0.8), NightKit.LED, 7.0, 1.0, 0.6))
	# Traffic: headlights only (no collision, no damage). They tell you to run, they can't hurt you.
	for i in 2:
		var car := Node3D.new()
		car.position = Vector3(-26.0 if i == 0 else 26.0, 0, mid + (2.6 if i == 0 else -2.6))
		add_child(car)
		var dir := 1.0 if i == 0 else -1.0
		var look := MeshInstance3D.new()                       # D-1575: the city's real cars (they were plain boxes)
		look.name = "CarLook"
		look.mesh = ParkedCars.mesh(["car_dabba_cream", "car_saranga_silver"][i])
		look.rotation.y = -PI * 0.5 * dir
		car.add_child(look)
		var nose := look.mesh.get_aabb().position.z
		var tail := look.mesh.get_aabb().end.z
		for s: float in [-0.6, 0.6]:
			var lit := SphereMesh.new()
			lit.radius = 0.085
			lit.height = 0.17
			NightKit.mesh(car, lit, NightKit.glow_mat(Color(1, 0.95, 0.85), 8.0), Vector3(-(nose + 0.07) * dir, 0.68, s))
			NightKit.mesh(car, _box_mesh(Vector3(0.03, 0.08, 0.2)), NightKit.glow_mat(Color(1.0, 0.08, 0.04), 2.5), Vector3(-(tail - 0.01) * dir, 0.75, s))
		var beam := SpotLight3D.new()
		beam.light_color = Color(1, 0.95, 0.85)
		beam.light_energy = 6.0
		beam.spot_range = 18.0
		beam.spot_angle = 24.0
		beam.position = Vector3(2.2 * dir, 0.7, 0)
		beam.rotation.y = -PI / 2.0 * dir
		car.add_child(beam)
		car.set_meta("dir", dir)
		_cars.append(car)


func _tick_cars(dt: float) -> void:
	_car_t += dt
	for car in _cars:
		var dir: float = car.get_meta("dir")
		car.position.x += dir * 11.0 * dt
		if absf(car.position.x) > 27.0:
			car.position.x = -27.0 * dir
	if _road_mat and _cars.size() > 0:
		var lights: Array = []
		for car in _cars:          # headlights first: they are the closest, brightest thing on the road
			var dir: float = car.get_meta("dir")
			lights.append({"pos": car.position + Vector3(2.2 * dir, 0.7, 0), "color": Color(1, 0.95, 0.85), "energy": 1.4})
		lights.append_array(_lamps)
		NightKit.set_road_lights(_road_mat, lights)


# ---------------------------------------------------------------- world: the garage

func _build_garage() -> void:
	var wall := NightKit.plaster(Color(0.44, 0.43, 0.4), 0.0, -0.3)   # sound paint; flakes all over read as spatter (D-1595)
	wall.set_shader_parameter("room_h", 5.0)   # one damp line, up under the roof
	var conc := NightKit.paint(Color(0.1, 0.1, 0.1), 0.9)
	var depth := GARAGE_Z - GARAGE_BACK
	var mid := (GARAGE_Z + GARAGE_BACK) / 2.0
	_solid("garage_l", Vector3(-6.2, 2.5, mid), Vector3(0.4, 5.0, depth), wall)
	_solid("garage_r", Vector3(6.2, 2.5, mid), Vector3(0.4, 5.0, depth), wall)
	_solid("garage_front_l", Vector3(-4.2, 2.5, GARAGE_Z), Vector3(4.0, 5.0, 0.4), wall)
	_solid("garage_front_r", Vector3(4.2, 2.5, GARAGE_Z), Vector3(4.0, 5.0, 0.4), wall)
	_solid("garage_front_top", Vector3(0, 4.2, GARAGE_Z), Vector3(4.4, 1.6, 0.4), wall)
	_solid("garage_back_r", Vector3(1.0, 2.5, GARAGE_BACK), Vector3(10.4, 5.0, 0.4), wall)
	_solid("garage_back_l", Vector3(-5.7, 2.5, GARAGE_BACK), Vector3(1.0, 5.0, 0.4), wall)
	_solid("garage_roof", Vector3(0, 5.2, mid), Vector3(12.8, 0.4, depth + 0.4), conc)
	_solid("garage_floor", Vector3(0, 0.01, mid), Vector3(12.0, 0.02, depth), HeistRooms.indoor(4, Color("6e706b")))
	# Back door (opens once the fight is over).
	_back_door = _solid("back_door", Vector3(-4.0, 1.2, GARAGE_BACK), Vector3(2.0, 2.4, 0.3),
		NightKit.paint(Color(0.2, 0.32, 0.3), 0.5, 0.5))
	# The car: low cover to crouch behind (AC5).
	var car_col := NightKit.paint(Color(0.55, 0.08, 0.07), 0.25, 0.7)
	var car_box := _solid("car_cover", CAR_COVER + Vector3(0, 0.62, 0), Vector3(4.3, 1.24, 1.8), car_col)
	_hide_look(car_box)
	# D-1368: the real parked sedan (the drivable car's parts, baked), lengthwise along the cover box.
	var car := MeshInstance3D.new()
	car.name = "CarLook"
	car.mesh = ParkedCars.mesh("car_saranga_red")
	car.position = CAR_COVER
	car.rotation.y = PI * 0.5
	add_child(car)
	_cover_glow = _deco(_box_mesh(Vector3(4.5, 0.04, 2.0)), NightKit.glow_mat(Color(0.24, 0.84, 1.0), 1.5),
		CAR_COVER + Vector3(0, 0.02, 0))
	_cover_glow.visible = false
	# Clutter: oil drums, tyres, a workbench.
	var drum := CylinderMesh.new()
	drum.top_radius = 0.3
	drum.bottom_radius = 0.3
	drum.height = 0.9
	var drum_paint := [Color(0.08, 0.2, 0.34), Color(0.42, 0.1, 0.06), Color(0.08, 0.2, 0.34)]
	var drums := [Vector3(-5.3, 0.45, -60.0), Vector3(-4.6, 0.45, -60.4), Vector3(5.2, 0.45, -63.0)]
	for i in drums.size():
		var p: Vector3 = drums[i]
		_hide_look(_solid("drum", p, Vector3(0.6, 0.9, 0.6), NightKit.paint(Color(0.15, 0.3, 0.45), 0.5, 0.4)))
		_prop("garage_drum_%d" % i, Vector3(p.x, 0, p.z), i * 1.3, oil_drum.bind(drum_paint[i], i))
	_hide_look(_solid("bench", Vector3(-5.4, 0.45, -71.0), Vector3(1.0, 0.9, 3.0), NightKit.paint(Color(0.3, 0.24, 0.18), 0.8)))
	_prop("garage_bench", Vector3(-5.4, 0, -71.0), 0.0, workbench)
	_fill_garage()
	# The stash: a loose panel in the back-right corner.
	_stash_panel = _deco(_box_mesh(Vector3(1.0, 1.2, 0.05)), NightKit.paint(Color(0.38, 0.38, 0.35), 0.6, 0.3),
		STASH + Vector3(0.0, 0.8, -2.0 + 0.95), Vector3(0, 0, 6))
	_stash_panel.visible = false   # D-1451: drawn as a ribbed sheet hanging off one screw
	_prop("garage_stash_panel", STASH + Vector3(0.0, 0.8, -2.0 + 0.95), 0.0, stash_panel)
	LootItem.spawn(self, "vesper9", STASH + Vector3(-0.4, 0.0, 0.0))
	LootItem.spawn(self, "ammo_9mm", STASH + Vector3(0.3, 0.0, 0.0), 30)
	LootItem.spawn(self, "vest_1", STASH + Vector3(0.0, 0.0, 0.8))
	# Light: one flickery tube over the car, a work lamp at the stash.
	_tube = OmniLight3D.new()
	_tube.light_color = Color(0.82, 0.95, 0.9)
	_tube.light_energy = 3.2
	_tube.omni_range = 13.0
	_tube.position = CAR_COVER + Vector3(0, 4.4, 0)
	_tube.shadow_enabled = bool(Graphics.profile().get("shadows", false))
	add_child(_tube)
	_prop("garage_tube", CAR_COVER + Vector3(0, 4.95, 0), 0.0, tube_fitting)   # D-1451
	var spill := OmniLight3D.new()           # street light spilling in through the open front
	spill.light_color = Color(1.0, 0.84, 0.64)   # deep orange turned the floor red-brown (D-1595)
	spill.light_energy = 1.4
	spill.omni_range = 9.0
	spill.position = Vector3(0, 3.0, GARAGE_Z - 1.5)
	add_child(spill)
	var work := OmniLight3D.new()
	work.light_color = Color(1.0, 0.84, 0.64)
	work.light_energy = 1.2
	work.omni_range = 5.0
	work.position = STASH + Vector3(-0.5, 2.2, 0.5)
	add_child(work)
