extends Node3D
## A phone in a shared survival night, played by a script with the real KvSurviveNight: finds a coat, opens a crate, takes
## what lies there, fights or shoots whoever is near, and goes to the hall when the bell rings.
## -- --port 7788 --token t --cert-b64 … --name A --seconds 60 [--night-speed 4] [--drop]
## --speak: talks all the time to whoever is near (a tone instead of a microphone), and counts whom it hears.
## For films: --slow n (SlowClock) --film <dir> [--film-from s] --meet (walks to the other phones and fights).
## Prints "KV SURVIVOR <name> PASS/FAIL …".

const Cmdline := preload("res://game/core/cmdline.gd")

var night: KvSurviveNight
var _name := ""
var _seconds := 60.0
var _t := 0.0
var _bytes := 0
var _path: Array = []
var _what := ""
var _goal: Dictionary = {}
var _work_s := 0.0
var _stuck_s := 0.0
var _touch_s := 0.0                       ## it touched a wall or a body less than this long ago
var _best := INF
var _not := {}
var _did := {"coat": 0, "crate": 0, "arm": 0, "blows": 0, "shots": 0, "hit": 0, "hurt": 0}
var _most := 0
var _closed := false
var _blow_in := 0.0
var _drop := 0
var _nights := 0
var _film := ""
var _film_from := 0.0
var _meet := false
var _frame := 0
var _pictures := 0
var _drawn := false
var _snaps := 0
var _too_late := false                    ## there are fewer coats than people: others had taken every one
var _wrong_coat := ""                     ## what is seen on a body must be what it wears
var _on_s := 0.0
var _fixes := 0
var _fixed_m := 0.0
var _worst := 0.0
var _went_up := "?"
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var a := Cmdline.current()
	_name = str(a.get("name", "A"))
	_seconds = float(a.get("seconds", 60))
	_rng.seed = hash(_name)
	_meet = a.has("meet")
	_film = str(a.get("film", ""))
	_film_from = float(a.get("film-from", 0))
	KvSurvivor.far_m = 40.0 if _film != "" else -1.0
	if a.has("slow"):
		var c := SlowClock.new()
		c.by = float(a.slow)
		get_tree().root.add_child.call_deferred(c)
	if _film != "":
		DirAccess.make_dir_recursive_absolute(_film)
		KvSurfaces.unpack = true
		Graphics.set_process(false)
		RenderingServer.render_loop_enabled = false
		RenderingServer.frame_post_draw.connect(_picture)
	NetService.packet_received.connect(func(_p: int, d: PackedByteArray) -> void:
		_bytes += d.size()
		_snaps += 1 if d.size() > 0 and d[0] != KvVoice.KIND else 0)
	NetService.match_ticket = str(a.get("ticket", _name))
	NetService.connect_to_server(str(a.get("host", "127.0.0.1")), int(a.get("port", 7788)), str(a.get("token", "")), NetService.cert_from_args(a))
	NetService.event_received.connect(func(_p: int, e: Dictionary) -> void:
		if e.get("type") == "later":
			print("LATER at %.1f s: %s" % [_t, e])
		if e.get("type") == "later" and e.get("out", false) and _drop == 1:
			_drop = 3                        # knocked out while the line was down: one life a night
		if e.get("type") == "sv" and night.link and night.link.on:
			for x: Dictionary in e.l:
				if x.k == "hit" and x.how != "air":
					_did.hit += 1 if x.by == night.link.num else 0
					_did.hurt += 1 if x.n == night.link.num else 0)
	EventBus.net_status_changed.connect(func(st: int, why: String) -> void: print("LINE %d at %.1f s: %s" % [st, _t, why]))
	KvSurviveNight.online = true
	_night(float(a.get("night-speed", 1.0)))
	if a.has("drop"):
		get_tree().create_timer(_seconds * 0.5).timeout.connect(func() -> void:
			if night.link == null:               # in a night of their own: there is no line to lose
				return
			_drop = 1
			NetService.disconnect_from_server()
			NetService._set_status(NetService.Status.FAILED, "dropped for the test"))
	get_tree().create_timer(_seconds).timeout.connect(_end)


