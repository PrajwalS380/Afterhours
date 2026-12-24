class_name KvLaneMarks
extends RefCounted
## All marks of the first lane (chapters 45 and 47). Heights are above the floor they belong to.

## The hiding places, days and doors of twelve houses come from the house maker (houses/<id>/house.json). Only D'Souza Building and the
## boat shed have theirs here, because the walls are this plan's too.
## Hiding places: [kind, floor, metres from the house's small x side, metres into the house, height, width, height, depth, opens with].
const SPOTS := {
	"N3": [["under_floor", 3, 6.1, 0.85, 0.0, 0.8, 0.09, 0.24, "hand"], ["furniture", 0, 3.27, 1.35, 1.04, 0.3, 0.2, 0.2, "hand"], ["loose_brick", 3, 11.0, 2.2, 0.9, 0.23, 0.08, 0.11, "tool"],
		["behind_picture", 1, 7.7, 2.6, 1.5, 0.4, 0.5, 0.03, "hand"], ["in_food", 0, 6.4, 3.4, 1.2, 0.3, 0.3, 0.3, "hand"], ["drain", 0, 10.4, 6.4, 0.1, 0.3, 0.2, 0.3, "tool"],
		["loose_brick", 2, 0.24, 1.0, 1.0, 0.23, 0.08, 0.11, "tool"], ["furniture", 0, 0.8, 2.3, 0.4, 0.9, 0.8, 0.9, "key"]],
	"S1": [["in_machine", 0, 6.0, 7.4, 1.2, 0.3, 0.3, 0.3, "tool"], ["furniture", 0, 7.4, 7.4, 1.0, 0.4, 0.2, 0.3, "hand"]],
}
## The places where the server may lay a clue, in its own order: KV1_PLACES, then KV1_BIG_PLACES in
## server/src/kv/level1_pieces.ts. [house, number of the spot mark]: ["N3", 2] is the mark N3/spot/2. In a built house these are
## the first ones, in the order of "asked" in tools/kv/house/lane_houses.json.
const PLACES := [["N3", 2], ["N3", 7], ["N3", 5], ["N4", 1], ["N4", 2], ["N4", 3], ["N6", 1], ["N6", 2], ["S3", 1], ["S3", 2], ["S4", 1], ["S4", 2], ["S6", 1], ["S6", 2],
	["N3", 8], ["N4", 4], ["N6", 3], ["S4", 3], ["S6", 3]]
## One person's day for each house: [who, work, metres from the small x side, metres into the house, floor, from minute, to minute].
const LIVES := {
	"N3": ["farid", "boils tea over an oil lamp", 5.4, 1.4, 0, 0, 40], "S1": ["boat_mender", "scrapes a hull when the tide is out", 5.4, 5.6, 0, 6, 30],
}
## The fronts: how you get past or over them. [kind, x, y or -1 for the street, z, width, safe, to]
const PAST := {"N1": ["foot", 3.5, 3.2, "lane"], "N2": ["foot", 10.0, 3.2, "lane"], "N5": ["roof", 36.5, 1.2, "S4"], "N7": ["foot", 64.5, 3.2, "lane"],
	"N8": ["foot", 96.5, 3.2, "lane"], "S1": ["boat", 4.5, 3.0, "harbour"], "S2": ["foot", 13.5, 2.85, "lane"], "S5": ["roof", 42.0, 1.2, "S6"]}


## The mark where the server's clue place number `i` lies.
static func place_id(i: int) -> String:
	return "%s/spot/%d" % PLACES[i]


static func add_all(p: KvLanePlan) -> void:
	for h: Dictionary in p.data.plots:
		if p.built(h.id):
			_built(p, h)
		elif SPOTS.has(h.id):
			_house(p, h)
	_lane(p)


## The house maker's marks, moved to where the house stands. A front gets the way past it, a meter the lamps of the lane on its wire.
static func _built(p: KvLanePlan, h: Dictionary) -> void:
	var turn := 1.0 if h.side == "N" else -1.0
	for m: Dictionary in p.told[h.id].marks:
		var at := KvLanePlan.in_lane(h, m.at[0], m.at[1], m.at[2])
		var data: Dictionary = m.mark.duplicate(true)
		if data.kind == "power":
			for i in p.data.lamps.size():
				if p.data.lamps[i].wire == h.id:
					data.lamps.append("lane/lamp/%d" % (i + 1))
		p.keep_mark(data, at, Vector3(m.out[0] * turn, m.out[1], m.out[2] * turn))
	if not h.enter:
		_past(p, h)


