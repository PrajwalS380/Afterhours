extends Node
## A headless phone in the Night Market hub (HUB-003 test): joins a hub game server over real UDP (DTLS), walks
## with PlayerBody.apply_command (T-19), uses an emote and a quick line. --chase walks straight at the other person
## (personal space must hold). Prints "HUB CLIENT <name> PASS/FAIL".
## godot --headless --path . res://tests/integration/hub_client_sim.tscn -- --port 7793 --token t --cert-b64 … --name A [--chase]

const Cmdline := preload("res://game/core/cmdline.gd")

var hub: HubScene
var _name := "A"
var _chase := false
var _seconds := 20.0
var _closest := 99.0
var _saw_emote := false
var _saw_line := false
var _other_start := Vector3.INF
var _other_moved := 0.0
var _t := 0.0
var _max_seen := 0


func _ready() -> void:
	var args := Cmdline.current()
	_name = str(args.get("name", "A"))
	_chase = args.has("chase")
	_seconds = float(args.get("seconds", 20))
	NetService.player_name = _name
	hub = HubScene.new()
	hub.auto_connect = false
	hub.leave_to = ""
	add_child(hub)
	hub.controller.set_physics_process(false)   # this test drives the body itself
	NetService.connect_to_server(str(args.get("host", "127.0.0.1")), int(args.get("port", 7793)), str(args.get("token", "")), NetService.cert_from_args(args))
	get_tree().create_timer(_seconds).timeout.connect(_finish)


func _physics_process(dt: float) -> void:
	if hub.my_id < 0:
		return
	_t += dt
	var cmd := InputCommand.new()
	var other: PlayerBody = null
	for b in hub.others.values():
		if (b as PlayerBody).visible:
			other = b
	_max_seen = maxi(_max_seen, hub.others.size())
	if other:
		var d := other.global_position.distance_to(hub.player.global_position)
		if _t > 3.0:
			_closest = minf(_closest, d)
		if _other_start == Vector3.INF:
			_other_start = other.global_position
		_other_moved = maxf(_other_moved, other.global_position.distance_to(_other_start))
		_saw_emote = _saw_emote or other.emote != ""
		var bubble: Label3D = other.get_node_or_null("Bubble")
		_saw_line = _saw_line or (bubble != null and bubble.visible)
	if _chase and other:
		var to := other.global_position - hub.player.global_position
		var yaw := atan2(-to.x, -to.z)
		hub.player.rotation.y = yaw
		cmd.yaw = yaw
		cmd.move = Vector2(0, 1)
	elif not _chase:
		cmd.yaw = _t * 0.6           # a slow circle
		cmd.move = Vector2(0, 0.6) if _t < 8.0 else Vector2.ZERO
	hub.player.apply_command(cmd, dt)
	if int(_t * 30) == 90:
		hub.emote("wave")
	if int(_t * 30) == 150:
		hub.say(1)


func _finish() -> void:
	var ok := hub.my_id >= 0 and _max_seen == 1 and hub.snapshots > (_seconds - 6.0) * 10.0 * 0.6 \
		and _saw_emote and _saw_line and _closest >= PlayerBody.PERSONAL_SPACE_M - 0.15 and (_chase or _other_moved > 2.0)
	print("HUB CLIENT %s: id %d, sees %d, %d snapshots, closest %.2f m, other moved %.1f m, emote %s, line %s" % [
		_name, hub.my_id, _max_seen, hub.snapshots, _closest, _other_moved, _saw_emote, _saw_line])
	print("HUB CLIENT %s %s" % [_name, "PASS" if ok else "FAIL"])
	hub.leave()
	get_tree().quit(0 if ok else 1)
