class_name KvStepSound
extends Node3D
## Steps you hear (piece 12, chapter 24): each touch of a real foot, on what it really lands on, wet under open sky,
## dull behind a wall, with the echo of the place you're in. Sounds are made here, on a second thread, once.

const BUS := "KvSteps"
const VOICES := 14
const OWN := 4                           ## of these only for you
const WALKS := 16.0                      ## m from which others who only walk aren't heard: fifty people at once were one long noise
const FAR := 30.0
const TAKES := 3
const PUDDLE := 0.006                    ## m of water that a foot splashes in
const RATE := 22050
## What the grey lane's blocks are made of. K-05 onward writes the surface on the block itself.
const MADE_OF := {"floor": "wood", "sill": "wood", "furniture": "wood", "wing floor": "wood", "gallery": "wood", "step": "wood", "landing": "wood", "wing step": "wood", "plank": "wood", "boat": "wood",
	"burnt step": "loose_board", "burnt landing": "loose_board", "side board": "loose_board", "iron step": "grating", "iron thing": "metal_sheet", "iron landing": "grating", "gangway": "grating",
	"tin cover": "metal_sheet", "awning": "metal_sheet", "roof": "tile", "wing roof": "tile", "mud": "mud", "yard": "mud", "water step": "wet_stone", "drain": "wet_stone", "slipway": "wet_stone"}
## [thud Hz, thud, its decay, sole, grit, splash, [[Hz, decay, loudness, how wide] …]]
## What answers under a foot is a short band of noise and never a clean tone: with clean ones boards and iron sounded like
## plucked strings under every running foot (owner, D-1869). tools/kv/listen.py measures it, and a test watches over it.
const SOUND := {
	"stone": [104.0, 0.36, 48.0, 0.62, 0.20, 0.0, []],
	"wet_stone": [98.0, 0.34, 48.0, 0.46, 0.10, 0.34, []],
	"water_ankle": [84.0, 0.34, 40.0, 0.22, 0.04, 0.70, []],
	"mud": [66.0, 0.50, 40.0, 0.16, 0.05, 0.20, [[150.0, 60.0, 0.10, 1.0]]],
	"tile": [128.0, 0.30, 60.0, 0.74, 0.12, 0.0, [[1500.0, 150.0, 0.10, 0.9]]],
	"wood": [92.0, 0.50, 52.0, 0.60, 0.08, 0.0, [[210.0, 62.0, 0.30, 0.9], [520.0, 95.0, 0.14, 0.9]]],
	"loose_board": [84.0, 0.50, 46.0, 0.58, 0.08, 0.0, [[180.0, 48.0, 0.32, 0.9], [610.0, 80.0, 0.16, 0.8]]],
	"metal_sheet": [110.0, 0.34, 48.0, 0.44, 0.12, 0.0, [[420.0, 55.0, 0.22, 0.8], [1300.0, 85.0, 0.15, 0.8]]],
	"grating": [120.0, 0.28, 52.0, 0.48, 0.08, 0.0, [[900.0, 70.0, 0.18, 0.8], [2300.0, 110.0, 0.12, 0.8]]],
}

## What hands and feet meet when they climb, and the body when it lands.
const TOUCH := {
	"pipe": [96.0, 0.18, 48.0, 0.30, 0.10, 0.0, [[560.0, 60.0, 0.20, 0.7], [1500.0, 95.0, 0.12, 0.7]]],
	"rung": [122.0, 0.22, 52.0, 0.36, 0.06, 0.0, [[760.0, 75.0, 0.17, 0.7], [1900.0, 110.0, 0.09, 0.7]]],
	"edge": [88.0, 0.30, 40.0, 0.30, 0.42, 0.0, []],
	"slide": [70.0, 0.50, 22.0, 0.30, 0.0, 0.0, []],
	"body": [58.0, 0.85, 24.0, 0.34, 0.30, 0.0, []],
}
const TOUCH_DB := {"pipe": 60.0, "rung": 58.0, "edge": 52.0, "slide": 63.0, "body": 66.0}

static var _bank := {}                    ## surface → [streams]. Made once for the whole app
static var _task := -1

