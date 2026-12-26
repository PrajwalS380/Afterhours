class_name KvVisit
extends Node3D
## The Armoury as a room's mode (chapter 66, K-50): no foes, no clock. Everything lies on the tables, on the wall and on the
## stones: take it, look at it from all sides, shoot with it. The hall stands high above the lane of the same night, so the
## buttons, the guns, the voices and the line of the server are the ones everybody knows (D-1930).

const P := preload("res://game/kv/world/armoury/kv_armoury_plan.gd")
const AT := Vector3(50, 150, 0)          ## m: nothing of the lane is near here, and it still fits a message (± 327 m)
const REACH := 1.7
static var LIVING: Array = KvLiving.KINDS.keys().slice(0, 8)      ## on the eight stones, one after the other
const NEAR_HIT := 0.9                    ## m: somebody else's ball belongs to the straw it lands beside

var night: KvSurviveNight
var hall: KvArmoury                      ## null on the server: there only its walls stand
var looks := {}                          ## place → look
var guns := {}                           ## place → [gun, what is on it]


static func of(night_: KvSurviveNight, seen: bool) -> KvVisit:
	var v := KvVisit.new()
	v.name = "Visit"
	v.night = night_
	v.position = AT
	v._list()
	if seen:
		v.hall = KvArmoury.new()
	return v


## The same list everywhere: a phone says a place, the server knows what lies there.
func _list() -> void:
	for k: String in P.GUNS:
		guns["gun/" + k] = [k, 0]
		looks["gun/" + k] = ""
		for id: String in KvGunLook.TRADES:
			if KvGunLook.TRADES[id].gun == k:
				guns["trade/" + k] = [k, 0]
				looks["trade/" + k] = id
	var i := 0
	for list: Dictionary in [KvGunLook.PAINTED, KvGunLook.CARVED, KvGunLook.TURNING]:
		for id: String in list:
			guns["look/%d" % i] = [KvArmoury.WALL[i % KvArmoury.WALL.size()], 0]
			looks["look/%d" % i] = id
			i += 1
	i = 0
	for k: String in ["vesper", "bagula", "kestrel", "longshot"]:
		for x: int in [KvGun.LONG_MAG, KvGun.QUICK_MAG]:
			guns["part/%d" % i] = [k, x]
			looks["part/%d" % i] = ""
			i += 1
	for n in LIVING.size():
		guns["living/%d" % n] = [KvLiving.KINDS[LIVING[n]].gun, 0]
		looks["living/%d" % n] = "%s|%s|0" % [LIVING[n], ",".join(KvLiving.POWERS)]


func _ready() -> void:
	if hall == null:
		var body := StaticBody3D.new()
		body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
		for b: Array in P.blocks():
			var s := CollisionShape3D.new()
			s.shape = BoxShape3D.new()
			s.shape.size = b[2] - b[1]
			s.position = (b[1] + b[2]) * 0.5
			body.add_child(s)
		add_child(body)
		return
	add_child(hall)
	hall.lay_all()
	for n in LIVING.size():
		hall.lay("living/%d" % n, _on_stone(n))
	night.fired.connect(_fired)
	_only_the_hall()


## A Living gun over its nest.
func _on_stone(n: int) -> Node3D:
	var all := Node3D.new()
	all.add_child(KvGunLook.nest(LIVING[n], 0))
	var g := KvGunShape.held(str(guns["living/%d" % n][0]))
	KvGunLook.dress(g, looks["living/%d" % n])
	g.transform = Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP).rotated(Vector3.UP, 0.35), Vector3(-0.12, 0.62, 0.0))
	all.add_child(g)
	return all


## The lane, its weather and its lamps aren't drawn while you're up here.
func _only_the_hall() -> void:
	var w := night.walker
	w.look.looks = w.look.looks.duplicate()      # what you try on here isn't yours
	for n: Node3D in [night.lane, night.far, night.rain, night.wet, night.fog, night.storm, night.stopped, night.shelters, night.hall, night.clothes, night.arms, night.crates, night.flood, night._moon]:
		n.visible = false
	for n: Node in [night.rain, night.fog, night.storm]:
		n.process_mode = Node.PROCESS_MODE_DISABLED
	night.guns.cover = null
	night.guns.lamps = null
	for c: Node in night.find_children("*", "WorldEnvironment", true, false):
		night._air = KvArmoury.environment()
		(c as WorldEnvironment).environment = night._air
	w.sheltered = func(_p: Dictionary) -> Dictionary: return {"roof": 1.0, "walls": 1.0, "fire": 1.0}


