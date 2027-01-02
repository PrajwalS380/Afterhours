class_name KvLamps
extends Node3D
## Every lamp of the lane, its wire and its reason (K-16, chapters 47 and 49, contract 4).
##   lane.lights.dim("house/N4", 0.0)                 # her meter is cut: exactly her lamps go out, in 80 ms
##   lane.lights.dim("line/tram", 1.0)                # also "line/city", "line/harbour", "house", "street", or one lamp: "lane/lamp/10"
##   lane.lights.flicker("lane/lamp/7", "restless", 6.0)      # or "dark"
##   lane.lights.colour("lane/lamp/10", 2000)
##   lane.lights.all_off()
##   lane.lights.shot(from, to)                       # a bullet's way: lamps it meets burst and stay dark all night (K-36)
##   lane.lights.put_out("lane/lamp/10")              # the same without a shot, when a server says so
## The lamps nearest to you are real lights, 4, 8 or 12 of them. What the others throw on walls and ground is painted there.

signal shot_out(id: String, at: Vector3)          ## a lamp has just burst

const SHARES := {"weak": 4, "middle": 8, "strong": 12}
const OFF_S := 0.08
const BOUNCE := 0.15
const BOUNCE_IN := 0.34                  ## the same in the houses of the island's streets
const CHANGE_S := 0.5                    ## a lamp turns from painted to real in this time
const DARK := Vector2(78.0, 86.0)        ## dark on purpose
const LOSS := 1.0                        ## how a light gets weaker with distance, as everywhere in the lane
## what: kelvin, lumen (chapter 49), real shadow
const KINDS := {
	"bulb": [2700, 450, true], "old bulb": [2300, 200, true], "tube": [5500, 1900, false], "oil": [1900, 12, true], "candle": [1850, 12, true],
	"sodium": [2000, 6000, true], "tram": [4000, 4000, true], "fire": [1900, 900, true], "sign": [5200, 300, false], "harbour": [5200, 900, false], "blue tube": [9000, 900, false], "weld": [9000, 5000, true],
	"headlight": [3200, 900, true], "glow": [2700, 1, false]}
## Colours that no heated wire has.
const TINT := {"sign": Color(0.35, 1.0, 0.62), "harbour": Color(0.42, 1.0, 0.66), "blue tube": Color(0.45, 0.62, 1.0), "weld": Color(0.75, 0.86, 1.0)}
## Line of the table → kind, x, m above the street, m from the middle of the lane. They hang where the thing stands that they belong to.
const PLACE := {
	1: ["bulb", 3.0, 2.72, 1.05], 2: ["weld", 4.2, 0.62, 7.35], 3: ["harbour", 11.9, 4.55, 1.12], 4: ["oil", 19.0, 2.28, 1.72], 5: ["tube", 0.0, 0.0, 0.0], 6: ["bulb", 23.6, 2.36, 1.12], 7: ["tube", 0.0, 0.0, 0.0],
	8: ["glow", 34.9, 1.9, 1.9], 9: ["sign", 35.1, 3.0, 1.42], 10: ["sodium", 46.0, 5.0, 2.45], 11: ["glow", 53.2, 2.0, 1.95], 12: ["old bulb", 55.1, 2.02, 2.0], 13: ["blue tube", 55.9, 5.22, 1.95],
	14: ["fire", 62.9, 0.62, 4.55], 15: ["candle", 71.6, 0.93, 1.83], 16: ["glow", 82.0, 0.0, 0.0], 17: ["bulb", 94.9, 3.72, 1.32], 18: ["tram", 104.0, 3.05, 1.2], 19: ["headlight", 120.5, 1.4, 0.0], 20: ["bulb", 119.0, 2.62, 1.35]}
