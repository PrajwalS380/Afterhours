class_name WeatherRules
extends RefCounted
## SYS-C4 part 2 (D-1168): the weather's gameplay effects in a match. The same table as WEATHER_EFFECTS in
## server/src/world/weather.ts (a test checks they match). Match servers set the match's weather once at the start
## (from the allocator, or --weather in tests) and send it to every phone in the join message, so predictions and
## the look agree. Effects never depend on graphics: fog drawing and quality tiers don't change them (AC2).
##   grip: road grip for vehicles (scaled so heavy rain keeps the tuned wet grip, Vehicle.WET)
##   visibility_m: bots notice people no further than half of it (their normal range when it is longer)

const DEFAULT := "heavy_rain"          ## Kalapur's nights before any weather is known: the look every scene was built for
const EFFECTS := {
	"clear": {"visibility_m": 400, "grip": 1, "wind_ms": 2, "cold_per_min": 0, "rope_sway": 0},
	"rain": {"visibility_m": 250, "grip": 0.85, "wind_ms": 4, "cold_per_min": 0.5, "rope_sway": 0.1},
	"heavy_rain": {"visibility_m": 150, "grip": 0.7, "wind_ms": 7, "cold_per_min": 1, "rope_sway": 0.2},
	"fog": {"visibility_m": 80, "grip": 0.95, "wind_ms": 1, "cold_per_min": 0.3, "rope_sway": 0},
	"wind": {"visibility_m": 300, "grip": 0.95, "wind_ms": 14, "cold_per_min": 1, "rope_sway": 0.6},
	"snow": {"visibility_m": 120, "grip": 0.6, "wind_ms": 6, "cold_per_min": 2, "rope_sway": 0.3},
	"whiteout": {"visibility_m": 15, "grip": 0.5, "wind_ms": 18, "cold_per_min": 4, "rope_sway": 0.8},
	"sandstorm": {"visibility_m": 25, "grip": 0.8, "wind_ms": 16, "cold_per_min": 0, "rope_sway": 0.7},
}

static var current := DEFAULT


static func valid(type: String) -> bool:
	return EFFECTS.has(type)


## Sets the match's weather (unknown types fall back to the default) and its rules.
static func apply(type: String) -> void:
	current = type if valid(type) else DEFAULT
	Vehicle.road_grip = road_grip(current)


static func reset() -> void:
	apply(DEFAULT)


## Vehicle tyre grip on this weather's roads (0…1 of dry grip).
static func road_grip(type: String) -> float:
	var g := float(EFFECTS.get(type, EFFECTS[DEFAULT]).grip)
	return minf(1.0, Vehicle.WET * g / float(EFFECTS[DEFAULT].grip))


## How far bots can notice someone in this weather, capped at their normal range.
static func bot_sight(normal: float, type: String = current) -> float:
	return minf(normal, float(EFFECTS.get(type, EFFECTS[DEFAULT]).visibility_m) * 0.5)
