class_name KvWakings
extends RefCounted
## How a Living gun grows (chapter 67): only by playing with it. The body is there from the start; then, after enough nights,
## two powers show themselves and you choose which one wakes. The Soul comes last. No number of the gun changes.

const NIGHTS := [2, 4, 7, 11, 16, 22, 30, 40]      ## nights with it, for the 2nd … 9th waking
const MOTI := 20                         ## … or sooner, for Moti you have earned
const LAST := "soul"
const USED_S := 20.0                     ## s in the hand, or one shot: that is a night with it


static func is_living(id: String) -> bool:
	return KvLiving.KINDS.has(id.get_slice("/", 1).get_slice("|", 0))


static func woken(p: KvPurse, id: String) -> Array:
	return Array(str(p.woken.get(id, "")).split(",", false)).filter(func(w: String) -> bool: return w in KvLiving.POWERS)


## How many wait for you to choose.
static func due(p: KvPurse, id: String) -> int:
	if not p.owned.has(id) or not is_living(id):
		return 0
	var n := int(p.used.get(id, 0))
	return maxi(NIGHTS.filter(func(k: int) -> bool: return n >= k).size() - woken(p, id).size(), 0)


## Nights until the next one, 0 when it is due or all are awake.
static func nights_left(p: KvPurse, id: String) -> int:
	var i := woken(p, id).size()
	return maxi(NIGHTS[i] - int(p.used.get(id, 0)), 0) if i < NIGHTS.size() else 0


## The two that show themselves. The other one comes back later. Always the same until you have chosen.
static func offered(p: KvPurse, id: String) -> Array:
	var has := woken(p, id)
	if p.line:                               # a server throws those dice (LB-8); only what there is, and not awake yet
		var said: Variant = p.line.state.get("offers", {}).get(id) if p.line.state.get("offers") is Dictionary else null
		if said is Array:
			return said.filter(func(w: Variant) -> bool: return w is String and w in KvLiving.POWERS and w not in has)
	var rest := KvLiving.POWERS.filter(func(w: String) -> bool: return w != LAST and w not in has)
	if rest.is_empty():
		return [] if LAST in has else [LAST]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %s" % [id, ",".join(has)])
	while rest.size() > 2:
		rest.remove_at(rng.randi() % rest.size())
	return rest


## "" when it woke, else "not" (not offered), "short" (neither nights nor Moti), "waits" (the server is asked).
static func wake(p: KvPurse, id: String, power: String, order: String) -> String:
	if not p.owned.has(id) or not is_living(id) or power not in offered(p, id):
		return "not"
	if p.line:
		if due(p, id) <= 0 and p.moti < MOTI:
			return "short"
		if p.line.waiting("wake").is_empty():
			p.line.want({"do": "wake", "id": id, "power": power})
		return "waits"
	if due(p, id) <= 0 and not p.change(order, "wake:%s:%s" % [id, power], 0, -MOTI):
		return "short"
	p.woken[id] = ",".join(woken(p, id) + [power])
	return ""


## Which of its shapes it wears. One gun, one shape for now: a version that differs only by colour is none (D-1931).
static func shape_of(_p: KvPurse, _id: String) -> int:
	return 0


## What hands need to know, in one word that also goes over the net: "cloudburst|voice,flame|1".
static func word(p: KvPurse, id: String) -> String:
	var look := id.get_slice("/", 1)
	return "%s|%s|%d" % [look, ",".join(woken(p, id)), shape_of(p, id)] if is_living(id) else look


## {kind, powers, design} of such a word, or {} when it isn't a Living one. A word from outside can't break anything.
static func read(word_: String) -> Dictionary:
	var kind := word_.get_slice("|", 0)
	if not KvLiving.KINDS.has(kind):
		return {}
	var parts := word_.split("|")
	return {"kind": kind, "powers": Array(parts[1].split(",", false)).filter(func(w: String) -> bool: return w in KvLiving.POWERS) if parts.size() > 1 else [],
		"design": clampi(int(parts[2]), 0, 2) if parts.size() > 2 else 0}


## The looks a phone says it wears, gun → word, with everything thrown out that isn't one. The server passes them on; whether
## they are owned it can say only when the purse lies there too (S-24, D-1932).
static func clean(asked: Variant) -> Dictionary:
	var out := {}
	if not asked is Dictionary:
		return out
	for gun: Variant in (asked as Dictionary).keys().slice(0, 32):
		var w: Variant = asked[gun]
		if gun is String and gun == "set" and w is String:
			if KvSet.clean(w) != "":
				out[gun] = KvSet.clean(w)
			continue
		if not gun is String or not w is String or not KvGuns.is_gun(gun) or (w as String).length() > 120:
			continue
		var l := read(w)
		if l:
			if KvLiving.KINDS[l.kind].gun == gun:
				out[gun] = "%s|%s|%d" % [l.kind, ",".join(l.powers), l.design]
		elif not KvGunLook.table(w).is_empty() and str(KvGunLook.table(w).get("gun", gun)) == gun:
			out[gun] = w
	return out


static func has(word_: String, power: String) -> bool:
	return power in read(word_).get("powers", [])


static func power_word(w: String) -> String:
	match w:
		"flame": return KvHomeFace.tr_s("Flame")
		"nest": return KvHomeFace.tr_s("Nest")
		"breath": return KvHomeFace.tr_s("Breath")
		"voice": return KvHomeFace.tr_s("Voice")
		"touch": return KvHomeFace.tr_s("Touch")
		"hands": return KvHomeFace.tr_s("Hands")
		"rising": return KvHomeFace.tr_s("Rising")
	return KvHomeFace.tr_s("Soul")
