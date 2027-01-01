class_name KvSeaChests
extends RefCounted
## Bronze, Silver, Gold (chapter 65): what they cost, the true chances, and the promise. Only for what was earned by
## playing (D-93). A Living look is in none of them (D-1940): the wreck of the month has those. What lies in a chest is decided and written down before its lid opens.

const GRADES := ["painted", "carved", "storied", "living"]
const KINDS := {
	"bronze": {"kauri": 600, "moti": 0, "odds": [80.0, 18.0, 2.0, 0.0], "least": 1, "every": 5},
	"silver": {"kauri": 2000, "moti": 0, "odds": [0.0, 77.0, 23.0, 0.0], "least": 2, "every": 5},
	"gold": {"kauri": 0, "moti": 60, "odds": [0.0, 0.0, 100.0, 0.0], "least": 2, "every": 1},
}

## Clothes that lie in the chests too, "wear/oilskin", by grade. Those of the Lantern Trail: a chest only brings them sooner.
const CLOTHES := [["vest", "woolcap", "lungi", "headcloth", "gloves", "strawhat"], ["porter", "cotton", "shawl", "poncho", "apron", "bundle", "hardhat"], ["ferry", "padded", "oilskin", "waders", "tarp", "cape"]]
## What each kind of look (KvGunLook.grade) is worth here. Those with a picture and a sculpted part of their own are Storied, as the
## trades; those that only change with your deeds are Painted (D-3113).
const WORTH := {1: 2, 2: 1, 3: 2, 4: 0, 5: 3}
const DRESS := 30.0                       ## % of a grade that are clothes, while there are both
const BEST := 2                           ## the highest grade a chest can hold: Storied

static var _pool: Array = []


## Every look there is, by grade: [["gun/look", …], …].
static func pool() -> Array:
	if _pool.is_empty():
		_pool = [[], [], [], []]
		for gun: String in KvGuns.KINDS:
			var of := KvGunLook.of(gun)
			for g: int in of:
				for look: String in of[g]:
					_pool[WORTH[g]].append(gun + "/" + look)
		for id: String in KvSet.SETS:
			_pool[3].append("set/" + id)          # a sculpted set never lies in a chest
		for k: String in KvSet.singles():
			_pool[2].append("wear/" + k)          # …but single sculpted pieces do, as Storied (D-1975)
		for g in CLOTHES.size():
			_pool[g].append_array(CLOTHES[g].map(func(k: String) -> String: return "wear/" + k))
	return _pool


static func is_look(id: String) -> bool:
	return pool().any(func(g: Array) -> bool: return id in g)


static func grade(id: String) -> int:
	for g in 4:
		if id in pool()[g]:
			return g
	return -1


static func left(p: KvPurse) -> Array:
	return pool().map(func(g: Array) -> Array: return g.filter(func(id: String) -> bool: return not p.owned.has(id) and not (is_dress(id) and p.trail.has(id.get_slice("/", 1)))))


static func is_dress(id: String) -> bool:
	return id.begins_with("wear/")


## How likely it is, in %, that a chest holds clothes: the lid says that too.
static func dresses(kind: String, p: KvPurse) -> float:
	var there := left(p)
	var all := odds(kind, p)
	var out := 0.0
	for g in 4:
		out += all[g] * _share(there[g]) / 100.0
	return out


static func _share(there: Array) -> float:
	var n := there.filter(is_dress).size()
	return 0.0 if n == 0 else 100.0 if n == there.size() else DRESS


## An empty grade gives the next better one; is there none, the next lower one.
static func _goes_to(want: int, there: Array) -> int:
	for g: int in range(want, BEST + 1) + range(want - 1, -1, -1):
		if not there[g].is_empty():
			return g
	return -1


## The chances as they are for this player today, in %. This is what the lid says.
static func odds(kind: String, p: KvPurse) -> Array:
	var there := left(p)
	var out := [0.0, 0.0, 0.0, 0.0]
	var due := promised(kind, p) and until(kind, p) == 1
	for g in 4:
		var much: float = KINDS[kind].odds[g]
		if much > 0.0:
			var to := _goes_to(maxi(g, int(KINDS[kind].least)) if due else g, there)
			if to >= 0:
				out[to] += much
	return out


## Can the promise be kept? Not when nothing of that grade, or a better one, is left.
static func promised(kind: String, p: KvPurse) -> bool:
	var there := left(p)
	return range(int(KINDS[kind].least), BEST + 1).any(func(g: int) -> bool: return not there[g].is_empty())


## In how many chests at the latest the promised grade comes. 1: the next one.
static func until(kind: String, p: KvPurse) -> int:
	return maxi(int(KINDS[kind].every) - int(p.dry.get(kind, 0)), 1)


## "": may be opened. else "all" (you have everything) or "short" (not enough yet).
static func shut(kind: String, p: KvPurse) -> String:
	if left(p).slice(0, BEST + 1).all(func(g: Array) -> bool: return g.is_empty()):
		return "all"
	return "" if p.kauri >= int(KINDS[kind].kauri) and p.moti >= int(KINDS[kind].moti) else "short"


## Pays, decides, writes down. → "gun/look", or "" when nothing happened. The same order twice gives the same thing once.
static func open(kind: String, p: KvPurse, order: String, rng: RandomNumberGenerator = null) -> String:
	for b: Array in p.book:
		if b[4] == order:
			return str(b[1]).get_slice(":", 2)
	if p.line or shut(kind, p) != "":        # the server opens them (KvPurseLine)
		return ""
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var k: Dictionary = KINDS[kind]
	var there := left(p)
	var r := rng.randf() * 100.0
	var want := 0
	for g in 4:
		if k.odds[g] > 0.0:
			want = g
			r -= k.odds[g]
			if r < 0.0:
				break
	if until(kind, p) == 1:
		want = maxi(want, int(k.least))
	var g := _goes_to(want, there)
	var dress := rng.randf() * 100.0 < _share(there[g])
	var of: Array = there[g].filter(func(x: String) -> bool: return is_dress(x) == dress)
	var id: String = of[rng.randi() % of.size()]
	var before := p.remember()
	if not p.change(order, "chest:%s:%s" % [kind, id], -int(k.kauri), -int(k.moti)):
		return ""
	p.give(id.get_slice("/", 0), id.get_slice("/", 1))
	p.dry[kind] = 0 if g >= int(k.least) else int(p.dry.get(kind, 0)) + 1
	p.opened[kind] = int(p.opened.get(kind, 0)) + 1
	if not p.save():                         # no room on the phone: nothing was paid and nothing was got
		p.go_back(before)
		return ""
	return id
