extends Node
## A headless phone that joins an online LAST CALL match and plays it with a bot (Step 1.7 test).
## godot --headless --path . res://tests/integration/net_client_sim.tscn -- --port 7792 --token t --name A --seconds 40
## Prints "NET CLIENT <name> PASS/FAIL" with snapshot, correction and hit statistics.

const Cmdline := preload("res://game/core/cmdline.gd")

var _client: ClientMatch
var _brain: BotBrain
var _hits := 0
var _seconds := 40.0
var _name := "Bot"
var _ticks := 0
var _prone_ticks := 0

var _drive_mode := false               ## --drive (SYS-W12 AC1): walk to the nearest vehicle, get in, drive a course
var _drive_start := Vector3.INF
var _drive_far := 0.0                  ## furthest the vehicle got from where I got in
var _drive_ticks := 0
var _wait_ticks := 0
const WAIT_FOR_PARTNER := 450            ## ticks (15 s): then drive anyway
var _reach_ticks := 0
var _drive_corr_before := 0
var _drive_corr_total_before := 0.0
var _press_cd := 0
var _last_seat := -1
## When both phones press "get in" together, the server gives one of them another seat and its body snaps there.
## That snap is a seat change, not a prediction error, so corrections in the few ticks after it are left out of the
## walking average (CI run 49001179641: one 1.11 m seat-swap snap failed an otherwise clean phone).
var _swap_window := 0
var _recent_corr: Array = []        ## [corrections, metres] of the last ticks outside a seat-change window
var _prev_corr := 0
var _prev_corr_total := 0.0
var _swap_corr := 0
var _swap_corr_total := 0.0
var _t_start := 0                       ## when this phone started
var _t_join := 0                        ## when its join arrived (a slow runner may spend a while loading first)


func _ready() -> void:
	_t_start = Time.get_ticks_msec()
	var args := Cmdline.current()
	_seconds = float(args.get("seconds", 40))
	_drive_mode = args.has("drive")
	_name = str(args.get("name", "Bot"))
	NetService.player_name = _name
	_client = ClientMatch.new()
	_client.with_environment = false
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.hit_confirmed.connect(func(_s: Dictionary) -> void: _hits += 1)
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7792)), str(args.get("token", "")), NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _on_joined() -> void:
	_t_join = Time.get_ticks_msec()
	_brain = BotBrain.new()
	_brain.difficulty = 0.5
	_brain.use_navigation = true
	add_child(_brain)
	_brain.setup(_client.me, 99)
	_brain.set_physics_process(false)   # ClientMatch asks it for commands instead
	_client.input_source = _next_command
	print("NET CLIENT %s joined seat %d (%s)" % [_name, _client.seat, ", ".join(_client.bodies.map(func(b): return b.display_name).slice(0, 4))])


## The bot's command, plus Step 1.8 moves now and then so prediction is tested with them too:
## lie down for 2 s every 9 s, and press JUMP every 4 s (vaults when a crate is ahead).
func _next_command() -> InputCommand:
	if _drive_mode:
		return _drive_command()
	var cmd := _brain.think(1.0 / 30.0)
	_ticks += 1
	var phase := _ticks % 270
	if phase == 100 or phase == 160:
		cmd.action = InputCommand.Action.PRONE
	if _ticks % 120 == 60:
		cmd.buttons |= InputCommand.Flag.JUMP
	if _client.me.stance == PlayerBody.Stance.PRONE:
		_prone_ticks += 1
	return cmd


