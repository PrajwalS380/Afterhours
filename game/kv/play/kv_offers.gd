class_name KvOffers
extends Node3D
## Carries out what KvDirector offers in the lane. When you're stuck, noises and lamps aren't chance: they happen where a
## clue lies that you haven't found. Nobody is told so.

const NEAR := 5.0                         ## m: nothing happens closer than this
const CUT_S := 25.0
const HINT_S := 65.0                      ## s between two hints asked from the server of a shared night. It gives one a minute

static var _bank := {}
static var _task := -1

var night: KvNight
var director := KvDirector.new()
var on := true
var doing := {}                           ## what goes on now: {what, at, left}
var _second := 0.0
var _voice := AudioStreamPlayer3D.new()
var _flicker := []                        ## lamps that are restless or dark: {lamp, full, left, dark}
var _guest := ""
var _hinted := -INF


func _ready() -> void:
	_voice.bus = KvStepSound.BUS
	_voice.unit_size = 6.0
	_voice.max_distance = 70.0
	add_child(_voice)
	director.start_night(randi())
	night.case.decided.connect(director.decided)
	if _task < 0 and _bank.is_empty():
		_task = WorkerThreadPool.add_task(_make_all, false, "offers")


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _process(dt: float) -> void:
	_lamps(dt)
	_guest_comes()
	if not on or night.moment.on or night.in_past() or night.case.page:
		return
	_second += dt
	while _second >= 1.0:
		_second -= 1.0
		var what := director.second(night.minute, _tension(), _danger(), possible())
		if what != "":
			offer(what)


func _danger() -> float:
	return 0.95 if night.case.holdup.deal_of("you") > 0 else 0.0


func _tension() -> float:
	var n := night.walker.needs
	var body := clampf(maxf(1.0 - n.warmth / 60.0, n.wet / 100.0 - 0.5), 0.0, 1.0)
	return KvDirector.tension(_danger(), clampf(night.walker.body.horizontal_speed() / KvPace.SPRINT, 0.0, 1.0) * 0.5, body, 0.0, 1.0 if night.case.book.clues.is_empty() else 0.4)


## A place a noise may come from: where an unfound clue lies, not in sight and not beside you.
func _clue_place() -> Vector3:
	var me := night.walker.body.global_position
	var best := Vector3.INF
	for p: Vector3 in night.case.where.values():
		if p.distance_to(me) >= NEAR and not _in_sight(p) and (best == Vector3.INF or p.distance_to(me) < best.distance_to(me)):
			best = p
	return best


func _in_sight(p: Vector3) -> bool:
	var eye := night.walker.eye
	if not eye.is_position_in_frustum(p):
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, p, 1, [night.walker.body.get_rid()])).is_empty()


func possible() -> Array:
	var out := ["whistle"]
	var me := night.walker.body.global_position
	if _door(me) != Vector3.INF:
		out.append("knock")
	for k: Array in [["telephone", KvLanePeople.STAIR_HALL], ["clocks", KvLanePeople.WATCH_STALL]]:
		var p := night.folk.world(k[1])
		if Vector2(p.x - me.x, p.z - me.z).length() > NEAR:
			out.append(k[0])
	if night.link:                              # only the server knows where clues lie and who knows something
		if Time.get_ticks_msec() / 1000.0 - _hinted > HINT_S:
			out.append_array(["clatter", "lamp"] + (["visitor"] if _in_lane(me) else []))
	elif _clue_place() != Vector3.INF:
		out.append_array(["clatter", "lamp"])
	if not night.link and _who_could_come() != "":
		out.append("visitor")
	if night.minute > 6.0:
		out.append("power_cut")
	return out


