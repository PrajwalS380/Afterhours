class_name DocksNight
extends Node3D
## First night, the second half (DR-009): Meera on the dock road, Container 3-17 in the yard, the blackout and the
## last boat, then dawn. One scene with three sets (D-1038): dock road → container yard → old jetty, walked in order.
##
## Teaches duo play (Meera covers, pings, goes down once so you revive her), meds, smoke and frag, and the
## Find → Fight → Hold → Decode loop. Nothing here can end the run: Meera gets up on her own, the bots back off,
## the decode solves itself at 40 s and Meera pulls you onto the boat (AC7). Movement is apply_command() only (T-19).

signal beat(id: String)
signal finished_scene

const PlayerScene := preload("res://game/actors/player.tscn")
const RigScene := preload("res://game/camera/camera_rig.tscn")
const PISTOL := "res://game/data/weapons/vesper9.tres"
const NEXT := "res://game/scenes/boot/boot.tscn"           ## the hideout (DR-010) replaces this later

# Layout (walk towards -Z).
const START := Vector3(0.0, 0.0, 1.0)
const MEERA_AT := Vector3(2.2, 0.0, -6.0)
const ROAD_FIGHT_Z := -12.0
const YARD_Z := -46.0
const OPEN_YARD := Vector2(-57.5, -71.0)       ## z range of the open stretch (smoke lesson)
const C317 := Vector3(17.2, 0.0, -90.0)        ## centre of Container 3-17 (doors face +Z)
const C317_DOOR_Z := -83.9
const LEDGER_AT := Vector3(17.2, 0.0, -86.0)
const JETTY_Z := -100.0
const JETTY_END := -128.0
const CRANE_Z := -106.0
const BOAT_SIZE := Vector3(4.2, 0.3, 9.0)      ## the trawler's deck (D-1398)
const BOAT_SCALE := 1.35
const BOAT_START := Vector3(0.0, -0.85, JETTY_END - 1.0 - 4.5)   ## 1 m of water between the jetty and the deck, 0.7 m down
const BOAT_PULL_AWAY := 0.4                    ## m/s once you're near the end: a jump, not a step
const BOAT_GO_AT := JETTY_END + 10.0           ## z where the boat starts to pull away
const WATER_Y := -1.6
const TOWER_SCALE := 1.3                       ## the Fort clock tower: the intro's tower, a size up
const MEERA_DOWN_AFTER := 14.0                 ## s into the road fight, or the first enemy down
const MEERA_SELF_UP := 30.0                    ## nobody revives her: she gets up herself
const ROAD_FIGHT_MAX := 50.0                   ## sirens scatter the road men if the fight drags
const YARD_FIGHT_MAX := 70.0
const PULL_ABOARD_S := 6.0                     ## at the jetty edge this long without making the jump
const MEERA_DAMAGE := 0.5                      ## her pistol hits half as hard: she covers, you finish (AC1)
const MEERA_HOLD_BELOW := 45.0                 ## and she holds fire on anyone this weak

enum Beat { ROAD, ROAD_FIGHT, MEERA_DOWN, MEDKIT, YARD, YARD_FIGHT, FIND, HOLD, DECODE, BLACKOUT, RUN, BOAT, DAWN, DONE }

var tuning: TutorTuning = preload("res://game/tutorial/tutor_tuning.tres")
var api = SocialApi.new()
var with_backend := true
var reduced := false
var stage: Beat = Beat.ROAD
var clock := 0.0
var times := {}
var caption := ""
var seed_value := 0
var container_no := ""
var noticed := false
var cipher: LedgerCipher
var player: PlayerBody
var meera: PlayerBody
var meera_brain: BotBrain
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var hints: HintOverlay
var throwables := Throwables.new()
var enemies: Array[PlayerBody] = []
var brains: Array[BotBrain] = []
var ledger: LootItem
var decode_ui: LedgerDecode
var revived_by_player := false
var revive_s := -1.0
var meera_self_up := false
var medkit_used := false
var refills := {"smoke": 0, "frag": 0}
var thrown := {"smoke": 0, "frag": 0}
var wasted := {"smoke": 0, "frag": 0}            ## landed nowhere useful: these get the one refill (AC5)
var decoded_by_meera := false
var hold_left := 0.0
var pulled_aboard := false
var crane_fell := false
var game_over_shown := false
var cut_sectors: Array[String] = []
var flags := {}                                 ## Meera flags sent with checkpoints (DR-008)

var _layer: CanvasLayer
var _caption: Label
var cue: Cue
var way: WayLight                      ## arrows of light on the ground towards where to go (D-1615)
var _caption_left := 0.0
var _status: Label
var _fade: ColorRect
var _env: Environment
const AMBIENT := Greybox.NIGHT_AMBIENT   ## D-1356: the same night ambient as the LAST CALL map (GFX-002)
var _road_mat: ShaderMaterial
var _sector_lights := {}                        ## sector → [Light3D / Dictionary lamp]
var _sector_mats := {}                          ## sector → [StandardMaterial3D glow]
var _skyline: Array[ShaderMaterial] = []
var _city_lights: Array[Node3D] = []
var _pings: Array = []
var _fight_t := 0.0
var _down_t := 0.0
var _boat: AnimatableBody3D
var _boat_moving := false
var _edge_t := 0.0
var _extract_t := 0.0
var _crane_parts: Array[RigidBody3D] = []
var _dawn_t := 0.0
var _dawn_cam: Camera3D
var _continue: Button
var _audio: CombatAudio
var _weather: Weather
var _hold_ping_t := 0.0
var _refill_wait := {}
var _nav: NavigationRegion3D


func _ready() -> void:
	reduced = Settings.reduced_motion()
	seed_value = IntroSeed.seed_number(IntroSeed.local_seed())
	container_no = IntroSeed.container_number(IntroSeed.local_seed())     # AC3: the window-frame number
	noticed = bool(IntroSeed.progress().get("noticed_number", false))
	cipher = LedgerCipher.new(seed_value, container_no)
	_nav = NavigationRegion3D.new()          # every solid goes in here, so Meera and the men can find their way
	_nav.name = "Nav"
	add_child(_nav)
	_build_environment()
	_build_road()
	_build_yard()
	_build_jetty()
	_build_city()
	_bake_navigation()
	add_child(throwables)
	throwables.exploded.connect(_on_exploded)
	_spawn_player()
	_spawn_meera()
	_build_ui()
	if is_inside_tree():
		var fx := SceneFx.install(self, rig, player, [player, meera])
		_audio = fx.get("audio")
		_weather = fx.get("weather")
		if _weather:
			_weather.lit_streaks = true
	_resume()
	if with_backend:
		_load_server_state()


## The server's tutorial state: its seed and case answer win when it has them (DR-008 AC6).
func _load_server_state() -> void:
	if not api.signed_in():
		return
	var r: Dictionary = await api.tutorial_state()
	if not r.get("ok", false) or not is_inside_tree():
		return
	var d: Dictionary = r.get("data", {})
	if str(d.get("container", "")) != "":
		container_no = str(d.container)
	var led: Dictionary = d.get("ledger", {}) if d.get("ledger") is Dictionary else {}
	cipher = LedgerCipher.new(int(d.get("seed", seed_value)), container_no, led)
	_paint_container_number()


