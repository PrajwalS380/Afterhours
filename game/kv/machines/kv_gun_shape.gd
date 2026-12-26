class_name KvGunShape
extends MeshInstance3D
## One of the 14 guns, as a hand of this game holds it (K-48): the origin lies in the web of the hand, y runs to the muzzle and z
## looks up, as in KvGuns.KINDS. Everything that moves in truth moves.
##   var gun := KvGunShape.make("kestrel", "near")      # near: your own eye, middle: in a hand, far: from 15 m
##   gun.move_parts(open, turned, wait, kick)           # the same numbers as KvGuns.move_parts
##   gun.load_with(12, true)                            # what isn't there can't be seen
##   gun.magazine("long")                               # "", "long", "quick": the found part is seen on the gun
##   KvGunShape.numbers("kestrel")                      # muzzle, sight, palm, fore, port, long – for KvGuns.KINDS

const IS := {"revolver": "old_six", "vesper": "vesper_9", "bagula": "bagula", "khatmal": "khatmal", "kestrel": "kestrel", "shikra": "shikra", "rifle": "ridge_rifle",
	"longshot": "longshot", "longeye": "long_eye", "shotgun": "two_doors", "breaker": "breaker", "winch": "winch", "bow": "spring_bow", "lamplighter": "lamplighter"}
const TURN := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))      ## from the maker's places (y up, muzzle to -z)
const FAR := 15.0                                        ## m
const LEAVES := 9                                        ## pieces of each half of the bow

const NEAR := 0.9                                        ## m from the eye: it's your own
const LOOKS := 0.25                                      ## s between two looks at how far the eye is
static var _kept := {}                                   ## all three levels of what was once made: no waiting for the disk while people play

var kind := ""
var shape: KvMachine
var tale: KvGunTale                                      ## what a look of a trade brought with it
var living: KvLiving                                     ## the sculpted body of a Living gun (K-51)
var by_itself := false                                   ## it chooses near, middle and far by where the camera is
var _loose: Loose
var _next := 0.0
var _shown := Vector2i(-1, -1)


## What the left hand takes hold of: KvGun puts "Magazine" where the hand is, and the magazine in the skeleton goes there.
class Loose extends MeshInstance3D:
	var of: KvMachine
	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and of:
			var b: int = of.parts.magazine
			of.skeleton.set_bone_pose_position(b, of.skeleton.get_bone_rest(b).origin + TURN.inverse() * position)
			var p: Dictionary = of.told.parts[b]
			of.share.magazine = (TURN.inverse() * position).dot(KvMachine._v(p.axis)) / float(p.hi)      # 1: all the way out


## The one KvGuns.make gives to hands, floors and crates. `x`: KvGun.LONG_MAG, KvGun.QUICK_MAG.
static func held(kind_: String, x := 0) -> KvGunShape:
	if not _kept.has(kind_):
		_kept[kind_] = ["near", "middle", "far"].map(func(l: String) -> Mesh: return load(KvMachine.DIR + "shapes/%s_%s.res" % [IS[kind_], l]))
	var g := make(kind_, "middle")
	g.by_itself = true
	g.magazine("", bool(x & KvGun.LONG_MAG), bool(x & KvGun.QUICK_MAG))
	return g


static func make(kind_: String, level := "middle") -> KvGunShape:
	var g := KvGunShape.new()
	g.kind = kind_
	g.name = kind_
	g.shape = KvMachine.make(IS[kind_], level)
	g.shape.transform.basis = TURN
	g.add_child(g.shape)
	if g.shape.parts.has("magazine"):
		g._loose = Loose.new()
		g._loose.name = "Magazine"
		var b := _magazine_box(g.shape)
		var line := []                                     # never drawn: a line from corner to corner says how big it is, for the hand
		line.resize(Mesh.ARRAY_MAX)
		line[Mesh.ARRAY_VERTEX] = PackedVector3Array([b.position, b.end])
		var box := ArrayMesh.new()
		box.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, line)
		g._loose.mesh = box
		g._loose.visible = false
		g._loose.of = g.shape
		g._loose.set_notify_local_transform(true)
		g.add_child(g._loose)
	g.magazine("")
	return g


## Where the cartridges lie, there the magazine is.
static func _magazine_box(m: KvMachine) -> AABB:
	var home := KvMachine._v(m.told.parts[m.parts.magazine].at)
	var b := AABB(TURN * home, Vector3.ZERO)
	for i in range(1, m.capacity() + 1):
		b = b.expand(TURN * KvMachine._v(m.told.parts[m.parts["round_%d" % i]].at))
	return b.grow(0.055 if m.told == KvMachine.table().winch else 0.012)


