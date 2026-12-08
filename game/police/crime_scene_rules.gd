class_name CrimeSceneRules
extends Node
## Working a crime scene (DR-058 AC6, AC7; D-1097). Each item (a casing, a print, a camera clip, dropped gear) is
## photographed (aim at it from close by for PHOTO_S) and then bagged (hold USE next to it for the type's time).
## Care decides what the item is worth to the case: bagging without gloves, skipping the photo or running over an
## item before it is bagged each take a fixed share off (CONTAMINATION). The phone only ever LOWERS quality: the city
## keeps each item's real quality and who it points to, and applies `care` as a factor. Only the scene's officer acts.

signal photographed(id: String)
signal bagged(id: String, care: float)
signal contaminated(id: String, why: String)
signal finished

const PHOTO_S := 1.0
const PHOTO_RANGE := 4.0               ## m: close enough to frame it
const BAG_RANGE := 1.4                 ## m: kneel by it
const TRAMPLE_RANGE := 1.2             ## m: running this close to an unbagged item disturbs it
const BAG_S := {"casing": 2.0, "print": 3.0, "camera": 2.5, "dropped_item": 2.0, "witness": 2.0}
const CONTAMINATION := {"no_gloves": 0.3, "no_photo": 0.1, "trampled": 0.15}

var officer: PlayerBody
var items: Array = []                  ## [{id, type, pos: Vector3, photo: bool, bagged: bool, marks: {why: true}}]
var gloves := false
var time := 0.0
var progress := {}                     ## {id, kind: "photo" | "bag", s}


func setup(who: PlayerBody, list: Array) -> void:
	officer = who
	items = []
	for it in list:
		if it is Dictionary and BAG_S.has(str(it.get("type", ""))) and it.get("pos") is Vector3 and items.size() < 40:
			items.append({"id": str(it.get("id", "")), "type": str(it.type), "pos": it.pos, "photo": false, "bagged": false, "marks": {}})


func _physics_process(dt: float) -> void:
	tick(dt)


## Gloves on or off (a button on the HUD).
func set_gloves(on: bool) -> void:
	gloves = on


## One tick (public so tests can step it).
func tick(dt: float) -> void:
	time += dt
	if officer == null or not officer.is_alive() or done():
		progress = {}
		return
	var at := officer.global_position
	if officer.is_sprinting:
		for it in items:
			if not it.bagged and _flat(at, it.pos) <= TRAMPLE_RANGE:
				_mark(it, "trampled")
	var want := _action()
	if want.is_empty():
		progress = {}
		return
	if progress.get("id", "") != want.id or progress.get("kind", "") != want.kind:
		progress = {"id": want.id, "kind": want.kind, "s": 0.0}
	progress.s += dt
	var it: Dictionary = item(want.id)
	if want.kind == "photo" and progress.s >= PHOTO_S:
		it.photo = true
		progress = {}
		photographed.emit(it.id)
	elif want.kind == "bag" and progress.s >= float(BAG_S[it.type]):
		if not gloves:
			_mark(it, "no_gloves")
		if not it.photo:
			_mark(it, "no_photo")
		it.bagged = true
		progress = {}
		bagged.emit(it.id, care(it))
		if done():
			finished.emit()


## What the officer is doing this tick: photographing (aiming at an item in range) or bagging (USE held beside one).
func _action() -> Dictionary:
	var at := officer.global_position
	if officer.interact_held:
		var best := nearest(at, BAG_RANGE)
		if not best.is_empty():
			return {"id": best.id, "kind": "bag"}
	if officer.is_ads:
		var eye := officer.eye_position()
		var look := officer.aim_direction()
		for it in items:
			if it.bagged or it.photo or _flat(at, it.pos) > PHOTO_RANGE:
				continue
			var to: Vector3 = (it.pos + Vector3(0, 0.1, 0)) - eye
			if look.angle_to(to) <= deg_to_rad(12.0):
				return {"id": it.id, "kind": "photo"}
	return {}


## The closest unbagged item within `reach` of `at`, or {}.
func nearest(at: Vector3, reach: float) -> Dictionary:
	var best := {}
	for it in items:
		if not it.bagged and _flat(at, it.pos) <= reach and (best.is_empty() or _flat(at, it.pos) < _flat(at, best.pos)):
			best = it
	return best


func item(id: String) -> Dictionary:
	for it in items:
		if it.id == id:
			return it
	return {}


func done() -> bool:
	return not items.is_empty() and items.all(func(it: Dictionary) -> bool: return it.bagged)


func bagged_count() -> int:
	return items.filter(func(it: Dictionary) -> bool: return it.bagged).size()


## 0.1–1: the share of the item's quality that survived how it was handled.
static func care(it: Dictionary) -> float:
	var c := 1.0
	for why in it.get("marks", {}):
		c -= float(CONTAMINATION.get(why, 0.0))
	return clampf(c, 0.1, 1.0)


## What goes to the city: [{id, care}] for bagged items.
func report() -> Array:
	var out := []
	for it in items:
		if it.bagged:
			out.append({"id": it.id, "care": snappedf(care(it), 0.01)})
	return out


func _mark(it: Dictionary, why: String) -> void:
	if it.marks.has(why):
		return
	it.marks[why] = true
	contaminated.emit(it.id, why)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