static func _past(p: KvLanePlan, h: Dictionary) -> void:
	var w: Array = PAST[h.id]
	var y := p.street(w[1]) if w[0] == "foot" else 1.0 if w[0] == "boat" else p.roof_at(h.id, w[1], KvLanePlan.z_of(h.side, 4.0))
	var z := 0.0 if w[0] == "foot" else KvLanePlan.z_of(h.side, 4.0) if w[0] == "roof" else 3.0
	if w[0] == "boat":
		w = ["boat", -2.0, 3.0, "harbour"]
	p.mark(h.id, "way", Vector3(w[1], y, z), Vector3(1 if w[0] != "boat" else -1, 0, 0), {"what": w[0], "width": w[2], "safe": w[0] == "foot", "to": w[3]})


static func _house(p: KvLanePlan, h: Dictionary) -> void:
	var out := Vector3(0, 0, 1 if h.side == "N" else -1)
	var f: float = h.floor
	var at := func(u: float, d: float, y: float) -> Vector3:
		return Vector3(h.x0 + u, y, KvLanePlan.z_of(h.side, d))
	if h.id == "S1":
		f = 2.3
	for s: Array in SPOTS[h.id]:
		var y: float = f + s[1] * p.data.storey
		if h.id == "S1":
			y = 1.75 + 0.107 * s[2]
		var way := out
		if s[0] in ["under_floor", "roof"]:
			way = Vector3.UP
		elif h.enter and s[3] > float(h.depth) - 0.4:   # in the back wall: it opens into the room
			way = out
		elif h.enter and (s[2] < 0.3 or s[2] > h.x1 - h.x0 - 0.4):
			way = Vector3(1 if s[2] < 0.3 else -1, 0, 0)
		p.mark(h.id, "spot", at.call(s[2], s[3], y + s[4]), way, {"what": s[0], "width": s[5], "height": s[6], "depth": s[7], "opens_with": s[8],
			"known_by": [LIVES[h.id][0]] if s[1] == 0 else []})
	var l: Array = LIVES[h.id]
	var floor_y: float = f + l[4] * p.data.storey if h.id != "S1" else 1.75 + 0.107 * l[2]
	p.mark(h.id, "life", at.call(l[2], l[3], floor_y), out, {"work": l[1], "who": l[0], "from_minute": l[5], "to_minute": l[6]})
	p.mark(h.id, "seat", at.call(l[2] + 0.3, l[3], floor_y), out, {"height": 0.45, "what": "seat"})
	if h.id != "S1":
		var lamps := []
		for i in p.data.lamps.size():
			if p.data.lamps[i].wire == h.id:
				lamps.append("lane/lamp/%d" % (i + 1))
		var meter := {"N4": 3.7, "N6": 5.05, "S3": 2.8, "S5": 4.6, "S6": 5.7, "N7": 4.4, "S2": 3.0}
		p.mark(h.id, "power", at.call(meter.get(h.id, 2.0 if h.id != "N3" else 1.7), -0.05, f + 1.5), out, {"meter": "house/" + h.id, "lamps": (p.told[h.id].lamps.map(func(l: Dictionary) -> String: return l.id) if p.told.has(h.id) else []) + lamps, "can_cut": true})
	# doors in the front
	for o: Array in KvLanePlan.FRONTS.get(h.id, []):
		if o[3] == 0.0 and o[0] == 0:
			var shutter: bool = o[2] > 1.7
			p.mark(h.id, "door", at.call(o[1] + o[2] * 0.5, 0, f), out, {"width": o[2], "height": o[4], "hinge": "up" if shutter else "left",
				"opens": "none" if shutter else "out" if h.x0 < 32 else "in", "lock": 5 if h.id == "S4" else 2, "to": "lane", "surface": "metal_sheet" if shutter or h.id == "S4" else "wood", "noise_db": 66 if shutter else 48})
	if not h.enter:
		_past(p, h)
		return
	# two ways out of a house you enter: the front, and the back or the roof
	var door: Array = KvLanePlan.FRONTS[h.id].filter(func(o: Array) -> bool: return o[0] == 0 and o[3] == 0.0)[0]
	p.mark(h.id, "way", at.call(door[1] + door[2] * 0.5, 0.6, f), out, {"what": "foot", "width": door[2], "safe": true, "to": "lane"})
	if h.id == "N3":
		p.mark("N3", "door", Vector3(17.13, f, KvLanePlan.z_of("N", 3.86)), -out, {"width": 0.9, "height": 2.05, "hinge": "left", "opens": "out", "lock": 1, "to": "court", "surface": "wood"})
		p.mark("N3", "way", Vector3(17.13, f, KvLanePlan.z_of("N", 3.3)), -out, {"what": "foot", "width": 0.9, "safe": true, "to": "court"})
		var y3 := f + 9.0
		p.mark("N3", "way", Vector3(18.95, y3, -KvLanePlan.HALF - 3.35), -out, {"what": "roof", "width": 0.9, "safe": false, "to": "N4"})
		p.mark("N3", "door", Vector3(17.785, y3, -KvLanePlan.HALF - 1.65), Vector3(-1, 0, 0), {"width": 0.9, "height": 2.0, "hinge": "right", "opens": "in", "lock": 2, "to": "stairs", "surface": "wood"})
		p.mark("N3", "door", Vector3(23.35, y3, KvLanePlan.z_of("N", 3.86)), -out, {"width": 0.9, "height": 2.05, "hinge": "left", "opens": "in", "lock": 4, "to": "wing_roof", "surface": "wood"})
		_your_room(p, y3)
		p.mark("N3", "seat", Vector3(19.2, y3, -KvLanePlan.HALF - 1.2), Vector3(0, 0, -1), {"height": 0.45, "what": "bed"})
		p.mark("N3", "hide", Vector3(26.1, y3, -KvLanePlan.HALF - 1.93), Vector3(-1, 0, 0), {"width": 1.1, "depth": 3.4, "height": 2.1, "people": 2, "stance": "stand"})
		p.mark("N3", "dry", Vector3(20.0, y3, -KvLanePlan.HALF - 1.93), Vector3(0, 0, 1), {"width": 4.2, "depth": 3.4, "open_side": 0, "fire": true, "smoke_out": true, "people": 4})
		return