const TWINS := {5: "house/N3/lamp/1", 7: "house/N4/lamp/1"}      ## the plan and the house maker mean the same lamp
## Lights that are in no table of chapter 47: number, what, place, reach, strength, why.
const MORE := [{"n": 21, "kind": "fire", "what": "open fire", "at": Vector3(23.9, 3.46, -13.05), "reach": 8.0, "strength": 3.0, "why": "Farid's tea, and whoever is wet"}]      # K-20
const OUTSIDE := [1, 3, 6, 9, 10, 17, 18, 19, 20]                 ## rain and fog are lit below these
const REACH := {4: 6.5, 12: 5.0, 14: 10.0, 15: 8.0, 17: 10.0, 18: 11.0, 20: 9.0}      ## farther than in the table, so that only 78 to 86 m is dark
const FLAMES := {2: 9.0, 4: 1.6, 14: 3.6, 15: 1.8}                        ## an eye in the dark sees by one candle, a picture doesn't. And a spark is short
const WELDS := Vector2(1.67, 2.05)       ## 1:40 on the night's clock, 23 seconds long
const SEWS_TILL := 26.0

var lamps: Array[Dictionary] = []        ## {id, line, meter, group, kind, at, reach, light, level, …}. Rain, wet ground and fog read `light`
var towns: Array[Dictionary] = []        ## those of the big island's streets: KvStreet draws them, here they can only be shot
var minute := 0.0
var clock := 0.0
var still := false                       ## 3:17: flames stand
var wind := 1.0                          ## m/s
var look: KvLampLook
var quarter: KvQuarterLamps
var glass: KvLampGlass                   ## what bursts, once something did
var decides := true                      ## false: shots break nothing here, only put_out() does (a phone that follows a server)
var lane: KvLane
var _by := {}                            ## id → lamp
var _house: Array[Dictionary] = []       ## of the house you're in or stand before
var _power := {}                         ## meter → 0…1
var _choose_in := 0.0
var _eye := Vector3.ZERO
var _air := {}                           ## the ambient light: as it was, and as we last wrote it


## `at` and `light` of every lamp, also without the lane: for rain, fog and tests. One list for each plan, so all see the same light.
static func table(plan: KvLanePlan) -> Array[Dictionary]:
	if plan.has_meta("lamps"):
		return plan.get_meta("lamps")
	var out: Array[Dictionary] = []
	for i in plan.data.lamps.size():
		var l: Dictionary = plan.data.lamps[i]
		var n: int = i + 1
		var p: Array = PLACE[n]
		var k: Array = KINDS[p[0]]
		var side := -1.0 if l.side == "N" else 1.0
		var at := Vector3(p[1], plan.street(p[1]) + p[2], side * p[3])
		if TWINS.has(n):
			var id: String = TWINS[n].get_slice("/", 1)
			for q: Dictionary in plan.told[id].lamps:
				if q.id == TWINS[n]:
					at = KvLanePlan.in_lane(plan.plot(id), q.glow[0], q.glow[1], q.glow[2])
		var wire: String = l.wire
		var c: Color = TINT.get(p[0], KvStoredLight.colour_of(k[0]))
		var top := maxf(c.r, maxf(c.g, c.b))
		c = Color(c.r / top, c.g / top, c.b / top)
		out.append({"id": "lane/lamp/%d" % n, "line": n, "kind": p[0], "what": l.what, "reason": l.why, "kelvin": k[0], "lumen": k[1], "shadow": k[2],
			"group": "tram" if wire.begins_with("tram") else "street" if wire.ends_with("line") else "house" if plan.data.plots.any(func(h: Dictionary) -> bool: return h.id == wire) else "story",
			"meter": "house/" + wire if plan.data.plots.any(func(h: Dictionary) -> bool: return h.id == wire) else "line/" + wire.trim_suffix(" line") if wire not in ["none", "–"] else "",
			"at": at, "reach": float(REACH.get(n, l.reach)), "colour": c, "strength": FLAMES.get(n, strength(k[1])), "real_one": k[1] > 1, "cone": n in OUTSIDE, "n": n,
			"light": Color.BLACK})
		if out[-1].real_one and out[-1].kind not in ["weld", "headlight"]:
			out[-1].light = _shown(out[-1], 1.0)
	for m: Dictionary in MORE:
		var k: Array = KINDS[m.kind]
		var c := KvStoredLight.colour_of(k[0])
		out.append({"id": "lane/lamp/%d" % m.n, "line": m.n, "kind": m.kind, "what": m.what, "reason": m.why, "kelvin": k[0], "lumen": k[1], "shadow": k[2], "group": "story", "meter": "",
			"at": m.at, "reach": m.reach, "colour": Color(c.r, c.g, c.b) / maxf(c.r, maxf(c.g, c.b)), "strength": m.strength, "real_one": true, "cone": false, "n": m.n, "light": Color.BLACK})
		out[-1].light = _shown(out[-1], 1.0)
	if plan.quarter:
		out.append_array(KvQuarterLamps.table(plan))
	if plan.wide:
		out.append_array(KvTownLamps.table())
	plan.set_meta("lamps", out)
	return out


