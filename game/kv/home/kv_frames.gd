class_name KvFrames
extends RefCounted
## What stands round your face, your name and your profile card (D-1854). Twelve sets of three pieces. Three plain sets are
## everybody's from the beginning; the others come from what you did, from the Lantern Trail, and one with the Night Pass.
## Only looks. What you got once stays yours, also when a new season begins.

const KINDS := ["face", "name", "card"]
## set → [where it comes from, how much for face, name, card]
const SETS := {
	"driftwood": ["free", 0, 0, 0], "tin": ["free", 0, 0, 0], "rope": ["free", 0, 0, 0],
	"rust": ["nights", 3, 8, 15], "copper": ["survived", 2, 6, 15], "steel": ["beaten", 10, 30, 75],
	"ember": ["level", 3, 6, 10], "frost": ["won", 1, 3, 8], "clock": ["level", 15, 20, 25],
	"lantern": ["lamps", 11, 30, 50], "gold": ["hour", 9, 11, 13], "moon": ["pass", 1, 1, 1],
}


static func file(kind: String, set_: String) -> String:
	return "res://game/ui/home/frames/%s_%s.webp" % [set_, kind]


static func key(kind: String, set_: String) -> String:
	return "frame_%s_%s" % [kind, set_]


## [how much you have, how much it needs]
static func progress(s: KvStory, kind: String, set_: String) -> Array:
	var from: String = SETS[set_][0]
	var need: int = SETS[set_][1 + KINDS.find(kind)]
	var have := 0
	match from:
		"free", "pass": have = 0
		"level": have = s.level
		"lamps": have = KvTrail.lit(s.tide_embers)
		"hour": have = maxi(s.tide_best, 13 if KvEmbers.clock(s.tide_embers).top else 0)
		_: have = int(s.n.get(from, 0))
	return [mini(have, need), need]


static func reached(s: KvStory, kind: String, set_: String) -> bool:
	if SETS[set_][0] == "pass":
		return false                         # only the server will ever say so (the Night Pass isn't open yet)
	var p := progress(s, kind, set_)
	return p[0] >= p[1]


static func has(s: KvStory, kind: String, set_: String) -> bool:
	return SETS.has(set_) and kind in KINDS and (SETS[set_][0] == "free" or s.owned.has(key(kind, set_)) or reached(s, kind, set_))


## Writes down everything that was reached and isn't written yet → the keys of the new ones.
static func give(s: KvStory) -> Array:
	var out := []
	for set_: String in SETS:
		if SETS[set_][0] == "free":
			continue
		for kind: String in KINDS:
			if not s.owned.has(key(kind, set_)) and reached(s, kind, set_):
				s.owned[key(kind, set_)] = 1
				out.append(key(kind, set_))
	return out


static func many(s: KvStory) -> int:
	var c := 0
	for set_: String in SETS:
		for kind: String in KINDS:
			c += int(has(s, kind, set_))
	return c


static func word(set_: String) -> String:
	match set_:
		"driftwood": return KvHomeFace.tr_s("Driftwood")
		"tin": return KvHomeFace.tr_s("Tin")
		"rope": return KvHomeFace.tr_s("Ship's rope")
		"rust": return KvHomeFace.tr_s("Rusted iron")
		"copper": return KvHomeFace.tr_s("Copper")
		"steel": return KvHomeFace.tr_s("Cold steel")
		"ember": return KvHomeFace.tr_s("Living embers")
		"frost": return KvHomeFace.tr_s("Black frost")
		"clock": return KvHomeFace.tr_s("Clockwork")
		"lantern": return KvHomeFace.tr_s("Lantern light")
		"gold": return KvHomeFace.tr_s("Gold of 3:17")
		"moon": return KvHomeFace.tr_s("Moonlit")
	return ""


static func kind_word(kind: String) -> String:
	match kind:
		"face": return KvHomeFace.tr_s("Face frame")
		"name": return KvHomeFace.tr_s("Name plate")
		"card": return KvHomeFace.tr_s("Profile card")
	return ""


## What one has to do for it.
static func goal(kind: String, set_: String) -> String:
	var need: int = SETS[set_][1 + KINDS.find(kind)]
	match SETS[set_][0]:
		"nights": return KvHomeFace.tr_s("Go out %d nights") % need
		"survived": return KvHomeFace.tr_s("Survive %d nights") % need
		"beaten": return KvHomeFace.tr_s("Beat %d people") % need
		"won": return KvHomeFace.tr_s("Last one in: %d") % need
		"level": return KvHomeFace.tr_s("Reach level %d") % need
		"lamps": return KvHomeFace.tr_s("Light lamp %d") % need
		"hour": return KvHomeFace.tr_s("Reach 3:17") if need >= 13 else KvHomeFace.tr_s("Reach hour %d") % need
		"pass": return KvHomeFace.tr_s("Night Pass, later")
	return ""