var walker: KvWalker
var folk: KvFolk
var lane: KvLane
var sound: KvSound
var wet: KvWet                             ## the water on the ground, if there is any
var heard: KvHeard
var rooms: KvRoomSound                    ## if set, the echo follows the real size of the room (AD-3)
var last := {}                            ## the last step, for tests: {who, surface, db, dull}
var _voices: Array[AudioStreamPlayer3D] = []
var _turn := 0
var _boards: Array[Vector3] = []          ## loose boards over hiding places
var _room: AudioEffectReverb
var _db: Dictionary = KvContracts.file("surfaces").values
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var b := KvSound.bus(BUS)
	KvSound.bus(KvSound.WORLD)
	AudioServer.set_bus_send(b, KvSound.WORLD)
	if AudioServer.get_bus_effect_count(b) == 0:
		AudioServer.add_bus_effect(b, AudioEffectReverb.new())
	_room = AudioServer.get_bus_effect(b, 0)
	_room.dry = 1.0
	_room.wet = 0.0
	_room.hipass = 0.15
	for i in VOICES:
		var v := AudioStreamPlayer3D.new()
		v.bus = BUS
		v.unit_size = 3.0
		v.max_distance = FAR + 4.0
		add_child(v)
		_voices.append(v)
	for m in lane.marks.near(Vector3(60, 0, 0), 200.0, "spot"):
		if m.data.get("what", "") == "under_floor" and not (lane.room and lane.room.on_loose(m.at.origin)):
			_boards.append(m.at.origin)
	walker.look.steps.stepped.connect(func(_f: int, at: Vector3, weight: float) -> void:
		if not walker.limbs.aloft():
			_step("", at, weight * (1.0 - 0.65 * walker.look.crouch)))
	walker.limbs.touched.connect(_touch.bind(""))
	walker.look.slides.connect(func() -> void: _touch("slide", walker.look.global_position, 1.0, ""))
	folk.stepped.connect(_step)
	if _task < 0 and _bank.is_empty():
		_task = WorkerThreadPool.add_task(_make_all, true, "steps")


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func ready_now() -> bool:
	return _bank.size() == SOUND.size() + TOUCH.size()


func _process(dt: float) -> void:
	if rooms:
		return
	var p := walker.surroundings()
	var inside: float = p.roof * p.walls
	# an echo only in real rooms, dark and short of highs: in the open it was a thin wire that twanged after each step (D-1869)
	_room.wet = lerpf(_room.wet, 0.12 * smoothstep(0.35, 0.9, inside), 1.0 - exp(-3.0 * dt))
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(BUS), 0, _room.wet > 0.004)
	_room.room_size = lerpf(_room.room_size, 0.45 + 0.25 * inside, 1.0 - exp(-3.0 * dt))
	_room.damping = 0.95


## What is under a foot here, with rain on it when the sky is open.
func surface(at: Vector3) -> String:
	var space := get_world_3d().direct_space_state
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.25, at + Vector3.DOWN * 0.3, 1 << (KvWalker.FEET_LAYER - 1)))
	var kind := "stone"
	if not r.is_empty() and r.collider.has_meta("blocks"):
		kind = MADE_OF.get(r.collider.get_meta("blocks")[r.shape].name, "stone")
	elif not r.is_empty() and r.collider.has_meta("wide"):
		kind = KvGrounds.under(at, sound.rain)
	if lane.room and lane.room.on_loose(at):      # the third board in 3-A sounds alone
		return "loose_board"
	if kind == "wood" and _boards.any(func(b: Vector3) -> bool: return b.distance_to(at) < 0.40):
		return "loose_board"
	if wet and kind in ["stone", "wet_stone", "mud"] and wet.deep(at) > PUDDLE:
		return "water_ankle"
	if kind == "stone" and sound.rain > 0.15 and space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.UP * 14.0, 1)).is_empty():
		return "wet_stone"
	return kind


func _step(who: String, at: Vector3, weight: float) -> void:
	var ear := walker.eye.global_position
	var far := at.distance_to(ear)
	if far > FAR:
		return
	_play(who, surface(at), at, weight, far, ear)


func _play(who: String, kind: String, at: Vector3, weight: float, far: float, ear: Vector3) -> void:
	var loud := float(_db[kind].step_db) if _db.has(kind) else float(KvGrounds.DB.get(kind, TOUCH_DB.get(kind, 56.0)))
	var db := (loud - 56.0) * 0.6 + linear_to_db(clampf(weight, 0.05, 1.5)) - (1.5 if who == "" else 0.0)
	var dull := false
	if who != "" and far > 1.5:
		var q := PhysicsRayQueryParameters3D.create(ear, at + Vector3.UP * 0.35, 1, [walker.body.get_rid()])
		dull = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	last = {"who": who, "surface": kind, "db": db - (7.0 if dull else 0.0), "dull": dull}
	if who != "" and heard and last.db > -16.0:      # as far as an ear would hear them
		heard.hear("step", at, clampf((last.db + 16.0) / 20.0, 0.0, 1.0) * clampf(1.2 - far / 18.0, 0.0, 1.0), who)
	if not _bank.has(kind) and not KvGrounds.DB.has(kind):
		return
	if who != "" and far > WALKS and weight < 0.85:
		return
	var v := _voice(who)
	if v == null:
		return
	v.stream = _bank[kind][_rng.randi() % TAKES] if _bank.has(kind) else KvGrounds.take(kind)
	v.global_position = at + Vector3.UP * 0.05
	v.pitch_scale = _rng.randf_range(0.94, 1.07)
	v.volume_db = last.db
	v.attenuation_filter_cutoff_hz = 900.0 if dull else 7000.0
	v.play()


