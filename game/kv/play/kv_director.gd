class_name KvDirector
extends RefCounted
## The hidden director (piece 23, chapters 16 and 29.9). It keeps the rhythm of one night: it offers, never forces, and
## has 12 points to spend. Only rules here: the server runs the same ones. KvOffers carries them out.

const DULL_S := 90.0                      ## s without a decision
const BUDGET := 12
const DANGER := 0.8
const DANGER_S := 180.0
const MERCY_FALLS := 2
const GAP_S := 40.0                       ## s between two offers, at least
const OFFSET_MAX := 0.15
const FOLLOW_S := 40.0                    ## a decision this soon after an offer: it was welcome
const CURVE := [[0.0, 0.15], [5.0, 0.35], [10.0, 0.60], [13.0, 0.40], [18.0, 0.35], [23.0, 0.65], [27.0, 0.90], [30.0, 0.20]]
## what → cost, the pause before the same comes again (s), the feeling, how many signs come before it
const OFFERS := {
	"knock": {"cost": 1, "pause": 400.0, "feeling": "fear"}, "telephone": {"cost": 1, "pause": 500.0, "feeling": "wonder"},
	"whistle": {"cost": 1, "pause": 420.0, "feeling": "longing"}, "clocks": {"cost": 1, "pause": 480.0, "feeling": "wonder"},
	"clatter": {"cost": 1, "pause": 240.0, "feeling": "fear"}, "lamp": {"cost": 1, "pause": 200.0, "feeling": "wonder"},
	"visitor": {"cost": 2, "pause": 360.0, "feeling": "warmth"}, "power_cut": {"cost": 3, "pause": 700.0, "feeling": "fear"},
}

var budget := BUDGET
var offset := 0.0                         ## this player's own taste, learned slowly, kept from night to night
var falls := 0
var log_ := []                            ## [{s, what, why, t, target}], for tuning
var _s := 0.0
var _dull := 0.0
var _low := 0.0
var _high := 0.0
var _last_at := -INF
var _waiting := false                     ## an offer was made and nobody has reacted yet
var _used := {}
var _relieved := -INF
var _rng := RandomNumberGenerator.new()


func start_night(seed_: int) -> void:
	budget = BUDGET
	falls = 0
	log_ = []
	_s = 0.0
	_dull = 0.0
	_low = 0.0
	_high = 0.0
	_last_at = -INF
	_waiting = false
	_used = {}
	_relieved = -INF
	_rng.seed = seed_


## The player decided something: found, asked, chose, held up, pinned.
func decided() -> void:
	_dull = 0.0
	_low = 0.0
	if _waiting:
		_waiting = false
		if _s - _last_at <= FOLLOW_S:
			offset = minf(offset + 0.01, OFFSET_MAX)


## All 0…1.
static func tension(threat: float, noise: float, low_body: float, rich_bag: float, unknown: float) -> float:
	return clampf(0.35 * threat + 0.20 * noise + 0.15 * low_body + 0.20 * rich_bag + 0.10 * unknown, 0.0, 1.0)


func target(minute: float) -> float:
	return clampf(KvSteps.along(CURVE, minute) + offset, 0.0, 1.0)


## Once a second. `can`: the offers that are possible at this moment (out of sight, reachable, far enough).
## Gives the name of an offer, "relief", or "".
func second(minute: float, t: float, danger: float, can: Array) -> String:
	_s += 1.0
	_dull += 1.0
	_low = _low + 1.0 if t < target(minute) - 0.2 else 0.0
	_high = _high + 1.0 if danger > DANGER else 0.0
	if _waiting and _s - _last_at > FOLLOW_S:
		_waiting = false
		offset = maxf(offset - 0.01, -OFFSET_MAX)      # left alone: this player likes it calmer
	if (_high >= DANGER_S or falls >= MERCY_FALLS) and _s - _relieved > 300.0:
		_relieved = _s
		falls = 0
		_high = 0.0
		return _note("relief", "danger", minute, t)
	if danger > 0.5 or _s - _last_at < GAP_S:             # never into something that has begun
		return ""
	var why := "dull" if _dull >= DULL_S else "low" if _low >= DULL_S else ""
	if why == "" or budget <= 0:
		return ""
	var pick := _choose(can)
	if pick == "":
		return ""
	budget -= int(OFFERS[pick].cost)
	_used[pick] = _s
	_last_at = _s
	_waiting = true
	_dull = 0.0
	_low = 0.0
	return _note(pick, why, minute, t)


## The last offer couldn't be carried out: it costs nothing, and the next try comes after the usual gap.
func missed() -> void:
	if log_.is_empty() or not OFFERS.has(log_.back().what):
		return
	var what: String = log_.pop_back().what
	budget += int(OFFERS[what].cost)
	_used.erase(what)
	_waiting = false
	_dull = DULL_S - GAP_S


func _choose(can: Array) -> String:
	var last_feeling: String = OFFERS[log_.back().what].feeling if not log_.is_empty() and OFFERS.has(log_.back().what) else ""
	var best := ""
	var best_v := -INF
	for what: String in can:
		var o: Dictionary = OFFERS[what]
		if o.cost > budget or _s - float(_used.get(what, -INF)) < o.pause:
			continue
		var v: float = _rng.randf() + (0.6 if o.feeling != last_feeling else 0.0) - (0.5 if _used.has(what) else 0.0) - 0.08 * o.cost
		if v > best_v:
			best_v = v
			best = what
	return best


func _note(what: String, why: String, minute: float, t: float) -> String:
	log_.append({"s": _s, "what": what, "why": why, "t": snappedf(t, 0.01), "target": snappedf(target(minute), 0.01)})
	return what
