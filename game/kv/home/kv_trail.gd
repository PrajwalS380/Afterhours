class_name KvTrail
extends RefCounted
## The Lantern Trail (D-1851): sixty lamps along a street, one for each 100 Embers of the season. Some of them give a piece
## to wear at home, or a sky to live under. Only looks, never anything that helps in a night, and nothing to pay.

const LAMPS := 60
const EACH := 100
const FREE := ["wool", "scarf", "cap", "boots", "rucksack", "storm"]
## lamp → what it gives: a piece of KvWardrobe or a sky of KvFireside
const GIVES := {2: "vest", 4: "woolcap", 6: "snow", 8: "porter", 10: "lungi", 13: "headcloth", 16: "cotton", 19: "ferry", 22: "clear", 25: "shawl", 28: "gloves", 31: "poncho", 34: "strawhat", 37: "padded",
	40: "first_light", 43: "apron", 46: "bundle", 49: "hardhat", 52: "tarp", 54: "waders", 57: "oilskin", 60: "cape"}


static func lit(embers: int) -> int:
	return clampi(embers / EACH, 0, LAMPS)


static func earned(embers: int) -> Array:
	return GIVES.keys().filter(func(l: int) -> bool: return l <= lit(embers)).map(func(l: int) -> String: return GIVES[l])


## The lamp that gives it, 0 = yours from the beginning, -1 = nowhere yet.
static func lamp_of(what: String) -> int:
	if what in FREE:
		return 0
	for l: int in GIVES:
		if GIVES[l] == what:
			return l
	return -1


## [lamp, what] of the next gift, [] when all are given.
static func next(embers: int) -> Array:
	for l: int in GIVES:
		if l > lit(embers):
			return [l, GIVES[l]]
	return []


static func word(what: String) -> String:
	if KvFireside.SKIES.has(what):
		return KvHomeFace.sky_word(what)
	return KvHomeFace.piece_word(what)