# ---------------------------------------------------------------- checkpoints and resume (AC9)

func _resume() -> void:
	var at := START
	if TutorialProgress.has("decoded"):
		stage = Beat.BLACKOUT
		at = Vector3(14.0, 0, -86.0)
		_cut_now(["dock", "yard"])
	elif TutorialProgress.has("clue_held"):
		stage = Beat.DECODE
		at = Vector3(16.0, 0, -82.0)
	elif TutorialProgress.has("clue_found") or TutorialProgress.has("meera_met"):
		stage = Beat.YARD                 # the clue stays in the yard after a crash (edge case)
		at = Vector3(0, 0, YARD_Z + 2.0)
	if TutorialProgress.has("boarded"):
		stage = Beat.BOAT
		at = _boat.global_position + Vector3(0, 0.4, 0)
	player.global_position = at
	player.reset_physics_interpolation()
	meera.global_position = at + Vector3(1.5, 0, 1.0)
	meera.reset_physics_interpolation()
	if stage != Beat.ROAD:
		meera_brain.set_physics_process(stage != Beat.BOAT)
	if stage == Beat.ROAD:
		_say(tr("Meet Meera"), 3.0, ["search", "chat"])
		_mark("road")
	elif stage == Beat.DECODE:
		_open_decode()
	elif stage == Beat.BLACKOUT:
		_start_blackout()
	elif stage == Beat.BOAT:
		_start_dawn()


func _checkpoint(step: String, data: Dictionary = {}) -> void:
	data["seconds"] = roundi(clock)
	data["flags"] = flags.keys()
	if TutorialProgress.replay:
		if with_backend and api.signed_in():
			api.tutorial_checkpoint(step, data, true)
		return
	TutorialProgress.report(api if with_backend else null, step, data)


# ---------------------------------------------------------------- tick

func _physics_process(dt: float) -> void:
	if player == null:
		return
	clock += dt
	_watch_controls()
	_tick_pings(dt)
	if way:
		way.goal = way_goal()
	_guard_meera(dt)
	_water_check()
	match stage:
		Beat.ROAD:
			if player.global_position.distance_to(meera.global_position) < 6.0 or player.global_position.z < MEERA_AT.z:
				_meet_meera()
		Beat.ROAD_FIGHT:
			_tick_road_fight(dt)
		Beat.MEERA_DOWN:
			_tick_meera_down(dt)
		Beat.MEDKIT:
			_down_t += dt
			if medkit_used or _down_t > 20.0:
				_meera_met()
		Beat.YARD:
			if player.global_position.z < YARD_Z:
				_enter_yard()
		Beat.YARD_FIGHT:
			_tick_yard_fight(dt)
		Beat.FIND:
			_tick_find()
		Beat.HOLD:
			_tick_hold(dt)
		Beat.BLACKOUT, Beat.RUN:
			_tick_run(dt)
		Beat.BOAT:
			_tick_boat(dt)
		Beat.DAWN:
			_tick_dawn(dt)
	if _boat_moving and _boat:
		_boat.global_position += Vector3(0, 0, -BOAT_PULL_AWAY if stage < Beat.BOAT else -1.4) * dt
	if _caption_left > 0.0:
		_caption_left -= dt
		if _caption_left <= 0.0:
			caption = ""
			if _caption:
				_caption.text = ""


## Where the light on the ground leads right now (INF: nowhere, you are busy).
func way_goal() -> Vector3:
	match stage:
		Beat.ROAD:
			return MEERA_AT + Vector3(-1.2, 0, 0)
		Beat.MEERA_DOWN:
			return meera.global_position
		Beat.YARD:
			return Vector3(0, 0, YARD_Z - 1.0)
		Beat.FIND:                                  # to the doors first, then in to the ledger
			var door := Vector3(LEDGER_AT.x, 0, C317_DOOR_Z + 1.2)
			return LEDGER_AT if player.global_position.distance_to(door) < 2.2 or player.global_position.z < C317_DOOR_Z else door
		Beat.RUN:
			return Vector3(0, 0, JETTY_END + 0.6)
	return Vector3.INF


func _watch_controls() -> void:
	if player.reviving != null:
		hints.used("interact")
	if player.using_med != "":
		hints.used("medkit")
	var w := player.current_weapon()
	if w and w.reload_left > 0.0:
		hints.used("reload")


# ---------------------------------------------------------------- 1. Meera, the road fight, revive, medkit

func _meet_meera() -> void:
	stage = Beat.ROAD_FIGHT
	meera_brain.set_physics_process(true)
	_fight_t = 0.0
	_mark("meera")
	_say(tr("Meera: \"Hm. Not impressed yet.\""), 3.5)
	_play_voice("tut_meera_hello")
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if stage != Beat.ROAD_FIGHT:
			return
		_spawn_enemy(Vector3(-2.0, 0, -34.0), 1, "Pakya")
		_spawn_enemy(Vector3(2.8, 0, -37.0), 1, "Ganpat")
		_say(tr("Two on the road"), 3.0, ["enemy", "enemy"], true)
		for b in enemies:
			_add_ping(b.global_position, true)
		hints.need("ping"))


func _tick_road_fight(dt: float) -> void:
	_fight_t += dt
	var downed_one := enemies.any(func(b: PlayerBody) -> bool: return not is_instance_valid(b) or not b.is_alive())
	if not enemies.is_empty() and (_fight_t > MEERA_DOWN_AFTER or downed_one):
		_down_meera()
		return
	if _fight_t > ROAD_FIGHT_MAX:
		_scatter(tr("They run"), ["ok"])


## Meera goes down at a fixed beat (AC2), so everyone learns the revive.
func _down_meera() -> void:
	stage = Beat.MEERA_DOWN
	_down_t = 0.0
	meera.tutorial_safety = false
	meera.take_hit(meera.vitals.health + 1.0, "torso", enemies[0] if not enemies.is_empty() else null)
	meera.tutorial_safety = true
	meera.vitals.bleed_left = 999.0           # she never bleeds out here; she gets up herself at 30 s
	if player.vitals.health > 60.0:           # the same burst grazes you: the medkit lesson comes next
		player.take_hit(player.vitals.health - 55.0, "arm", enemies[0] if not enemies.is_empty() else null)
	for b in brains:
		b.hold_fire_left = MEERA_SELF_UP       # they back off while you get her up
	_say(tr("Help Meera up"), 4.0, ["help"], true)
	_mark("meera_down")
	hints.need("interact")


func _tick_meera_down(dt: float) -> void:
	_down_t += dt
	if meera.is_alive():
		revived_by_player = true
		revive_s = _down_t
		if revive_s <= 10.0:
			flags["quick_revive"] = true
		_say(tr("Meera: \"You're not useless.\""), 3.0)
		_after_revive()
	elif _down_t >= MEERA_SELF_UP:
		meera_self_up = true
		meera.receive_revive(Vitals.REVIVE_TIME + 0.1, meera)
		_say(tr("Meera: \"Thanks for nothing.\""), 3.0)
		_after_revive()


