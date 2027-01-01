class_name KvPurse
extends RefCounted
## Kauri and Moti (chapter 65): what a night, a task and a milestone bring, a book of every change, and what you own. These two
## are earned by playing and can't be bought. Mohar is the bought one: only the wreck of the month takes it (chapter 69), and
## until the server sells it there is none but what a test build gives. With a server set up, the true purse lies there and
## this one shows it and asks (KvPurseLine, S-24); without one this phone keeps it.

const FILE := "user://kv_purse.cfg"
const NIGHT := Vector2(60.0, 140.0)      ## Kauri: out at once … lasted, helped and beat
const FULL_NIGHTS := 12                  ## of a day; after them half
const TASKS := 7                         ## of a week
const TASKS_NEED := 4
const TASK_MOTI := 12
const STONE_MOTI := 3
const TWICE_MOTI := 10
const LEVEL_MOTI := {3: 20, 5: 20, 10: 20}
const GIFTS := [[2, "gift_2", 2], [5, "gift_5", 2], [10, "gift_10", 2], [20, "gift_20", 2]]      ## level, its name, grade: Storied. Living ones come only from the wreck of the month (D-1940)
const BOOK := 120                        ## changes remembered
const ORDERS := 400

## task → [what of KvStory.n, how many in the week]
const WEEK := {"nights": ["nights", 10], "in": ["survived", 4], "beaten": ["beaten", 8], "heads": ["heads", 5], "hits": ["shots_hit", 40], "blows": ["blows", 30], "coats": ["coats", 6], "won": ["won", 1], "long": ["seconds", 3600]}
## milestones over a whole life
const STONES := {"nights": [5, 25, 100, 250, 500], "survived": [1, 10, 25, 50, 100, 250], "beaten": [5, 25, 100, 250, 1000], "heads": [5, 25, 100, 500], "won": [1, 5, 25, 100], "best_beaten": [3, 5, 8, 12]}
const GUN_STONES := [5, 25, 50, 100, 250]      ## beaten with one gun

var file := FILE
var kauri := 0
var moti := 0
var trail := {}                           ## what the Lantern Trail gave (KvStory.owned): no chest brings it again
var mohar := 0
var wrecks := {}                          ## wreck → what lies behind its ten hatches, "gun/look,…"
var owned := {}                          ## "gun/look" → 1
var on := {}                             ## gun → look it wears
var dry := {}                            ## chest → opened since its promise was kept
var opened := {}                         ## chest → how many
var used := {}                           ## "gun/look" → nights with it (Living, chapter 67)
var woken := {}                          ## "gun/look" → "voice,flame": what is awake
var design := {}                         ## "gun/look" → its colours, 0 … 2
var gifts: Array = []                    ## what the tide will bring to your feet when you are home
var fresh := {}                          ## "gun/look" → 1: not looked at yet
var stones := {}                         ## milestones and gifts already paid
var book: Array = []                     ## [unix, why, kauri, moti, id], the newest first
var orders: Array = []
var day := 0
var day_nights := 0
var week := 0
var week_from := {}                      ## counts of the story when the week began
var week_paid := false
var id := ""                             ## its name, drawn when the server takes it over: that happens once
var told_tasks: Array = []               ## the week's tasks as the server counts them
var line: KvPurseLine                    ## null: no server, all is decided here

static var _one: KvPurse


static func kept(from := FILE) -> KvPurse:
	if from == FILE and _one:
		_one._to_server()
		return _one
	var p := KvPurse.new()
	p.read(from)
	if from == FILE:
		_one = p
		p._to_server()
	return p


func _to_server() -> void:
	if line:
		line.look()
	elif self == _one and file == FILE and KvPurseLine.wanted():
		KvPurseLine.on(self).live()


func read(from: String) -> void:
	var p := self
	file = from
	var c := ConfigFile.new()
	if c.load(from) != OK:
		c.load(from + ".new")                # the phone died between writing and renaming
	p.kauri = maxi(KvStory._int(c, "purse", "kauri", 0), 0)
	p.moti = maxi(KvStory._int(c, "purse", "moti", 0), 0)
	p.mohar = maxi(KvStory._int(c, "purse", "mohar", 0), 0)
	for k: String in ["day", "day_nights", "week"]:
		p.set(k, maxi(KvStory._int(c, "purse", k, 0), 0))
	for k: String in ["owned", "dry", "opened", "fresh", "stones", "week_from", "used", "design"]:
		(p.get(k) as Dictionary).clear()     # others hold on to it (KvStory.chests)
		(p.get(k) as Dictionary).merge(KvStory._numbers(c.get_value("purse", k, {})))
	p.week_paid = c.get_value("purse", "week_paid", false) == true
	p.id = str(c.get_value("purse", "id", ""))
	for k: String in p.owned.keys():
		if not KvSeaChests.is_look(k):
			p.owned.erase(k)
	p.on = {}
	p.woken = {}
	p.wrecks = {}
	var w: Variant = c.get_value("purse", "on", {})
	if w is Dictionary:
		for g: Variant in w:
			if g is String and w[g] is String and p.owned.has(key(g, w[g])):
				p.on[str(g)] = str(w[g])
	var awake: Variant = c.get_value("purse", "woken", {})
	if awake is Dictionary:
		for id: Variant in awake:
			if p.owned.has(str(id)):
				p.woken[str(id)] = str(awake[id])
	var ships: Variant = c.get_value("purse", "wrecks", {})
	if ships is Dictionary:
		for id: Variant in ships:
			p.wrecks[str(id)] = str(ships[id])
	for k: String in ["book", "orders", "gifts"]:
		var v: Variant = c.get_value("purse", k, [])
		p.set(k, v if v is Array else [])
	p.gifts = p.gifts.filter(func(x: Variant) -> bool: return p.owned.has(str(x)))