const GOOD_BULB := 700.0                  ## lumen

## A picture can't show 12 and 6,000 lumen beside each other. An eye gets used to each, so strong lamps are only somewhat stronger here.
static func strength(lumen: float) -> float:
	return 2.6 * pow(lumen / GOOD_BULB, 0.32)


static func _shown(l: Dictionary, much: float) -> Color:
	var k: float = l.strength / 2.6 * much
	return Color(l.colour.r * k, l.colour.g * k, l.colour.b * k).linear_to_srgb() if l.real_one else Color.BLACK


func setup(lane_: KvLane) -> void:
	lane = lane_
	name = "Lamps"
	for l in table(lane.plan):
		if l.n >= KvTownLamps.FROM:
			l.out = false
			towns.append(l)
			_by[l.id] = l
			_by["lane/lamp/%d" % l.n] = l
			continue
		l.merge({"level": 1.0, "goal": 1.0, "pace": 1.0 / OFF_S, "since": 999.0, "real": 0.0, "wanted": false, "acts": [], "phase": l.n * 1.7, "of_house": false})
		l.out = false                                          # the table is one for all who share a plan: a new night is whole
		l.level = 0.0 if l.kind == "headlight" else 1.0
		lamps.append(l)
		_by[l.id] = l
		_by["lane/lamp/%d" % l.n] = l                         # a server that knows only numbers means the same lamp
		if l.real_one and l.kind != "headlight":              # the tram brings its own (K-23)
			l.node = _node(l)
			lane.lamp_nodes.append(l.node)
	for id: String in lane.houses:
		_power["house/" + id] = 1.0
	if lane.line:
		lane.line.power.connect(func(share: float) -> void: _by["lane/lamp/18"].dips = share)
	look = KvLampLook.new()
	look.setup(self)
	add_child(look)
	if lane.plan.quarter:
		quarter = KvQuarterLamps.new()
		quarter.setup(self)
		add_child(quarter)


func _node(l: Dictionary) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = l.at
	o.omni_range = 0.01
	o.omni_attenuation = LOSS
	o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	o.shadow_blur = 0.6
	o.light_energy = l.strength
	o.visible = false
	add_child(o)
	return o


# ---------------------------------------------------------------- what others may ask for (contract 4)

## A lamp, a meter, a line or a group: 0 is off, 1 as strong as it can.
func dim(who: String, share: float, seconds := OFF_S) -> void:
	for l in lamps + _house:
		if l.id == who or l.meter == who or l.group == who:
			_to(l, share, seconds)
	if who.begins_with("line/"):
		_power[who] = share
	if who == "house":
		_power.house = share
		for m: String in _power:
			_power[m] = share
	elif who.begins_with("house/") and who.count("/") == 1:
		_power[who] = share
	_show_houses()


func _to(l: Dictionary, share: float, seconds: float) -> void:
	if l.get("out", false):
		return
	if share > 0.0 and l.goal == 0.0:
		l.since = 0.0                                         # tubes flash, the street lamp needs four minutes
	l.goal = share
	l.pace = 1.0 / maxf(seconds, 0.001)


func power(meter: String) -> float:
	return _power.get(meter, 1.0)


func level(who: String) -> float:
	return _by[who].level if _by.has(who) else 0.0