## Walk straight at the nearest free vehicle, press get-in when close, then drive: full throttle with slow S-bends,
## a handbrake turn now and then (the hardest case for prediction).
func _drive_command() -> InputCommand:
	var cmd := InputCommand.new()
	var me := _client.me
	_ticks += 1
	_press_cd -= 1
	var d_n := _client.corrections - _prev_corr
	var d_total := _client.correction_total - _prev_corr_total
	_prev_corr = _client.corrections
	_prev_corr_total = _client.correction_total
	if me.vehicle != null and me.vehicle_seat != _last_seat:
		# Put in a seat (getting in, or moved to another seat by the server): the body snaps onto it, and on a slow
		# network that snap can land a few snapshots later (CI run 50482526708: a 1.11 m snap on getting in) — or a
		# tick or two before the seat itself shows here (CI run 50492451730: 1.11 m on a move from seat 0 to 1), so
		# the last few ticks before the change count as the snap too.
		_swap_window = 15
		for h: Array in _recent_corr:
			_swap_corr += int(h[0])
			_swap_corr_total += float(h[1])
		_recent_corr.clear()
	if _swap_window > 0:
		_swap_window -= 1
		_swap_corr += d_n
		_swap_corr_total += d_total
	else:
		_recent_corr.append([d_n, d_total])
		if _recent_corr.size() > 10:
			_recent_corr.pop_front()
	if me.vehicle == null and _last_seat >= 0:   # say why, or a failure here can't be explained afterwards
		print("NET CLIENT %s out of the vehicle after %d ticks: life %d, health %d" % [_name, _drive_ticks, me.vitals.life, int(me.vitals.health)])
		_last_seat = -1
	if me.vehicle == null:
		var best: Vehicle = null
		for v in _client.map.vehicles:
			if v.free_seat() >= 0 and (best == null or v.global_position.distance_to(me.global_position)
					< best.global_position.distance_to(me.global_position)):
				best = v
		if best == null:
			return cmd
		var to := best.global_position - me.global_position
		cmd.yaw = atan2(-to.x, -to.z)
		cmd.move = Vector2(0, 1)
		cmd.buttons |= InputCommand.Flag.SPRINT
		_reach_ticks = _reach_ticks + 1 if best.in_reach(me.global_position) else 0
		if _reach_ticks > 6 and _press_cd <= 0:     # well in reach (not on the edge, where the server may see us a step short)
			cmd.action = InputCommand.Action.VEHICLE
			_press_cd = 30
		cmd.quantize()
		return cmd
	if me.vehicle_seat != _last_seat:          # the server may move me to another seat: count from there
		_last_seat = me.vehicle_seat
		_drive_start = Vector3.INF
	if _drive_start == Vector3.INF:
		_drive_start = me.vehicle.global_position
		_drive_corr_before = _client.corrections
		_drive_corr_total_before = _client.correction_total
		print("NET CLIENT %s in %s seat %d" % [_name, me.vehicle.data.id, me.vehicle_seat])
	# Wait for my partner (D-1619): whoever got in first used to drive off, and the other ran after the car all match.
	var alone := me.vehicle.occupants.count(null) == me.vehicle.occupants.size() - 1
	if me.vehicle_seat == 0 and alone and _drive_far == 0.0 and _wait_ticks < WAIT_FOR_PARTNER:
		_wait_ticks += 1
		cmd.yaw = me.vehicle.global_rotation.y
		cmd.buttons |= InputCommand.Flag.JUMP      # handbrake
		cmd.quantize()
		return cmd
	_drive_ticks += 1 if _client.latest_tick > 0 else 0
	_drive_far = maxf(_drive_far, me.vehicle.global_position.distance_to(_drive_start))
	cmd.yaw = me.vehicle.global_rotation.y
	# Follow the nearest road with gentle S-bends: the roads are lined with shops now (D-1280), so weaving blind ran
	# the car into a shop front and it stayed there.
	var weave := sin(_drive_ticks / 45.0) * 0.3
	cmd.move = Vector2(clampf(_road_steer(me.vehicle) + weave, -1.0, 1.0), 1.0 if _drive_ticks % 300 < 250 else -1.0)
	if me.vehicle.is_boat():                   # a boat: wide circles in the harbour, away from the pier (SYS-D3)
		cmd.move = Vector2(0.45, 1.0)
		cmd.quantize()
		return cmd
	if _drive_ticks % 300 > 270:
		cmd.buttons |= InputCommand.Flag.JUMP
		cmd.move.x = 1.0
	cmd.quantize()
	return cmd