func offer(what: String) -> void:
	var clue := Vector3.INF
	var who := ""
	if what in ["clatter", "lamp", "visitor"]:
		if night.link:
			_hinted = Time.get_ticks_msec() / 1000.0
			var r := await night.link.request("hint", {"what": what})
			if not is_inside_tree():
				return
			clue = r.get("at", Vector3.INF)
			who = str(r.get("who", ""))
			if clue != Vector3.INF and _in_sight(clue) or who != "" and not _would_come(who):
				clue = Vector3.INF
				who = ""
		elif what == "visitor":
			who = _who_could_come()
		else:
			clue = _clue_place()
		if clue == Vector3.INF and who == "":
			director.missed()
			return
	var me := night.walker.body.global_position
	match what:
		"knock":
			_sound("knock", _door(me))
		"telephone", "clocks":
			var p := night.folk.world(KvLanePeople.STAIR_HALL if what == "telephone" else KvLanePeople.WATCH_STALL)
			p.y = night.lane.plan.street(p.x) + 1.4
			_sound(what, p)
		"whistle":                                # always from where the lane is dark, over the roofs
			var x := clampf(me.x + (38.0 if me.x < 60.0 else -38.0), 2.0, 116.0)
			_sound("whistle", Vector3(x, night.lane.plan.street(x) + 9.0, 3.0))
		"clatter":
			_sound("clatter", clue)
		"lamp":
			var best: OmniLight3D = null
			for l: OmniLight3D in night.lane.lamp_nodes:
				if best == null or l.global_position.distance_to(clue) < best.global_position.distance_to(clue):
					best = l
			if best:
				_restless(best, 7.0, false)
				doing = {"what": "lamp", "at": best.global_position}
		"power_cut":
			for l: OmniLight3D in night.lane.lamp_nodes:
				_restless(l, CUT_S, true)
			doing = {"what": "power_cut", "at": me}
		"visitor":
			_guest = who
			night.folk.people[_guest].send(night.minute, _beside(me), "talk", 1.6)
			doing = {"what": "visitor", "at": night.folk.at(_guest)}
		"relief":
			night.sound.rain = 0.45
			create_tween().tween_property(night.sound, "rain", 1.0, 20.0).set_delay(60.0)
			doing = {"what": "relief", "at": me}


## The nearest shut door you aren't looking at.
func _door(me: Vector3) -> Vector3:
	var best := Vector3.INF
	for m in night.lane.marks.near(me, 22.0, "door"):
		var p := m.at.origin + Vector3.UP * 1.2
		if p.distance_to(me) >= NEAR and not _in_sight(p) and (best == Vector3.INF or p.distance_to(me) < best.distance_to(me)):
			best = p
	return best


func _sound(what: String, at: Vector3) -> void:
	doing = {"what": what, "at": at}
	night.heard.hear(what, at, clampf(1.3 - at.distance_to(night.walker.eye.global_position) / 60.0, 0.3, 1.0))
	if _bank.has(what):
		_voice.stream = _bank[what]
		_voice.global_position = at
		_voice.play()


# ---------------------------------------------------------------- somebody with something to say

## A person who knows something and has nothing against you. Only when you stand in the lane, where they can come.
func _who_could_come() -> String:
	var me := night.walker.body.global_position
	if not _in_lane(me):
		return ""
	for id: String in night.case.told_by.values():
		var far := night.folk.at(id).distance_to(me)
		if far > 12.0 and far < 45.0 and _would_come(id):
			return id
	return ""


func _in_lane(me: Vector3) -> bool:
	return absf(me.z) <= 1.4 and absf(me.y - night.lane.plan.street(me.x)) <= 0.7


func _would_come(id: String) -> bool:
	return night.folk.people.has(id) and night.folk.people[id].manner("you") not in ["flees", "avoids"]


func _beside(me: Vector3) -> Vector2:
	return Vector2(clampf(me.x + 1.1, 1.0, 118.0), clampf(-me.z, -0.9, 0.9))


func _guest_comes() -> void:
	if _guest == "":
		return
	if night.folk.at(_guest).distance_to(night.walker.body.global_position) < 3.0:
		night.case.say.line(night.folk.people[_guest].data.name, tr("You. A word."), false, ["come", "talk"])
		_guest = ""


# ---------------------------------------------------------------- light

func _restless(l: OmniLight3D, seconds: float, dark: bool) -> void:
	for f: Dictionary in _flicker:
		if f.lamp == l:
			return
	_flicker.append({"lamp": l, "full": l.light_energy, "left": seconds, "long": seconds, "dark": dark})