func save() -> bool:
	return line.keep() if line else write()


## First beside it, then in its place: a phone that dies while writing loses nothing.
func write() -> bool:
	var c := ConfigFile.new()
	for k: String in ["id", "kauri", "moti", "mohar", "wrecks", "day", "day_nights", "week", "week_paid", "week_from", "owned", "on", "dry", "opened", "fresh", "stones", "used", "woken", "design", "gifts", "book", "orders"]:
		c.set_value("purse", k, get(k))
	if c.save(file + ".new") != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(file + ".new"), ProjectSettings.globalize_path(file)) == OK


## Every change goes through here, once for each order.
func change(order: String, why: String, k: int, m: int, now := -1.0, gold := 0) -> bool:
	if order in orders or kauri + k < 0 or moti + m < 0 or mohar + gold < 0:
		return false
	kauri += k
	moti += m
	mohar += gold
	orders.push_front(order)
	orders = orders.slice(0, ORDERS)
	book.push_front([int(now if now >= 0.0 else Time.get_unix_time_from_system()), why, k, m, order, gold])
	book = book.slice(0, BOOK)
	return true


## All of it as it is now, for when it can't be written down.
func remember() -> Dictionary:
	var out := {}
	for k: String in ["kauri", "moti", "mohar", "owned", "fresh", "dry", "opened", "book", "orders"]:
		var v: Variant = get(k)
		out[k] = v.duplicate() if v is Array or v is Dictionary else v
	return out


func go_back(was: Dictionary) -> void:
	for k: String in was:
		if was[k] is Dictionary:
			(get(k) as Dictionary).assign(was[k])      # others hold on to it (KvStory.chests)
		else:
			set(k, was[k])


static func day_of(unix: float) -> int:
	return int((unix + Time.get_time_zone_from_system().bias * 60) / 86400.0)


## `d` as KvEmbers.night wants it, `story` with this night already counted. → {kauri, moti, first, tired, stones: [ids], task (finished ones), week}
func night(order: String, d: Dictionary, story: KvStory, now := -1.0, with := []) -> Dictionary:
	if line:
		return line.night(d, story, now if now >= 0.0 else Time.get_unix_time_from_system(), with)
	var out := {"gifts": [], "kauri": 0, "moti": 0, "first": false, "tired": false, "stones": [], "week": false}
	if order in orders:
		return out
	var unix := now if now >= 0.0 else Time.get_unix_time_from_system()
	var today := day_of(unix)
	if today > day:                          # a clock that was set back brings no second morning
		day = today
		day_nights = 0
	turn_week(unix, story, int(d.get("counted", 1)))
	day_nights += 1
	var much := 0.0
	if not d.get("quit", false):
		much = worth(d)
		out.first = day_nights == 1
		out.tired = day_nights > FULL_NIGHTS
		much *= 2.0 if out.first else 0.5 if out.tired else 1.0
		for gun: String in with:             # guns you really held tonight
			var id := "%s/%s" % [gun, on.get(gun, "")]
			if KvWakings.is_living(id):
				used[id] = int(used.get(id, 0)) + 1
	out.kauri = roundi(much)
	change(order, "night", out.kauri, 0, unix)
	for w: String in story.owned:            # the trail came to something that a chest had brought before
		if owned.has("wear/" + w) and not stones.has("twice_" + w):
			stones["twice_" + w] = 1
			change("twice:" + w, "twice_" + w, 0, TWICE_MOTI, unix)
			out.moti += TWICE_MOTI
	for id: String in _due(story):
		stones[id] = 1
		out.stones.append(id)
		var m := int(LEVEL_MOTI[int(id.get_slice("_", 1))]) if id.begins_with("level_") else STONE_MOTI
		change("stone:" + id, id, 0, m, unix)
		out.moti += m
	for q: Array in GIFTS:
		if story.level >= q[0] and not stones.has(q[1]):
			var there: Array = KvSeaChests.left(self)[q[2]]
			if there.is_empty():             # it comes when there is a new one
				continue
			var id: String = there[absi(hash("%s %d" % [q[1], int(unix)])) % there.size()]
			stones[q[1]] = 1
			give(id.get_slice("/", 0), id.get_slice("/", 1))
			gifts.append(id)
			out.gifts.append(id)
			change("gift:" + str(q[1]), "gift:" + id, 0, 0, unix)
	if not week_paid and tasks(story).filter(func(t: Dictionary) -> bool: return t.done).size() >= TASKS_NEED:
		week_paid = true
		change("week:%d" % week, "week", 0, TASK_MOTI, unix)
		out.moti += TASK_MOTI
		out.week = true
	return out