func _after_revive() -> void:
	stage = Beat.MEDKIT
	_down_t = 0.0
	_scatter("")
	player.inventory.add_med("medkit", 1)
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if stage == Beat.MEDKIT and not medkit_used:
			_say(tr("Heal yourself"), 3.0, ["medkit"], true)
			hints.need("medkit"))


func _meera_met() -> void:
	stage = Beat.YARD
	_mark("meera_met")
	_checkpoint("meera_met", {"revive_s": snappedf(revive_s, 0.1), "self_up": meera_self_up})
	_say(tr("Container %s") % container_no, 4.0, ["search", "box"])


## The men run (sirens, or Meera's people). Clears the current fight without anyone dying.
func _scatter(line: String, icons: Array = []) -> void:
	for b in enemies:
		if is_instance_valid(b):
			b.queue_free()
	for br in brains:
		if is_instance_valid(br):
			br.queue_free()
	enemies.clear()
	brains.clear()
	if line != "":
		_say(line, 3.0, icons)


# ---------------------------------------------------------------- 2. the yard: find, fight, hold, decode

func _enter_yard() -> void:
	stage = Beat.YARD_FIGHT
	_fight_t = 0.0
	_mark("yard")
	player.inventory.add_throwable("smoke", 1)
	player.inventory.add_throwable("frag", 1)
	if noticed:
		_say(tr("Meera: \"%s. You noticed.\"") % container_no, 3.0)
		flags["noticed_number"] = true
	else:
		_say(tr("Container %s") % container_no, 3.0, ["search", "box"])
	_spawn_enemy(Vector3(-5.0, 0, -76.5), 2, "Rocky")
	_spawn_enemy(Vector3(6.0, 0, -77.0), 2, "Sultan")
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if stage == Beat.YARD_FIGHT:
			_say(tr("Smoke, then cross"), 3.5, ["smoke", "run"])
			hints.need("smoke"))


func _tick_yard_fight(dt: float) -> void:
	_fight_t += dt
	_refill(dt)
	var nearest := _nearest_enemy()
	if nearest and not hints.shown.has("frag") and _behind_corner(nearest):
		hints.need("frag")
	if _alive_enemies() == 0:
		stage = Beat.FIND
		_mark("yard_clear")
		_say(tr("Find the container"), 3.0, ["ok", "box"])
	elif _fight_t > YARD_FIGHT_MAX:
		stage = Beat.FIND
		_scatter(tr("Find the container"), ["ok", "box"])


## Each throwable is given once, with one refill if it was wasted (AC5).
func _refill(dt: float) -> void:
	for kind in ["smoke", "frag"]:
		if player.inventory.throwable_count(kind) > 0 or refills[kind] >= 1 or wasted[kind] == 0:
			continue
		_refill_wait[kind] = float(_refill_wait.get(kind, 0.0)) + dt
		if _refill_wait[kind] > 8.0:
			_refill_wait[kind] = 0.0
			refills[kind] += 1
			player.inventory.add_throwable(kind, 1)
			_say(tr("One more"), 2.0, [kind])


## A frag with no enemy inside its radius, or a smoke nowhere between you and them, was wasted.
func _on_exploded(kind: String, pos: Vector3, by: PlayerBody) -> void:
	if by != player or not kind in wasted:
		return
	var useful := false
	for b in enemies:
		if not is_instance_valid(b) or not b.is_alive():
			continue
		var d := pos.distance_to(b.global_position)
		if kind == "frag" and d < float(ItemTable.THROWABLES.frag.radius):
			useful = true
		if kind == "smoke" and pos.distance_to(player.global_position) < 18.0 and d < pos.distance_to(player.global_position) + 25.0:
			useful = true
	if not useful:
		wasted[kind] += 1


