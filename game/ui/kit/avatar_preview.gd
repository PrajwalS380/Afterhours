class_name AvatarPreview
extends SubViewportContainer
## A small 3D stage showing one person (their AvatarRecipe), slowly turning. Used by the avatar creator and
## player cards. Fixed size, own world, simple lights; cheap enough for menus.

var person: StandInHuman
var turn_speed := 0.6
var dancing := false                 ## emote previews: a little bounce
var _t := 0.0
var _viewport: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _face_focus := false


func _init(size_px := Vector2i(380, 560)) -> void:
	stretch = false
	custom_minimum_size = Vector2(size_px)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.size = size_px
	_viewport.own_world_3d = true
	add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("141826")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("8a94b8")
	env.environment.ambient_light_energy = 0.7
	_viewport.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, 35, 0)
	key.light_energy = 1.2
	_viewport.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.2, 1.8, 1.0)
	rim.light_color = Color("ff3d7f")
	rim.light_energy = 1.5
	rim.omni_range = 4.0
	_viewport.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	var eye := Vector3(0, 1.0, 3.9)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.9, 0) - eye), eye)   # works before it's in the tree
	_viewport.add_child(cam)
	_cam = cam
	_pivot = Node3D.new()
	_pivot.rotation.y = PI   # people face -Z; turn them towards the camera to start
	_viewport.add_child(_pivot)


## AVA-003: zoom to the face (and stop turning, facing the camera) while the face is being shaped.
func focus_face(on: bool) -> void:
	_face_focus = on
	var eye := Vector3(0, 1.66, 0.95) if on else Vector3(0, 1.0, 3.9)
	var target := Vector3(0, 1.62, 0) if on else Vector3(0, 0.9, 0)
	_cam.transform = Transform3D(Basis.looking_at(target - eye), eye)
	if on:
		_pivot.rotation.y = PI


func show_recipe(r: AvatarRecipe, masked := false) -> void:
	if person and is_instance_valid(person):
		person.queue_free()
	person = StandInHuman.new()
	if masked:
		r.apply_masked(person)    # AVA-013
	else:
		r.apply_to(person)
	_pivot.add_child(person)


func show_code(code: String, masked := false) -> void:
	show_recipe(AvatarRecipe.from_code(code) if code != "" else AvatarRecipe.new(), masked)
## Shows a look with store-item changes on top (ECO-005): keys of StorePreview.look_for (jacket, hair, hair_style,
## accent, headwear, glasses, outer_color, gun_color, armed).
func show_with(code: String, look: Dictionary) -> void:
	if person and is_instance_valid(person):
		person.queue_free()
	person = StandInHuman.new()
	(AvatarRecipe.from_code(code) if code != "" else AvatarRecipe.new()).apply_to(person)
	for key in look:
		if key in person:
			person.set(key, look[key])
	dancing = bool(look.get("emote", false))
	_pivot.add_child(person)


func _process(delta: float) -> void:
	if _face_focus:
		_pivot.rotation.y = PI + sin(Time.get_ticks_msec() / 1400.0) * 0.35   # a gentle look left and right
		return
	_pivot.rotation.y += delta * turn_speed
	if dancing:
		_t += delta
		_pivot.position.y = absf(sin(_t * 6.0)) * 0.08
	elif _pivot.position.y != 0.0:
		_pivot.position.y = 0.0
