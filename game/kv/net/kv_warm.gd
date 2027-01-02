class_name KvWarm
## Everything is slow the first time and quick from then on: a gun's mesh, a bandage, a folded coat, 4 to 40 ms each. A server
## makes each of them once before anybody is there. Otherwise the whole night stood still when the first crate was opened.

## A phone has no time for that before the night, so it begins the slowest of them on a second thread while the night is built
## (LooseJobs, D-2012). Whoever needs one that isn't ready waits for the rest of it, and never makes it twice.

static var _done := false
static var _jobs := {}                   ## name → [LooseJobs id, [what came out]]
static var _bodies: Array[Resource] = []     ## kept, or each is read from the disk again when its last one has gone


## Gives how many things it made. A second call does nothing.
static func up() -> int:
	if _done:
		return 0
	_done = true
	var made: Array[Node] = []
	for k: String in KvGuns.KINDS:
		made.append(KvArms.make(k))
	for k: String in KvArms.LONG:
		if not KvGuns.is_gun(k):
			made.append(KvArms.make(k))
	for k: String in KvSupplies.KINDS:
		made.append(KvSupplies.make(k))
	made.append(KvThings.make("bandage"))
	for k: String in KvClothes.KEEPS:
		if k != "":
			for how: String in ["folded", "hung"]:
				made.append(KvPieceShapes.thing(k, how))
	for n in made:
		n.free()
	for what: String in ["creak", "off", "land"]:
		KvCrates.sound(what)
	KvMotion.ready()
	for who: String in KvSurvivor.BODIES:
		_bodies.append(load(KvBody.DIR + who + ".glb"))
	return made.size() + 3 + _bodies.size()


## The phone's way: nothing here makes anybody wait.
static func soon(plan: KvLanePlan) -> void:
	drop("hiding")                           # the last night's, if nobody fought in it
	begin("hiding", KvHiding.new.bind(plan))
	for what: String in ["off", "creak", "land"]:
		if not KvCrates._bank.has(what):
			begin("crate/" + what, KvCrates._make.bind(what))
	for which: String in [KvMotion.FREE, KvMotion.RIFLE, KvMotion.LOW]:
		if not KvMotion._books.has(which):
			begin("motion/" + which, KvMotion._fetch.bind(which))


## `make` runs on another thread: it may read, but must not change anything others use.
static func begin(name_: String, make: Callable) -> void:
	if _jobs.has(name_):
		return
	var out := []
	_jobs[name_] = [LooseJobs.start(func() -> void: out.append(make.call()), name_), out]


## What came out of it; made here and now if nobody has begun it.
static func got(name_: String, make: Callable) -> Variant:
	if not _jobs.has(name_):
		return make.call()
	var job: Array = _jobs[name_]
	_jobs.erase(name_)
	LooseJobs.take(job[0])
	return job[1][0]


static func drop(name_: String) -> void:
	if _jobs.has(name_):
		LooseJobs.take(_jobs[name_][0])
		_jobs.erase(name_)
