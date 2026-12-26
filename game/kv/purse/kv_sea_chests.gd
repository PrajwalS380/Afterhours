class_name KvSeaChests
extends RefCounted
## Bronze, Silver, Gold (chapter 65): what they cost, the true chances, and the promise. Only for what was earned by
## playing (D-93). What lies in a chest is decided and written down before its lid opens.

const GRADES := ["painted", "carved", "storied", "living"]
const KINDS := {
	"bronze": {"kauri": 600, "moti": 0, "odds": [80.0, 18.0, 2.0, 0.0], "least": 1, "every": 5},
	"silver": {"kauri": 2000, "moti": 0, "odds": [0.0, 76.0, 22.0, 2.0], "least": 2, "every": 5},
	"gold": {"kauri": 0, "moti": 60, "odds": [0.0, 0.0, 87.0, 13.0], "least": 3, "every": 5},
}

static var _pool: Array = []


## Every look there is, by grade: [["gun/look", …], …]. The Living ones join when they are in the game (K-51).
static func pool() -> Array:
	if _pool.is_empty():
		_pool = [[], [], [], []]
		for gun: String in KvGuns.KINDS:
			var of := KvGunLook.of(gun)
			for g: int in of:
				for look: String in of[g]:
					_pool[mini(g - 1, 2)].append(gun + "/" + look)      # what turns with your deeds counts as Storied
	return _pool


static func is_look(id: String) -> bool:
	return pool().any(func(g: Array) -> bool: return id in g)


static func grade(id: String) -> int:
	for g in 4:
		if id in pool()[g]:
			return g
	return -1


static func left(p: KvPurse) -> Array:
	return pool().map(func(g: Array) -> Array: return g.filter(func(id: String) -> bool: return not p.owned.has(id)))


## An empty grade gives the next better one; is there none, the next lower one.
static func _goes_to(want: int, there: Array) -> int:
	for g: int in range(want, 4) + range(want - 1, -1, -1):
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
	return range(int(KINDS[kind].least), 4).any(func(g: int) -> bool: return not there[g].is_empty())


## In how many chests at the latest the promised grade comes. 1: the next one.
static func until(kind: String, p: KvPurse) -> int:
	return maxi(int(KINDS[kind].every) - int(p.dry.get(kind, 0)), 1)


## "": may be opened. else "all" (you have everything) or "short" (not enough yet).
static func shut(kind: String, p: KvPurse) -> String:
	if left(p).all(func(g: Array) -> bool: return g.is_empty()):
		return "all"
	return "" if p.kauri >= int(KINDS[kind].kauri) and p.moti >= int(KINDS[kind].moti) else "short"


## Pays, decides, writes down. → "gun/look", or "" when nothing happened. The same order twice gives the same thing once.
static func open(kind: String, p: KvPurse, order: String, rng: RandomNumberGenerator = null) -> String:
	for b: Array in p.book:
		if b[4] == order:
			return str(b[1]).get_slice(":", 2)
	if shut(kind, p) != "":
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
	var id: String = there[g][rng.randi() % there[g].size()]
	var before := [p.owned.duplicate(), p.fresh.duplicate(), p.dry.duplicate(), p.opened.duplicate(), p.kauri, p.moti, p.book.duplicate(), p.orders.duplicate()]
	if not p.change(order, "chest:%s:%s" % [kind, id], -int(k.kauri), -int(k.moti)):
		return ""
	p.give(id.get_slice("/", 0), id.get_slice("/", 1))
	p.dry[kind] = 0 if g >= int(k.least) else int(p.dry.get(kind, 0)) + 1
	p.opened[kind] = int(p.opened.get(kind, 0)) + 1
	if not p.save():                         # no room on the phone: nothing was paid and nothing was got
		p.owned = before[0]
		p.fresh = before[1]
		p.dry = before[2]
		p.opened = before[3]
		p.kauri = before[4]
		p.moti = before[5]
		p.book = before[6]
		p.orders = before[7]
		return ""
	return id