## Steering (−1 left … 1 right) that keeps a car on the nearest road's centre line, heading whichever way along it
## the car already faces.
func _road_steer(v: Vehicle) -> float:
	var p := v.global_position
	var fwd := -v.global_transform.basis.z
	var rx := -100.0 if absf(p.x + 100.0) < absf(p.x - 100.0) else 100.0
	var rz := -100.0 if absf(p.z + 100.0) < absf(p.z - 100.0) else 100.0
	var target: Vector3
	if absf(p.x - rx) < absf(p.z - rz):        # on a north–south road
		var dir := 1.0 if fwd.z >= 0.0 else -1.0
		target = Vector3(rx, 0, p.z + dir * 25.0)
	else:                                       # on an east–west road
		var dir := 1.0 if fwd.x >= 0.0 else -1.0
		target = Vector3(p.x + dir * 25.0, 0, rz)
	var to := target - p
	var want := atan2(-to.x, -to.z)
	var diff := wrapf(want - v.global_rotation.y, -PI, PI)
	return clampf(-diff * 2.0, -1.0, 1.0)      # left of us (diff > 0) → steer left (negative)


func _finish() -> void:
	# Snapshots can only arrive after my join: 60 % of 30 a second, less a few seconds' slack (as in siege_net_sim).
	var in_match := (Time.get_ticks_msec() - _t_join) / 1000.0 if _t_join > 0 else 0.0
	var expected := maxf(in_match - 4.0, 5.0) * 30.0 * 0.6
	print("NET CLIENT %s: joined after %.1f s, %.1f s in the match" % [_name, (_t_join - _t_start) / 1000.0 if _t_join > 0 else -1.0, in_match])
	var walk_n := _client.corrections - _swap_corr
	var walk_avg := (_client.correction_total - _swap_corr_total) / maxf(walk_n, 1.0)
	if _swap_corr > 0:
		print("NET CLIENT %s: %d seat-change snaps left out (%.2f m in all)" % [_name, _swap_corr, _swap_corr_total])
	var ok: bool = _client.joined_ok and _client.snapshots_received > expected and walk_avg < 1.0
	print("NET CLIENT %s: seat %d, %d snapshots, %d corrections (avg %.2f m), %d confirmed hits, at %s" % [
		_name, _client.seat, _client.snapshots_received, _client.corrections, _client.average_correction(), _hits,
		_client.me.global_position if _client.me else Vector3.ZERO])
	print("NET CLIENT %s: %d ticks lying prone" % [_name, _prone_ticks])
	if _drive_mode:
		# SYS-W12 AC1: in a vehicle (the server agrees: my seat survived its snapshots), it moved, and driving
		# needed no more correction on average than walking may.
		var n := _client.corrections - _drive_corr_before
		var avg := (_client.correction_total - _drive_corr_total_before) / maxf(n, 1.0)
		var me := _client.me
		print("NET CLIENT %s: drove %d ticks in %s seat %d, %.0f m from the start, %d corrections (avg %.2f m)" % [
			_name, _drive_ticks, me.vehicle.data.id if me.vehicle else "-", me.vehicle_seat, _drive_far, n, avg])
		var driver_ok := me.vehicle_seat != 0 or _drive_far > 25.0
		ok = ok and me.vehicle != null and _drive_ticks > 150 and driver_ok and avg < 1.0
	if Cmdline.current().get("mode", "") == "clue_hunt":
		# Clue Hunt online (SYS-M4 AC6): the match is Clue Hunt, the circles arrived, and clue items are mirrored
		# with their kind (some may already be picked up by now, so at least one must still be visible or carried).
		var ch := _client.rules as ClueHuntRules
		var clues := _client.get_children().filter(func(n): return n is LootItem and n.item_id == "clue")
		var kinds_ok := clues.all(func(l): return LootItem.CLUE_NAMES.has(l.clue_kind))
		print("NET CLIENT %s: Clue Hunt mode=%s, %d search circles, %d clue items on the ground" % [_name, _client.mode,
			ch.search_areas.size() if ch else -1, clues.size()])
		ok = ok and ch != null and ch.search_areas.size() == ClueHuntConfig.CLUE_COUNT and kinds_ok
	print("NET CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)