## "restless" or "dark" (it warns, is gone, comes back unwillingly).
func flicker(who: String, pattern: String, seconds: float) -> void:
	for l in lamps + _house:
		if l.id == who or l.meter == who or l.group == who:
			l.acts.append({"what": pattern, "left": seconds, "long": seconds})


func colour(who: String, kelvin: int) -> void:
	for l in lamps:
		if l.id == who:
			var c := KvStoredLight.colour_of(kelvin)
			var top := maxf(c.r, maxf(c.g, c.b))
			l.colour = Color(c.r / top, c.g / top, c.b / top)
			l.kelvin = kelvin


func all_off(_district := "") -> void:
	for l in lamps + _house:
		if l.meter != "":
			_to(l, 0.0, OFF_S)
	_power["line/city"] = 0.0
	for m: String in _power:
		_power[m] = 0.0
	_show_houses()


# ---------------------------------------------------------------- lamps that are shot out (K-36)

## A bullet flew from here to there. → ids of the lamps it burst.
func shot(from: Vector3, to: Vector3) -> PackedStringArray:
	var out := PackedStringArray()
	if not decides:
		return out
	for n in KvLampGlass.hit(lane.plan, from, to, look.moved()):
		var id: String = _by["lane/lamp/%d" % n].id
		if put_out(id, from.direction_to(to)):
			out.append(id)
	return out


## Its glass is gone and it stays dark, whatever dim() says. `quiet`: it was long ago (somebody joins late). True if it was whole.
func put_out(id: String, way := Vector3.ZERO, quiet := false) -> bool:
	var l: Dictionary = _by.get(id, {})
	if l.is_empty() or l.out or KvLampGlass.target(l).is_empty():
		return false
	id = l.id
	l.out = true
	l.out_s = 60.0 if quiet else 0.0
	l.was = l.level * float(l.get("dips", 1.0)) if l.n < KvTownLamps.FROM else power("line/city")
	l.goal = 0.0
	l.acts.clear()
	if glass == null:
		glass = KvLampGlass.new()
		glass.room_for(KvLampGlass.all(lane.plan).size())
		add_child(glass)
	var at := KvLampGlass.middle(lane.plan, l.n) + (look.moved().get(int(l.n), Vector3.ZERO) as Vector3)
	glass.burst(l.n, at, way, lane.plan, l.was > 0.05 and l.meter != "", quiet)
	if not quiet:
		shot_out.emit(id, at)
	return true


## Which are out: for whoever joins later.
func gone() -> PackedStringArray:
	return PackedStringArray((lamps + towns).filter(func(l: Dictionary) -> bool: return l.out).map(func(l: Dictionary) -> String: return l.id))


## All whole again, each as its meter says.
func mend() -> void:
	for l in towns:
		l.out = false
	for l in lamps:
		if l.out:
			l.out = false
			l.goal = power(l.meter) if l.meter != "" else 1.0
			l.level = l.goal
	if glass:
		glass.sweep()


## An arc for a blink, then nothing. A flame has none.
static func last_light(l: Dictionary) -> float:
	var s: float = l.out_s
	if KvLampGlass.target(l)[2] == "flame":
		return maxf(1.0 - s / 0.08, 0.0)
	return 1.9 if s < 0.05 else 0.15 if s < 0.10 else 0.9 if s < 0.14 else 0.0


# ---------------------------------------------------------------- the house you're in or stand before

## Its lamps join the others. `list`: engine lamps of KvHouse.lights(), each with its "lamp" of the house maker.
func enter(list: Array[OmniLight3D]) -> void:
	_house.clear()
	for o in list:
		var m: Dictionary = o.get_meta("lamp")
		if m.id in TWINS.values():
			o.visible = false
			o.omni_range = 0.01
			continue
		o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		var on := power(m.meter)
		_house.append({"id": m.id, "kind": "tube" if m.what == "tube" else "bulb", "meter": m.meter, "group": "house", "at": o.position, "reach": o.omni_range, "strength": o.light_energy, "colour": o.light_color.srgb_to_linear(), "shadow": m.shadow, "node": o,
			"level": on, "goal": on, "pace": 1.0 / OFF_S, "since": 999.0, "real": 0.0, "wanted": false, "acts": [], "phase": _house.size() * 2.3, "of_house": true, "real_one": true})
	_choose_in = 0.0


