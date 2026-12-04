class_name PhotoView
extends Control
## Shows a saved date photo (DATE-008) by redrawing it from its recipe: the date spot, where each of you stood, your
## poses, the camera and the filter. Nothing is downloaded; the picture is made on this phone. Opened from the
## Memory Book. Tap Close (or Back) to go back.

signal closed

var shot := {}                 ## the entry's data: {id, spot, filter, cam: {x,y,z,yaw,pitch}, people: [{id, spot}]}
var looks := {}                ## user id → avatar code (from the Memory Book; "" = default look)
var world: Node3D
var camera: Camera3D
var _viewport: SubViewport


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 40
	frame.offset_right = -40
	frame.offset_top = 30
	frame.offset_bottom = -90
	add_child(frame)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	frame.add_child(_viewport)
	world = Node3D.new()
	_viewport.add_child(world)
	build(world, shot, looks)
	camera = world.get_node_or_null("PhotoCamera") as Camera3D
	var over := PhotoFilter.overlay(str(shot.get("filter", "none")))
	frame.add_child(over)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.position = Vector2(-260, -76)
	bar.custom_minimum_size = Vector2(520, 0)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 12)
	var fid := PhotoFilter.valid(str(shot.get("filter", "")))
	bar.add_child(UiKit.label(str(PhotoFilter.LABELS[fid]), 18, UiKit.MUTED))
	bar.add_child(UiKit.button("Close", 20, func() -> void: closed.emit()))
	add_child(bar)


## Builds the photo's scene under `root`: the spot, the two people as they stood, and the camera ("PhotoCamera").
static func build(root: Node3D, data: Dictionary, look_of: Dictionary) -> void:
	RooftopDate.build_world(root)      # the only date spot so far (DATE-006 adds more)
	var env: Environment = null
	for n in root.find_children("*", "WorldEnvironment", true, false):
		env = (n as WorldEnvironment).environment
	PhotoFilter.apply(env, str(data.get("filter", "none")))
	var people: Array = data.get("people", []) if data.get("people") is Array else []
	for p in people:
		if not p is Dictionary or not p.get("spot") is Dictionary:
			continue
		var s: Dictionary = p.spot
		var body: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
		body.puppet = true
		var look := str(look_of.get(str(p.get("id", "")), ""))
		if look != "":
			body.set_avatar(look)
		root.add_child(body)
		body.global_position = Vector3(float(s.get("x", 0.0)), 0.0, float(s.get("z", 0.0)))
		body.rotation.y = float(s.get("yaw", 0.0))
		body.seated = str(s.get("pose", "stand")) == "sit"
		body.emote = str(s.get("emote", ""))
	var c: Dictionary = data.get("cam", {}) if data.get("cam") is Dictionary else {}
	var cam := Camera3D.new()
	cam.name = "PhotoCamera"
	cam.fov = 60.0
	cam.far = 600.0
	root.add_child(cam)
	cam.position = Vector3(float(c.get("x", 0.0)), float(c.get("y", 1.6)), float(c.get("z", 3.0)))
	cam.rotation = Vector3(float(c.get("pitch", 0.0)), float(c.get("yaw", 0.0)), 0.0)
	cam.current = true


## The recipe's camera from a real camera: where it is and which way it looks.
static func cam_of(cam: Camera3D) -> Dictionary:
	var p := cam.global_position
	var r := cam.global_basis.get_euler()
	return {"x": snappedf(p.x, 0.01), "y": snappedf(p.y, 0.01), "z": snappedf(p.z, 0.01),
		"yaw": snappedf(r.y, 0.01), "pitch": snappedf(r.x, 0.01)}