## Each picture of a night, as the real scene changes to the next.
func _night(quick: float) -> void:
	night = KvSurviveNight.new()
	night.speed = quick
	add_child(night)
	_nights += 1
	var mine := night
	night.afresh.connect(func() -> void:
		if mine != night:
			return
		print("PICTURE %d over at %.0f s, up %s" % [_nights, _t, mine._up])
		_went_up = str(mine._up)
		if _drop == 1 and mine.rules.people.has("me") and mine.rules.people.me.state == "out":
			_drop = 3                        # the same, and the phone saw it by its own clock
		_sum()
		mine.queue_free()
		_what = ""
		_night.call_deferred(quick), CONNECT_ONE_SHOT)
	night.link.began.connect(func(_e: Dictionary) -> void:
		print("BEGAN at %.1f s" % _t)
		_drop = 2 if _drop == 1 else _drop
		if not night.rules.wave.is_connected(_wave):
			night.rules.wave.connect(_wave)
			night.crates.opened.connect(func(_at: Vector3, by: String) -> void: _did.crate += 1 if by == "me" else 0)
		night.walker.drive = _thumbs
		if Cmdline.current().has("speak"):
			night.voice.ask_phone = false
			night.voice.set_mic(KvVoice.NEAR))


## Every third moment is drawn and kept: ten pictures a second.
func _process(dt: float) -> void:
	if night and night.voice and night.voice.mic != KvVoice.OFF:
		var tone := PackedFloat32Array()
		tone.resize(int(VoiceCodec.RATE * minf(dt, 0.2)))
		for i in tone.size():
			tone[i] = sin(i * 0.2) * 0.3
		night.voice._call.push_mic(tone)
	if _film == "" or _t < _film_from:
		return
	_frame += 1
	RenderingServer.render_loop_enabled = _frame % 3 == 0
	_drawn = _frame % 3 == 0


func _picture() -> void:
	if _t < _film_from or not _drawn:
		return
	_pictures += 1
	get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [_film, _pictures], 0.92)


func _wave(what: String) -> void:
	if what == "closed":
		_closed = true


func _at() -> Vector2:
	var p := night.walker.body.global_position
	return Vector2(p.x, -p.z)


func _go(what: String, goal: Dictionary, to: Vector2) -> void:
	print("DO %s to %s from %s at %.0f s" % [what, to.snapped(Vector2.ONE * 0.1), _at().snapped(Vector2.ONE * 0.1), _t])
	_what = what
	_goal = goal
	_path = KvGround.at_level(KvSurviveNight.level).way(_at(), to).slice(1)
	_best = INF
	_stuck_s = 0.0
	_work_s = 0.0


func _decide() -> void:
	var n := night
	var here := n.walker.body.global_position
	if n.rules.bell:
		_go("hall", {}, n.hall.spot(n.rules.phase == "storm", _rng))
		return
	var near := func(list: Array) -> Dictionary:
		var best := {}
		for d: Dictionary in list:
			if not _not.has(d.id) and (best.is_empty() or d.at.distance_to(here) < best.at.distance_to(here)):
				best = d
		return best
	var c: Dictionary = near.call(n.clothes.hang.filter(func(d: Dictionary) -> bool: return d.free and KvClothes.better(d.kind, n.wear)))
	if n.wear == "" and not c.is_empty():
		_go("coat", c, Vector2(c.at.x, -c.at.z))
		return
	if n.wear == "" and n.clothes.hang.size() > 0 and not n.clothes.hang.any(func(d: Dictionary) -> bool: return d.free):
		if not _too_late:
			print("DO no coat left of %d at %.0f s" % [n.clothes.hang.size(), n.rules.t])
		_too_late = true
	var k: Dictionary = near.call(n.crates.all.filter(func(d: Dictionary) -> bool: return not d.open))
	if _did.crate == 0 and not _meet and not k.is_empty():
		_go("crate", k, Vector2(k.stand.x, -k.stand.z))
		return
	var a: Dictionary = near.call(n.arms.lies.filter(func(d: Dictionary) -> bool: return d.free))
	if n.fists.arm == "" and not a.is_empty():
		_go("arm", a, Vector2(a.at.x, -a.at.z))
		return
	if _meet:
		for o: KvSurvivor in n.link.here():
			if o.real and n.rules.people[o.id].state == "up":
				_go("walk", {}, Vector2(o.at().x, -o.at().z))
				return
		_go("walk", {}, Vector2(50, 0))
		return
	_go("walk", {}, Vector2(clampf(_at().x + _rng.randf_range(-25, 25), 6, 96), _rng.randf_range(-0.7, 0.7)))