func _process(dt: float) -> void:
	if not by_itself:
		set_process(false)
		return
	_next -= dt
	if _next > 0.0 or not is_inside_tree():
		return
	_next = LOOKS
	var eye := get_viewport().get_camera_3d()
	if eye:
		var m := eye.global_position.distance_to(global_position)
		set_level(level_for(m < NEAR, m, shape.level_now))
	var body := get_parent() as KvBody
	if body and absf(body._wet - shape.wetness) > 0.02:      # as wet as who carries it
		wet(body._wet)


## A gun shows what is in it. The six on the Breaker's side are what is left in the pocket.
func shows(rounds: int, spare: int) -> void:
	var now := Vector2i(spare if kind == "breaker" else rounds, rounds)
	if now != _shown:
		_shown = now
		load_with(now.x, rounds > 0)
	if tale:
		tale.left(rounds / maxf(float(KvGuns.KINDS[kind].holds), 1.0))
	if living:
		living.left(rounds / maxf(float(KvGuns.KINDS[kind].holds), 1.0))


static func level_for(own_eye: bool, metres: float, now := "") -> String:
	return "near" if own_eye else "far" if metres > FAR - (1.0 if now == "far" else 0.0) else "middle"


## Where things are at rest, in the hand's frame, in metres.
static func numbers(kind_: String) -> Dictionary:
	var g := make(kind_, "far")
	var to := func(mark: String) -> Vector3: return TURN * g.shape.place(mark).origin
	var out := {"muzzle": to.call("muzzle"), "sight": (to.call("sight_back") as Vector3).z, "port": to.call("port") if g.shape.told.marks.has("port") else to.call("muzzle"),
		"palm": TURN * g.shape.grip(0).origin, "fore": TURN * g.shape.grip(1).origin, "long": g.shape.told.long, "kg": g.shape.told.kg}
	g.free()
	return out


## A marked place now, in the hand's frame: "muzzle", "port", "trigger", "sight_front" …
func place(mark: String) -> Vector3:
	return TURN * shape.place(mark).origin


func set_level(level: String) -> void:
	shape.set_level_once(level)
	if tale:
		tale.level(level)
	if living:
		living.set_level(level)


func load_with(rounds: int, chamber := true, spent := 0) -> void:
	shape.load_with(rounds, chamber, spent)


func wet(much: float) -> void:
	shape.wet(much)
	if tale:
		tale.it.wet(much)


func weather(snow := 0.0, soot := 0.0, worn := 0.5) -> void:
	shape.weather(snow, soot, 0.0 if living else worn)                        # a Living gun is always clean
	if tale:
		tale.it.weather(snow, soot, worn)
	if living:
		living.weather(snow)


func magazine(which: String, long_ := false, quick := false) -> void:
	var on := {"long": which == "long" or long_, "quick": which == "quick" or quick}
	for p: String in on:
		if shape.parts.has("magazine_%s_off" % p):
			shape.show_part("magazine_%s_off" % p, on[p])
	if _loose and on.quick != _loose.has_node("Loop"):       # KvGun and its tests ask for it by this name
		if on.quick:
			var l := Node3D.new()
			l.name = "Loop"
			_loose.add_child(l)
		else:
			_loose.get_node("Loop").free()


func _to(part: String, much: float) -> void:
	if shape.parts.has(part):
		shape.move(part, much)


