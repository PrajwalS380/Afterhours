class_name KvEmbers
extends RefCounted
## Embers (D-1849, D-1850): what a night is worth, how many a level needs, and the season's clock. Only sums, no state.

const LASTED := 30.0                     ## for the whole night until the last shelter's doors close
const OUTLASTED := 20.0                  ## when everybody else went before you
const IN := 40.0                         ## the last shelter
const WON := 20.0                        ## the last one to come in
const BEATEN := 5.0                      ## for each one you put down for good, up to
const BEATEN_MOST := 25.0
const COSTS_FROM := 6                    ## level: from here on, going out among the first costs
const COSTS := 12.0
const EARLY := 0.3                       ## the first three of ten
const CARRY := 50.0                      ## at most this many go along to the next level

const TIDE_0 := 1797811200               ## the first tide began on 21 December 2026
const TIDE_S := 84 * 86400               ## twelve weeks
const HOUR := 120.0                      ## the first hour; each later one takes that much more than the one before
const TOP := 11500.0                     ## 3:17


## `n`: {level, people, before (how many were out before you), lasted 0…1, up, won, beaten, share (alone with a server: less, LB-3)}
## → {lasted, outlasted, shelter, won, beaten, cost, all}, whole numbers
static func night(n: Dictionary) -> Dictionary:
	var ahead := clampf(float(n.get("before", 0)) / maxf(float(n.get("people", 2)) - 1.0, 1.0), 0.0, 1.0)
	var up := bool(n.get("up", false))
	var share := clampf(float(n.get("share", 1.0)), 0.0, 1.0)
	var r := {
		"lasted": roundi(LASTED * clampf(float(n.get("lasted", 0.0)), 0.0, 1.0) * share),
		"outlasted": roundi(OUTLASTED * ahead * share),
		"shelter": roundi(IN * share) if up else 0,
		"won": roundi(WON * share) if up and bool(n.get("won", false)) else 0,
		"beaten": roundi(minf(BEATEN * maxi(int(n.get("beaten", 0)), 0), BEATEN_MOST) * share),
		"cost": 0,
	}
	if not up and int(n.get("level", 1)) >= COSTS_FROM and ahead < EARLY:
		r.cost = -roundi(COSTS * share)
	r.all = r.lasted + r.outlasted + r.shelter + r.won + r.beaten + r.cost
	return r


static func needs(level: int) -> int:
	if level <= 1:
		return 150
	if level <= 5:
		return 200
	return 400 if bool(KvSurvive.of_level(level).get("last", false)) else 300


## A night of a lower level than yours counts half: nobody climbs by going where it's easy.
static func counts(night_level: int, yours: int, much: int) -> int:
	return much / 2 if night_level < yours and much > 0 else much


## Embers of the season → {hour 0…12, next (share of the way 0…1), top}
static func clock(embers: float) -> Dictionary:
	if embers >= TOP:
		return {"hour": 12, "next": 1.0, "top": true}
	var h := 0
	while h < 12 and embers >= from_hour(h + 1):
		h += 1
	var a := from_hour(h)
	var b := TOP if h == 12 else from_hour(h + 1)
	return {"hour": h, "next": clampf((embers - a) / (b - a), 0.0, 1.0), "top": false}


static func from_hour(h: int) -> float:
	return HOUR * h * (h + 1) * 0.5


static func tide(unix: float) -> int:
	return maxi(int((unix - TIDE_0) / TIDE_S) + 1, 1)


static func tide_left_days(unix: float) -> int:
	return ceili((TIDE_S - fposmod(unix - TIDE_0, TIDE_S)) / 86400.0)
