extends Node
## Plays the first night's second half (DR-009) with a scripted player using normal InputCommands (T-19).
## "good": revives Meera, uses the medkit, smokes and frags, fights, decodes, jumps onto the boat.
## "passive": walks the path but never shoots, revives, heals, throws, decodes or jumps. The assists must carry
## them through (Meera gets up, the men scatter, Meera decodes, Meera pulls them aboard).
## Usage: godot --headless --fixed-fps 30 --path . res://tests/integration/docks_night_sim.tscn -- --player good|passive

const Cmdline := preload("res://game/core/cmdline.gd")
const LIMIT_S := 420.0
const B := DocksNight.Beat
const MAZE := [Vector3(0, 0, -47.3), Vector3(7.65, 0, -47.3), Vector3(7.65, 0, -52.0), Vector3(0, 0, -52.0),
	Vector3(0, 0, -58.0)]                    ## the way through the first two rows of containers

var scene: DocksNight
var kind := "good"
var _t := 0.0
var _ok := true
var _did := {}
var _tap_t := 0.0
var _route: Array = []
var _route_src: Array = []


func _ready() -> void:
	kind = str(Cmdline.current().get("player", "good"))
	TutorialProgress.path = "user://test_docks_sim_progress.cfg"
	TutorialProgress.reset()
	TutorialProgress.mark("garage_done")
	scene = load("res://game/tutorial/docks_night.tscn").instantiate()
	scene.with_backend = false
	add_child(scene)
	scene.controller.drive = false
	scene.beat.connect(func(id: String) -> void: print("BEAT %6.1fs %s" % [scene.clock, id]))
	scene.finished_scene.connect(_done)


func _physics_process(dt: float) -> void:
	_t += dt
	if _t > LIMIT_S:
		print("DOCKS SIM FAIL: timed out at stage ", B.keys()[scene.stage], " at ", scene.player.global_position, " route ", _route, " clues ", scene.player.carried_clues, " ledger ", scene.ledger)
		_finish(1)
		return
	if scene.stage == B.DONE:
		return
	if scene.stage == B.DAWN:
		if scene._continue:
			scene.finish()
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
		B.ROAD:
			_go(cmd, DocksNight.MEERA_AT + Vector3(-1.5, 0, 0))
		B.ROAD_FIGHT, B.YARD_FIGHT, B.HOLD:
			if scene.stage == B.YARD_FIGHT and pos.z > -57.0:
				_follow(cmd, MAZE)
			if good:
				_throws(cmd)
				_fight(cmd)
		B.MEERA_DOWN:
			if good:
				_go(cmd, scene.meera.global_position)
				if pos.distance_to(scene.meera.global_position) < 1.5:
					cmd.move = Vector2.ZERO
					cmd.buttons |= InputCommand.Flag.INTERACT
		B.MEDKIT:
			if good and not _did.has("medkit") and p.using_med == "":
				_did["medkit"] = true
				cmd.action = InputCommand.Action.USE_MEDKIT
		B.YARD:
			_follow(cmd, [Vector3(-1.0, 0, -8.0), Vector3(-1.0, 0, -44.0), Vector3(0, 0, DocksNight.YARD_Z - 1.0)])
		B.FIND:
			_follow(cmd, MAZE + [Vector3(17.2, 0, -66.0), Vector3(17.2, 0, -81.0), DocksNight.LEDGER_AT])
		B.DECODE:
			if good and scene.decode_ui:
				_tap_t += dt
				if _tap_t > 1.2:
					_tap_t = 0.0
					scene.decode_ui.tap(scene.cipher.answer_index(scene.cipher.filled))
		B.BLACKOUT, B.RUN:
			_follow(cmd, [Vector3(12.0, 0, -82.0), Vector3(12.0, 0, -98.0), Vector3(0, 0, -99.0),
				Vector3(0, 0, DocksNight.JETTY_END - 6.0)])
			if not good and pos.z < DocksNight.JETTY_END + 1.5:
				cmd.move = Vector2.ZERO                 # stops at the edge: Meera has to pull them aboard
			if good and pos.z < DocksNight.JETTY_Z:
				cmd.buttons |= InputCommand.Flag.SPRINT
				if pos.z < DocksNight.JETTY_END + 1.2 and int(_t * 30.0) % 4 < 2:
					cmd.buttons |= InputCommand.Flag.JUMP
		B.BOAT:
			_go(cmd, scene._boat.global_position + Vector3(0, 0, 1.5))
	return cmd