## `open` 0 … 1: loading. `turned`: rad of the drum. `wait` 1 … 0: since the last shot. `kick` 0 … 1. `pull`: how far the finger is.
func move_parts(open: float, turned: float, wait: float, kick: float, pull := -1.0) -> void:
	if tale:
		tale.gun_moved(open, wait, kick)
	if living:
		living.gun_moved(open, wait, kick)
	var cycle := maxf(sin(PI * clampf((1.0 - wait) * 3.0, 0.0, 1.0)), 0.0) if wait > 0.0 else 0.0      # back and home in a third of the time
	_to("trigger", pull if pull >= 0.0 else clampf(kick * 1.4, 0.0, 1.0))
	match kind:
		"revolver":
			_to("crane", smoothstep(0.0, 0.8, open))
			_to("cylinder", fposmod(turned / TAU, 1.0))
			_to("hammer", wait * (1.0 - clampf(kick * 1.2 - 0.6, 0.0, 1.0)))
		"vesper":
			_to("slide", maxf(cycle, smoothstep(0.75, 1.0, open)))
			_to("barrel", maxf(cycle, smoothstep(0.75, 1.0, open)))
			_to("hammer", 1.0 if wait > 0.0 or open > 0.0 else 0.0)
			_magazine_out(open)
		"rifle", "longeye":
			var k := maxf(open, KvGuns.bolt(wait))
			_to("bolt_turn", clampf(k * 4.0, 0.0, 1.0))
			_to("bolt", clampf((k - 0.25) / 0.75, 0.0, 1.0))
		"shotgun":
			_to("lever", clampf(open * 5.0, 0.0, 1.0) * (1.0 - smoothstep(0.5, 0.9, open)))
			_to("barrels", smoothstep(0.1, 1.0, open))
		"breaker":
			var k := KvGuns.bolt(wait)                         # the hand pumps after the shot, as KvGun moves it
			_to("pump", k)
			_to("slide", clampf(k * 1.15 - 0.15, 0.0, 1.0))
		"winch":
			_to("lid", smoothstep(0.0, 0.35, open))
			_magazine_out(clampf(open * 1.5 - 0.5, 0.0, 1.0))
			_to("slide", cycle)
		"lamplighter":
			_to("barrels", smoothstep(0.0, 1.0, open))
			_to("hammer", maxf(open, 1.0 - clampf(kick * 3.0, 0.0, 1.0) if wait > 0.0 else 0.0))
			_to("round_1", smoothstep(0.7, 1.0, open))
		"bow":
			draw(1.0 - wait if wait > 0.0 else 0.0)
		_:
			_to("slide", maxf(cycle, smoothstep(0.8, 1.0, open)))
			_magazine_out(open)


func _magazine_out(open: float) -> void:
	if _loose:
		var p: Dictionary = shape.told.parts[shape.parts.magazine]
		_loose.position = TURN * KvMachine._v(p.axis) * float(p.hi) * smoothstep(0.0, 1.0, open) * 0.7


## Shikra, Kestrel, Khatmal: 0 one shot, 1 many.
func switch_to(many: bool) -> void:
	_to("switch", 1.0 if many else 0.0)


## The Winch lies on its own legs. 0 folded … 1 out.
func legs(out: float) -> void:
	_to("leg_1", out)
	_to("leg_2", out)


## The bow: the leaves bend, the wire runs from wheel to finger, the arrow goes back with it. → where the fingers are.
func draw(much: float) -> Vector3:
	if kind != "bow":
		return Vector3.ZERO
	var s := shape.skeleton
	var a := clampf(much, 0.0, 1.0)
	var tips := {}
	for nm: String in ["up", "low"]:
		var t := Transform3D.IDENTITY
		for i in LEAVES:
			shape.move("%s_%d" % [nm, i], a)
			t *= s.get_bone_pose(shape.parts["%s_%d" % [nm, i]])
		var last: int = shape.parts["%s_%d" % [nm, LEAVES - 1]]
		var wire: int = shape.parts["wire_" + nm]
		var from_last := KvMachine._v(shape.told.parts[wire].at) - KvMachine._v(shape.told.parts[last].at)
		tips[nm] = t * from_last
	var rest := KvMachine._v(shape.told.marks.string[0].at)
	var back := 0.0
	for nm: String in tips:                                   # the wire doesn't get longer: how far back does it reach?
		var home := KvMachine._v(shape.told.parts[shape.parts["wire_" + nm]].at)
		var tall: float = absf((tips[nm] as Vector3).y - rest.y)
		back += ((tips[nm] as Vector3).z + sqrt(maxf((home.y - rest.y) ** 2 - tall * tall, 0.0))) * 0.5
	var nock := Vector3(0.0, rest.y, maxf(back, rest.z))
	for nm: String in tips:
		var i: int = shape.parts["wire_" + nm]
		var home := KvMachine._v(shape.told.parts[i].at)
		var was := rest - home
		var now: Vector3 = nock - tips[nm]
		s.set_bone_pose_position(i, tips[nm])
		s.set_bone_pose_rotation(i, Quaternion(was.normalized(), now.normalized()))
		s.set_bone_pose_scale(i, Vector3(1.0, now.length() / was.length(), 1.0))
	shape.move("arrow", (nock.z - rest.z) / float(shape.told.parts[shape.parts.arrow].hi))
	return TURN * nock