func _thumbs(c: InputCommand) -> void:
	var dt := 1.0 / Engine.physics_ticks_per_second
	var n := night
	_t += dt
	_on_s += dt if n.link else 0.0
	if (n.walker.look.coat != null) != (n.wear != ""):
		_wrong_coat = "me %s" % n.wear
	for o: KvSurvivor in n.others.values():
		if (o.look.coat != null) != (o.wear != ""):
			_wrong_coat = "%s %s" % [o.id, o.wear]
	_most = maxi(_most, n.link.here().size() if n.link else 0)
	c.buttons = 0
	c.move = Vector2.ZERO
	if n.link == null or not n.link.on or n.rules.people.me.state != "up" or n._awake < KvSurviveNight.LYING_S or n._hand_s > 0.0:
		return
	_blow_in -= dt
	_look_there(c, dt)
	if _fight(c):
		return
	if _what == "" or n.rules.bell and _what != "hall" or _what == "hall" and _path.is_empty() and n.rules.phase == "storm":
		_decide()
	while not _path.is_empty() and _at().distance_to(_path[0]) < 0.45:
		_path.pop_front()
		_best = INF
		_stuck_s = 0.0
	var free: bool = _goal.is_empty() or _goal.get("free", true) and not (_what == "crate" and _goal.open)
	if not free:
		_what = ""
	elif not _path.is_empty():
		var to: Vector2 = _path[0] - _at()
		_stuck_s = 0.0 if to.length() < _best - 0.05 else _stuck_s + dt
		_best = minf(_best, to.length())
		# only who touches something wriggles and hops. On the wide quay it once hopped round its own next point for ever: in the air nobody steers
		_touch_s = 1.5 if (n.walker.body as CharacterBody3D).is_on_wall() else _touch_s - dt
		var caught := _stuck_s > 0.5 and _touch_s > 0.0
		var way := atan2(-to.x, to.y) + (1.0 * sin(_stuck_s * 2.0) if caught else 0.0)
		c.yaw = way if _film == "" else c.yaw
		if caught:
			c.buttons |= InputCommand.Flag.JUMP if int(_stuck_s * 30.0) % 25 == 0 else 0
		c.move = Vector2(0, 1.0).rotated(wrapf(way - c.yaw, -PI, PI))
		c.buttons |= InputCommand.Flag.SPRINT if to.length() > 3.0 else 0
		if _stuck_s > 6.0 or _goal.has("at") and _stuck_s > 1.0 and Vector2(_goal.at.x, -_goal.at.z).distance_to(_at()) < 1.6:
			_path = []
			if not _goal.is_empty() and Vector2(_goal.at.x, -_goal.at.z).distance_to(_at()) > 2.4:
				_not[_goal.id] = true
				_what = ""
	elif not _goal.is_empty():
		if _work_s == 0.0 and _what == "crate":
			n.link.pry(_goal.id)
		_work_s += dt
		if _work_s > (KvCrates.takes(_goal) if _what == "crate" else 0.4):
			n._done({"id": _goal.id, "at": _goal.at, "piece": _goal})
			_not[_goal.id] = true
			print("DO %s %s at %.0f s" % [_what, _goal.id, n.rules.t])
			_did[_what] += 0 if _what == "crate" else 1
			_what = ""
	elif _what != "hall":
		_what = ""