## What stood in 3-A at 3:17 eleven years ago and doesn't today. `hides`: what stands there now (K-13, KvRoom).
static func _your_room(p: KvLanePlan, floor_y: float) -> void:
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/kv/world/room/room.json"))
	var x0: float = p.plot("N3").x0
	var place := func(t: Dictionary) -> String: return "%s %.1f %.1f" % [t.what, t.low[0], t.low[2]]
	var today: Array = told.now.map(place)
	var before: Array = told.then.map(place)
	for t: Dictionary in told.then:
		if place.call(t) in today:
			continue
		var hides := []
		for q: Dictionary in told.now:
			if range(3).all(func(k: int) -> bool: return q.low[k] < t.high[k] and q.high[k] > t.low[k]) and not place.call(q) in before:
				hides.append("N3/3A/" + _id(q.what))
		p.mark("N3", "past", Vector3(x0 + (t.low[0] + t.high[0]) * 0.5, floor_y + maxf(t.low[1], 0.0), -KvLanePlan.HALF + (t.low[2] + t.high[2]) * 0.5), Vector3(-1, 0, 0) if t.what == "door" else Vector3(0, 0, 1),
			{"was": _id(t.what), "when": "3:17, eleven years ago", "hides": hides})


static func _id(words: String) -> String:
	return words.replace("'s", "").replace(" ", "_")