func _behind_corner(b: PlayerBody) -> bool:
	var d := b.global_position.distance_to(player.global_position)
	if d > 16.0:
		return false
	var q := PhysicsRayQueryParameters3D.create(player.eye_position(), b.global_position + Vector3(0, 1.2, 0), 1,
		[player.get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _tick_find() -> void:
	if ledger == null and not player.carried_clues.any(func(c: Dictionary) -> bool: return c.id == "ledger"):
		_place_ledger()
	if player.carried_clues.any(func(c: Dictionary) -> bool: return c.id == "ledger"):
		_start_hold()


func _place_ledger() -> void:
	ledger = LootItem.new()
	ledger.item_id = "clue"
	ledger.amount = 1
	ledger.clue_id = "ledger"
	ledger.clue_kind = "document"
	add_child(ledger)
	ledger.global_position = LEDGER_AT + Vector3(0, 0.05, 0)


## Holding the clue puts you on their map for 60 s, the same rule as Clue Hunt (AC4).
func _start_hold() -> void:
	stage = Beat.HOLD
	ledger = null
	hold_left = ClueHuntConfig.REVEAL_FIRST
	_mark("clue_found")
	_checkpoint("clue_found")
	_say(tr("They can see you"), 3.5, ["paper", "eye"], true)
	_spawn_enemy(Vector3(-14.0, 0, -62.0), 2, "Chhotu")
	_spawn_enemy(Vector3(-12.0, 0, -95.0), 2, "Bunty")


func _tick_hold(dt: float) -> void:
	hold_left -= dt
	_hold_ping_t -= dt
	if _hold_ping_t <= 0.0:
		_hold_ping_t = 2.0
		for br in brains:             # on their map: they know where you are
			if is_instance_valid(br):
				br.order_move(player.global_position, 3.0)
	var up := clampi(roundi(100.0 * (1.0 - hold_left / ClueHuntConfig.REVEAL_FIRST)), 0, 100)
	if _status:
		_status.text = "%d s · %d%%" % [maxi(ceili(hold_left), 0), up]
	if hold_left <= 0.0:
		if _status:
			_status.text = ""
		_scatter(tr("They lost you"), ["hide", "ok"])
		_mark("clue_held")
		_checkpoint("clue_held")
		stage = Beat.DECODE
		get_tree().create_timer(1.5).timeout.connect(_open_decode)


func _open_decode() -> void:
	if decode_ui or not is_inside_tree():
		return
	stage = Beat.DECODE
	touch.enabled = false
	touch.release_all()
	decode_ui = LedgerDecode.new()
	decode_ui.cipher = cipher
	decode_ui.reduced = reduced
	_layer.add_child(decode_ui)
	decode_ui.solved.connect(_on_decoded)
	_mark("decode")


func _on_decoded(by_meera: bool) -> void:
	if stage != Beat.DECODE:
		return
	decoded_by_meera = by_meera
	if is_instance_valid(decode_ui):
		decode_ui.queue_free()
	decode_ui = null
	touch.enabled = true
	_mark("decoded")
	_checkpoint("decoded", {"by_meera": by_meera, "hinted": cipher.wrong > 0})
	_say(tr("Meera: \"%s. At %s. That's a start.\"") % [cipher.who, cipher.when], 4.0)
	get_tree().create_timer(3.5).timeout.connect(_start_blackout)


# ---------------------------------------------------------------- 3. blackout and the last boat (AC7)

func _start_blackout() -> void:
	if stage >= Beat.BLACKOUT and stage != Beat.BLACKOUT:
		return
	stage = Beat.BLACKOUT
	_mark("blackout")
	_say(tr("Power cut"), 3.0, ["clock", "dark"], true)
	Haptics.buzz(300, 0.6)
	var order: Array[String] = ["dock", "yard"]
	var t := 0.0
	for sector in order:
		get_tree().create_timer(0.6 + t).timeout.connect(func() -> void: cut(sector))
		t += 1.6
	get_tree().create_timer(t + 0.8).timeout.connect(func() -> void:
		_say(tr("Last boat"), 4.0, ["run", "boat"], true)
		_play_voice("tut_meera_last_boat")
		stage = Beat.RUN
		_mark("run"))


## The power-cut rule (LAST CALL LC-004): a cut sector's lights and neon go off for good.
func cut(sector: String) -> void:
	if sector in cut_sectors:
		return
	cut_sectors.append(sector)
	for l in _sector_lights.get(sector, []):
		if l is Dictionary:
			NightKit.lamp_on(l, false)
		elif is_instance_valid(l):
			(l as Node3D).visible = false
	for m in _sector_mats.get(sector, []):
		(m as StandardMaterial3D).emission_energy_multiplier = 0.0
	if _road_mat:
		var lit: Array = []
		for s in _sector_lights:
			if not s in cut_sectors:
				lit.append_array(_sector_lights[s].filter(func(l: Variant) -> bool: return l is Dictionary))
		NightKit.set_road_lights(_road_mat, lit)
	if _env:
		NightKit.set_sky(_env, maxf(0.15, 1.0 - 0.4 * cut_sectors.size()), 0.0)


func _cut_now(sectors: Array) -> void:
	for s in sectors:
		cut(s)


func _tick_run(dt: float) -> void:
	var z := player.global_position.z
	if stage == Beat.RUN and z < BOAT_GO_AT and not _boat_moving:
		_boat_moving = true                  # the boat waits for you, then pulls away as you reach the end
	if not crane_fell and z < CRANE_Z - 6.0:
		_drop_crane()
	if z < JETTY_END + 4.0:
		_edge_t += dt
		if _edge_t > PULL_ABOARD_S:
			_pull_aboard()
	if _on_boat(player.global_position):
		_board()


func _on_boat(pos: Vector3) -> bool:
	if _boat == null:
		return false
	var local := pos - _boat.global_position
	return absf(local.x) < BOAT_SIZE.x / 2.0 + 0.2 and absf(local.z) < BOAT_SIZE.z / 2.0 + 0.2 and local.y > -0.5


## Lagging, or in the water: Meera reaches out and pulls you aboard. The run can't fail.
func _pull_aboard() -> void:
	if stage >= Beat.BOAT:
		return
	pulled_aboard = true
	player.global_position = _boat.global_position + Vector3(0, 0.45, 2.5)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_say(tr("Meera pulls you aboard"), 2.5, ["help", "boat"])
	Haptics.buzz(120, 0.7)
	_board()


func _water_check() -> void:
	if player.global_position.y > WATER_Y + 0.6:
		return
	if stage in [Beat.RUN, Beat.BLACKOUT] and player.global_position.z < JETTY_END + 6.0:
		_pull_aboard()
	elif stage < Beat.BOAT:
		player.global_position = Vector3(0, 0.2, clampf(player.global_position.z, JETTY_END + 3.0, 0.0))
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		_say(tr("Meera: \"Careful.\""), 2.5)


func _board() -> void:
	if stage >= Beat.BOAT:
		return
	stage = Beat.BOAT
	_extract_t = 0.0
	_mark("on_boat")
	meera.global_position = _boat.global_position + Vector3(1.6, 0.45, 1.0)
	meera.reset_physics_interpolation()
	meera_brain.set_physics_process(false)


## The LAST CALL extraction rule: stay in the zone EXTRACT_HOLD seconds to take your seat.
func _tick_boat(dt: float) -> void:
	if _on_boat(player.global_position):
		_extract_t += dt
	if _extract_t >= LastCallConfig.EXTRACT_HOLD or (pulled_aboard and _extract_t >= 1.0):
		player.extract()
		_mark("boarded")
		_checkpoint("boarded", {"pulled": pulled_aboard})
		_start_dawn()
	elif _status:
		_status.text = tr("Boarding %d s") % ceili(LastCallConfig.EXTRACT_HOLD - _extract_t)


func _drop_crane() -> void:
	crane_fell = true
	_mark("crane")
	for p in _crane_parts:
		p.freeze = false
		p.apply_central_impulse(Vector3(randf_range(-2, 2), -2.0, 3.0) * p.mass)
	Haptics.buzz(400, 1.0)
	if not reduced and rig.has_method("shake"):
		rig.call("shake", 0.6)


# ---------------------------------------------------------------- 4. dawn (AC8)

func _start_dawn() -> void:
	stage = Beat.DAWN
	_dawn_t = 0.0
	_boat_moving = true
	if _status:
		_status.text = ""
	touch.visible = false
	hud.visible = false
	hints.visible = false
	controller.drive = false
	_dawn_cam = Camera3D.new()
	_dawn_cam.fov = 55.0
	add_child(_dawn_cam)
	_dawn_cam.current = true
	_mark("dawn_start")
	var lines := [
		[2.0, ""],
		[9.0, tr("Meera: \"You did okay.\"")],
		[16.0, tr("Meera: \"Who stopped that clock?\"")],
	]
	for l in lines:
		get_tree().create_timer(l[0]).timeout.connect(func() -> void: _say(l[1], 6.0))
	get_tree().create_timer(4.0 if reduced else 21.0).timeout.connect(_show_continue)


func _tick_dawn(dt: float) -> void:
	_dawn_t += dt
	var k := clampf(_dawn_t / 22.0, 0.0, 1.0)
	NightKit.set_sky(_env, lerpf(0.2, 0.0, k), 0.0, k)
	if _env:
		_env.fog_light_color = Color(0.07, 0.065, 0.07).lerp(Color(0.2, 0.25, 0.34), k)
		_env.ambient_light_energy = lerpf(AMBIENT, AMBIENT * 1.3, k)
	# Kalapur's lights go out one by one; the Fort clock stays lit at 3:17.
	var out := int(k * float(_city_lights.size() + _skyline.size()))
	for i in _city_lights.size():
		_city_lights[i].visible = i >= out
	for i in _skyline.size():
		_skyline[i].set_shader_parameter("lit_energy", 1.0 if i + _city_lights.size() >= out else 0.0)
	if _dawn_cam and _boat:
		var from := _boat.global_position + Vector3(1.8, 2.3, 4.2)   # at the stern, looking back at the city
		var drift := 0.0 if reduced else _dawn_t * 0.06
		_dawn_cam.global_position = from + Vector3(drift, drift * 0.3, 0)
		_dawn_cam.look_at(Vector3(-8, 18, 40), Vector3.UP)


func _show_continue() -> void:
	if _continue or not is_inside_tree():
		return
	_continue = Button.new()
	_continue.text = tr("Continue")
	_continue.anchor_left = 0.5
	_continue.anchor_right = 0.5
	_continue.anchor_top = 0.84
	_continue.anchor_bottom = 0.84
	_continue.offset_left = -130
	_continue.offset_right = 130
	_continue.offset_bottom = 64
	_continue.add_theme_font_size_override("font_size", 26)
	_continue.pressed.connect(finish)
	_layer.add_child(_continue)


## Dawn: the first Memory Book entry, "The night it started", is made by the server at this checkpoint (DR-008 AC4,
## private by default). Then on to the lobby (the hideout, DR-010, later).
func finish() -> void:
	if stage == Beat.DONE:
		return
	stage = Beat.DONE
	_mark("dawn")
	_checkpoint("dawn", {"pulled": pulled_aboard, "noticed": noticed})
	TutorialProgress.replay = false
	finished_scene.emit()
	if with_backend:
		get_tree().change_scene_to_file.call_deferred(NEXT)


# ---------------------------------------------------------------- Meera (AC1)

func _spawn_meera() -> void:
	meera = PlayerScene.instantiate()
	meera.display_name = "Meera"
	meera.team = 0
	meera.shooter_id = 7
	meera.is_bot = true
	meera.tutorial_safety = true
	meera.safety_health = 60.0
	add_child(meera)
	meera.global_position = MEERA_AT
	meera.rotation.y = PI * 0.5
	meera.reset_physics_interpolation()
	meera.set_visor_color(Color(0.2, 0.75, 0.7))
	var gun: WeaponData = load(PISTOL).duplicate()
	gun.damage *= MEERA_DAMAGE
	meera.give_weapon(gun)
	meera.inventory.infinite_ammo = true
	meera.damaged.connect(func(_a: float, from: Node) -> void:
		if from == player:
			_say(tr("Meera: \"Wrong side, genius.\""), 2.5))
	var t := player.threw
	t.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void:
		thrown[kind] = int(thrown.get(kind, 0)) + 1
		hints.used(kind)
		throwables.throw(kind, pos, vel, player))
	meera_brain = BotBrain.new()
	meera_brain.difficulty = 0.55
	meera_brain.leader = player
	meera_brain.use_navigation = true
	meera_brain.view_range = 40.0
	add_child(meera_brain)
	meera_brain.setup(meera, 31700 + seed_value % 1000)
	meera_brain.set_physics_process(false)    # she waits by the bollard until you reach her


## She covers but never takes your kill or your clue; she never truly goes down except at her beat.
func _guard_meera(_dt: float) -> void:
	if meera == null:
		return
	if meera_brain.target and is_instance_valid(meera_brain.target) and meera_brain.target.vitals.health < MEERA_HOLD_BELOW:
		meera_brain.hold_fire_left = maxf(meera_brain.hold_fire_left, 0.25)
	if not meera.carried_clues.is_empty():
		meera.carried_clues.clear()          # she stepped over it: put it back where you'll find it
		ledger = null
		_place_ledger()


func _add_ping(pos: Vector3, enemy: bool) -> void:
	var marker := Label3D.new()
	marker.text = "▼ " + (tr("ENEMY") if enemy else tr("PING"))
	marker.modulate = ColourMode.get_color("enemy") if enemy else ColourMode.get_color("ally")
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.font_size = 64
	marker.pixel_size = 0.01
	add_child(marker)
	marker.global_position = pos + Vector3(0, 2.4, 0)
	_pings.append({"node": marker, "left": 5.0})


func _tick_pings(dt: float) -> void:
	for p in _pings.duplicate():
		p.left -= dt
		if p.left <= 0.0:
			p.node.queue_free()
			_pings.erase(p)


func _ping_at_crosshair() -> void:
	hints.used("ping")
	var cam := rig.camera
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 200.0
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to, ShotResolver.WORLD_MASK | ShotResolver.HITBOX_MASK, [player.get_rid()]))
	var pos: Vector3 = hit.position if not hit.is_empty() else to
	var enemy := not hit.is_empty() and hit.collider is Hitbox and (hit.collider as Hitbox).target is PlayerBody \
		and ((hit.collider as Hitbox).target as PlayerBody).team != player.team
	_add_ping(pos, enemy)
	if not enemy:
		meera_brain.order_move(pos)
	_say(tr("Meera: \"On it.\""), 1.5)


