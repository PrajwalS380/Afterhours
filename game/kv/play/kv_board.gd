class_name KvBoard
extends Node3D
## Your clues hang on real boards (chapter 44, 16:00, D-1773): the wall of the dry corner on the godown's roof carries the
## same papers, faces and red threads as the case wall, as you pinned them. Sit there and the big button opens them.

const CORNER := "godown"
const SIZE := Vector2(2.0, 1.05)
const DOTS := Vector2i(1200, 630)
const NEAR := 26.0                       ## m: before that nothing is drawn
const SAYS_S := 3.4                      ## after you sat down

var night: KvNight
var _view: SubViewport
var _quad := MeshInstance3D.new()
var _sat := 0.0
var _said := false


func _ready() -> void:
	var b: KvLanePlan.Block = null
	for q in night.lane.plan.blocks:
		if q.name == "side board":
			b = q
	if b == null:
		set_process(false)
		return
	var q := QuadMesh.new()
	q.size = SIZE
	_quad.mesh = q
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.visible = false
	add_child(_quad)
	_quad.global_position = Vector3(b.hi.x + 0.055, b.lo.y + 1.12, (b.lo.z + b.hi.z) * 0.5)
	_quad.rotation.y = PI / 2
	night.case.book.changed.connect(_again)
	night.walker.screen.hand.done.connect(func(o: Dictionary) -> void:
		if str(o.id) == "board":
			night.case.open_wall())


func new_night() -> void:
	_said = false


func here() -> bool:
	return night.corner.sitting.begins_with(CORNER)


func options() -> Array:
	if not here() or night.case.book.clues.is_empty() or night.case.book.state != "open":
		return []
	return [{"id": "board", "at": night.walker.body.global_position + Vector3(0, 0.6, 0), "verb": "pin", "reach": 2.0}]


func _process(dt: float) -> void:
	var yours := night.corner.mine.begins_with(CORNER)
	var near := yours and night.walker.eye.global_position.distance_to(_quad.global_position) < NEAR
	if near and _view == null:
		_hang()
	_quad.visible = near
	_sat = _sat + dt if here() else 0.0
	var book := night.case.book
	if not _said and _sat > SAYS_S and book.state == "open" and not book.clues.is_empty() and book.cards.is_empty() and night.case.page == null:
		_said = true
		night.case.say.line("Meera", tr("What you know. Not what you think."), true, ["pin", "talk"])


func _hang() -> void:
	_view = SubViewport.new()
	_view.size = DOTS
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.gui_disable_input = true
	add_child(_view)
	var w := KvWall.new(night.case.book)
	w.bare = true
	_view.add_child(w)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _view.get_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.9
	_quad.material_override = m
	_again()


## Drawn once for each change, not in every picture.
func _again() -> void:
	if _view:
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
