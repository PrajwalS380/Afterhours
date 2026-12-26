class_name KvNightKind
extends RefCounted
## Every level has a night of its own (D-1838). Kalapur knows six kinds; from level 7 on two come together. Worked out from
## the number of the level alone, so phone and server never disagree and nothing is sent.
##   rain   the night everybody learns first
##   fog    you see 15 to 30 m, and so do the others. It hides you, and you hear before you see
##   dark   the power goes with the first wave: only fire and lightning are left, and no lamp holds the Stopped back
##   gale   less rain, far more wind: more houses break early
##   flood  the low end of the lane is under water from the beginning: everybody is up here
##   frost  hardly any rain, eight degrees less: wool is worth more than oilskin

const OF := [["rain"], ["fog"], ["dark"], ["gale"], ["flood"], ["frost"],
	["fog", "dark"], ["gale", "flood"], ["frost", "fog"], ["dark", "gale"], ["flood", "fog"], ["frost", "dark"], ["gale", "frost"], ["flood", "dark"], ["fog"],
	["gale", "dark"], ["frost", "flood"], ["dark"], ["fog", "flood"], ["frost", "gale"], ["dark", "fog"], ["gale", "flood"], ["frost", "dark"], ["flood", "gale"], ["dark", "gale", "frost"]]
const COMFORT := 20.0
## How hard the cold bites against the rain night: never so much that the right coat isn't enough.
const BITES := {"rain": 1.0, "fog": 0.85, "dark": 1.0, "gale": 1.08, "flood": 1.0, "frost": 1.12, "clear": 0.6}


static var tonight: Array = []           ## a room chose its own weather (KvMatch.WEATHER); [] = as the level says


static func of(level: int) -> Array:
	if not tonight.is_empty():
		return tonight
	return OF[(maxi(level, 1) - 1) % OF.size()]


static func has(level: int, what: String) -> bool:
	return what in of(level)


## phase → rain 0…1, wind m/s, °C, sight m, how harsh, flood m (as KvSurviveNight.SKY)
static func sky(level: int, phase: String, plain: Dictionary) -> Array:
	var s: Array = plain[phase].duplicate()
	var was := _gap(s)
	var bites := 1.0
	for k: String in of(level):
		bites *= BITES[k]
		match k:
			"clear":
				s[0] = 0.0 if phase != "storm" else 0.4
				s[1] *= 0.5
				s[3] = maxf(s[3], 110.0)
			"fog":
				s[0] *= 0.35 if phase != "storm" else 0.7
				s[1] *= 0.4
				s[3] = minf(s[3], {"search": 30.0, "first": 24.0, "second": 18.0}.get(phase, 15.0))
			"gale":
				s[0] *= 0.6
				s[1] = minf(s[1] * 1.7 + (3.0 if phase != "still" else 0.0), 23.0)
			"flood":
				s[5] = maxf(s[5], 2.85 if phase == "search" else 3.2)
			"frost":
				s[0] *= 0.25
				s[2] -= 8.0
	if phase == "still":
		s[1] = 0.0
	s[4] *= minf(was / maxf(_gap(s), 0.1), 1.6) * bites      # another weather, not a harder level
	return s


static func _gap(s: Array) -> float:
	return COMFORT - (s[2] - 0.7 * s[1] - 2.0 * s[0])


## m: farther than this nobody makes out anybody.
static func sight(level: int, phase: String, plain: Dictionary) -> float:
	var m: float = sky(level, phase, plain)[3] * 1.2
	return minf(m, 17.0) if dark(level, phase) else m


static func dark(level: int, phase: String) -> bool:
	return has(level, "dark") and phase != "search"


## Share of the houses that are left which the second wave takes.
static func breaks(level: int) -> float:
	return 0.5 if has(level, "gale") else 1.0 / 3.0


## × how often it flashes.
static func flashes(level: int) -> float:
	return 2.2 if has(level, "dark") else 0.4 if has(level, "frost") else 1.0