## A free one. Yours never wait; a step of others that finds none isn't heard, it doesn't cut another one off with a click.
func _voice(who: String) -> AudioStreamPlayer3D:
	if who == "":
		_turn = (_turn + 1) % OWN
		return _voices[_turn]
	for i in range(OWN, VOICES):
		if not _voices[i].playing:
			return _voices[i]
	return null


## Somebody who isn't in the timetable (a hunter): their feet and their holds.
func listen(who: String, look: KvBody, limbs: KvLimbs) -> void:
	look.steps.stepped.connect(func(_f: int, at: Vector3, weight: float) -> void:
		if not limbs.aloft():
			_step(who, at, weight))
	limbs.touched.connect(_touch.bind(who))
	look.slides.connect(func() -> void: _touch("slide", look.global_position, 1.0, who))


## Climbing, leaping, landing: the hold itself, or the ground with a body's weight on it.
func _touch(what: String, at: Vector3, weight: float, who: String) -> void:
	var ear := walker.eye.global_position
	var far := at.distance_to(ear)
	if far > FAR:
		return
	match what:
		"leap":
			_step(who, at, weight)
		"land":
			_step(who, at, weight)
			_play(who, "body", at, weight * 0.8, far, ear)
		_:
			_play(who, what, at, weight, far, ear)


# ---------------------------------------------------------------- making them

static func _make_all() -> void:
	var all := {}
	for kind: String in SOUND.keys() + TOUCH.keys():
		var takes := []
		for i in TAKES:
			takes.append(make(kind, i))
		all[kind] = takes
	(func() -> void: _bank = all).call_deferred()      # the main thread reads it


## A band of noise round `hz`: [how fast, how wide, × to come out as loud as a tone of 1].
static func band(hz: float, wide: float, rate: float) -> Array:
	return [2.0 * sin(PI * hz / rate), wide, 0.7 / sqrt(PI * hz / wide / rate / 3.0) if hz > 0.0 else 0.0]


## Heel, then the ball of the foot, then the sole's scrape. Wood answers, iron rings, water flies.
static func make(kind: String, take: int) -> AudioStreamWAV:
	var s: Array = SOUND[kind] if SOUND.has(kind) else TOUCH[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + take * 77
	var gap := rng.randf_range(0.060, 0.092)
	var ball := rng.randf_range(0.38, 0.58)
	var f0: float = s[0] * rng.randf_range(0.93, 1.07)
	var rings: Array = (s[6] as Array).map(func(m: Array) -> Array: return band(m[0] * rng.randf_range(0.92, 1.08), m[3], RATE) + [m[1], m[2], 0.0, 0.0])
	var long := 0.42 if kind in ["metal_sheet", "grating", "loose_board"] else 0.80 if kind == "slide" else 0.30
	var n := int(long * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var low := 0.0
	var was := 0.0
	var creak := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		low += (noise - low) * 0.42
		var v := 0.0
		for hit in 2:
			var d := t - gap * hit
			if d < 0.0:
				break
			var a := 1.0 if hit == 0 else ball
			v += sin(TAU * f0 * d) * exp(-d * s[2]) * s[1] * a
			v += low * exp(-d * 170.0) * s[3] * a
			if s[5] > 0.0:
				v += (noise - was) * minf(d * 90.0, 1.0) * exp(-d * 24.0) * s[5] * 0.5 * a
			for m: Array in rings:
				if hit == 0:                     # [how fast, how wide, evens it out, decay, loudness, its two memories]
					m[5] += m[0] * m[6]
					m[6] += m[0] * (noise - m[5] - m[1] * m[6])
				v += m[6] * m[2] * minf(d * 700.0, 1.0) * exp(-d * m[3]) * m[4] * a
		var g := t - gap
		if g > 0.0:
			v += low * minf(g * 60.0, 1.0) * exp(-g * 20.0) * s[4]
		if kind == "loose_board" and t > 0.06:                  # the nail gives: a dry creak that slides
			var c := t - 0.06
			creak = fposmod(creak + (118.0 + 190.0 * c + 9.0 * sin(c * 60.0)) / RATE, 1.0)
			v += low * exp(-creak * 7.0) * 0.55 * smoothstep(0.0, 0.03, c) * smoothstep(0.30, 0.12, c)
		if kind == "slide":                                     # cloth and leather over wet stone, joint after joint, slower and slower
			var joint := fposmod(t * (15.0 - 11.0 * t), 1.0)
			v += (low * 0.55 + (noise - was) * 0.13) * smoothstep(0.0, 0.05, t) * exp(-t * 3.4) * (0.75 + 0.55 * exp(-joint * 7.0))
		was = noise
		v *= smoothstep(long, long - 0.03, t)
		data.encode_s16(i * 2, int(clampf(v * 0.75, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
