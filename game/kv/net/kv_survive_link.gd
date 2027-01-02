class_name KvSurviveLink
extends KvLink
## The phone's end of a shared survival night. Your own steps, blows and shots are seen at once; what they do to anybody
## is said by the server. Walking and being set right is KvLink's work.

signal began(e: Dictionary)              ## everything about the night, to build it
signal later(seconds: float)             ## it's too far on: play your own until then
signal soon                              ## a new one begins
signal spoken(data: PackedByteArray)     ## somebody's voice
signal lost                              ## the line didn't come back

const PACKED_MOST := 1 << 20              ## bytes: no night is that large
const LOST_S := 25.0
const SILENT_S := 5.0                    ## s without a word, where 15 a second belong: the line is dead, whatever it says itself

var near_voice := false                  ## may strangers talk to each other here?

static var counts := false               ## the night you are in belongs to a server that says what it brings (KvPurse, KvStory)
const BREATH_S := 0.5                    ## s before the building: a lost answer can go out once more
var night: KvSurviveNight
var num := -1
var _look_in := 0.0
var _looked := 0.0
var _cut_s := -1.0
var _quiet_s := 0.0
var _waits_for_it := 0
var give_up := NetService.went_silent    ## a test listens here


func _ready() -> void:
	super()
	counts = false
	name = "Link"
	if NetService.status == NetService.Status.CONNECTED:
		here_i_am()
	EventBus.net_status_changed.connect(func(s: int, _why: String) -> void:
		if s == NetService.Status.CONNECTED:
			here_i_am())


## How bad the line is for who plays: 0 good, 1 nothing heard for a second, 2 it's gone and being dialled again.
func bad() -> float:
	return 2.0 if _cut_s >= 0.0 else clampf((_quiet_s - 0.4) / 0.6, 0.0, 1.0) if on else 0.0


func here_i_am() -> void:
	_try_in = 0.0
	NetService.send_event_to_server({"type": "here", "z": true, "looks": KvPurse.kept().worn()})


## You play your own night now: the body there is a computer's again.
func alone() -> void:
	on = false
	counts = false
	if NetService.status == NetService.Status.CONNECTED:
		NetService.send_event_to_server({"type": "alone"})


func here() -> Array:
	return night.others.values().filter(func(o: KvSurvivor) -> bool: return o is KvPeer and o.known())


func id_of(n: int) -> String:
	return "me" if n == num else "p%d" % n


# ---------------------------------------------------------------- wishes

func _do(e: Dictionary) -> void:
	if on:
		e.type = "do"
		NetService.send_event_to_server(e)


func wish(id: String) -> void:
	if id.begins_with("strip/"):
		id = "strip/%d" % night.others[id.get_slice("/", 1)].num
	_do({"do": "take", "id": id})


func pry(id: String) -> void:
	_do({"do": "pry", "id": id, "t": _past[-1].c.tick if not _past.is_empty() else 0})


func blow(foe: String, heavy: bool) -> void:
	_do({"do": "blow", "foe": night.others[foe].num if night.others.has(foe) else -1, "heavy": heavy})


func slip(side: float) -> void:
	_do({"do": "slip", "side": side})


func guard(yes: bool) -> void:
	_do({"do": "guard", "on": yes})


## Where your head is turned while your feet run on: told when it changes, at most five times a second.
func look(aside: float, dt: float) -> void:
	_look_in -= dt
	if _look_in > 0.0 or absf(aside - _looked) < 0.12 and not (aside == 0.0 and _looked != 0.0):
		return
	_look_in = 0.2
	_looked = aside
	_do({"do": "look", "a": aside})


func lean(to: int) -> void:
	_do({"do": "lean", "to": to})


func aim(yes: bool) -> void:
	_do({"do": "aim", "on": yes})


func toss(kind: String, way: Vector3) -> void:
	_do({"do": "toss", "what": kind, "way": way})


func voice(b: PackedByteArray) -> void:
	if on:
		NetService.send_voice(1, b)


func load_up() -> void:
	_do({"do": "load"})


func fire(at: Vector3) -> void:
	_do({"do": "fire", "at": at, "t": roundi(_show)})


# ---------------------------------------------------------------- what the server says

func _status(s: int, why: String) -> void:
	if on and s == NetService.Status.FAILED:
		on = false
		_try_in = TRIES_S * 0.4
		_past.clear()
		_send.clear()
		_news = {}
		_cut_s = 0.0
		cut.emit()
	elif s == NetService.Status.FAILED and _try_in <= 0.0:
		_try_in = TRIES_S
	if why != "":
		print("SURVIVE line: ", why)


