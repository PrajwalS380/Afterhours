extends Node3D
## A phone in a shared night, walked by a script: -- --port 7795 --token t --cert-b64 … --name A --seconds 30 [--whole]
## --whole: the real KvNight, otherwise only the lane and a walker. Prints "KV PHONE <name> PASS/FAIL …".

const Cmdline := preload("res://game/core/cmdline.gd")

var lane: KvLane
var walker: KvWalker
var link: KvLink
var whole: KvNight
var _name := ""
var _t := 0.0
var _seconds := 30.0
var _to := Vector2.ZERO
var _legs := 0
var _most_here := 0
var _bytes := 0
var _dropped := 0                         ## 1: will be cut off, 2: came back to the same place
var _left_at := Vector3.INF
var _way := 0.0
var _was := Vector3.INF
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var a := Cmdline.current()
	_name = str(a.get("name", "A"))
	_seconds = float(a.get("seconds", 30))
	_rng.seed = hash(_name)
	NetService.packet_received.connect(func(_p: int, d: PackedByteArray) -> void: _bytes += d.size())
	if a.has("whole"):
		whole = KvNight.new()
		add_child(whole)
		walker = whole.walker
		lane = whole.lane
		whole.share()
		link = whole.link
	else:
		lane = KvLane.new()
		lane.bare = true                         # the same lane as KvIsland's, or one runs through what the other stands before
		lane.lamps = false
		add_child(lane)
		walker = KvWalker.new()
		add_child(walker)
		walker.ways = KvWays.of(lane.plan)
		link = KvLink.new()
		link.walker = walker
		link.ground = walker._ground
		add_child(link)
	NetService.match_ticket = str(a.get("ticket", ""))
	NetService.connect_to_server(str(a.get("host", "127.0.0.1")), int(a.get("port", 7795)), str(a.get("token", "")), NetService.cert_from_args(a))
	if a.has("drop"):
		_dropped = 1
		get_tree().create_timer(_seconds * 0.55).timeout.connect(func() -> void:
			_left_at = walker.body.global_position
			NetService.disconnect_from_server()
			NetService._set_status(NetService.Status.FAILED, "dropped for the test"))
		link.joined.connect(func() -> void:
			if _left_at != Vector3.INF:
				print("BACK %.2f m from where the line broke" % walker.body.global_position.distance_to(_left_at))
				_dropped = 2 if walker.body.global_position.distance_to(_left_at) < 1.5 else 3)
	get_tree().create_timer(_seconds).timeout.connect(_end)


## Up and down the lane with all a thumb can do. The server started with --in-street.
func _physics_process(dt: float) -> void:
	if not link.on:
		return
	_t += dt
	_most_here = maxi(_most_here, link.here().size())
	var at := walker.body.global_position
	if _was != Vector3.INF:
		_way += minf(Vector2(at.x - _was.x, at.z - _was.z).length(), 0.5)
	_was = at
	if _legs == 0:
		_legs = 1
		_to = Vector2(at.x, 0)
	var gap := Vector2(_to.x - at.x, -_to.y - at.z)
	if gap.length() < 0.8:
		_legs += 1
		_to = Vector2(clampf(at.x + _rng.randf_range(-25, 25), 5, 60), _rng.randf_range(-0.7, 0.7))
	walker.eye.yaw = rotate_toward(walker.eye.yaw, atan2(-gap.x, -gap.y), dt * 4.0)
	var beat := fmod(_t, 12.0)
	walker.screen.move = Vector2(0, 0.55 if beat < 4.0 else 1.0)
	walker.screen.sprinting = beat > 7.0
	if int(_t / 5.0) != int((_t - dt) / 5.0):
		walker.leap()
	if absf(beat - 1.0) < dt * 0.5 or absf(beat - 3.0) < dt * 0.5:
		walker._crouch = true
	if absf(beat - 6.0) < dt * 0.5 or absf(beat - 6.9) < dt * 0.5:      # hops on the run
		walker._leap = true
	if absf(beat - 9.0) < dt * 0.5:                  # a slide out of the run
		walker._crouch = true
	if absf(beat - 4.2) < dt * 0.5:                  # and down on the belly until the thumb runs again
		walker._lie_down = true


func _end() -> void:
	var mean := link.corrected / maxf(link.corrections, 1)
	var ok: bool = link.on and link.snapshots > _t * 15.0 * 0.6 and _way > _t * 0.5 and link.corrections <= 4 + _t * 0.25 and _most_here > 0 and _dropped in [0, 2]
	if whole:                                   # the case came from the server, and no place with it
		var c := whole.case
		ok = ok and c.link == link and c.book.suspects.size() == 4 and c.book.state == "open" and c.where.is_empty()
		if NetService.match_ticket != "":                             # the very people of the brain's case
			var said: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/kv_brain.json"))
			ok = ok and str(c.book.suspects.map(func(s: Dictionary) -> String: return s.id)) == str(said.view.suspects.map(func(s: Dictionary) -> String: return s.id))
	print("KV PHONE %s %s: %.0f s, %d snapshots, walked %.0f m, %d corrections (mean %.2f m, worst %.2f m), saw %d people at once, %.1f kB/s in, minute %.2f, line %d" % [_name, "PASS" if ok else "FAIL", _t, link.snapshots, _way, link.corrections, mean, link.worst, _most_here, _bytes / 1000.0 / maxf(_t, 1.0), link.minute, _dropped])
	get_tree().quit(0 if ok else 1)
