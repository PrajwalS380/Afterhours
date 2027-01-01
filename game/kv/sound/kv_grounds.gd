class_name KvGrounds
extends RefCounted
## Feet on the eight grounds of the big island (AD-3). KvStepSound asks what lies there and for the next sound of it.
## Made by tools/kv/island_sounds.py.

const DIR := "res://game/kv/sound/island/"
const TAKES := 5
## As KvGroundPlan counts them: GRASS, STRAW, RED, SAND, PEBBLES, ROCK, PANS, MUD
const OF := ["grass", "straw", "red", "sand", "pebbles", "rock", "pans", "marsh"]
## What a long rain makes of it: dry stalks lie down and a salt crust turns soft.
const WET := {"straw": "grass", "pans": "marsh"}
const SOAKED := 0.35                     ## this much rain
const WADES := 0.3                       ## m out from the edge of the water
## How loud one is, in the dB of the contract "surfaces" (stone 56): soft ground hides you, pebbles give you away.
const DB := {"grass": 52.0, "straw": 54.0, "red": 54.0, "sand": 51.0, "pebbles": 62.0, "rock": 55.0, "pans": 58.0, "marsh": 57.0}

static var _bank := {}
static var _last := {}                   ## kind → the take before this one


## What a foot meets here, outside of streets and houses.
static func under(at: Vector3, rain: float) -> String:
	var g := KvGroundPlan.the()
	if g.off_shore(at.x, at.z) > WADES and at.y < g.level(at.x, at.z) + 0.3:
		return "water_ankle"
	var kind: String = OF[g.kind(at.x, at.z)]
	return WET.get(kind, kind) if rain > SOAKED else kind


## Never the same one twice in a row.
static func take(kind: String) -> AudioStream:
	var n := randi() % (TAKES - 1)
	if n >= int(_last.get(kind, TAKES)):
		n += 1
	_last[kind] = n
	return sound("%s_%d" % [kind, n])


static func sound(name_: String) -> AudioStreamWAV:
	if not _bank.has(name_):
		_bank[name_] = load(DIR + name_ + ".wav")
	return _bank[name_]


## The same, and its end runs into its beginning.
static func loop(name_: String) -> AudioStreamWAV:
	var s := sound(name_)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD      # how sounds are imported isn't in the repo
	s.loop_end = roundi(s.get_length() * s.mix_rate)
	return s


## All of them before the night begins: no hitch at the first step.
static func warm() -> void:
	for kind: String in OF:
		for i in TAKES:
			sound("%s_%d" % [kind, i])