func _go(cmd: InputCommand, to: Vector3) -> void:
	var d := to - scene.player.global_position
	d.y = 0.0
	cmd.yaw = atan2(-d.x, -d.z)
	cmd.move = Vector2(0, 1) if d.length() > 0.4 else Vector2.ZERO


## Walk a list of points in order, skipping those already reached.
func _follow(cmd: InputCommand, points: Array) -> void:
	if _route_src != points:
		_route_src = points
		_route = points.duplicate()
		var best := 0                            # join the route at its nearest point
		for i in _route.size():
			if (_route[i] as Vector3).distance_to(scene.player.global_position) < (_route[best] as Vector3).distance_to(scene.player.global_position):
				best = i
		_route = _route.slice(best)
	while _route.size() > 1 and Vector2(_route[0].x - scene.player.global_position.x,
			_route[0].z - scene.player.global_position.z).length() < 1.0:
		_route.pop_front()
	_go(cmd, _route[0])


func _target() -> PlayerBody:
	return scene._nearest_enemy()


func _throws(cmd: InputCommand) -> void:
	var t := _target()
	if t == null or scene.stage != B.YARD_FIGHT:
		return
	var inv := scene.player.inventory
	if inv.throwable_count("smoke") > 0 and not _did.has("smoke"):
		_did["smoke"] = true
		cmd.yaw = _aim_yaw(t.global_position)
		cmd.pitch = 0.35
		cmd.action = InputCommand.Action.THROW_SMOKE
	elif inv.throwable_count("frag") > 0 and not _did.has("frag") and _t > 3.0:
		_did["frag"] = true
		cmd.yaw = _aim_yaw(t.global_position)
		cmd.pitch = 0.3
		cmd.action = InputCommand.Action.THROW_FRAG


func _aim_yaw(at: Vector3) -> float:
	var d := at - scene.player.global_position
	return atan2(-d.x, -d.z)


func _fight(cmd: InputCommand) -> void:
	if cmd.action != 0:
		return
	var t := _target()
	if t == null:
		return
	var p := scene.player
	var to := t.global_position + Vector3(0, 1.3, 0) - p.eye_position()
	cmd.yaw = atan2(-to.x, -to.z)
	cmd.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	if to.length() > 22.0:                      # close in first
		cmd.move = Vector2(0, 1)
		return
	var w := p.current_weapon()
	if w and w.ammo == 0 and w.reload_left <= 0.0:
		cmd.buttons |= InputCommand.Flag.RELOAD
	elif int(_t * 30.0) % 6 < 3:
		cmd.buttons |= InputCommand.Flag.FIRE


func _done() -> void:
	var s := scene
	print("DOCKS SIM %s: %.1fs revived=%s self_up=%s medkit=%s thrown=%s wasted=%s refills=%s decoded_by_meera=%s pulled=%s crane=%s game_over=%s" % [
		kind, s.clock, s.revived_by_player, s.meera_self_up, s.medkit_used, s.thrown, s.wasted, s.refills,
		s.decoded_by_meera, s.pulled_aboard, s.crane_fell, s.game_over_shown])
	print("DOCKS SIM times: ", s.times)
	for step in ["meera_met", "clue_found", "clue_held", "decoded", "boarded", "dawn"]:
		if not TutorialProgress.has(step):
			print("DOCKS SIM FAIL: missing checkpoint ", step)
			_ok = false
	if kind == "good" and (not s.revived_by_player or not s.medkit_used or s.thrown.smoke == 0 or s.pulled_aboard):
		print("DOCKS SIM FAIL: the good player should revive, heal, throw and make the jump")
		_ok = false
	if kind == "passive" and (not s.meera_self_up or not s.pulled_aboard):
		print("DOCKS SIM FAIL: the assists should carry a passive player")
		_ok = false
	if s.game_over_shown or s.meera.is_dead():
		_ok = false
	print("DOCKS SIM ", "PASS" if _ok else "FAIL")
	_finish(0 if _ok else 1)


func _finish(code: int) -> void:
	TutorialProgress.reset()
	TutorialProgress.path = TutorialProgress.PATH
	set_physics_process(false)
	get_tree().quit(code)
