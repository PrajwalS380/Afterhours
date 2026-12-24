class_name KvCorner
extends Node3D
## A dry corner (piece 18, chapter 9): sit down out of the rain, get dry, let the night go on. It's yours then: a light of
## your own, and you wake up there. After two nights it's a claim that stays.

const FAST := 8.0                        ## the night goes this much faster while you rest
const NIGHTS := 2
const IN := 0.4                          ## m, how far out of the marked place still counts

signal used(at: Vector3, sits: bool)       ## for the server: warm there, dry there
signal claimed(id: String)

var lane: KvLane
var walker: KvWalker
var say: Object                          ## has line(who, text)
var file := "user://kv_corner.json"
var places: Array = []                   ## the marks "dry" outside your room
var sitting := ""                        ## id of the corner you rest in
var mine := ""
var nights := 0
var _beckons := ""                       ## a corner nobody has, where somebody left a light for you
var _used := false                       ## rested here this night
var _still := 0.0
var _light: Node3D


func _ready() -> void:
	for m: Dictionary in lane.plan.marks:
		if m.mark.kind == "dry" and not str(m.mark.id).begins_with("N3/"):
			places.append(of_mark(m))
	walker.screen.hand.done.connect(func(o: Dictionary) -> void:
		if str(o.id).begins_with("corner/"):
			sit(str(o.id).trim_prefix("corner/")))
	_read()
	_shine()


## The corner a point lies in, {} = none.
func at(p: Vector3) -> Dictionary:
	for c: Dictionary in places:
		var gap: Vector3 = p - c.at
		var side: Vector3 = (c.out as Vector3).cross(Vector3.UP)
		if absf(gap.dot(side)) < c.wide * 0.5 + IN and absf(gap.dot(c.out)) < c.deep * 0.5 + IN and absf(gap.y) < 1.0:
			return c
	return {}


func options() -> Array:
	if sitting != "":
		return []
	var c := at(walker.body.global_position)
	return [] if c.is_empty() else [{"id": "corner/" + c.id, "at": walker.body.global_position + Vector3(0, 0.6, 0), "verb": "sit", "reach": 1.6}]


func sit(id: String) -> void:
	var c: Array = places.filter(func(p: Dictionary) -> bool: return p.id == id)
	if c.is_empty() or sitting != "":
		return
	sitting = id
	_still = 0.0
	walker.rest = true
	walker.needs_speed = FAST
	walker.facing = atan2(c[0].out.x, c[0].out.z)
	if mine != id:
		mine = id
		nights = 0
		say.line("", tr("Dry. Nobody comes here. Yours tonight."), true, ["home"])
		claimed.emit(id)
		_shine()
	_used = true
	used.emit(c[0].at, true)
	_write()


func stand() -> void:
	if sitting != "":
		used.emit(_place(sitting).at, false)
	sitting = ""
	walker.rest = false
	walker.needs_speed = 1.0


## The night is over. Where you wake: in your corner when you used it, otherwise {} (your room).
func next_night() -> Dictionary:
	stand()
	if mine == "" or not _used:
		return {}
	_used = false
	nights += 1
	_write()
	_shine()
	return _place(mine)


func woke() -> void:
	if nights == NIGHTS:
		say.line("", tr("Two nights. It's yours now."), true, ["home", "yes"])


## Out cold: the nearest dry place, your room counts too.
func nearest(p: Vector3, room: Vector3) -> Vector3:
	var best := room
	for c: Dictionary in places:
		if p.distance_to(c.at) < p.distance_to(best):
			best = c.at
	return best


func _place(id: String) -> Dictionary:
	for c: Dictionary in places:
		if c.id == id:
			return c
	return {}


func _physics_process(dt: float) -> void:
	if sitting != "":
		_still += dt
		if _still > 0.6 and walker.screen.move.length() > 0.3:       # the thumb gets you up
			stand()


static func candle(c: Dictionary) -> Vector3:
	return c.at + (c.out as Vector3).cross(Vector3.UP) * (c.wide * 0.5 - 0.25) - c.out * (c.deep * 0.5 - 0.3)


static func of_mark(m: Dictionary) -> Dictionary:
	return {"id": m.mark.id, "at": Vector3(m.at[0], m.at[1], m.at[2]), "out": Vector3(m.out[0], m.out[1], m.out[2]), "wide": m.mark.width, "deep": m.mark.depth}


## You've seen the city and it rains: the nearest dry corner shows itself by a small light.
func beckon(from: Vector3) -> void:
	if mine != "" or places.is_empty():
		return
	var best: Dictionary = places[0]
	for c: Dictionary in places:
		if from.distance_to(c.at) < from.distance_to(best.at):
			best = c
	_beckons = best.id
	_shine()


## A candle in a tin the first night, a lantern once it's a claim.
func _shine() -> void:
	if _light:
		_light.queue_free()
		_light = null
	var c := _place(mine if mine != "" else _beckons)
	if c.is_empty():
		return
	_light = Node3D.new()
	add_child(_light)
	_light.global_position = candle(c)
	if mine != "":
		_light.add_to_group("kv_fire")
	var claim := nights >= NIGHTS or mine == ""
	var o := OmniLight3D.new()
	o.light_color = KvLane.WARM
	o.light_energy = 1.6 if claim else 0.9
	o.omni_range = 7.0 if claim else 4.5
	o.position.y = 0.45 if claim else 0.22
	o.add_to_group("kv_scene_light")
	_light.add_child(o)
	var tin := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.055
	m.bottom_radius = 0.05
	m.height = 0.34 if claim else 0.12
	m.radial_segments = 20
	tin.mesh = m
	tin.position.y = m.height * 0.5
	tin.material_override = KvSurfaces.material("rusted_tin", true)
	_light.add_child(tin)
	var flame := MeshInstance3D.new()
	var f := SphereMesh.new()
	f.radius = 0.011
	f.height = 0.045
	flame.mesh = f
	flame.position.y = m.height + 0.022
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.78, 0.42)
	flame.material_override = hot
	_light.add_child(flame)
	if mine == "":                           # seen from the edge, 15 m away
		var glow := MeshInstance3D.new()
		glow.mesh = KvFire.halo(2.6)
		glow.position.y = m.height
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_light.add_child(glow)


func _read() -> void:
	var j := JSON.new()
	if FileAccess.file_exists(file) and j.parse(FileAccess.get_file_as_string(file)) == OK and j.data is Dictionary:
		var id := str(j.data.get("mine", ""))
		if not _place(id).is_empty():
			mine = id
			nights = clampi(int(KvNeeds._number(j.data, "nights", 0.0)), 0, 9999)
			_used = j.data.get("used", false) == true


func _write() -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"mine": mine, "nights": nights, "used": _used}))
