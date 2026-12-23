class_name KvGestures
extends Node
## Signs between players: near somebody the big button offers a hand, a tap opens four signs. No words, so everybody
## understands everybody. Only when nothing else is offered: a clue is never hidden behind a greeting.

const REACH := 6.0

var night: KvNight
var _mine := false                       ## the ring that is open is ours


func _ready() -> void:
	night.walker.screen.hand.done.connect(func(o: Dictionary) -> void:
		if o.id == "signs":
			_mine = true
			night.case.round_.open(KvBody.SIGNS.keys(), 5.0))
	night.case.round_.chosen.connect(func(what: String) -> void:
		if _mine:
			_mine = false
			give(what))
	night.case.round_.ran_out.connect(func() -> void: _mine = false)


func options() -> Array:
	if night.link == null or not night.link.on or night.case.round_.is_open() or night.case._busy_with != "" or night.walker.rest:
		return []
	var me := night.walker.body.global_position
	var best := {}
	var near := REACH
	for o: KvOther in night.link.here():
		var far := o.body.global_position.distance_to(me)
		if far < near:
			near = far
			best = {"id": "signs", "at": o.body.global_position + Vector3.UP, "verb": "signs", "reach": REACH, "first": -1}
	return [] if best.is_empty() else [best]


func give(what: String) -> void:
	night.walker.look.gesture(what)
	if night.link:
		night.link.show_sign(what)
