class_name KvWarm
## Everything is slow the first time and quick from then on: a gun's mesh, a bandage, a folded coat, 4 to 40 ms each. A server
## makes each of them once before anybody is there. Otherwise the whole night stood still when the first crate was opened.

static var _done := false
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
	for who: String in KvSurvivor.BODIES:
		_bodies.append(load(KvBody.DIR + who + ".glb"))
	return made.size() + 3 + _bodies.size()
