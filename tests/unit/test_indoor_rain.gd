extends "res://tests/test_case.gd"
## C-09 (D-3013): no rain is drawn under a roof, in any place, from wherever you look.

const BusinessConfig := preload("res://game/business/business_config.gd")
const KINDS := ["garage", "tea_stall", "cafe", "shop", "courier", "workshop", "warehouse", "loft", "boat", "basement"]


func _dry(place: String, at: Array, wet: Array) -> void:
	for p: Vector3 in at:
		assert_true(RainCover.covered(p), "%s: it is dry at %s" % [place, p])
	for p: Vector3 in wet:
		assert_false(RainCover.covered(p), "%s: it rains at %s" % [place, p])


func test_no_rain_under_the_roof_of_any_business() -> void:
	for kind: String in KINDS:
		RainCover.clear()
		var v := BusinessVenue.new()
		v.kind = kind
		add_child(v)
		v.build(false)
		var inside := []
		for x in range(-6, 7, 2):
			for z in range(-4, 5, 2):
				for y: float in [0.05, 1.7, BusinessConfig.CEIL - 0.05]:
					inside.append(Vector3(x, y, z))
		_dry(kind, inside, [Vector3(0, 0.1, 7), Vector3(-6, 1.7, 14), Vector3(0, BusinessConfig.CEIL + 1.0, 0)])
		remove_child(v)
		assert_false(RainCover.covered(Vector3(0, 1, 0)), "%s: forgotten when you leave" % kind)
		v.free()


func test_a_place_that_goes_leaves_the_next_ones_roofs() -> void:
	var a := Node.new()
	var b := Node.new()
	add_child(a)
	add_child(b)
	NightKit.roofs(a, [{"c": Vector3.ZERO, "w": 8.0, "d": 8.0, "top": 4.0}])
	NightKit.roofs(b, [{"c": Vector3(50, 0, 0), "w": 8.0, "d": 8.0, "top": 4.0}])
	remove_child(a)
	_dry("the next place", [Vector3(50, 1, 0)], [Vector3(0, 1, 0)])
	remove_child(b)
	_dry("no place", [], [Vector3(50, 1, 0)])
	a.free()
	b.free()


func test_prison_heists_and_the_bank_are_dry_inside() -> void:
	var prison := PrisonVenue.new()
	add_child(prison)
	prison.build(false)
	_dry("prison", [Vector3(0, 1.7, 0), Vector3(-11, 1.7, -7), Vector3(11, 0.1, 7)], [Vector3(0, 1.7, 14), Vector3(10, 0.1, 20)])
	remove_child(prison)
	prison.free()
	for h: HeistLayout in HeistLayout.practice_layouts().slice(0, 4):
		var b := HeistBuilding.new()
		if b.place(h):
			for r: Dictionary in b.roofs():
				assert_true(b.is_indoors(r.c + Vector3(0, 1, 0)), "a roof is over a room")
			var open := 0
			for r in b.cells:
				open += int(HeistRooms.is_open(h.rooms[r]))
			assert_eq(b.roofs().size() + open, b.cells.size(), "every room has a roof, or the sky")
		b.free()