# ---------------------------------------------------------------- enemies

func _spawn_enemy(at: Vector3, team: int, who: String) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = who
	b.team = team
	b.shooter_id = 60 + enemies.size() + brains.size()
	b.is_bot = true
	add_child(b)
	b.global_position = at
	b.rotation.y = 0.0
	b.reset_physics_interpolation()
	b.set_visor_color(Color(0.9, 0.35, 0.2))
	b.give_weapon(load(PISTOL))
	b.inventory.infinite_ammo = true
	b.inventory.vest_level = 0
	var thrower := b
	b.threw.connect(func(kind: String, pos: Vector3, vel: Vector3) -> void: throwables.throw(kind, pos, vel, thrower))
	var brain := BotBrain.new()
	brain.difficulty = tuning.difficulty_normal
	brain.reaction_bonus = tuning.reaction_bonus
	brain.view_range = 35.0
	brain.use_navigation = true
	brain.waypoints.assign([player.global_position])
	add_child(brain)
	brain.setup(b, 9100 + enemies.size() * 17 + seed_value % 97)
	enemies.append(b)
	brains.append(brain)
	if _audio:
		_audio.watch([b])
	return b


func _alive_enemies() -> int:
	return enemies.filter(func(b: PlayerBody) -> bool: return is_instance_valid(b) and b.is_alive()).size()


func _nearest_enemy() -> PlayerBody:
	var best: PlayerBody = null
	for b in enemies:
		if is_instance_valid(b) and b.is_alive():
			if best == null or b.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
				best = b
	return best


# ---------------------------------------------------------------- player, UI, captions