static func _lane(p: KvLanePlan) -> void:
	p.mark("S1", "power", Vector3(p.plot("S1").x1 - 0.17, p.plot("S1").floor + 1.5, 2.75), Vector3(-1, 0, 0), {"meter": "house/S1", "lamps": ["lane/lamp/2"], "can_cut": true})
	for l: Array in [["harbour", Vector3(0.30, p.plot("N1").floor + 1.5, -KvLanePlan.HALF + 0.05), Vector3(0, 0, 1)], ["city", Vector3(51.95, p.street(52.0) + 1.75, -3.1), Vector3(-1, 0, 0)],
			["tram", Vector3(105.0, p.street(105.0) + 1.55, KvLanePlan.HALF - 0.05), Vector3(0, 0, -1)]]:      # the three lines have a box with a lever too (K-16)
		var on := []
		for i in p.data.lamps.size():
			if p.data.lamps[i].wire.begins_with(l[0]):
				on.append("lane/lamp/%d" % (i + 1))
		p.mark("lane", "power", l[1], l[2], {"meter": "line/" + l[0], "lamps": on, "can_cut": true})
	var up := Vector3(1, 0, 0)
	for w: Array in [["boat", -2.0, 1.2, 0.0, 3.2, true, "harbour"], ["foot", 13.6, 2.8, -4.0, 1.2, true, "court"], ["foot", 18.7, p.street(18.7), 4.0, 1.4, true, "fish_hall_road"],
			["foot", 41.1, 3.45, -10.0, 2.3, true, "court"], ["crawl", 47.8, p.street(47.8), 6.0, 0.9, false, "undercity"], ["crawl", 67.9, p.street(67.9), 11.6, 0.6, false, "fish_hall_road"],
			["foot", 110.0, p.street(110.0), 0.0, 2.8, true, "tram_street"]]:
		p.mark("lane", "way", Vector3(w[1], w[2], w[3]), up if w[1] > 0 else -up, {"what": w[0], "width": w[4], "safe": w[5], "to": w[6]})
	for h in p.holds:
		var ladder: bool = "ladder" in h.name
		var out := Vector3(0, 0, -1) if h.a.z < 0 else Vector3(-1, 0, 0)
		p.mark("lane", "hold", h.a, out, {"length": h.b.y - h.a.y, "depth": 0.09 if not ladder else 0.04, "grip_dry": 0.9 if ladder else 0.7, "grip_wet": 0.7 if ladder else 0.45, "strength": 180, "use": "ladder" if ladder else "pipe"})
	var r: Dictionary = p.data.heights
	p.mark("lane", "hold", Vector3(21.05, r.wing, KvLanePlan.z_of("N", 4.26)), Vector3(0, 0, -1), {"length": 2.5, "depth": 0.4, "grip_dry": 0.8, "grip_wet": 0.55, "strength": 300, "use": "edge"})
	p.mark("lane", "hold", Vector3(48.6, r.S6, KvLanePlan.z_of("S", 3.0)), Vector3(-1, 0, 0), {"length": 4.0, "depth": 0.2, "grip_dry": 0.8, "grip_wet": 0.6, "strength": 300, "use": "edge"})
	for t: Array in [["roof", Vector3(27.0, p.roof_at("N4", 27.3, -5.0), -5.0), 1.5, "N4"], ["roof", Vector3(35.0, p.roof_at("N5", 35.0, -1.8), -1.8), 0.4, "S4"], ["roof", Vector3(47.0, p.roof_at("S5", 46.9, 4.6), 4.6), 2.0, "S6"], ["roof", Vector3(59.0, p.roof_at("S6", 58.9, 1.83), 1.83), 0.46, "burnt_house"],
			["foot", Vector3(77.35, r.burnt, 9.3), 1.0, "godown"]]:
		p.mark("lane", "way", t[1], up, {"what": t[0], "width": t[2], "safe": t[0] == "foot", "to": t[3]})
	p.mark("godown", "rope", Vector3(78.2, r.godown, 4.6), Vector3(-1, 0, 0), {"strength": 600})
	p.mark("lane", "rope", Vector3(100.4, p.street(100.4) + 1.6, 6.6), Vector3(0, 0, -1), {"strength": 200})
	p.mark("godown", "dry", Vector3(89.5, r.godown, 12.8), Vector3(0, 0, 1), {"width": 3.0, "depth": 2.4, "open_side": 180, "fire": true, "smoke_out": true, "people": 3})
	p.mark("lane", "dry", Vector3(24.0, 3.0, -12.4), Vector3(0, 0, -1), {"width": 3.0, "depth": 2.4, "open_side": 90, "fire": true, "smoke_out": true, "people": 4})
	p.mark("lane", "hide", Vector3(97.2, p.street(97.2), 2.3), Vector3(0, 0, 1), {"width": 2.0, "depth": 0.6, "height": 0.9, "people": 2, "stance": "crouch"})
	p.mark("lane", "hide", Vector3(99.7, p.street(99.7), 7.6), Vector3(0, 0, 1), {"width": 1.6, "depth": 0.8, "height": 0.95, "people": 2, "stance": "crouch"})
	p.mark("lane", "seat", Vector3(122.15, p.street(121), -4.2), Vector3(0, 0, 1), {"height": 0.45, "what": "seat"})
	for s: Array in KvCourt.SEATS:                            # Farid's crates, all look at the fire (K-20)
		var at := Vector3(s[0], KvLanePlan.COURT, s[1])
		p.mark("lane", "seat", at, ((KvCourt.FIRE - at) * Vector3(1, 0, 1)).normalized(), {"height": 0.30, "what": "seat"})
	p.mark("lane", "water", Vector3(46.0, p.street(46) + 0.9, -8.6), Vector3(0, 0, 1), {"what": "tap", "litres": 0})
	p.mark("lane", "water", Vector3(44.4, p.street(44.4), -8.0), Vector3.UP, {"what": "drain", "litres": 0})
	p.mark("lane", "water", Vector3(47.8, p.street(47.8), 6.0), Vector3.UP, {"what": "drain", "litres": 0})
	p.mark("godown", "water", Vector3(88.0, r.godown + 1.0, 10.4), Vector3(-1, 0, 0), {"what": "tank", "litres": 9000})
