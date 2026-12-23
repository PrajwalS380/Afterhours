extends RefCounted
## Rukmini's house (chapter 46) as marks, for the test and the picture of K-03. Only a stand-in: the house maker (K-06)
## makes the real one. x to the right, y up from the shop floor, z towards the lane; the front wall is at z 0, the back at -9.

static func marks() -> Array:
	return [
		_m([1.9, 0, 0], [0, 0, 1], {"kind": "door", "id": "N4/door/1", "width": 3.1, "height": 2.2, "hinge": "up", "opens": "none", "lock": 1, "to": "lane", "surface": "metal_sheet", "noise_db": 66}),
		_m([4.6, 0, -9], [0, 0, -1], {"kind": "door", "id": "N4/door/2", "width": 0.8, "height": 2.0, "hinge": "left", "opens": "in", "lock": 2, "to": "court", "surface": "wood"}),
		_m([1.9, 0, 0.6], [0, 0, 1], {"kind": "way", "id": "N4/way/1", "what": "foot", "width": 3.1, "safe": true, "to": "lane"}),
		_m([4.6, 0, -9.6], [0, 0, -1], {"kind": "way", "id": "N4/way/2", "what": "foot", "width": 0.8, "safe": true, "to": "court"}),
		_m([3.0, 6.05, -7.5], [0, 0, -1], {"kind": "way", "id": "N4/way/3", "what": "roof", "width": 1.2, "safe": false, "to": "N3"}),
		_m([5.0, 0.7, -4.4], [0, 0, 1], {"kind": "spot", "id": "N4/spot/1", "what": "under_floor", "width": 0.7, "height": 0.16, "depth": 0.25, "opens_with": "hand", "known_by": ["rukmini"], "seconds": 3}),
		_m([1.2, 0.3, -1.4], [0, 0, -1], {"kind": "spot", "id": "N4/spot/2", "what": "in_machine", "width": 0.2, "height": 0.12, "depth": 0.15, "opens_with": "tool", "known_by": ["rukmini"]}),
		_m([0.05, 1.5, -2.4], [1, 0, 0], {"kind": "spot", "id": "N4/spot/3", "what": "behind_picture", "width": 0.5, "height": 0.8, "depth": 0.03, "opens_with": "hand", "known_by": ["rukmini", "daughter"]}),
		_m([4.4, 1.3, -3.2], [-1, 0, 0], {"kind": "spot", "id": "N4/spot/4", "what": "in_lining", "width": 0.3, "height": 0.2, "depth": 0.02, "opens_with": "tool", "known_by": ["rukmini"]}),
		_m([0.6, 4.6, -8.0], [1, 0, 0], {"kind": "spot", "id": "N4/spot/5", "what": "furniture", "width": 0.22, "height": 0.1, "depth": 0.16, "opens_with": "hand", "known_by": ["daughter"]}),
		_m([2.6, 4.4, -8.8], [0, 0, 1], {"kind": "spot", "id": "N4/spot/6", "what": "loose_brick", "width": 0.23, "height": 0.08, "depth": 0.11, "opens_with": "tool", "known_by": []}),
		_m([1.2, 0, -0.8], [0, 0, -1], {"kind": "seat", "id": "N4/seat/1", "height": 0.45, "what": "seat"}),
		_m([3.6, 0, -1.5], [0, 0, 1], {"kind": "seat", "id": "N4/seat/2", "height": 0.92, "what": "counter"}),
		_m([1.0, 3, -3.4], [0, 0, 1], {"kind": "seat", "id": "N4/seat/3", "height": 0.42, "what": "bed"}),
		_m([1.2, 0, -0.75], [0, 0, -1], {"kind": "life", "id": "N4/life/1", "work": "sews at the machine until two", "who": "rukmini", "from_minute": 0, "to_minute": 26}),
		_m([5.9, 1.6, 0.05], [0, 0, 1], {"kind": "power", "id": "N4/power/1", "meter": "N4", "lamps": ["N4/lamp/1"], "can_cut": true}),
		_m([4.4, 0.9, -8.2], [0, 0, 1], {"kind": "water", "id": "N4/water/1", "what": "tap", "litres": 0}),
		_m([5.4, 0.9, -7.6], [-1, 0, 0], {"kind": "water", "id": "N4/water/2", "what": "tank", "litres": 200}),
		_m([5.8, 0, -9.05], [0, 0, -1], {"kind": "hold", "id": "N4/hold/1", "length": 6.0, "depth": 0.09, "grip_dry": 0.7, "grip_wet": 0.45, "strength": 180, "use": "pipe"}),
		_m([2.5, 3.0, 0.9], [0, 0, 1], {"kind": "hold", "id": "N4/hold/2", "length": 3.4, "depth": 0.1, "grip_dry": 0.85, "grip_wet": 0.6, "strength": 240, "use": "edge"}),
		_m([5.2, 3.9, 0.5], [0, 0, 1], {"kind": "rope", "id": "N4/rope/1", "strength": 120}),
		_m([2.5, 0.02, 0.5], [0, 0, 1], {"kind": "dry", "id": "N4/dry/1", "width": 3.4, "depth": 0.9, "open_side": 180, "fire": false, "smoke_out": true, "people": 3}),
		_m([3.6, 0, -2.1], [0, 0, -1], {"kind": "hide", "id": "N4/hide/1", "width": 1.8, "depth": 0.6, "height": 0.9, "people": 1, "stance": "crouch"}),
		_m([1.0, 3.6, -3.4], [0, 0, 1], {"kind": "past", "id": "N4/past/1", "was": "bed_child", "when": "3:17, eleven years ago", "hides": ["N4/seat/3"]}),
	]


static func _m(at: Array, out: Array, mark: Dictionary) -> Dictionary:
	return {"at": at, "out": out, "mark": mark}