func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	player.display_name = "You"
	player.team = 0
	player.tutorial_safety = true          # no game over anywhere in the first night
	player.safety_health = tuning.recover_health
	add_child(player)
	player.global_position = START
	player.reset_physics_interpolation()
	player.give_weapon(load(PISTOL))
	player.inventory.add_ammo("9mm", 60)
	player.healed.connect(func(kind: String) -> void:
		if kind == "medkit":
			medkit_used = true)
	player.saved_from_down.connect(func(_by: Node) -> void:
		_say(tr("Meera: \"Get up. Now.\""), 2.5)
		for b in brains:
			if is_instance_valid(b):
				b.hold_fire_left = tuning.back_off_s)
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
	touch.set_button_visible("ping", true)
	touch.view_pressed.connect(func() -> void: rig.toggle_view())
	touch.button_pressed.connect(func(id: String) -> void:
		if id == "ping":
			_ping_at_crosshair())
	hints = HintOverlay.new()
	hints.touch = touch
	hints.wait_s = tuning.hint_wait_s
	hints.max_hints = 6
	hints.reduced = reduced
	_layer.add_child(hints)
	cue = Cue.on(_layer)
	way = WayLight.new()
	way.walker = player
	add_child(way)
	_caption = _label(0.08, 26, Color(0.96, 0.93, 0.86))
	_status = _label(0.16, 22, Color(1.0, 0.8, 0.5))
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	if is_inside_tree():
		create_tween().tween_property(_fade, "color:a", 0.0, 0.2 if reduced else 1.2)


func _label(top: float, size: int, color: Color) -> Label:
	var l := Label.new()
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = top
	l.anchor_bottom = top
	l.offset_left = 220.0
	l.offset_right = -220.0
	l.offset_bottom = 60.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	_layer.add_child(l)
	return l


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


# ---------------------------------------------------------------- world helpers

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
	_nav.add_child(body)
	return body


func _bake_navigation() -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5                    # whole cells, so the bake keeps the numbers exactly
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	_nav.navigation_mesh = nm
	_nav.bake_navigation_mesh(false)


## Hides a collision box's own mesh: a modelled look stands in its place.
func _hide_mesh(body: Node) -> void:
	for c in body.get_children():
		if c is MeshInstance3D:
			c.visible = false


## A PartKit look placed at `xf`, built once per key.
func _look(key: String, xf: Transform3D, build: Callable, far := 90.0) -> Node3D:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.transform = xf
	add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", far, key)
	return n


func _box(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


func _sector(sector: String, light: Variant, glow: StandardMaterial3D = null) -> void:
	if not _sector_lights.has(sector):
		_sector_lights[sector] = []
		_sector_mats[sector] = []
	if light != null:
		_sector_lights[sector].append(light)
	if glow:
		_sector_mats[sector].append(glow)


## A high-mast yard light: a tall pole with a sodium head, its halo and lit rain (container yards, ports).
func _mast(pos: Vector3, sector: String) -> void:
	var lamp := NightKit.street_lamp(self, pos, PortView.FLOOD, 14.0, 1.0, 0.8)   # D-1591: white, so paint keeps its colours
	(lamp.light as OmniLight3D).omni_range = 26.0
	(lamp.light as OmniLight3D).light_energy = 3.2
	lamp.light.shadow_enabled = bool(Graphics.profile().get("shadows", false))
	_sector(sector, lamp, lamp.head)
	var flood := SpotLight3D.new()           # high masts are floodlights: most of the light goes down
	flood.light_color = PortView.FLOOD
	flood.light_energy = 7.0
	flood.spot_range = 34.0
	flood.spot_angle = 58.0
	flood.spot_attenuation = 0.7
	flood.position = pos + Vector3(0, 13.6, 1.5)
	flood.rotation_degrees = Vector3(-90, 0, 0)
	flood.shadow_enabled = lamp.light.shadow_enabled
	add_child(flood)
	_sector(sector, flood)


# ---------------------------------------------------------------- world: environment and dock road

func _build_environment() -> void:
	_env = NightKit.environment("steady rain", Graphics.profile())
	# D-1356: a fight scene reads like the LAST CALL map (GFX-002): people must stand out against walls. The plain
	# night left the tutorial at a median of 3/255 in renders, Meera and the player only silhouettes.
	_env.ambient_light_energy = AMBIENT
	_env.tonemap_exposure = 1.7
	_env.adjustment_contrast = 1.0   # D-1551: keeps detail in the dark parts
	NightKit.set_sky(_env, 1.0, 0.0)
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	# The bay: dark, still, catching the lights.
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	water.mesh = plane
	var wm := ShaderMaterial.new()   # D-1591: the harbour's own water: wind waves and the sky's glow in them
	wm.shader = preload("res://game/art/shaders/harbour_water.gdshader")
	wm.set_shader_parameter("wave_noise", NightKit.noise(0.02, 256))
	water.material_override = wm
	water.position = Vector3(0, WATER_Y, -100)
	add_child(water)


func _build_road() -> void:
	_road_mat = NightKit.wet_road(0.66)
	_road_mat.set_shader_parameter("base_color", Color(0.18, 0.18, 0.18))   # D-1591: old grey concrete, not brown mud
	# D-1458: the road stops at the sea wall, so the bay comes right up to it; the yard keeps its full width.
	_solid("ground", Vector3(-8.75, -0.5, -18.0), Vector3(32.5, 1, 44), _road_mat)
	_solid("ground_yard", Vector3(0, -0.5, -70.0), Vector3(50, 1, 60), _road_mat)
	var steel := NightKit.paint(Color(0.3, 0.33, 0.32), 0.55, 0.6)
	var conc := NightKit.concrete(Color(0.36, 0.35, 0.33))
	# Warehouse on the left (corrugated steel), sea wall and water on the right.
	_solid("warehouse", Vector3(-8.0, 5.0, -18.0), Vector3(3.0, 10.0, 44.0), steel)
	# Its lane-side face (D-1399): corrugated sheets, rolling doors under the wall packs, gutter and downpipes.
	_look("dock_godown", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-6.5, 0, 4.0)), func(k: PartKit) -> void:
		DockParts.godown_wall(k, 44.0, 10.0, [10.0, 28.0, 42.0]), 120.0)
	_hide_mesh(_solid("seawall", Vector3(7.0, 0.5, -18.0), Vector3(1.0, 1.0, 44.0), conc))
	_look("dock_sea_wall", Transform3D(Basis(), Vector3(7.0, 0, 4.0)), func(k: PartKit) -> void:
		DockParts.sea_wall(k, 44.0, WATER_Y), 140.0)
	_look("dock_quay_end", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(7.5, 0, -40.0)), func(k: PartKit) -> void:
		DockParts.quay_face(k, 17.5, WATER_Y), 140.0)
	_hide_mesh(_solid("back_gate", Vector3(0, 2.0, 4.5), Vector3(14, 4, 0.4), steel))
	_look("dock_back_gate", Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 4.5)), func(k: PartKit) -> void:
		DockParts.sheet_gate(k, 13.4, 4.0), 90.0)   # D-1400
	# Cover on the road: crates, a pallet stack, bollards.
	var wood := NightKit.paint(Color(0.38, 0.27, 0.16), 0.85)
	var crates := [[Vector3(-2.5, 0.6, -15), Vector3(1.2, 1.2, 1.2)], [Vector3(3.0, 0.5, -19), Vector3(2.0, 1.0, 1.2)],
			[Vector3(-3.4, 0.45, -25), Vector3(1.6, 0.9, 1.4)], [Vector3(1.0, 0.6, -29), Vector3(1.2, 1.2, 1.2)]]
	for c in crates:
		_hide_mesh(_solid("crate", c[0], c[1], wood))
	var loads := ["cargo_cartons", "cargo_tarp", "cargo_sacks", "cargo_cartons"]
	for i in crates.size():   # loaded pallets in the crates' places (D-1398), stretched to each box
		var c: Array = crates[i]
		var sz: Vector3 = c[1]
		var foot: Vector3 = (c[0] as Vector3) - Vector3(0, sz.y * 0.5, 0)
		_look("dock_" + loads[i], Transform3D(Basis.from_scale(sz), foot), func(k: PartKit) -> void: CargoParts.build(k, loads[i]))
	for z in [-4.0, -12.0, -22.0, -32.0]:
		_hide_mesh(_solid("bollard", Vector3(6.2, 0.35, z), Vector3(0.5, 0.7, 0.5), NightKit.paint(Color(0.12, 0.12, 0.13), 0.5, 0.7)))
		_look("dock_bollard", Transform3D(Basis(Vector3.UP, PI), Vector3(6.2, 0, z)), DockParts.bollard)
	_sector("dock", null)
	for z in [-6.0, -24.0, -40.0]:          # sodium wall-packs over the warehouse doors
		var pack := OmniLight3D.new()
		pack.light_color = NightKit.SODIUM
		pack.light_energy = 1.6
		pack.omni_range = 11.0
		pack.position = Vector3(-6.0, 4.2, z)
		add_child(pack)
		var head := NightKit.glow_mat(NightKit.SODIUM, 5.0)
		NightKit.mesh(self, _box(Vector3(0.05, 0.14, 0.32)), head, Vector3(-6.255, 4.38, z))   # the lens (D-1458)
		_look("dock_wall_pack", Transform3D(Basis(), Vector3(-6.5, 4.4, z)), DockParts.wall_pack)
		_sector("dock", pack, head)
	for z in [-2.0, -20.0, -38.0]:
		var lamp := NightKit.street_lamp(self, Vector3(6.0, 0, z), NightKit.SODIUM, 7.0, -1.0, 0.7)
		_sector("dock", lamp, lamp.head)
	NightKit.set_road_lights(_road_mat, _sector_lights["dock"].filter(func(l: Variant) -> bool: return l is Dictionary))


