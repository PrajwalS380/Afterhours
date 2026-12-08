extends Node
## Plays the first night's lane and garage (DR-007) with a scripted player, through the same InputCommands a thumb
## would make (T-19). Two kinds of player: "good" (crouches under the light, vaults fast, aims straight) and "bad"
## (walks into the light, stands around, misses). Both must reach the back door with no game over (AC4, AC6).
## Usage: godot --headless --fixed-fps 30 --path . res://tests/integration/lane_garage_sim.tscn -- --player good|bad

const Cmdline := preload("res://game/core/cmdline.gd")
const LIMIT_S := 300.0

var scene: LaneGarage
var kind := "good"
var _t := 0.0
var _reload_wait := 0.0
var _ok := true


func _ready() -> void:
	kind = str(Cmdline.current().get("player", "good"))
	TutorialProgress.path = "user://test_lane_sim_progress.cfg"
	TutorialProgress.reset()
	scene = load("res://game/tutorial/lane_garage.tscn").instantiate()
	scene.with_backend = false
	add_child(scene)
	scene.controller.drive = false
	scene.beat.connect(func(id: String) -> void: print("BEAT %6.1fs %s" % [scene.clock, id]))
	scene.finished_scene.connect(_done)


func _physics_process(dt: float) -> void:
	_t += dt
	if _t > LIMIT_S:
		print("LANE SIM FAIL: timed out at stage ", LaneGarage.Beat.keys()[scene.stage])
		_finish(1)
		return
	if scene.stage == LaneGarage.Beat.DONE:
		return
	var cmd := _pilot(dt)
	cmd.quantize()
	scene.player.apply_command(cmd, dt)


func _pilot(dt: float) -> InputCommand:
	var cmd := InputCommand.new()
	var p := scene.player
	var pos := p.global_position
	var good := kind == "good"
	match scene.stage:
		LaneGarage.Beat.LANE, LaneGarage.Beat.LIGHT:
			if good and pos.z < LaneGarage.LIGHT_ZONE.x + 1.5:
				cmd.buttons |= InputCommand.Flag.CROUCH
			if not good and scene._follow_left > 0.0 and not LaneGarage.hidden_by_cart(pos):
				if pos.x < LaneGarage.CART.x + 0.9:                                  # duck behind the cart
					_go(cmd, Vector3(LaneGarage.CART.x + 1.15, 0, LaneGarage.CART.z + 2.0))
				else:
					_go(cmd, Vector3(LaneGarage.CART.x + 1.15, 0, LaneGarage.CART.z))
			elif not good and _t < 6.0:
				pass                                                                 # hesitates at the start
			elif pos.x > LaneGarage.CART.x + 0.6 and pos.z > LaneGarage.CART.z - 1.6:
				_go(cmd, Vector3(LaneGarage.CART.x + 1.15, 0, LaneGarage.CART.z - 1.8))   # out from behind the cart
			else:
				_go(cmd, Vector3(0, 0, LaneGarage.WALL_Z + 1.0))
		LaneGarage.Beat.VAULT:
			_go(cmd, Vector3(0, 0, LaneGarage.WALL_Z - 3.0))
			if pos.z < LaneGarage.WALL_Z + 1.4 and int(_t * 30.0) % 4 < 2:   # tap, don't hold
				cmd.buttons |= InputCommand.Flag.JUMP
		LaneGarage.Beat.SHUTTER:
			_go(cmd, Vector3(0, 0, LaneGarage.SHUTTER_Z - 3.0))
			if not scene.short_path and pos.z < LaneGarage.SHUTTER_Z + 3.0:
				cmd.buttons |= InputCommand.Flag.CROUCH
		LaneGarage.Beat.ROAD:
			_go(cmd, Vector3(0, 0, LaneGarage.GARAGE_Z - 3.0))
			cmd.buttons |= InputCommand.Flag.SPRINT
		LaneGarage.Beat.GARAGE:
			if pos.z > -62.0:
				_go(cmd, Vector3(LaneGarage.STASH.x, 0, -62.5))
			else:
				_go(cmd, LaneGarage.STASH + Vector3(-0.4, 0, 0))
			if int(_t * 30.0) % 4 < 2:
				cmd.buttons |= InputCommand.Flag.INTERACT
		LaneGarage.Beat.STASH:
			_go(cmd, LaneGarage.STASH + Vector3(0.0, 0, 0.6))
		LaneGarage.Beat.FIGHT:
			_fight(cmd, dt, good)
		LaneGarage.Beat.CLEAR:
			if pos.x > -3.0 and pos.z > -76.0:
				_go(cmd, Vector3(-3.0, 0, -76.5))
			else:
				_go(cmd, LaneGarage.EXIT + Vector3(0, 0, -0.5))
	return cmd


func _go(cmd: InputCommand, to: Vector3) -> void:
	var d := to - scene.player.global_position
	d.y = 0.0
	cmd.yaw = atan2(-d.x, -d.z)
	cmd.move = Vector2(0, 1) if d.length() > 0.3 else Vector2.ZERO


func _fight(cmd: InputCommand, dt: float, good: bool) -> void:
	var p := scene.player
	var w := p.current_weapon()
	var target: PlayerBody = null
	for b in scene.enemies:
		if is_instance_valid(b) and b.is_alive():
			if target == null or b.global_position.distance_to(p.global_position) < target.global_position.distance_to(p.global_position):
				target = b
	if target == null:
		return
	var to := target.global_position + Vector3(0, 1.3, 0) - p.eye_position()
	var miss := 0.0 if good else 0.35
	cmd.yaw = atan2(-to.x, -to.z) + miss
	cmd.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	if not good:
		return                                     # freezes: never fires (Meera's people end it)
	if w and w.ammo == 0 and w.reload_left <= 0.0:
		_reload_wait -= dt
		if _reload_wait <= 0.0:
			cmd.buttons |= InputCommand.Flag.RELOAD
			_reload_wait = 0.5
	elif int(_t * 30.0) % 6 < 3:
		cmd.buttons |= InputCommand.Flag.FIRE


func _done() -> void:
	var s := scene
	print("LANE SIM %s: %.1fs level=%s short=%s reload=%s near=%d saved=%d meera_early=%s acc=%.2f game_over=%s" % [
		kind, s.clock, s.tutor.level(), s.short_path, s.forced_reload, s.near_shots, s.downs_saved, s.meera_early,
		s.tutor.accuracy(), s.game_over_shown])
	print("LANE SIM hints shown: ", s.hints.shown.keys(), " times: ", s.times)
	if s.game_over_shown or not TutorialProgress.has("garage_done"):
		_ok = false
	if kind == "good" and (not s.forced_reload or s.clock > 120.0):
		print("LANE SIM FAIL: a skilled player must reload once and finish in under 2 min (AC5, AC8)")
		_ok = false
	if kind == "bad" and s.clock > 240.0:
		print("LANE SIM FAIL: a struggling player took too long")
		_ok = false
	print("LANE SIM ", "PASS" if _ok else "FAIL")
	_finish(0 if _ok else 1)


func _finish(code: int) -> void:
	TutorialProgress.reset()
	TutorialProgress.path = TutorialProgress.PATH
	set_physics_process(false)
	get_tree().quit(code)