func _show_houses() -> void:
	for id: String in lane.houses:
		var p := power("house/" + id)
		(lane.houses[id] as KvHouse).shine(p, 0.5 * p)
	if lane.quarter_look:
		lane.quarter_look.shine(power("line/city") * power("house"))
		if lane.port_far:
			lane.port_far.shine(power("line/city") * power("house"))
			lane.back_rows.shine(power("line/city") * power("house"))


# ---------------------------------------------------------------- each picture

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		step(dt, cam.global_position)


func step(dt: float, eye: Vector3) -> void:
	_eye = eye
	if lane.line:
		minute = lane.line.minute
		still = lane.line.still
		_tram()
	if not still:
		clock += dt
	_choose_in -= dt
	if _choose_in <= 0.0:
		_choose_in = 0.15
		_choose(eye)
	var burning := 0
	for l in lamps + _house:
		burning += 1 if l.real > 0.0 else 0
	var most := _places()
	for l in lamps + _house:
		_live(l, dt)
		if not l.has("node"):
			l.shown = l.level * _acts(l)
			l.light = _shown(l, l.shown)
			continue
		if l.wanted and l.real == 0.0:
			if burning >= most:                               # first another one has to go
				_write(l)
				continue
			burning += 1
		l.real = move_toward(l.real, 1.0 if l.wanted else 0.0, dt / CHANGE_S)
		_write(l)
	look.follow()
	_bounce(dt, eye)


const BRIGHT := 0.22                     ## so much of `lit()` and the eyes need no help; a street with one weak lamp has 0.15 (D-2024)
const SKY_GLOW := Vector3(0.20, 0.22, 0.25)
var _lit := -1.0                         ## -1: nobody has looked yet

## How much lamps give where you are: about 0 on the open land, more than 0.2 in a street. Soft (_bounce).
func lit() -> float:
	return _lit


## What wet walls and wet stone give back of the lamps around you: without it a face with the lamp behind it is a black hole.
## Where no lamp burns there is nothing to give back. KvPast lends the same air for old nights: then we keep our hands off it.
func _bounce(dt: float, eye: Vector3) -> void:
	var air := get_world_3d().environment if is_inside_tree() else null
	if air == null:
		return
	if _air.is_empty():
		_air = {"base": air.ambient_light_color * air.ambient_light_energy, "e": air.ambient_light_energy, "c": air.ambient_light_color, "now": Vector3.ZERO}
	if not (is_equal_approx(air.ambient_light_energy, _air.e) and air.ambient_light_color.is_equal_approx(_air.c)):
		return
	var sum := Vector3.ZERO
	for l in lamps + _house:
		var k: float = l.get("shown", 0.0)
		if k > 0.0 and l.real_one and l.kind not in ["weld", "headlight"] and not (l.of_house and l.real == 0.0):
			var c: Color = l.colour.linear_to_srgb()
			sum += Vector3(c.r, c.g, c.b).lerp(Vector3.ONE, 0.4) * k * _falls(l, eye, l.at_world if l.get("at_world") else l.at)
	sum *= BOUNCE / (sum.length() / sqrt(3.0) + 0.4)
	sum += in_houses(towns, eye) * power("line/city")
	_lit = lerpf(sum.dot(Vector3(0.30, 0.59, 0.11)), _lit, exp(-dt * 6.0) if _lit >= 0.0 else 0.0)
	sum += SKY_GLOW * (1.0 - smoothstep(0.01, BRIGHT, _lit))      # far from every lamp the city's glow on the clouds is what one sees by (D-2019)
	_air.now = sum.lerp(_air.now, exp(-dt * 6.0))
	var all: Vector3 = Vector3(_air.base.r, _air.base.g, _air.base.b) + _air.now
	_air.e = maxf(all.x, maxf(all.y, all.z))
	_air.c = Color(all.x / _air.e, all.y / _air.e, all.z / _air.e)
	air.ambient_light_energy = _air.e
	air.ambient_light_color = _air.c