static func start(i: int) -> Vector3:
	return AT + P.start(posmod(i, 10)).origin + Vector3(0, 0.05, 0)


func seconds() -> float:
	return night.room.m.t


func _physics_process(_dt: float) -> void:
	if hall:
		hall.go(seconds())
		night.walker.needs.warmth = 100.0
		night.walker.needs.wet = 0.0
	for who: String in night.rules.people:   # nobody runs out of rounds here
		var g: KvGun = night.fists_of(who).gun if who == "me" or night.others.has(who) else null
		if g and g.spare < 60:
			g.spare = 60


func _process(_dt: float) -> void:
	if hall:
		hall.look_from(to_local(night.walker.eye.global_position), Graphics.tier)


# ---------------------------------------------------------------- what lies there

func spot(place: String) -> Vector3:
	return to_global(P.spot(place, guns[place][0]).origin)


func options() -> Array:
	var out := []
	var me := night.walker.body.global_position
	for place: String in guns:
		var at := spot(place)
		if at.distance_squared_to(me) < 9.0:
			out.append({"id": "hall/" + place, "at": at, "verb": "take", "reach": REACH, "hold": 0.2, "first": 1})
	return out


## Whoever may take it holds it at once; it stays lying there too. On a phone in a shared hall only its look is put on: the
## gun itself comes from the server.
func take(who: String, id: String) -> bool:
	var place := id.trim_prefix("hall/")
	if not guns.has(place):
		return false
	var gun: String = guns[place][0]
	if who == "me":
		night.walker.look.looks[gun] = looks[place]
		if night.link and night.fists.arm != gun:
			return true
	elif night.others[who] is KvGuest:
		(night.others[who] as KvGuest).looks[gun] = looks[place]
	var f := night.fists_of(who)
	f.stop()
	night._take_in_hand(who, gun, KvGun.holds_of(gun, guns[place][1]), 60, guns[place][1])
	night.holds.emit(who)
	return true


# ---------------------------------------------------------------- shot at

## For whoever works out a shot: the people of straw, as they stand now.
func people() -> Array:
	var out := []
	for i in P.STRAW.size():
		var at := to_global(P.straw_at(i, seconds())[0])
		out.append(["straw/%d" % i, at, at + Vector3(0, P.TALL, 0)])
	return out


func _fired(_who: String, kind: String, from: Vector3, way: Vector3, hits: Array) -> void:
	var much := {}
	for h: Dictionary in hits:
		var who := str(h.get("who", ""))
		if who.begins_with("straw/"):
			var o: Array = much.get(who, [0.0, h])
			o[0] += KvGuns.hurts(kind, h.part, h.far) * float(h.get("left", 1.0))
			much[who] = o
	for who: String in much:
		var h: Dictionary = much[who][1]
		hall.hit(who, to_local(h.at), way, h.part, much[who][0])
	_plate(from, hits, way)


func _plate(from: Vector3, hits: Array, way: Vector3) -> void:
	for h: Dictionary in hits.slice(0, 1):
		var i := hall.plate(to_local(from), to_local(h.at) + way * 0.05)
		if i >= 0:
			hall.hit("plate/%d" % i, to_local(h.at), way, "", 0.0)


## Somebody else's shot, as the server told it: where it ended, not what it met.
func seen(kind: String, from: Vector3, way: Vector3, hits: Array) -> void:
	if hall == null:
		return
	for h: Dictionary in hits.slice(0, 1):
		for s: Array in people():
			var near := Geometry3D.get_closest_point_to_segment(h.at, s[1], s[2])
			if not h.wall and near.distance_to(h.at) < NEAR_HIT:
				var part := "head" if h.at.y > s[2].y - 0.28 else "legs" if h.at.y < s[1].y + 0.75 else "body"
				hall.hit(s[0], to_local(h.at), way, part, KvGuns.hurts(kind, part, h.far))
				return
	_plate(from, hits, way)