## The picture turns with them, softly, as a thumb does it.
func _look_there(c: InputCommand, dt: float) -> void:
	if _film == "":
		return
	if not _path.is_empty():
		var far: Vector2 = _path[mini(1, _path.size() - 1)] - _at()
		night.walker.eye.yaw = lerp_angle(night.walker.eye.yaw, atan2(-far.x, far.y), 1.0 - exp(-3.5 * dt))
		night.walker.eye.pitch = lerpf(night.walker.eye.pitch, -0.12, 1.0 - exp(-3.0 * dt))
	c.yaw = night.walker.eye.yaw


## Whoever is near gets it. With a gun: from farther away, over the sights.
func _fight(c: InputCommand) -> bool:
	var n := night
	if n.still() or n.rules.phase == "storm" or n.fists.gun == null and n.rules.people.me.life > 92.0 and not _meet:
		return false
	var best := ""
	var near := 9.0 if n.fists.gun else 1.9
	for o: KvSurvivor in n.link.here():
		var d := o.at().distance_to(n.walker.body.global_position)
		if n.rules.people[o.id].state == "up" and d < near and (not _meet or o.real or n.rules.people.me.life < 92.0):
			near = d
			best = o.id
	if best == "":
		return false
	var o: KvSurvivor = n.others[best]
	var to := o.at() + Vector3.UP * 1.2 - n.head_of("me")
	var quick := 1.0 if _film == "" else 1.0 - exp(-9.0 / Engine.physics_ticks_per_second)
	c.yaw = lerp_angle(n.walker.eye.yaw, atan2(-to.x, -to.z), quick)
	c.pitch = lerpf(n.walker.eye.pitch, asin(to.normalized().y), quick)
	n.walker.eye.yaw = c.yaw
	n.walker.eye.pitch = c.pitch
	if n.fists.gun and not n.fists.gun.empty():
		if _blow_in <= 0.0:
			_blow_in = 1.0
			var was := n.fists.gun.fired
			n._pull()
			_did.shots += n.fists.gun.fired - was
		return true
	if _blow_in <= 0.0 and n.fists.ready_():
		_blow_in = 0.7
		_did.blows += 1
		n._done({"id": "hit/" + best, "at": o.at() + Vector3.UP, "quick": true})
	return near < 1.5


func _sum() -> void:
	if night.link:
		_fixes += night.link.corrections
		_fixed_m += night.link.corrected
		_worst = maxf(_worst, night.link.worst)


func _end() -> void:
	_sum()
	var mean := _fixed_m / maxf(_fixes, 1)
	# a blow or a shot shoves you, and over a slow line that alone is a correction of up to half a metre. So what counts is
	# how far you're set right in a minute: hard fighters have up to 6 m, phones that really walk differently 14 (measured).
	# The mean says something only when there are enough of them.
	var a_minute := _fixed_m * 60.0 / maxf(_on_s, 20.0)
	# whoever was knocked out on the way to a coat, but did something before, has had a fair night too
	var ok: bool = _snaps > _on_s * 15.0 * 0.6 and _on_s > minf(_seconds * 0.2, 25.0) and _most > 0 and (_did.coat > 0 or _too_late or _went_up == "false" and _did.crate + _did.arm + _did.blows > 0) and (mean < 0.2 or _fixes < 8) and a_minute < 8.0 and _worst < 1.5 and _drop != 1 and _wrong_coat == ""
	var me: KvSurvive.Person = night.rules.people.get("me")
	if night.voice:
		print("KV VOICE %s: said %d, heard %s" % [_name, night.voice.out, night.voice.spoke()])
	print("KV SURVIVOR %s %s: %.0f s together, night at %.0f s %s, %s with life %.0f, wears %s, holds %s, %s, saw %d at once, %d corrections (mean %.2f m, worst %.2f m, %.1f m a minute), %.1f kB/s in, pictures %d, went up %s, no coat left %s, line %d, wrong coat: %s" % [_name, "PASS" if ok else "FAIL", _on_s, night.rules.t, night.rules.phase, me.state if me else "waits", me.life if me else 0.0, night.wear, night.fists.arm, _did, _most, _fixes, mean, _worst, a_minute, _bytes / 1000.0 / maxf(_t, 1.0), _nights, _went_up, _too_late, _drop, _wrong_coat])
	get_tree().quit(0 if ok else 1)