## The same in the houses of the island's streets, where pale walls stand close on all sides.
static func in_houses(of: Array[Dictionary], eye: Vector3) -> Vector3:
	var sum := Vector3.ZERO
	for l in of:
		var far: float = l.reach * 1.6
		if not l.out and absf(l.at.x - eye.x) < far and absf(l.at.z - eye.z) < far and absf(l.at.y - eye.y) < 5.0:
			var c: Color = l.colour.linear_to_srgb()
			var q := (l.at as Vector3).distance_to(eye) / far
			sum += Vector3(c.r, c.g, c.b).lerp(Vector3.ONE, 0.25) * l.strength * pow(maxf(1.0 - q * q, 0.0), 2.0) / maxf(q * far, 2.0)
	return sum * BOUNCE_IN / (sum.length() / sqrt(3.0) + 0.4)


## The tram's two eyes light the rain at the top of the lane while it passes.
func _tram() -> void:
	var l: Dictionary = _by["lane/lamp/19"]
	var there: bool = lane.line.body.visible and absf(lane.line.tram.global_position.z) < 12.0
	l.goal = power("line/tram") if there else 0.0
	l.pace = 1.0


func _live(l: Dictionary, dt: float) -> void:
	l.since += dt
	if l.get("out", false):
		l.level = l.was * last_light(l)
		l.out_s += dt
		return
	var goal: float = l.goal
	if l.kind == "weld":
		goal *= 1.0 if minute >= WELDS.x and minute < WELDS.y else 0.0
	if l.kind == "candle" and wind > 6.0:
		goal = 0.0
	l.level = move_toward(l.level, goal, dt * l.pace)
	for a: Dictionary in l.acts.duplicate():
		a.left -= dt
		if a.left <= 0.0:
			l.acts.erase(a)


## How it behaves by itself, times what the night does with it.
func _acts(l: Dictionary) -> float:
	var t: float = clock + l.phase * 3.0
	var k := 1.0
	match l.kind:
		"oil", "candle":
			k = 0.92 + 0.05 * sin(t * 2.1) + 0.03 * sin(t * 5.7 + sin(t * 1.3))
		"fire":
			k = 0.82 + 0.10 * sin(t * 1.7) + 0.08 * sin(t * 2.9 + 1.0) + 0.07 * sin(t * 13.0 + 3.0 * sin(t * 2.2))
		"tube":
			k = [1.0, 0.0, 0.8, 0.0, 0.9, 0.0][int(l.since / 0.2)] if l.since < 1.2 else 0.985 + 0.015 * sin(t * 40.0)
			if l.get("line", 0) == 7 and minute < SEWS_TILL and fmod(clock, 31.0) < 0.35:
				k *= 0.66                                      # the machine starts
		"harbour":
			var turn := fmod(clock, 9.0) / 9.0
			k = 0.55 + 0.75 * exp(-pow((minf(turn, 1.0 - turn)) * 11.0, 2.0))
		"sodium":
			k = 0.08 + 0.92 * smoothstep(0.0, 240.0, l.since) if l.since < 240.0 else 1.0
		"weld":
			var u := sin(clock * 61.0) + sin(clock * 37.0 + 2.0) + sin(clock * 3.1)
			k = 1.0 if u > 0.0 else 0.25 if fmod(clock, 5.0) < 3.6 else 0.0
	if l.has("dips"):
		k *= l.dips
	for a: Dictionary in l.acts:
		var t0: float = a.long - a.left
		if a.what == "dark":
			k *= (0.25 if fmod(t0, 0.8) < 0.18 else 1.0) if t0 < minf(2.4, a.long * 0.4) else 0.0 if a.left > 1.2 else 0.6 if fmod(a.left, 0.4) < 0.2 else 0.1
		else:
			var u := sin(t0 * 9.0) + sin(t0 * 23.0 + 1.0)
			k *= 0.12 if u > 0.7 else 1.0 if u < -0.2 else 0.7
	return k