func _lamps(dt: float) -> void:
	for f: Dictionary in _flicker.duplicate():
		f.left -= dt
		var l: OmniLight3D = f.lamp
		var t: float = f.long - f.left
		if f.left <= 0.0:
			l.light_energy = f.full
			_flicker.erase(f)
		elif f.dark:                              # it warns: two dips, then night, and it comes back unwillingly
			var dip := 0.25 if fmod(t, 0.8) < 0.18 else 1.0
			l.light_energy = f.full * (dip if t < 2.4 else 0.0 if f.left > 1.2 else 0.6 if fmod(f.left, 0.4) < 0.2 else 0.1)
		else:
			var u := sin(t * 9.0) + sin(t * 23.0 + 1.0)
			l.light_energy = f.full * (0.12 if u > 0.7 else 1.0 if u < -0.2 else 0.7)


# ---------------------------------------------------------------- their sounds, made here

static func _make_all() -> void:
	var all := {}
	for what in ["knock", "telephone", "whistle", "clocks", "clatter"]:
		all[what] = make(what)
	(func() -> void: _bank = all).call_deferred()


## [start s, Hz, loudness, decay, [overtones: [×, loudness]]]
static func _notes(what: String) -> Array:
	var out := []
	match what:
		"knock":                                  # three, a pause, one
			for t: float in [0.0, 0.42, 0.84, 2.1]:
				out.append([t, 148.0, 0.55, 34.0, [[1.9, 0.5], [3.3, 0.22], [7.1, 0.10]]])
		"telephone":                              # an old bell, twice
			for ring in 2:
				for i in 26:
					out.append([ring * 2.6 + i * 0.052, 1420.0 if i % 2 else 1130.0, 0.17, 9.0, [[2.76, 0.35]]])
		"clocks":                                 # many clocks, none quite right
			for i in 14:
				out.append([i * 0.31 + 0.12 * sin(i * 2.3), 520.0 * [1.0, 1.26, 1.5, 0.84][i % 4], 0.20, 2.6, [[2.0, 0.4], [2.99, 0.25], [5.4, 0.12]]])
		"clatter":                                # a tin falls, rolls and lies still
			for i in 9:
				out.append([0.62 * (1.0 - pow(0.74, i)) * 1.5, 830.0 + 47.0 * (i % 3), 0.42 * pow(0.80, i), 16.0, [[1.73, 0.6], [2.61, 0.4], [4.2, 0.2]]])
	return out


static func make(what: String) -> AudioStreamWAV:
	var rate := 22050
	var long: float = {"knock": 2.6, "telephone": 5.0, "whistle": 5.4, "clocks": 6.0, "clatter": 2.0}[what]
	var buf := PackedFloat32Array()
	buf.resize(int(long * rate))
	if what == "whistle":                         # the melody of the story. Its fourth note is flat, until the last scene
		var tune := [[784.0, 0.0, 0.85], [880.0, 0.9, 0.45], [932.3, 1.4, 1.0], [858.0, 2.5, 0.5], [698.5, 3.05, 0.95], [784.0, 4.05, 1.25]]
		var phase := 0.0
		var hz := 784.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 317
		for i in buf.size():
			var t := float(i) / rate
			var loud := 0.0
			for n: Array in tune:
				var s: float = t - n[1]
				if s >= 0.0 and s < n[2]:
					hz = lerpf(hz, n[0], 0.0016)
					loud = smoothstep(0.0, 0.07, s) * smoothstep(n[2], n[2] - 0.16, s)
			phase = fposmod(phase + hz * (1.0 + 0.008 * sin(TAU * 5.4 * t)) / rate, 1.0)
			buf[i] = loud * (0.42 * sin(TAU * phase) + 0.035 * rng.randf_range(-1.0, 1.0))
	else:
		for n: Array in _notes(what):
			var from := int(n[0] * rate)
			var much := mini(int(5.5 / n[3] * rate), buf.size() - from)
			var over: Array = n[4]
			for i in much:
				var t := float(i) / rate
				var v := sin(TAU * n[1] * t)
				for o: Array in over:
					v += sin(TAU * n[1] * o[0] * t) * o[1] * exp(-t * n[3] * 0.8)
				buf[from + i] += v * n[2] * exp(-t * n[3]) * minf(t * 1500.0, 1.0)
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i] * minf((buf.size() - i) / 600.0, 1.0), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w