## A whole night to build is 30 kB, and a tenth of that when it's pressed: on a bad line it arrives at the first try.
static func packed(e: Dictionary) -> Dictionary:
	var b := var_to_bytes(e)
	return {"type": "packed", "size": b.size(), "z": b.compress(FileAccess.COMPRESSION_ZSTD)}


static func unpacked(e: Dictionary) -> Dictionary:
	var size: Variant = e.get("size")
	if not size is int or not e.get("z") is PackedByteArray or e.z.is_empty() or size < 1 or size > PACKED_MOST:
		return {}
	var b: PackedByteArray = e.z.decompress(size, FileAccess.COMPRESSION_ZSTD)
	var r: Variant = bytes_to_var(b) if b.size() == size else null
	return r if r is Dictionary and r.get("type") != "packed" else {}


func _event(peer: int, e: Dictionary) -> void:
	match str(e.get("type", "")):
		"packed":
			_waits_for_it += 1
			if NetService.status != NetService.Status.CONNECTED or not night.rules.people.is_empty():
				_event(peer, unpacked(e))         # a test, or the night stands already
				return
			# The building takes seconds, and the phone answers nothing meanwhile. First every answer goes out (D-5035).
			var mine := _waits_for_it
			NetService.stands_soon()
			get_tree().create_timer(BREATH_S).timeout.connect(func() -> void:
				if mine == _waits_for_it and NetService.status == NetService.Status.CONNECTED:
					_event(peer, unpacked(e))
					NetService.moves_again())
		"survive":
			num = int(e.n)
			_try_in = 0.0
			_cut_s = -1.0
			latest = 0
			_silent = 0
			now = int(e.tick)
			near_voice = e.get("near_voice", false) == true
			on = true
			counts = e.get("counts") == true
			_quiet_s = 0.0
			_past.clear()
			began.emit(e)
			joined.emit()
		"later":
			later.emit(float(e.get("s", 60.0)))
		"night_soon":
			on = false
			soon.emit()
		"sv":
			if on and e.get("l") is Array:
				for x: Dictionary in e.l:
					night.told(x)


func _packet(_peer: int, data: PackedByteArray) -> void:
	if not on:
		return
	if data.size() > 0 and data[0] == KvVoice.KIND:
		spoken.emit(data)
		return
	if data.size() > 0 and data[0] == KvSurviveWire.PALE:
		night.stopped.hear(KvSurviveWire.pale_in(data))
		return
	var s := KvSurviveWire.decode(data)
	if s.is_empty() or s.tick <= latest:
		return
	latest = s.tick
	_silent = 0
	_quiet_s = 0.0
	snapshots += 1
	now = maxi(now, s.tick)
	_news = s
	night.told_now(s)
	for k: int in s.others:
		var o: KvPeer = night.others.get("p%d" % k) as KvPeer
		if o:
			o.hear(s.tick, s.others[k])


func _physics_process(_dt: float) -> void:
	if not on:
		return
	now += 1
	_silent += 1 if night.rules.phase != "closed" else 0
	if not _news.is_empty():
		if night.rules.people.me.state == "up":
			if _news.ack == 0:                # the server hasn't heard a step from here yet
				_stands(_news.at)
			else:
				_right(_news)
		_news = {}
	_show = show_next(_show, latest)


## A slow phone builds the world longer than KvGuest.BUILDS_S, and the computer has walked for you meanwhile: you wake where
## your body is, not where it was, and aren't thrown there after the first step (D-1951).
func _stands(at: Vector3) -> void:
	if walker.body.global_position.distance_to(at) > 1.0:
		_past.clear()
		night.wakes_at(at)


func _process(dt: float) -> void:
	# A picture that took long counts as a short one: what came meanwhile hasn't been read yet.
	_quiet_s = _quiet_s + minf(dt, 0.1) if on and night.rules.phase != "closed" else 0.0
	if _quiet_s > SILENT_S:
		_quiet_s = 0.0
		give_up.call()
	if _cut_s >= 0.0:
		_cut_s += dt
		if _cut_s > LOST_S:
			_cut_s = -1.0
			lost.emit()
			return
	if _try_in > 0.0 and NetService.status != NetService.Status.CONNECTING:
		_try_in -= dt
		if _try_in <= 0.0:
			NetService.connect_again()
			_try_in = NetService.again_in(TRIES_S)