# ---------------------------------------------------------------- world: the container yard

## Real shipping-container sizes: 40 ft = 12.19 × 2.59 × 2.44 m, 20 ft = 6.06 m long.
func _container(pos: Vector3, long_x: bool, color: Color, forty := true, high := 1) -> void:
	var length := 12.19 if forty else 6.06
	var size := Vector3(length, 2.59, 2.44) if long_x else Vector3(2.44, 2.59, length)
	var mat := NightKit.paint(color, 0.6, 0.35)
	var lin := color.srgb_to_linear()
	for h in high:
		_hide_mesh(_solid("container", pos + Vector3(0, 1.295 + h * 2.59, 0), size, mat))
		# The container itself, part by part (D-1398): corrugation, frame, doors, markings, rust.
		var seed := int(absf(pos.x) * 3.0 + absf(pos.z) * 7.0) + h
		var yaw := (PI if seed % 2 == 0 else 0.0) + (0.0 if long_x else PI * 0.5)
		_look("dock_container_%d_%s_%d" % [int(length), color.to_html(false), seed % 3], Transform3D(Basis(Vector3.UP, yaw),
			pos + Vector3(0, h * 2.59, 0)), func(k: PartKit) -> void: DockParts.container(k, length, lin, seed % 3))


func _build_yard() -> void:
	var palette := [Color(0.52, 0.25, 0.17), Color(0.08, 0.25, 0.45), Color(0.15, 0.36, 0.2), Color(0.6, 0.42, 0.1),
		Color(0.45, 0.46, 0.46), Color(0.3, 0.42, 0.44)]
	var conc := NightKit.concrete(Color(0.3, 0.3, 0.29))
	_solid("yard_wall_l", Vector3(-24.0, 2.0, -73.0), Vector3(1.0, 4.0, 54.0), conc)
	_solid("yard_wall_r", Vector3(24.0, 2.0, -73.0), Vector3(1.0, 4.0, 54.0), conc)
	_solid("yard_front_l", Vector3(-15.0, 2.0, -46.0), Vector3(17.0, 4.0, 0.6), conc)
	_solid("yard_front_r", Vector3(15.0, 2.0, -46.0), Vector3(17.0, 4.0, 0.6), conc)
	# Pilasters, coping and razor wire on the yard walls (D-1399).
	for x: float in [-24.0, 24.0]:
		_look("dock_yard_wall_side", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0, -46.0)), func(k: PartKit) -> void:
			DockParts.yard_wall(k, 54.0), 120.0)
	for x: float in [-23.5, 6.5]:
		_look("dock_yard_wall_front", Transform3D(Basis(), Vector3(x, 0, -46.0)), func(k: PartKit) -> void:
			DockParts.yard_wall(k, 17.0, 0.6), 120.0)
	var i := 0
	for row in [[-50.0, [-15.3, 0.0, 15.3]], [-54.0, [-7.65, 7.65]], [-74.0, [-15.3, 0.0]], [-79.0, [-7.65, 7.65]]]:
		for x in row[1]:
			_container(Vector3(x, 0, row[0]), true, palette[i % palette.size()], true, 2 if i % 3 == 0 else 1)
			i += 1
	_container(Vector3(-17.0, 0, -88.0), false, palette[2], true, 2)
	_container(Vector3(-9.0, 0, -92.0), true, palette[4], false)
	_container(Vector3(4.0, 0, -90.0), false, palette[0], false)
	_build_c317()
	for p in [Vector3(-11.0, 0, -64.0), Vector3(12.0, 0, -64.0), Vector3(0.0, 0, -94.0)]:
		_mast(p, "yard")


## Container 3-17: a 40 ft box with its doors open towards the yard; the ledger page is inside.
func _build_c317() -> void:
	var mat := NightKit.paint(Color(0.12, 0.3, 0.42), 0.6, 0.35)
	var c := C317
	var half := 12.19 / 2.0
	for part in [["c317_floor", Vector3(0, 0.05, 0), Vector3(2.44, 0.1, 12.19)], ["c317_roof", Vector3(0, 2.54, 0), Vector3(2.44, 0.1, 12.19)],
			["c317_l", Vector3(-1.17, 1.3, 0), Vector3(0.1, 2.59, 12.19)], ["c317_r", Vector3(1.17, 1.3, 0), Vector3(0.1, 2.59, 12.19)],
			["c317_back", Vector3(0, 1.3, -half), Vector3(2.44, 2.59, 0.1)]]:
		_hide_mesh(_solid(part[0], c + (part[1] as Vector3), part[2], mat))
	# The container itself, doors swung right open (D-1399).
	_look("dock_c317", Transform3D(Basis(Vector3.UP, -PI * 0.5), c), func(k: PartKit) -> void:
		DockParts.container(k, 12.19, Color(0.12, 0.3, 0.42).srgb_to_linear(), 1, true), 120.0)
	var bulb := OmniLight3D.new()
	bulb.light_color = Color(1.0, 0.78, 0.5)
	bulb.light_energy = 0.8
	bulb.omni_range = 5.0
	bulb.position = LEDGER_AT + Vector3(0, 2.1, 0)
	add_child(bulb)
	var number := Label3D.new()
	number.name = "C317Number"
	number.font_size = 128
	number.pixel_size = 0.006
	number.modulate = Color(0.95, 0.93, 0.85)
	number.position = c + Vector3(-1.25, 1.9, 2.0)
	number.rotation_degrees = Vector3(0, -90, 0)
	add_child(number)
	_paint_container_number()


