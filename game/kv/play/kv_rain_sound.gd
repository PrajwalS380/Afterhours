class_name KvRainSound
extends Node3D
## Rain on what it really falls on (chapter 24): tin rattles, tiles click, cloth thuds, a full drum plops, and your own hood
## patters round your ears under open sky. The nearest few places sound; behind a wall they're dull. With closed eyes you
## know where you stand. Made here, drop by drop, on a second thread, once.

const RATE := 22050
const LONG := 5.0                         ## s of each loop
const VOICES := 4
const FAR := 16.0
const EVERY := 0.25                       ## s between two looks at what is near
const MADE_OF := {"awning": "tin", "tin cover": "tin", "water tank": "tin", "roof": "tile", "wing roof": "tile", "tarpaulin": "cloth", "drum": "water"}
## [drops a second, thud Hz, thud, its decay, tick, its decay, [[Hz, decay, loudness] …]]
## Each drop has its own height, a fifth up or down and more, and is over before an ear can name a note: rain that rings on
## one tone sounds like somebody plucking a string (owner, D-1869).
const SOUND := {
	"tin": [170.0, 210.0, 0.16, 120.0, 0.50, 1100.0, [[1500.0, 420.0, 0.16], [2700.0, 600.0, 0.10]]],
	"tile": [130.0, 320.0, 0.14, 150.0, 0.50, 1500.0, []],
	"cloth": [120.0, 135.0, 0.55, 95.0, 0.22, 700.0, []],
	"water": [60.0, 420.0, 0.16, 110.0, 0.30, 900.0, [[820.0, 260.0, 0.14]]],
	"hood": [70.0, 190.0, 0.42, 120.0, 0.40, 1100.0, []],
}
const DB := {"tin": -13.0, "tile": -15.0, "cloth": -12.0, "water": -14.0, "hood": -24.0}

static var _bank := {}                    ## kind → loop. Once for the whole app
static var _task := -1

var lane: KvLane
var sound: KvSound
var walker: KvWalker
var places := []                          ## [{kind, block}]
var _voices := []                         ## [{player, place, db}]
var _hood := AudioStreamPlayer.new()
var _in := 0.0


func _ready() -> void:
	for b in lane.plan.blocks:
		if MADE_OF.has(b.name):
			places.append({"kind": MADE_OF[b.name], "block": b})
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = KvSound.WORLD
		p.unit_size = 2.2
		p.max_distance = FAR + 4.0
		p.volume_db = -60.0
		add_child(p)
		_voices.append({"player": p, "place": {}, "db": -60.0})
	_hood.bus = KvSound.WORLD
	_hood.volume_db = -60.0
	add_child(_hood)
	if _task < 0 and _bank.is_empty():
		_task = WorkerThreadPool.add_task(func() -> void:
			var made := {}
			for kind: String in SOUND:
				made[kind] = loop(kind)
			_bank = made, true)


static func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _exit_tree() -> void:
	finish()


## The nearest place of that block's top where drops land.
static func nearest(b: KvLanePlan.Block, ear: Vector3) -> Vector3:
	var x := clampf(ear.x, b.lo.x, b.hi.x)
	var z := clampf(ear.z, b.lo.z, b.hi.z)
	return Vector3(x, b.top(x, z), z)


## What sounds at `ear`: the nearest places, no more than two of a kind, so one roof never drowns the rest.
func near(ear: Vector3) -> Array:
	var out := []
	for p: Dictionary in places:
		var at := nearest(p.block, ear)
		var far := at.distance_to(ear)
		if far < FAR:
			out.append({"place": p, "at": at, "far": far})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.far < b.far)
	var many := {}
	var kept := []
	for o: Dictionary in out:
		many[o.place.kind] = int(many.get(o.place.kind, 0)) + 1
		if many[o.place.kind] <= 2 and kept.size() < VOICES:
			kept.append(o)
	return kept


func _process(dt: float) -> void:
	if _bank.is_empty():
		return
	if _hood.stream == null:
		_hood.stream = _bank.hood
		_hood.play()
	_in -= dt
	if _in <= 0.0:
		_in = EVERY
		_look()
	var k := 1.0 - exp(-5.0 * dt)
	for v: Dictionary in _voices:
		var p: AudioStreamPlayer3D = v.player
		p.volume_db = lerpf(p.volume_db, v.db + linear_to_db(maxf(KvSound.loud(sound.rain), 0.001)), k)
	var open := 1.0 - sound.roof
	_hood.volume_db = lerpf(_hood.volume_db, DB.hood + linear_to_db(maxf(KvSound.loud(sound.rain) * open, 0.001)), k)


func _look() -> void:
	var ear := walker.eye.global_position
	var want := near(ear)
	var space := get_world_3d().direct_space_state
	for v: Dictionary in _voices:              # who sounds already goes on, without a jump
		var stays := want.filter(func(o: Dictionary) -> bool: return is_same(o.place, v.place))
		if stays.is_empty():
			v.db = -60.0
			if v.player.volume_db < -45.0:
				v.place = {}
				v.player.stop()
		else:
			want.erase(stays[0])
			_tune(v, stays[0], ear, space)
	for o: Dictionary in want:
		for v: Dictionary in _voices:
			if v.place.is_empty():
				v.place = o.place
				v.player.stream = _bank[o.place.kind]
				v.player.volume_db = -60.0
				_tune(v, o, ear, space)
				v.player.play(randf() * LONG)
				break


func _tune(v: Dictionary, o: Dictionary, ear: Vector3, space: PhysicsDirectSpaceState3D) -> void:
	v.player.global_position = o.at
	var gap: Vector3 = o.at - ear
	var q := PhysicsRayQueryParameters3D.create(ear, ear + gap * maxf(1.0 - 0.35 / maxf(gap.length(), 0.36), 0.0), 1, [walker.body.get_rid()])
	var wall := not space.intersect_ray(q).is_empty()
	v.db = DB[o.place.kind] - (9.0 if wall else 0.0)
	v.player.attenuation_filter_cutoff_hz = 1400.0 if wall else 9000.0


## Drops of many sizes at random moments. What rings over the end goes on at the beginning, so nobody hears a seam.
static func loop(kind: String) -> AudioStreamWAV:
	var s: Array = SOUND[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var n := int(RATE * LONG)
	var mix := PackedFloat32Array()
	mix.resize(n)
	for d in int(s[0] * LONG):
		var at := rng.randi() % n
		var big := pow(rng.randf(), 3.0) * 0.9 + 0.1        # many small, few big
		var pitch := pow(2.0, rng.randf_range(-0.75, 0.75))
		var slow: float = s[3]
		for r: Array in s[6]:
			slow = minf(slow, r[1])
		var last := 0.0
		for i in int(minf(4.5 / slow, 0.12) * RATE):
			var t := float(i) / RATE
			var hiss := rng.randf_range(-1.0, 1.0)
			var v: float = s[2] * sin(TAU * s[1] * pitch * t) * exp(-t * s[3]) + s[4] * (hiss - last * 0.5) * exp(-t * s[5])
			last = hiss
			for r: Array in s[6]:
				v += r[2] * sin(TAU * r[0] * pitch * t) * exp(-t * r[1])
			var j := (at + i) % n
			mix[j] += v * big
	var top := 0.001
	for v in mix:
		top = maxf(top, absf(v))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(tanh(mix[i] / top * 1.4) * 30000.0))      # the loudest drops bend, they don't tear
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w