## Kauri of one night, before it is the first of a day or the thirteenth.
static func worth(d: Dictionary) -> float:
	return lerpf(NIGHT.x, NIGHT.y, 0.60 * clampf(float(d.get("lasted", 0.0)), 0.0, 1.0) + 0.30 * clampf(float(d.get("beaten", 0)) / 4.0, 0.0, 1.0) + 0.10 * clampf(float(d.get("helped", 0)) / 2.0, 0.0, 1.0))


## Milestones reached and not paid.
func _due(story: KvStory) -> Array:
	var all := []
	for k: String in STONES:
		for n: int in STONES[k]:
			if int(story.n.get(k, 0)) >= n:
				all.append("%s_%d" % [k, n])
	for g: String in story.arms:
		if KvGuns.is_gun(g):
			for n: int in GUN_STONES:
				if int(story.arms[g]) >= n:
					all.append("gun:%s_%d" % [g, n])
	for l: int in LEVEL_MOTI:
		if story.level >= l:
			all.append("level_%d" % l)
	return all.filter(func(id: String) -> bool: return not stones.has(id))


## Seven tasks from Monday to Sunday, the same for everybody.
func turn_week(unix: float, story: KvStory, counted := 0) -> void:
	var now := int((unix + Time.get_time_zone_from_system().bias * 60 + 3 * 86400) / (7 * 86400.0))      # 1 January 1970 was a Thursday
	if now <= week or line and line.joined():
		return
	week = now
	week_paid = false
	week_from = {}
	for t: String in WEEK:
		var k: String = WEEK[t][0]
		week_from[k] = maxi(int(story.n.get(k, 0)) - (counted if k == "nights" else 0), 0)


func tasks(story: KvStory) -> Array:
	if line and told_tasks:
		return told_tasks
	var ids := WEEK.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("week %d" % week)
	while ids.size() > TASKS:
		ids.remove_at(rng.randi() % ids.size())
	return ids.map(func(t: String) -> Dictionary:
		var k: String = WEEK[t][0]
		var need: int = WEEK[t][1]
		var got := clampi(int(story.n.get(k, 0)) - int(week_from.get(k, 0)), 0, need)
		return {"id": t, "got": got, "need": need, "done": got >= need})


# ---------------------------------------------------------------- what your guns wear

func has(gun: String, look: String) -> bool:
	return look == "" or owned.has(key(gun, look))


## What it is called in the purse. A sculpted piece goes on one part of the body, "head", and nowhere else.
static func key(gun: String, look: String) -> String:
	if gun in KvWardrobe.SLOTS:
		return "wear/" + look if KvSet.is_single(look) and KvSet.of(look).slot == gun else ""
	return gun + "/" + look


func wear(gun: String, look: String) -> bool:
	if not has(gun, look):
		return false
	if look == "":
		on.erase(gun)
	else:
		on[gun] = look
		fresh.erase(key(gun, look))
	return true


## What each gun in your hands wears, as KvGunLook.dress wants it.
func worn() -> Dictionary:
	var out := {}
	var over := [on.get("set", "")]           # a set first, single pieces lie over it
	for gun: String in on:
		if gun in KvWardrobe.SLOTS:
			over.append(on[gun])
		elif gun != "set":
			out[gun] = KvWakings.word(self, "%s/%s" % [gun, on[gun]])
	var word := KvSet.clean(",".join(over))
	if word != "":
		out["set"] = word
	return out


## In a test build there is enough to try everything, once (D-1918).
func for_testers() -> void:
	if line:                                 # a test server gives it
		return
	if not stones.has("tester"):
		stones.tester = 1
		change("tester", "tester", 8000, 400)
		save()
	if not stones.has("tester_mohar"):       # not real money: a test build has no shop
		stones.tester_mohar = 1
		change("tester_mohar", "tester", 0, 0, -1.0, 3000)
		save()


func give(gun: String, look: String) -> void:
	owned[gun + "/" + look] = 1
	fresh[gun + "/" + look] = 1