## `light_energy` belongs to whoever wants to disturb a lamp from outside (KvOffers does). What the lamp does by itself goes into its colour.
func _write(l: Dictionary) -> void:
	var o: OmniLight3D = l.node
	l.shown = l.level * _acts(l) * o.light_energy / l.strength
	if l.of_house:
		l.shown *= 0.0 if lane.room and lane.room.old else lane.bulb
	else:
		l.light = _shown(l, l.shown)
	var k: float = l.level * _acts(l) * l.real * (1.0 if not l.of_house else 0.0 if lane.room and lane.room.old else lane.bulb)
	o.light_color = Color(l.colour.r * k, l.colour.g * k, l.colour.b * k).linear_to_srgb()
	o.visible = l.real > 0.0 and l.shown > 0.002
	o.omni_range = l.reach if o.visible else 0.01             # a hidden lamp that reaches a mesh still takes one of its 8 places


## A phone lights a mesh with 8 lamps. A scene that brings its own light (group kv_scene_light) takes a place while it shines.
func _places() -> int:
	var taken := 0
	if is_inside_tree():
		for o: Node in get_tree().get_nodes_in_group("kv_scene_light"):
			taken += 1 if (o as Light3D).is_visible_in_tree() and (o as Light3D).global_position.distance_to(_eye) < 30.0 else 0
	return maxi(SHARES[KvHouse.level] - taken, 2)


## Which lamps are real lights now: first those of the house you're in, then the nearest of the lane.
func _choose(eye: Vector3) -> void:
	var most := _places()
	var off := func(l: Dictionary) -> float: return ((l.at_world if l.of_house else l.at) - eye).length()
	for l in _house:
		l.at_world = l.node.global_position if l.node.is_inside_tree() else l.at
		var gap: Vector3 = (l.at_world - eye) * Vector3(1, 3, 1)      # the lamp one floor down is not near
		l.far = gap.length()
	for l in lamps:
		l.far = maxf(off.call(l) - l.reach * 0.5, 0.0)
	var own := _house.filter(func(l: Dictionary) -> bool: return l.goal > 0.0)
	own.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.far < b.far)
	var room := lane.room != null and lane.room.holds(eye)            # they throw no shadow there: the one in the hall would shine through your wall
	own = own.slice(0, 1 if room or most <= 4 else 2)
	var others := lamps.filter(func(l: Dictionary) -> bool: return l.has("node") and l.far < 45.0 and (l.goal > 0.0 or l.level > 0.0) and (l.kind != "weld" or l.level > 0.0 or absf(minute - WELDS.x) < 0.3))
	if room:
		others = others.filter(func(l: Dictionary) -> bool: return l.line != 5)
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.far < b.far)
	var now := own + others.slice(0, most - own.size())
	var shadows: int = {"weak": 0, "middle": 1, "strong": 2}[KvHouse.level]
	for l in lamps + _house:
		l.wanted = now.any(func(q: Dictionary) -> bool: return is_same(q, l))
	for l: Dictionary in now:
		var casts: bool = l.shadow and shadows > 0 and off.call(l) < 14.0
		shadows -= 1 if casts else 0
		l.node.shadow_enabled = casts


## How many of the lane's own lamps reach each piece of 8 m. For the tests.
static func crowd(plan: KvLanePlan) -> Dictionary:
	var out := {}
	var all := table(plan)
	for x in range(0, 120, 8):
		out[x] = all.filter(func(l: Dictionary) -> bool: return l.real_one and l.at.x + l.reach > x and l.at.x - l.reach < x + 8).size()
	return out


## Light on a face at this place, as the engine gives it, from all lamps of the lane that burn.
static func on_face(all: Array, at: Vector3) -> float:
	var sum := 0.0
	for l: Dictionary in all:
		if l.real_one and l.kind not in ["weld", "headlight"]:
			sum += _falls(l, at, l.at)
	return sum


static func _falls(l: Dictionary, at: Vector3, from: Vector3) -> float:
	var d := from.distance_to(at)
	var q: float = d / l.reach
	return l.strength * pow(maxf(1.0 - q * q * q * q, 0.0), 2.0) / maxf(d, 0.8)