func _paint_container_number() -> void:
	var n := get_node_or_null("C317Number") as Label3D
	if n:
		n.text = container_no


# ---------------------------------------------------------------- world: jetty, crane, boat

func _build_jetty() -> void:
	var wood := NightKit.paint(Color(0.3, 0.22, 0.15), 0.85)
	var deck_len := JETTY_Z - JETTY_END
	_hide_mesh(_solid("jetty", Vector3(0, -0.15, (JETTY_Z + JETTY_END) / 2.0), Vector3(5.0, 0.3, deck_len), wood))
	_look("dock_jetty", Transform3D(Basis(), Vector3(0, 0, JETTY_Z)), func(k: PartKit) -> void: DockParts.jetty(k, deck_len, WATER_Y), 140.0)
	var jl := NightKit.street_lamp(self, Vector3(-2.3, 0, JETTY_END + 2.0), NightKit.SODIUM, 5.0, 1.0, 0.8)
	_sector("jetty", jl, jl.head)
	# The gantry crane over the jetty: its boom comes down behind you during the run (physics debris).
	var steel := NightKit.paint(Color(0.75, 0.55, 0.12), 0.5, 0.6)
	for s in [-4.0, 4.0]:
		_hide_mesh(_solid("crane_leg", Vector3(s, 6.0, CRANE_Z), Vector3(0.6, 12.0, 0.6), steel))
		_look("dock_crane_leg", Transform3D(Basis(), Vector3(s, 0, CRANE_Z)), func(k: PartKit) -> void: DockParts.crane_leg(k, 12.0), 140.0)
	for k in 5:
		var part := RigidBody3D.new()
		part.mass = 400.0
		part.freeze = true
		part.collision_layer = 1
		part.collision_mask = 1
		part.position = Vector3(-5.0 + k * 2.5, 12.3, CRANE_Z)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.4, 0.7, 0.9)
		cs.shape = bs
		part.add_child(cs)
		add_child(part)
		var g := PartKit.new()
		if not PartKit.cached("dock_girder"):
			DockParts.girder(g)
		g.commit(part, "Look", 140.0, "dock_girder")
		_crane_parts.append(part)
	# The last boat.
	_boat = AnimatableBody3D.new()
	_boat.sync_to_physics = true
	_boat.position = BOAT_START
	var bcs := CollisionShape3D.new()
	var bbs := BoxShape3D.new()
	bbs.size = BOAT_SIZE
	bcs.shape = bbs
	_boat.add_child(bcs)
	# The last boat is the Harbour's wooden trawler (D-1398), a size up, its stern to the jetty; the collision box
	# is its deck, 0.7 m below the jetty: a jump down onto it.
	var trawler := Trawler.build()
	trawler.scale = Vector3.ONE * BOAT_SCALE
	trawler.rotation.y = PI
	trawler.position = Vector3(0, BOAT_SIZE.y * 0.5 - Trawler.DECK * BOAT_SCALE, 0)
	_boat.add_child(trawler)
	var lantern := OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.75, 0.45)
	lantern.light_energy = 1.4
	lantern.omni_range = 7.0
	lantern.position = Vector3(0, 2.6, 0.6)
	_boat.add_child(lantern)
	add_child(_boat)


# ---------------------------------------------------------------- world: Kalapur behind the docks

func _build_city() -> void:
	var details := IntroSeed.details(IntroSeed.local_seed())
	var order: Array = details.get("blackout", range(IntroSeed.BLOCKS))
	_skyline = DocksView.dress(self, order)   # D-1591: real streets, a ship at berth, the far shore, ground paint
	for k in 10:     # far streetlights and signs that go out one by one at dawn
		var g := MeshInstance3D.new()
		g.mesh = _box(Vector3(0.6, 0.4, 0.2))
		g.material_override = NightKit.glow_mat(NightKit.SODIUM if k % 3 else Color(1.0, 0.25, 0.4), 5.0)
		g.position = Vector3(-50.0 + k * 11.0, 4.0 + (k % 4) * 3.0, 30.0)
		add_child(g)
		_city_lights.append(g)
	# The Fort clock: still at 3:17. The same sandstone tower as the intro's (D-1400), a size up, its clock towards
	# the docks: buttresses, string courses, lancet windows, the gallery, the belfry and the spire.
	var stone := NightKit.brick(Color(0.55, 0.47, 0.36), 0.0, false)
	stone.set_shader_parameter("brick_size", Vector2(0.6, 0.3))
	var tower := Node3D.new()
	tower.name = "FortTower"
	tower.position = Vector3(-12.0, 0, 70.0)
	tower.rotation.y = PI
	tower.scale = Vector3.ONE * TOWER_SCALE
	add_child(tower)
	for b in [[Vector3(0, 20.0, 0), Vector3(7.0, 40.0, 7.0)], [Vector3(0, 46.0, 0), Vector3(7.6, 0.6, 7.6)]]:
		var shaft := MeshInstance3D.new()
		shaft.mesh = _box(b[1])
		shaft.material_override = stone
		shaft.position = b[0]
		tower.add_child(shaft)
	var tk := PartKit.new()
	if not PartKit.cached("intro_tower"):
		IntroScene.tower_details(tk)
	tk.commit(tower, "Look", 600.0, "intro_tower")
	var clock := Vector3(-12.0, 42.0 * TOWER_SCALE, 70.0 - 3.4 * TOWER_SCALE)
	var face := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 3.0 * TOWER_SCALE
	disc.bottom_radius = 3.0 * TOWER_SCALE
	disc.height = 0.1
	disc.radial_segments = 40
	face.mesh = disc
	face.material_override = NightKit.glow_mat(Color(1.0, 0.92, 0.75), 3.0)
	face.position = clock
	face.rotation_degrees = Vector3(90, 0, 0)
	add_child(face)
	# D-1455: the intro's iron dial (3:17, as in the intro), scaled up with the tower and facing the yard (−z).
	var dial := Node3D.new()
	dial.name = "ClockDial"
	dial.position = clock + Vector3(0, 0, -0.06)
	dial.rotation.y = PI
	dial.scale = Vector3.ONE * TOWER_SCALE
	add_child(dial)
	var dk := PartKit.new()
	if not PartKit.cached("intro_clock"):
		ClockDial.build(dk, 3.0 + 17.0 / 60.0, 17.0)
	dk.commit(dial, "Look", 600.0, "intro_clock")
